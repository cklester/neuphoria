--****
-- == Serialization of Euphoria Objects
--
-- <<LEVELTOC level=2 depth=4>>

namespace serialize
include std/seqops.e

include std/convert.e
include std/dll.e
include std/error.e
include std/io.e
include std/machine.e

-- Serialized format of Euphoria objects
--
-- First byte:
--          0..248    -- immediate small integer, -9 to 239
					  -- since small negative integers -9..-1 might be common
constant I2B = 249,   -- 2-byte signed integer follows
		 I3B = 250,   -- 3-byte signed integer follows
		 I4B = 251,   -- 4-byte signed integer follows
		 F4B = 252,   -- 4-byte f.p. number follows
		 F8B = 253,   -- 8-byte f.p. number follows
		 S1B = 254,   -- sequence, 1-byte length follows, then elements
		 S4B = 255,   -- sequence, 4-byte length follows, then elements
		 I8B = 0,     -- 8-byte integer, for 4.1 compatibility
		 F10B= 1,     -- 10-byte floating point, for 4.1 compatibility
		 MAPB= 2,     -- a map: {key, value, key, value, ...} follows, serialized
		 STRB= 3      -- a string: its characters follow, serialized as a sequence

constant M_MAP = 115, MAP_PAIRS = 5, MAP_FROM_LIST = 7

constant MIN1B = -9,
		 MAX1B = 237,
		 MIN2B = -power(2, 15),
		 MAX2B =  power(2, 15)-1,
		 MIN3B = -power(2, 23),
		 MAX3B =  power(2, 23)-1,
		 MIN4B = -power(2, 31),
		 MAX4B =  power(2, 31)-1,
		 MIN8B = -power(2, 63),
		 MAX8B =  power(2, 63)-1

atom mem0 = machine:allocate(8)

function get4(integer fh)
-- read 4-byte value at current position in file
	poke(mem0, next_bytes(fh, 4))
	return peek4u(mem0)
end function

function get8( integer fh )
-- read 8-byte value at current position in file
	poke(mem0, next_bytes(fh, 8))
	return peek8s( mem0 )
end function

constant MAX_DEPTH = 1024, -- how deep sequences can be in each other, as in JSON: a task has a small stack
	ROOM = 10_000 -- a longer sequence only gets its room as its elements come

-- While quiet is 1, damaged data only sets broken, and the value read is of no use. There is
-- no try here, as one makes all of a translated program slower.
integer quiet = 0, broken = 0

function damaged()
	if quiet then
		broken = 1
		return 0
	end if
	error:crash("deserialize: the data is damaged, or its end is missing")
end function

procedure too_deep(sequence who)
	error:crash("%s: sequences are more than %d deep in each other", {who, MAX_DEPTH})
end procedure

function from_list(object x)
	if atom(x) or and_bits(length(x), 1) then
		return damaged()
	end if
	return machine_func(M_MAP, {MAP_FROM_LIST, x})
end function

function from_characters(object x)
	if atom(x) then
		return damaged()
	end if
	for i = 1 to length(x) do
		if not integer(x[i]) or x[i] < 0 or x[i] > #10FFFF then
			return damaged()
		end if
	end for
	return seqops:to_string(x)
end function

function next_bytes(integer fh, integer count)
	sequence bytes = repeat(0, count)
	for i = 1 to count do
		bytes[i] = getc(fh)
	end for
	if bytes[count] < 0 then -- after the end of the file, each is -1
		count = damaged()
		return repeat(0, length(bytes))
	end if
	return bytes
end function

function deserialize_file(integer fh, integer c, integer depth)
-- read a serialized Euphoria object from disk

	sequence s
	integer len

	if c = 0 then
		c = getc(fh)
		if c < I2B then
			if c < 0 then
				return damaged()
			end if
			return c + MIN1B
		end if
	end if

	switch c with fallthru do
		case I2B then
			s = next_bytes(fh, 2)
			return s[1] + #100 * s[2] + MIN2B

		case I3B then
			s = next_bytes(fh, 3)
			return s[1] + #100 * s[2] + #10000 * s[3] + MIN3B

		case I4B then
			return get4(fh) + MIN4B

		case F4B then
			return convert:float32_to_atom(next_bytes(fh, 4))

		case F8B then
			return convert:float64_to_atom(next_bytes(fh, 8))

		case else
			-- sequence
			if depth > MAX_DEPTH then
				if quiet then
					return damaged()
				end if
				too_deep("deserialize")
			end if
			if c = S1B then
				len = getc(fh)
				if len < 0 then
					return damaged()
				end if
			else
				len = get4(fh)
			end if
			if c = S4B and len < 256 then
				if len = I8B then
					return get8(fh)
				elsif len = F10B then
					return convert:float80_to_atom(next_bytes(fh, 10))
				elsif len = MAPB then
					return from_list(deserialize_file(fh, 0, depth + 1))
				elsif len = STRB then
					return from_characters(deserialize_file(fh, 0, depth + 1))
				end if
				return damaged()
			end if
			integer room = len
			if room > ROOM then
				room = ROOM
			end if
			s = repeat(0, room)
			for i = 1 to len do
				-- in-line small integer for greater speed on strings
				c = getc(fh)
				if i > room then
					s = append(s, 0)
				end if
				if c >= I2B then
					s[i] = deserialize_file(fh, c, depth + 1)
				elsif c >= 0 then
					s[i] = c + MIN1B
				else
					return damaged()
				end if
			end for
			return s
	end switch
end function

function getp4(sequence sdata, integer pos)
	poke(mem0, sdata[pos..pos+3])
	return peek4u(mem0)
end function

function getp8( sequence sdata, integer pos)
	poke(mem0, sdata[pos..pos+7])
	return peek8s(mem0)
end function

procedure need(sequence sdata, integer pos, integer count)
	if pos + count - 1 > length(sdata) then
		pos = damaged()
	end if
end procedure

function deserialize_object(sequence sdata, integer pos, integer c, integer depth)
-- read a serialized Euphoria object from a sequence

	sequence s
	integer len

	if c = 0 then
		need(sdata, pos, 1)
		c = sdata[pos]
		pos += 1
		if c < I2B then
			return {c + MIN1B, pos}
		end if
	end if

	switch c with fallthru do
		case I2B then
			need(sdata, pos, 2)
			return {sdata[pos] +
				#100 * sdata[pos+1] +
				MIN2B, pos + 2}

		case I3B then
			need(sdata, pos, 3)
			return {sdata[pos] +
				#100 * sdata[pos+1] +
				#10000 * sdata[pos+2] +
				MIN3B, pos + 3}

		case I4B then
			need(sdata, pos, 4)
			return {getp4(sdata, pos) + MIN4B, pos + 4}

		case F4B then
			need(sdata, pos, 4)
			return {convert:float32_to_atom(sdata[pos..pos+3]), pos + 4}

		case F8B then
			need(sdata, pos, 8)
			return {convert:float64_to_atom(sdata[pos..pos+7]), pos + 8}

		case else
			-- sequence
			if depth > MAX_DEPTH then
				too_deep("deserialize")
			end if
			if c = S1B then
				need(sdata, pos, 1)
				len = sdata[pos]
				pos += 1
			else
				need(sdata, pos, 4)
				len = getp4(sdata, pos)
				pos += 4
			end if
			if c = S4B and len < 256 then
				if len = I8B then
					need(sdata, pos, 8)
					return { getp8(sdata, pos), pos + 8 }
				elsif len = F10B then
					need(sdata, pos, 10)
					return {convert:float80_to_atom(sdata[pos..pos+9]), pos + 10}
				elsif len = MAPB then
					s = deserialize_object(sdata, pos, 0, depth + 1)
					return {from_list(s[1]), s[2]}
				elsif len = STRB then
					s = deserialize_object(sdata, pos, 0, depth + 1)
					return {from_characters(s[1]), s[2]}
				end if
				return damaged()
			end if
			need(sdata, pos, len) -- an element is at least one byte
			s = repeat(0, len)
			for i = 1 to len do
				-- in-line small integer for greater speed on strings
				c = sdata[pos]
				pos += 1
				if c < I2B then
					s[i] = c + MIN1B
				else
					sequence temp = deserialize_object(sdata, pos, c, depth + 1)
					s[i] = temp[1]
					pos = temp[2]
					need(sdata, pos, len - i)
				end if
			end for
			return {s, pos}
	end switch
end function

--****
-- === Routines

--**
-- converts a serialized object in to a standard Euphoria object.
--
-- Parameters:
-- # ##sdata## : either a sequence containing one or more concatenated serialized objects or
-- an open file handle. If this is a file handle, the current position in the
-- file is assumed to be at a serialized object in the file.
-- # ##pos## : optional index into ##sdata##. If omitted 1 is assumed. The index must
-- point to the start of a serialized object.
--
-- Returns:
-- The return **value**, depends on the input type. 
-- * If ##sdata## is a file handle then
-- this function returns a Euphoria object that had been stored in the file, and
-- moves the current file to the first byte after the stored object.
-- * If ##sdata## is a sequence then this returns a two-element sequence.
-- The //first// element is the Euphoria object that corresponds to the serialized
-- object that begins at index ##pos##, and the //second// element is the index
-- position in the input parameter just after the serialized object.
--
-- Errors:
-- Stops with an error if the data is damaged, or ends too early, or if sequences in it are
-- more than 1024 deep in each other. For data from outside, use a ##try## block.
-- 
-- Comments:
-- A serialized object is one that has been returned from the [[:serialize]] function.
--
-- Example 1:
-- <eucode>
--  sequence objcache
--  objcache = serialize(FirstName) &
--             serialize(LastName) &
--             serialize(PhoneNumber) &
--             serialize(Address)
--
--  sequence res
--  integer pos = 1
--  res = deserialize( objcache , pos)
--  FirstName = res[1] pos = res[2]
--  res = deserialize( objcache , pos)
--  LastName = res[1] pos = res[2]
--  res = deserialize( objcache , pos)
--  PhoneNumber = res[1] pos = res[2]
--  res = deserialize( objcache , pos)
--  Address = res[1] pos = res[2]
-- </eucode>
--
-- Example 2:
-- <eucode>
--  sequence objcache
--  objcache = serialize({FirstName,
--                       LastName,
--                       PhoneNumber,
--                       Address})
--
--  sequence res
--  res = deserialize( objcache )
--  FirstName = res[1][1]
--  LastName = res[1][2]
--  PhoneNumber = res[1][3]
--  Address = res[1][4]
-- </eucode>
--
-- Example 3:
-- <eucode>
--  integer fh
--  fh = open("cust.dat", "wb")
--  puts(fh, serialize(FirstName))
--  puts(fh, serialize(LastName))
--  puts(fh, serialize(PhoneNumber))
--  puts(fh, serialize(Address))
--  close(fh)
--
--  fh = open("cust.dat", "rb")
--  FirstName = deserialize(fh)
--  LastName = deserialize(fh)
--  PhoneNumber = deserialize(fh)
--  Address = deserialize(fh)
--  close(fh)
-- </eucode>
--
-- Example 4:
-- <eucode>
--  integer fh
--  fh = open("cust.dat", "wb")
--  puts(fh, serialize({FirstName,
--                      LastName,
--                      PhoneNumber,
--                      Address}))
--  close(fh)
--
--  sequence res
--  fh = open("cust.dat", "rb")
--  res = deserialize(fh)
--  close(fh)
--  FirstName = res[1]
--  LastName = res[2]
--  PhoneNumber = res[3]
--  Address = res[4]
-- </eucode>
--

public function deserialize(object sdata, integer pos = 1)
-- read a serialized Euphoria object
	
	if integer(sdata) then
		return deserialize_file(sdata, 0, 1)
	end if
	
	if atom(sdata) then
		return 0
	end if
	
	return deserialize_object(sdata, pos, 0, 1)
	
end function

-- the same from a file, but damaged data is no error: {1, the value} or {0}
export function deserialize_quietly(integer fh)
	quiet = 1
	broken = 0
	object x = deserialize_file(fh, 0, 1)
	quiet = 0
	if broken then
		return {0}
	end if
	return {1, x}
end function

--**
-- converts a standard Euphoria object in to a serialized version of it.
--
-- Parameters:
-- # ##euobj## : any Euphoria object.
--
-- Returns:
-- A **sequence**, this is the serialized version of the input object.
-- 
-- Comments:
-- A serialized object is one that has been converted to a set of byte values. This
-- can then by written directly out to a file for storage.
--
-- You can use the [[:deserialize]] function to convert it back into a standard 
-- Euphoria object.
--
-- Errors:
-- Sequences and maps can be 1024 deep in each other. Deeper is an error.
--
-- Example 1:
-- <eucode>
--  integer fh
--  fh = open("cust.dat", "wb")
--  puts(fh, serialize(FirstName))
--  puts(fh, serialize(LastName))
--  puts(fh, serialize(PhoneNumber))
--  puts(fh, serialize(Address))
--  close(fh)
--
--  fh = open("cust.dat", "rb")
--  FirstName = deserialize(fh)
--  LastName = deserialize(fh)
--  PhoneNumber = deserialize(fh)
--  Address = deserialize(fh)
--  close(fh)
-- </eucode>
--
-- Example 2:
-- <eucode>
--  integer fh
--  fh = open("cust.dat", "wb")
--  puts(fh, serialize({FirstName,
--                      LastName,
--                      PhoneNumber,
--                      Address}))
--  close(fh)
--
--  sequence res
--  fh = open("cust.dat", "rb")
--  res = deserialize(fh)
--  close(fh)
--  FirstName = res[1]
--  LastName = res[2]
--  PhoneNumber = res[3]
--  Address = res[4]
-- </eucode>
--
public function serialize(object x)
	return serialize_object(x, 1)
end function

function serialize_object(object x, integer depth)
-- return the serialized representation of a Euphoria object
-- as a sequence of bytes
	sequence x4, s

	if depth > MAX_DEPTH and not atom(x) then
		too_deep("serialize")
	end if

	if integer(x) then -- and x >= MIN4B and x <= MAX4B then
		if x >= MIN1B and x <= MAX1B then
			return {x - MIN1B}

		elsif x >= MIN2B and x <= MAX2B then
			x -= MIN2B
			return {I2B, and_bits(x, #FF), floor(x / #100)}

		elsif x >= MIN3B and x <= MAX3B then
			x -= MIN3B
			return {I3B, and_bits(x, #FF), and_bits(floor(x / #100), #FF), floor(x / #10000)}

		elsif x >= MIN4B and x <= MAX4B then
			return I4B & convert:int_to_bytes(x-MIN4B)
		
		else
			return S4B & I8B & repeat( 0, 3 ) & int_to_bytes(x, 8)
		end if

	elsif atom(x) then
		-- floating point
		x4 = convert:atom_to_float32(x)
		if x = convert:float32_to_atom(x4) then
			-- can represent as 4-byte float
			return F4B & x4
		else
			x4 = convert:atom_to_float64( x )
			if x = convert:float64_to_atom( x4 ) then
				return F8B & convert:atom_to_float64(x)
			else
				return S4B & F10B & repeat( 0, 3 ) & convert:atom_to_float80( x )
			end if
		end if

	elsif object(x) = 5 then
		error:crash("serialize: the routine %v cannot be written, as another program would not know it. Write its name, and look it up in a map", {x})

	elsif not sequence(x) then
		-- map
		x4 = machine_func(M_MAP, {MAP_PAIRS, x})
		s = {}
		for i = 1 to length(x4) do
			s &= x4[i]
		end for
		return S4B & {MAPB, 0, 0, 0} & serialize_object(s, depth + 1)

	elsif seqops:is_string(x) then
		s = S4B & {STRB, 0, 0, 0}
		if length(x) <= 255 then
			s &= {S1B, length(x)}
		else
			s &= S4B & convert:int_to_bytes(length(x))
		end if
		for i = 1 to length(x) do
			s &= serialize_object(x[i], depth + 1)
		end for
		return s

	else
		-- sequence
		if length(x) <= 255 then
			s = {S1B, length(x)}
		else
			s = S4B & convert:int_to_bytes(length(x))
		end if
		for i = 1 to length(x) do
			s &= serialize_object(x[i], depth + 1)
		end for
		return s
	end if
end function

--**
-- saves a Euphoria object to disk in a binary format.
--
-- Parameters:
-- # ##data## : any Euphoria object.
-- # ##filename## : the name of the file to save it to.
--
-- Returns:
-- An **integer**, 0 if the file cannot be made or written, otherwise the number of bytes in the
-- created file.
-- 
-- Comments:
-- If the named file does not exist it is created, otherwise it is overwritten.
--
-- You can use the [[:load]] function to recover the data from the file.
--
-- Example 1:
-- <eucode>
-- include std/serialize.e
-- integer size = dump(myData, theFileName) 
-- if size = 0 then
--     puts(1, "Failed to save data to file\n")
-- else
--     printf(1, "Saved file is %d bytes long\n", size)
-- end if
-- </eucode>
--
public function dump(sequence data, sequence filename)
	sequence sdata = serialize(data)
	if io:write_file(filename, sdata, io:BINARY_MODE) = -1 then
		return 0
	end if
	return length(sdata) -- Length is always > 0
end function

--**
-- restores a Euphoria object that has been saved to disk by [[:dump]].
--
-- Parameters:
-- # ##filename## : the name of the file to restore it from.
--
-- Returns:
-- A **sequence**, the first element is the result code. If the result code is 0
-- then it means that the function failed: there is no such file, or it is damaged. Otherwise the restored data is in the 
-- second element.
-- 
-- Comments:
-- This is used to load back data from a file created by the [[:dump]]
-- function.
--
-- Example 1:
-- <eucode>
-- include std/serialize.e
-- sequence mydata = load(theFileName) 
-- if mydata[1] = 0 then
--     puts(1, "Failed to load data from file\n")
-- else
--     mydata = mydata[2] -- Restored data is in second element.
-- end if
-- </eucode>
--
public function load(sequence filename)
	integer fh
	sequence sdata

	fh = open(filename, "rb")
	if fh < 0 then
		return {0}
	end if

	sdata = deserialize_quietly(fh)
	close(fh)
	return sdata
end function

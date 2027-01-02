--****
-- # Values as bytes
--
-- Turns any value into bytes and back, to keep it in a file or send it to another program.
--
-- ```
-- include std/serialize.e
--
-- map game = {"player" => "Ann", "points" => {10, 25, 7}}
-- if dump(game, "game.dat") = 0 then
--     puts(2, "The game cannot be saved\n")
-- end if
--
-- sequence saved = load("game.dat")
-- if saved[1] then
--     game = saved[2]
-- end if
-- ```
--
-- - Numbers, strings, sequences and maps come back as they were. A routine cannot be written.
-- - Only Neuphoria reads these bytes. For other programs, or to read the file yourself, use
--   [JSON].
-- - For settings and scores, [Saved data] finds the right folder as well. To keep many values, use a
--   store: see [Keeping values by name].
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
-- ## Routines

--**
-- Turns bytes back into a value.
--
-- Parameters:
-- - `sdata`: the bytes from [`serialize`], or the number of a file that was opened with `"rb"`
-- - `pos`: where the value starts in the bytes. The default is 1. For a file this is not used: the
--   value is read from where the file is.
--
-- Returns:
-- - For a file, the **value**. The file is now just after it, ready for the next one.
-- - For bytes, a **sequence**: `{value, next}`, where `next` is the place after the value.
--
-- Errors:
-- It is an error if the bytes are damaged or do not go on to the end, or if sequences are more than
-- 1024 deep in each other. Use `try` for data from outside.
--
-- Example:
-- ```
-- sequence bytes = serialize("Ann") & serialize({31, 45})
-- sequence first = deserialize(bytes)
-- ? first[1]                          -- "Ann"
-- ? deserialize(bytes, first[2])      -- {{31,45},15}
-- ```
--
-- Example:
-- ```
-- integer fn = open("friends.dat", "wb")
-- puts(fn, serialize("Ann"))
-- puts(fn, serialize({31, 45}))
-- close(fn)
--
-- fn = open("friends.dat", "rb")
-- ? deserialize(fn)     -- "Ann"
-- ? deserialize(fn)     -- {31,45}
-- close(fn)
-- ```
--
-- See Also:
-- [`load`]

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
-- Turns a value into bytes.
--
-- Parameters:
-- - `x`: the value
--
-- Returns:
-- A **sequence** of bytes, numbers from 0 to 255. Write them to a file that was opened with `"wb"`.
--
-- Errors:
-- Sequences and maps can be 1024 deep in each other. Deeper is an error, and so is a routine.
--
-- Example:
-- ```
-- ? serialize({1, 2, 3})                     -- {254,3,10,11,12}
--
-- ```
--
-- See Also:
-- [`deserialize`], [`dump`]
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
-- Writes a value to a file. If there is such a file, it is replaced.
--
-- Parameters:
-- - `data`: the value
-- - `filename`: the name of the file
--
-- Returns:
-- An **integer**: how many bytes the file has, or 0 if it cannot be written.
--
-- See Also:
-- [`load`]
public function dump(object data, sequence filename)
	sequence sdata = serialize(data)
	if io:write_file(filename, sdata, io:BINARY_MODE) = -1 then
		return 0
	end if
	return length(sdata) -- Length is always > 0
end function

--**
-- Reads a value from a file that [`dump`] wrote.
--
-- Parameters:
-- - `filename`: the name of the file
--
-- Returns:
-- A **sequence**: `{1, value}`, or `{0}` if there is no such file or it is damaged.
--
-- Example:
-- ```
-- dump({"Ann", 31}, "ann.dat")
-- ? load("ann.dat")         -- {1,{"Ann",31}}
-- ? load("nobody.dat")      -- {0}
-- ```
--
-- See Also:
-- [`dump`]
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

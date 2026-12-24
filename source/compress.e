-- (c) Copyright - See License.txt
--
-- compression of constants, for backend.e and compile.e. be_decompress.c unpacks them.

ifdef ETYPE_CHECK then
	with type_check
elsedef
	without type_check
end ifdef
include std/convert.e
include std/machine.e

-- Compress Euphoria objects

-- tags for various values:
export constant
		 TXT  = 246,   -- text: a sequence of characters follows
		 I2B  = 247,   -- 2-byte signed integer follows
		 I3B  = 248,   -- 3-byte signed integer follows
		 I4B  = 249,   -- 4-byte signed integer follows
		 I8B  = 250,   -- 8-byte signed integer follows
		 F4B  = 251,   -- 4-byte f.p. number follows
		 F8B  = 252,   -- 8-byte f.p. number follows
		 F10B = 253,   -- 10-byte fp number follows
		 S1B  = 254,   -- sequence, 1-byte length follows, then elements
		 S4B  = 255    -- sequence, 4-byte length follows, then elements

-- ranges for various sizes:
export constant
		 MIN1B = -2,  -- minimum integer value stored in one byte
		 MAX1B = 243, -- maximum integer value
		 MIN2B = -power(2, 15),
		 MAX2B =  power(2, 15)-1,
		 MIN3B = -power(2, 23),
		 MAX3B =  power(2, 23)-1,
		 MIN4B = -power(2, 31),
		 MAX4B =  power(2, 31)-1,
		 MIN8B = -power(2, 63),
		 MAX8B =  power(2, 63)-1

export function compress(object x)
-- Return the compressed representation of a Euphoria object
-- as a sequence of bytes (in memory).
	sequence x4, s

	if integer(x) then
		if x >= MIN1B and x <= MAX1B then
			return {x - MIN1B}

		elsif x >= MIN2B and x <= MAX2B then
			x -= MIN2B
			return {I2B, and_bits(x, #FF), floor(x / #100)}

		elsif x >= MIN3B and x <= MAX3B then
			x -= MIN3B
			return {I3B, and_bits(x, #FF), and_bits(floor(x / #100), #FF), floor(x / #10000)}

		elsif x >= MIN4B and x <= MAX4B then
			return I4B & int_to_bytes(x)
		
		else
			ifdef EU4_0 then
				-- Euphoria 4.0 int_to_bytes doesn't take a size argument
				return I8B & int_to_bytes(remainder(x,#1_0000_0000)) & int_to_bytes(floor(x/#1_0000_0000))
			elsedef
				return I8B & int_to_bytes(x, 8)
			end ifdef
		end if

	elsif atom(x) then
		-- floating point
		x4 = atom_to_float32(x)
		if x = float32_to_atom(x4) then
			-- can represent as 4-byte float
			return F4B & x4
		else
			x4 = atom_to_float64( x )
			if x = float64_to_atom( x4 ) then
				return F8B & x4
			else
				return F10B & atom_to_float80( x )
			end if
		end if

	else
		-- sequence
		if length(x) <= 255 then
			s = {S1B, length(x)}
		else
			s = S4B & int_to_bytes(length(x))
		end if
		for i = 1 to length(x) do
			s &= compress(x[i])
		end for
		return s
	end if
end function

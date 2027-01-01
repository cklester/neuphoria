--****
-- # From one kind of value to another
namespace convert

include std/types.e
include std/search.e
include std/seqops.e
include std/text.e
include std/machine.e

constant
	M_A_TO_F64 = 46,
	M_F64_TO_A = 47,
	M_A_TO_F32 = 48,
	M_F32_TO_A = 49,
	M_F80_TO_A = 101,
	M_A_TO_F80 = 105


constant M_ALLOC = 16
atom mem  = machine_func(M_ALLOC,8)

-- The euro sign has another number in Windows-1252 than in Unicode
-- '$', '£', '¤', '¥', ''
constant POUND = #A3, CURRENCY = #A4, YEN = #A5, EURO = #20AC, OLD_EURO = #80


--****
-- ## Text and numbers

--**
-- Splits an integer into bytes, with the lowest one first.
--
-- Parameters:
-- - `x`: the number. What is after the decimal point does not count
-- - `size`: how many bytes: 1, 2, 4 or 8
--
-- Returns:
-- A sequence of numbers from 0 to 255. If `size` is something else, it is empty.
--
-- Example:
-- ```
-- ? int_to_bytes(999)          -- {231, 3, 0, 0}
-- ? int_to_bytes(-999)         -- {25, 252, 255, 255}
-- ? int_to_bytes(999, 2)       -- {231, 3}
-- ```
--
-- See Also:
-- [`bytes_to_int`], [`int_to_bits`], [`poke4`]

public function int_to_bytes(atom x, integer size = 4 )
	switch size do
		case 1 then
			poke( mem, x )
		case 2 then
			poke2( mem, x )
		case 4 then
			poke4( mem, x )
		case 8 then
			poke8( mem, x )
		case else
			return {}
	end switch
	return peek( mem & size )
end function

type sequence_8(sequence s)
-- an 8-element sequence
	return length(s) = 8
end type

type sequence_4(sequence s)
-- a 4-element sequence
	return length(s) = 4
end type

--**
-- Makes an integer from bytes, with the lowest one first.
--
-- Parameters:
-- - `s`: the bytes, four at most. It does not look at any after that
--
-- Returns:
-- The number. It is never below 0, so you do not get a negative number back that you gave to
-- [`int_to_bytes`].
--
-- Example:
-- ```
-- ? bytes_to_int({231, 3, 0, 0})      -- 999
-- ? bytes_to_int({37, 1})             -- 293
-- ```
--
-- See Also:
-- [`int_to_bytes`], [`bits_to_int`], [`peek4u`]

public function bytes_to_int(sequence s)
	if length(s) = 4 then
		poke(mem, s)
	elsif length(s) < 4 then
		poke(mem, s & repeat(0, 4 - length(s))) -- avoid breaking old code
	else
		poke(mem, s[1..4]) -- avoid breaking old code
	end if
	return peek4u(mem)
end function

--**
-- Splits an integer into bits, with the lowest one first.
--
-- Parameters:
-- - `x`: the number
-- - `nbits`: how many bits
--
-- Returns:
-- A sequence of ones and zeros.
--
-- Example:
-- ```
-- ? int_to_bits(177, 8)      -- {1, 0, 0, 0, 1, 1, 0, 1}
-- ? int_to_bits(-1, 4)       -- {1, 1, 1, 1}
-- ```
--
-- See Also:
-- [`bits_to_int`], [`and_bits`]

public function int_to_bits(atom x, integer nbits = 32)
	sequence bits
	atom mask

	if nbits < 1 then
		return {}
	end if
	bits = repeat(0, nbits)
	integer max_fast = 32
	ifdef BITS64 then
		-- and_bits works on 64 bits here; the slower method below cannot
		-- handle negative x past 53 bits, since x + power(2, 64) would
		-- round away the low bits
		max_fast = 64
	end ifdef
	if nbits <= max_fast then
		-- faster method
		mask = 1
		for i = 1 to nbits do
			bits[i] = and_bits(x, mask) and 1
			mask *= 2
		end for
	else
		-- slower, but works for large x and large nbits
		if x < 0 then
			x += power(2, nbits) -- for 2's complement bit pattern
		end if
		for i = 1 to nbits do
			bits[i] = remainder(x, 2)
			x = floor(x / 2)
		end for
	end if
	return bits
end function

--**
-- Makes an integer from bits, with the lowest one first.
--
-- Parameters:
-- - `bits`: the bits. Anything but 0 counts as 1
--
-- Returns:
-- The number. It is never below 0, and exact up to 53 bits.
--
-- Example:
-- ```
-- ? bits_to_int({1, 1, 1, 0, 1})      -- 23
-- ```
--
-- See Also:
-- [`int_to_bits`], [`bytes_to_int`]

public function bits_to_int(sequence bits)
-- get the (positive) value of a sequence of "bits"
	atom value, p

	value = 0
	p = 1
	for i = 1 to length(bits) do
		if bits[i] then
			value += p
		end if
		p += p
	end for
	return value
end function

--**
-- Gives the eight bytes of a number as C keeps it in a `double`. Nothing is lost.
--
-- Parameters:
-- - `a`: the number
--
-- Example:
-- ```
-- sequence bytes = atom_to_float64(1.5)
-- ? bytes                       -- {0, 0, 0, 0, 0, 0, 248, 63}
-- ? float64_to_atom(bytes)      -- 1.5
-- ```
--
-- See Also:
-- [`float64_to_atom`], [`atom_to_float32`]

public function atom_to_float64(atom a)
	return machine_func(M_A_TO_F64, a)
end function

--**
-- Gives the ten bytes of a number as C keeps it in a `long double`, on processors that have one of 80
-- bits.
--
-- Parameters:
-- - `a`: the number
--
-- See Also:
-- [`float80_to_atom`], [`atom_to_float64`]
public function atom_to_float80(atom a)
	return machine_func(M_A_TO_F80, a)
end function

--**
-- Makes a number from the bytes that [`atom_to_float80`] gives.
--
-- Parameters:
-- - `bytes`: the ten bytes
--
-- See Also:
-- [`atom_to_float80`]
public function float80_to_atom( sequence bytes )
	return machine_func(M_F80_TO_A, bytes )
end function

--**
-- Gives the four bytes of a number as C keeps it in a `float`. That has only about seven digits. A
-- number that is too large becomes [`PINF`] or [`MINF`].
--
-- Parameters:
-- - `a`: the number
--
-- Example:
-- ```
-- sequence bytes = atom_to_float32(3.14)
-- ? bytes                       -- {195, 245, 72, 64}
-- ? float32_to_atom(bytes)      -- 3.140000105
-- ```
--
-- See Also:
-- [`float32_to_atom`], [`atom_to_float64`]

public function atom_to_float32(atom a)
	return machine_func(M_A_TO_F32, a)
end function

--**
-- Makes a number from the eight bytes of a `double` in C.
--
-- Parameters:
-- - `ieee64`: the bytes, such as [`atom_to_float64`] gives
--
-- See Also:
-- [`atom_to_float64`], [`float32_to_atom`]

public function float64_to_atom(sequence_8 ieee64)
-- Convert a sequence of 8 bytes in IEEE 64-bit format to an atom
	return machine_func(M_F64_TO_A, ieee64)
end function

--**
-- Makes a number from the four bytes of a `float` in C.
--
-- Parameters:
-- - `ieee32`: the bytes, such as [`atom_to_float32`] gives
--
-- See Also:
-- [`atom_to_float32`], [`float64_to_atom`]

public function float32_to_atom(sequence_4 ieee32)
	return machine_func(M_F32_TO_A, ieee32)
end function

--**
-- Makes a number from a hexadecimal text. It stops at the first character that does not belong in one.
--
-- Parameters:
-- - `text`: the text. It can have a `-` and a `#` before it, `_` between the digits, and a point
--
-- Example:
-- ```
-- ? hex_text("FF")              -- 255
-- ? hex_text("#DEAD_BEEF")      -- 3735928559
-- ? hex_text("-F.8")            -- -15.5
-- ? hex_text("FF green")        -- 255
-- ```
--
-- See Also:
-- [`to_number`]

public function hex_text(sequence text)
	atom res
	atom fp
	integer div
	integer pos
	integer sign
	integer n

	res = 0
	fp = 0
	div = 0
	sign = 0
	n = 0

	for i = 1 to length(text) do
		if text[i] = '_' then
			continue
		end if

		if text[i] = '#' then
			if n = 0 then
				continue
			else
				exit
			end if
		end if

		if text[i] = '.' then
			if div = 0 then
				div = 1
				continue
			else
				exit
			end if
		end if

		if text[i] = '-' then
			if sign = 0 and n = 0 then
				sign = -1
				continue
			else
				exit
			end if
		end if

		pos = eu:find(text[i], "0123456789abcdefABCDEF")
		if pos = 0 then
			exit
		end if

		if pos > 16 then
			pos -= 6
		end if
		pos -= 1
		if div = 0 then
			res = res * 16 + pos
		else
		    fp = fp * 16 + pos
		    div += 1
		end if
		n += 1

	end for

	while div > 1 do
		fp /= 16
		div -= 1
	end while
	res += fp
	if sign != 0 then
		res = -res
	end if

	return res

end function


constant vDigits = "0123456789ABCDEFabcdef"
integer decimal_mark = '.'

--**
-- Sets the sign that [`to_number`] and [`to_integer`] take as the decimal point. The other one is then
-- what can be between the digits.
--
-- Parameters:
-- - `new_mark`: `'.'` or `','`. Anything else changes nothing
--
-- Returns:
-- The sign that it was until now. It is `'.'` when the program starts.
--
-- Example:
-- ```
-- set_decimal_mark(',')
-- ? to_number("12.345,95")      -- 12345.95
-- set_decimal_mark('.')
-- ```
--
-- See Also:
-- [`to_number`]

public function set_decimal_mark(integer new_mark)
	integer old_mark

	old_mark = decimal_mark
	switch new_mark do
		case ',', '.' then
			decimal_mark = new_mark

		case else
			-- do nothing.
	end switch
	return old_mark
end function

--**
-- Makes a number from a text.
--
-- Parameters:
-- - `text_in`: the text. Spaces before and after the number do not matter
-- - `return_bad_pos`: what to do if the text is not a number. See the table
--
-- | `return_bad_pos` | For a number | If it is not one |
-- | --- | --- | --- |
-- | 0 | The number | 0 |
-- | -1 | The number | `{position}`: where it went wrong |
-- | 1 | `{number, 0}` | `{number up to there, position}` |
--
-- With -1, [`atom`] tells you whether it worked.
--
-- The text can have:
--
-- - a `+` or `-`, before or after the number
-- - `,` or `_` between the digits. They do not count
-- - an exponent, as in `"2.5e-3"`
-- - `#` before a hexadecimal number, `@` before an octal one, or `!` before a binary one
-- - one sign of a currency: `$`, `£`, `¤`, `¥` or `€`
-- - a `%` after it, which divides by 100. Each further `%` divides by 10
--
-- Example:
-- ```
-- ? to_number("12.34")             -- 12.34
-- ? to_number("-1,234.5")          -- -1234.5
-- ? to_number("#FF")               -- 255
-- ? to_number("25%")               -- 0.25
-- ? to_number("12 apples")         -- 0
-- ? to_number("12 apples", -1)     -- {4}
-- ? to_number("12 apples", 1)      -- {12, 4}
-- ```
--
-- See Also:
-- [`to_integer`], [`to_string`], [`set_decimal_mark`], [`value`]


public function to_number( sequence text_in, integer return_bad_pos = 0)
	-- get the numeric result of text_in
	object plain = seqops:plain_number(text_in, decimal_mark)
	if atom(plain) then
		if return_bad_pos > 0 or return_bad_pos < -1 then
			return {plain, 0}
		end if
		return plain
	end if

	integer lDotFound = 0
	integer lSignFound = 2
	integer lCharValue
	integer lBadPos = 0
	atom    lLeftSize = 0
	atom    lRightSize = 1
	atom    lLeftValue = 0
	atom    lRightValue = 0
	integer lBase = 10
	integer lPercent = 1
	atom    lResult
	integer lDigitCount = 0
	integer lCurrencyFound = 0
	integer lLastDigit = 0
	integer lChar
	sequence lDigits = ""  -- the number without signs, separators and the like

	for i = 1 to length(text_in) do
		if not integer(text_in[i]) then
			exit
		end if

		lChar = text_in[i]
		switch lChar do
			case '-' then
				if lSignFound = 2 then
					lSignFound = -1
					lLastDigit = lDigitCount
				else
					lBadPos = i
				end if

			case '+' then
				if lSignFound = 2 then
					lSignFound = 1
					lLastDigit = lDigitCount
				else
					lBadPos = i
				end if

			case '#' then
				if lDigitCount = 0 and lBase = 10 then
					lBase = 16
				else
					lBadPos = i
				end if

			case '@' then
				if lDigitCount = 0  and lBase = 10 then
					lBase = 8
				else
					lBadPos = i
				end if

			case '!' then
				if lDigitCount = 0  and lBase = 10 then
					lBase = 2
				else
					lBadPos = i
				end if

			case '$', POUND, CURRENCY, YEN, EURO, OLD_EURO then
				if lCurrencyFound = 0 then
					lCurrencyFound = 1
					lLastDigit = lDigitCount
				else
					lBadPos = i
				end if

			case '_' then -- grouping character
				if lDigitCount = 0 or lLastDigit != 0 then
					lBadPos = i
				end if

			case '.', ',' then
				if lLastDigit = 0 then
					if decimal_mark = lChar then
						if lDotFound = 0 then
							lDotFound = 1
							lDigits &= '.'
						else
							lBadPos = i
						end if
					else
						-- Ignore it
					end if
				else
					lBadPos = i
				end if

			case '%' then
				lLastDigit = lDigitCount
				if lPercent = 1 then
					lPercent = 100
				else
					if text_in[i-1] = '%' then
						lPercent *= 10 -- Yes ten not one hundred.
					else
						lBadPos = i
					end if
				end if
				
			case '\t', ' ', #A0 then
				if lDigitCount = 0 then
					-- skip it
				else
					lLastDigit = i
				end if

			case '0', '1', '2', '3', '4', '5', '6', '7', '8', '9',
			      'A', 'B', 'C', 'D', 'E', 'F',
			      'a', 'b', 'c', 'd', 'e', 'f' then
	            lCharValue = find(lChar, vDigits) - 1
	            if lCharValue > 15 then
	            	lCharValue -= 6
	            end if

	            if lCharValue >= lBase then
	                lBadPos = i

	            elsif lLastDigit != 0 then  -- shouldn't be any more digits
					lBadPos = i

				elsif lBase = 10 then
					lDigits &= lChar
					lDigitCount += 1
				elsif lDotFound = 1 then
					lRightSize *= lBase
					lRightValue = (lRightValue * lBase) + lCharValue
					lDigitCount += 1
				else
					lLeftSize += 1
					lLeftValue = (lLeftValue * lBase) + lCharValue
					lDigitCount += 1
				end if

			case else
				lBadPos = i

		end switch

		if lBadPos != 0 then
			exit
		end if
	end for


	-- Error if no actual digits where converted.
	if lBadPos = 0 and lDigitCount = 0 then
		lBadPos = 1
	end if

	if return_bad_pos = 0 and lBadPos != 0 then
		return 0
	end if

	if lBase = 10 and lDigitCount > 0 then
		lLeftValue = seqops:plain_number(lDigits, '.')
	end if

	if lRightValue = 0 then
		-- Common situation optimised for speed.
	    if lPercent != 1 then
			lResult = (lLeftValue / lPercent)
		else
	        lResult = lLeftValue
		end if
	else
	    if lPercent != 1 then
	        lResult = (lLeftValue  + (lRightValue / (lRightSize))) / lPercent
	    else
	        lResult = lLeftValue + (lRightValue / lRightSize)
	    end if
	end if

	if lSignFound < 0 then
		lResult = -lResult
	end if

	if return_bad_pos = 0 then
		return lResult
	end if

	if return_bad_pos = -1 then
		if lBadPos = 0 then
			return lResult
		else
			return {lBadPos}	
		end if
	end if
	
	return {lResult, lBadPos}

end function

--**
-- Makes an integer from a number or a text. It rounds down.
--
-- Parameters:
-- - `data_in`: the number or the text. A text can be all that [`to_number`] takes
-- - `def_value`: what you get if that is not possible
--
-- Example:
-- ```
-- ? to_integer(12.9)          -- 12
-- ? to_integer("12.9")        -- 12
-- ? to_integer(-12.5)         -- -13
-- ? to_integer("a12")         -- 0
-- ? to_integer("a12", -1)     -- -1
-- ```
--
-- See Also:
-- [`to_number`], [`floor`], [`trunc`]

public function to_integer(object data_in, integer def_value = 0)
	if integer(data_in) then
		return data_in
	end if

	if atom(data_in) then
		data_in = floor(data_in)
		if not integer(data_in) then
			return def_value
		end if
		return data_in
	end if

	sequence lResult = to_number(data_in, 1)
	if lResult[2] != 0 then
		return def_value
	end if
	data_in = floor(lResult[1])
	if not integer(data_in) then
		return def_value
	end if
	return data_in

end function

--**
-- Makes a text from any value.
--
-- Parameters:
-- - `data_in`: the value
-- - `string_quote`: a quotation mark to put around it if it is a text, or 0 for none
-- - `embed_string_quote`: the same for texts inside a sequence
--
-- With quotation marks, a `\` comes before each `\` and before each such mark in the text.
--
-- A number gets 15 digits after the decimal point at most. A sequence of whole numbers that could all
-- be characters counts as a text, so you get `{65, 66}` back as `"AB"`. To write a value as it is,
-- use [`sprint`].
--
-- Example:
-- ```
-- ? to_string(12.5)                         -- "12.5"
-- ? to_string("abc")                        -- "abc"
-- ? to_string("abc", '"')                   -- `"abc"`
-- ? to_string({12, "abc", {4.5, -99}})      -- `{12, "abc", {4.5, -99}}`
-- ```
--
-- See Also:
-- [`to_number`], [`sprintf`], [`sprint`]

public function to_string(object data_in, integer string_quote = 0, integer embed_string_quote = '"')
	sequence data_out
	
	if types:all_characters(data_in) then
		if string_quote = 0 then
			return data_in
		end if
		data_in = search:match_replace(`\`, data_in, `\\`)
		data_in = search:match_replace({string_quote}, data_in, `\` & string_quote)
		return string_quote & data_in & string_quote
	end if
	
	if atom(data_in) then
		if integer(data_in) then
			return sprintf("%d", data_in)
		end if
		data_in = text:trim_tail(sprintf("%.15f", data_in), '0')
		if data_in[$] = '.' then
			data_in = remove(data_in, length(data_in))
		end if
		return data_in
	end if
	
	data_out = "{"
	for i = 1 to length(data_in) do
		data_out &= to_string(data_in[i], embed_string_quote)
		if i != length(data_in) then
			data_out &= ", "
		end if
	end for
	data_out &= '}'
	
	return data_out
end function


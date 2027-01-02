--****
-- # Base64: bytes as letters
--
-- Writes any bytes with letters, digits, `+` and `/` only. That is how a picture gets into an
-- email, or a key into a text file. Every three bytes become four characters.
--
-- ```
-- include std/base64.e
--
-- ? base64:encode("Hello!")       -- "SGVsbG8h"
-- ? base64:decode("SGVsbG8h")     -- "Hello!"
-- ```
--
-- `std/net/url.e` has a `decode` and an `encode` as well. Write `base64:encode` and
-- `base64:decode` if your program includes both. This is not a way to keep something secret:
-- everybody can read it.

namespace base64
include std/seqops.e

include std/sequence.e
include std/error.e

constant aleph = {
	'A','B','C','D','E','F','G','H','I','J','K','L','M',
	'N','O','P','Q','R','S','T','U','V','W','X','Y','Z',
	'a','b','c','d','e','f','g','h','i','j','k','l','m',
	'n','o','p','q','r','s','t','u','v','w','x','y','z',
	'0','1','2','3','4','5','6','7','8','9','+','/'
}

--# Base64 decode table (-1 is invalid character)
constant ccha = {
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 62, -1, -1, -1, 63,
    52, 53, 54, 55, 56, 57, 58, 59, 60, 61, -1, -1, -1, -1, -1, -1,
    -1,  0,  1,  2,  3,  4,  5,  6,  7,  8,  9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, -1, -1, -1, -1, -1,
    -1, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40,
    41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
}

--# Pad character is '=' (61)
--#
--# encoded output of encode is mo more that 76 characters each.
--#
--# Base 64 has been chosen (in RFC 2045) since
--#
--#    256^3 = 16777216 = 64^4
--# 
--# hence every 3 input characters can be represented by 4 encoded,
--# and vice versa.
--# If length(s) mod 3 = 0 no padding.
--# If length(s) mod 3 = 1 code with two bytes and pad with two 
--# If length(s) mod 3 = 2 code with three bytes and pad with one
--#
--# For each set of three input characters:
--#    (from writing out the bits longhand)
--#
--# out[1]=					  in[1]/4
--# out[2]=in[1] rem 4 * 16 + in[2]/16
--# out[3]=in[2] rem 16 * 4 + in[3]/64
--# out[4]=in[3] rem 64 * 1 
--#
constant ediv = { 4, 16, 64,  0}
constant erem = { 0,  4, 16, 64}
constant emul = { 0, 16,  4,  1}
--#
--# When decoding, last four characters,
--# if byte(3) = pad then length = 1 
--# else if byte(4) = pad then length = 2 
--# else length = 3
--#
--# For each set of four input characters:
--#    (from writing out the bits longhand)
--#
--# out[1]=in[1]		* 4  + in[2]/16
--# out[2]=in[2] rem 16 * 16 + in[3]/4	 
--# out[3]=in[3] rem  4 * 64 + in[4]
--#
constant drem = { 64, 16,  4}
constant dmul = {  4, 16, 64}
constant ddiv = { 16,  4,  1}

--# Some constants for smart looping

constant nc4   = { 2, 3, 4, 1 } --# 1234123412341234...
constant next  = { 1, 1, 1, 0 } --# increment by 3 every 4 iterations
constant nc3   = { 3, 1, 2 }    --# 321321321321...
constant ldrop = { 2, 1, 1 }    --# to drop len by 4 every 3 output

--****
-- ## Routines

--**
-- Writes bytes as base64.
--
-- Parameters:
-- - `in`: the bytes, numbers from 0 to 255. For text in any language, use [`utf8_encode`] on it
--   first.
-- - `wrap_column`: how long a line can be. The default is 0: all in one line. Email wants lines of
--   76 at most.
--
-- Returns:
-- A **string**. Lines are separated by `"\r\n"`, and there is none after the last one.
--
-- Errors:
-- Something else than bytes is an error.
--
-- Example:
-- ```
-- include std/unicode.e
--
-- ? base64:encode({0, 255, 16})                  -- "AP8Q"
-- ? base64:encode(utf8_encode("Zoë"))            -- "Wm/Dqw=="
-- ```
--
-- See Also:
-- [`decode`]
public function encode(sequence in, integer wrap_column = 0) 
	integer len, oidx, prev, case4, tmp, inch
	sequence result

	len = length(in)
	for i = 1 to len do
		if not integer(in[i]) or in[i] < 0 or in[i] > 255 then
			error:crash("base64:encode: element %d is %v, not a byte (0 to 255)", {i, in[i]})
		end if
	end for

	--#
	--# start with a full-length sequence of pads;
	--# then decrement oidx to leave rqd pads in place
	--#
	oidx = floor((len + 2) / 3) * 4
	result = repeat('=', oidx)
	if remainder(len, 3) != 0 then
		oidx = oidx + remainder(len, 3) - 3
	end if

	case4 = 1
	inch  = 1
	prev  = 0
	for i = 1 to oidx do
		--#
		--# out[1]=					  in[1]/4
		--# out[2]=in[1] rem 4 * 16 + in[2]/16
		--# out[3]=in[2] rem 16 * 4 + in[3]/64
		--# out[4]=in[3] rem 64 * 1 
		--#
		--# ediv = {4,16,64,0}
		--# erem = {0,4,16,64}
		--# emul = {0,16,4,1}
		--#
		tmp = 0
		if ediv[case4] > 0 and inch <= len then
			tmp = floor(in[inch] / ediv[case4])
		end if
		if erem[case4] > 0 then
			tmp += remainder(prev, erem[case4]) * emul[case4]
		end if
		result[i] = aleph[tmp + 1] --# and encode it
		if inch <= len then
			prev = in[inch]
		end if
		inch += next[case4]
		case4 = nc4[case4]
	end for

	-- TODO: This surely is not the most efficient way of handling this
	result = seqops:to_string(result)
	if wrap_column > 0 then
		result = stdseq:breakup(result, wrap_column)
		result = stdseq:join(result, "\r\n")
	end if

	return result
end function

--**
-- Reads bytes that are written as base64. Ends of lines, spaces and tabs in it do not matter.
--
-- Parameters:
-- - `in`: the text
--
-- Returns:
-- A **sequence** of bytes, or -1 if the text is not base64. For text in any language, use
-- [`utf8_decode`] on the bytes.
--
-- Comments:
-- Some web addresses have a form of base64 with `-` and `_`. Put `+` and `/` in their place first, and
-- add `=` until the length can be divided by 4.
--
-- Example:
-- ```
-- ? base64:decode("AP8Q")         -- {0,255,16}
-- ? base64:decode("not base64!")  -- -1
-- ```
--
-- See Also:
-- [`encode`]
public function decode(sequence in) 
	integer len, oidx, case3, tmp, index
	sequence result

	-- leave out the ends of lines and other white space
	len = 0
	for i = 1 to length(in) do
		if not integer(in[i]) or in[i] < 0 or in[i] > 255 then
			return -1
		elsif not find(in[i], " \t\r\n") then
			len += 1
			in[len] = in[i]
		end if
	end for
	in = in[1 .. len]

	if remainder(len, 4) != 0 then
		return -1
	end if

	oidx = (len / 4) * 3
	case3 = 3

	tmp = len
	while len > 0 and in[len] = '=' do	--# should only happen 0 1 or 2 times
		oidx -= 1
		case3 = nc3[case3]
		len -= 1
	end while

	if tmp - len > 2	--# too many pad characters
	then
		return -1
	end if

	result = repeat('?', oidx)
	for i = oidx to 1 by -1 do
		--#
		--# out[1]=in[1]		* 4  + in[2]/16
		--# out[2]=in[2] rem 16 * 16 + in[3]/4	 
		--# out[3]=in[3] rem  4 * 64 + in[4]
		--#
		--# drem = {64,16,4}
		--# dmul = {4,16,64}
		--# ddiv = {16,4,1}
		--#
		index = ccha[in[len - 1] + 1]
		if index < 0	--# Invalid character
		then
			return -1
		end if

		tmp = remainder(index, drem[case3]) * dmul[case3]
		index = ccha[in[len] + 1]
		if index < 0	--# Invalid character
		then
			return -1
		end if

		tmp += floor(index / ddiv[case3])
		result[i] = tmp
		len -= ldrop[case3]
		case3 = nc3[case3]
	end for

	return result
end function

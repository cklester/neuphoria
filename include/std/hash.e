--****
-- # Hashes
--
-- A hash is a number that is worked out from a value. The same value always gives the same hash, and
-- another value almost always gives another one. Use it to
--
-- - tell whether a file or a message is still what it was: [`sha256`] and [`sha256_file`]
-- - put values in groups, as a table in memory does: [`hash`]
--
-- To store passwords, use [`hash_password`] and none of these. To find values by a key, use a
-- `map`, which does the hashing itself.
--
-- ```
-- include std/hash.e
--
-- ? sha256("abc")
-- -- "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
-- ? hash("abc", HSIEH32)     -- 3535673738
-- ```
namespace stdhash

include std/seqops.e

--****
-- ## Kinds of hashes
--
-- For the second argument of [`hash`]:

public enum
	--** Hsieh's hash, from 0 to #3FFFFFFF, which is always an integer. Fast, and spreads values well.
	HSIEH30 = -6,
	--** The same with 32 bits, from 0 to #FFFFFFFF
	HSIEH32,
	--** Adler-32. Very fast, and good for short text.
	ADLER32,
	--** Fletcher's checksum. Very fast.
	FLETCHER32,
	--** SHA-256, for a sequence of bytes, 0 to 255. Slower, but nobody can find two values with the same hash.
	SHA256 = -1

--****
-- ## Routines

--****
-- Built-in: function hash(object source, atom algo)
-- Works out a hash of any value.
--
-- Parameters:
-- - `source`: the value
-- - `algo`: how to do it: one of the [kinds of hashes](#kinds-of-hashes), or a number of your own
--
-- Returns:
-- For `SHA256` a **sequence** of 8 numbers, and otherwise an **atom** from 0 to #FFFFFFFF.
--
-- Comments:
-- - Only `SHA256` is safe against somebody who wants to find another value with the same hash.
-- - With a number of your own, from 0 up or with a fraction, the hash is worked out with that number.
--   Another number gives another hash for the same value. Whole numbers below 0 are an error, except
--   the constants.
-- - The hashes are the same on all systems, and stay the same, so they can be kept in a file.
-- - To get a number from 1 to `n`, write `remainder(hash(x, HSIEH32), n) + 1`.
--
-- Example:
-- ```
-- ? hash("abc", ADLER32)          -- 38600999
-- ? hash({1, {2.5, "x"}}, 99)     -- such as 1523405917
-- ? hash("abc", SHA256)
-- -- {3128432319,2399260650,1094795486,1571693091,2953011619,2518121116,3021012833,4060091821}
-- ```
--
-- See Also:
-- [`sha256`]

constant HEX_DIGITS = "0123456789abcdef"

--**
-- Works out the SHA-256 of some bytes, as text. Two people who get the same text have the same
-- bytes.
--
-- Parameters:
-- - `bytes`: a sequence of bytes, 0 to 255. For text in any language, use [`utf8_encode`] on it
--   first: other programs work with these bytes too.
--
-- Returns:
-- A **string** of 64 hexadecimal digits, in lower case.
--
-- Errors:
-- Something else than bytes is an error.
--
-- Example:
-- ```
-- ? sha256("")
-- -- "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
-- ```
--
-- See Also:
-- [`sha256_file`]

public function sha256(sequence bytes)
	sequence numbers = hash(bytes, SHA256), digits = ""
	for i = 1 to length(numbers) do
		atom n = numbers[i], unit = #10000000
		while unit >= 1 do
			integer digit = floor(n / unit)
			digits &= HEX_DIGITS[digit + 1]
			n -= digit * unit
			unit = floor(unit / 16)
		end while
	end for
	return digits
end function

--**
-- Works out the SHA-256 of a file. Many sites show it next to a download, so that you can check
-- whether you got the right file.
--
-- Parameters:
-- - `name`: the name of the file
--
-- Returns:
-- A **string** of 64 hexadecimal digits, in lower case, or -1 if the file cannot be read.
--
-- Comments:
-- The whole file is read into memory.
--
-- Example:
-- ```
-- constant RIGHT = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
-- if not equal(sha256_file("neuphoria.zip"), RIGHT) then
--     puts(2, "This is not the right file\n")
-- end if
-- ```
--
-- See Also:
-- [`sha256`]

public function sha256_file(sequence name)
	integer fn = open(name, "rb")
	if fn = -1 then
		return -1
	end if
	sequence bytes = read_rest(fn)
	close(fn)
	return sha256(bytes)
end function

--****
-- == Hashing Algorithms
--
-- <<LEVELTOC level=2 depth=4>>
--
namespace stdhash

include std/seqops.e

--****
-- === Type Constants
--

public enum
	HSIEH30 = -6,
	HSIEH32,
	ADLER32,
	FLETCHER32,
	SHA256 = -1

--****
-- === Routines
--

--****
-- Signature:
--   <built-in> function hash(object source, atom algo)
--
-- Description:
--     calculates a hash value for a //key// using the algorithm ##algo##.
--
-- Parameters:
--		# ##source## : Any Euphoria object
--		# ##algo## : A code indicating which algorithm to use.
-- ** ##HSIEH30## uses Hsieh. Returns a 30-bit (a Euphoria integer). Fast and good dispersion
-- ** ##HSIEH32## uses Hsieh. Returns a 32-bit value. Fast and very good dispersion
-- ** ##ADLER32## uses Adler. Very fast and reasonable dispersion, especially for small strings
-- ** ##FLETCHER32## uses Fletcher. Very fast and good dispersion
-- ** ##SHA256## uses SHA-256, for a ##source## that is a sequence of bytes, 0 to 255.
--            Slower, but nobody can find two sources with the same result, so it tells
--            whether data is what it should be. See [[:sha256]].
-- ** 0 and above (integers and decimals) and non-integers less than zero use
--          the cyclic variant ##(hash = hash * algo + c)##.
--          This is a fast and good to excellent
--          dispersion depending on the value of //algo//. Decimals give better
--          dispersion but are slightly slower.
--
-- Returns:
--     An **atom**,
--        Except for the ##HSIEH30## and ##SHA256## algorithms, this is a 32-bit integer.\\
--     An **integer**,
--        Except for the ##HSIEH30## algorithms, this is a 30-bit integer.\\
--     A **sequence**,
--        ##SHA256## returns a sequence of 8 integers of 32 bits.
--
-- Comments:
-- * For ##algo## values from zero to less than one, that actual value used is ##(algo + 69096)##. 
--
-- Example 1:
-- <eucode>
-- ? hash("The quick brown fox jumps over the lazy dog", 0         ) --> 3071488335
-- ? hash("The quick brown fox jumps over the lazy dog", 99        ) --> 4122557553
-- ? hash("The quick brown fox jumps over the lazy dog", 99.94     ) -->   95918096
-- ? hash("The quick brown fox jumps over the lazy dog", -99.94    ) --> 4175585990
-- ? hash("The quick brown fox jumps over the lazy dog", HSIEH30   ) -->   96435427
-- ? hash("The quick brown fox jumps over the lazy dog", HSIEH32   ) -->   96435427
-- ? hash("The quick brown fox jumps over the lazy dog", ADLER32   ) --> 1541148634
-- ? hash("The quick brown fox jumps over the lazy dog", FLETCHER32) --> 1730140417
-- ? hash(123,                                           99        ) --> 1188623852
-- ? hash(1.23,                                          99        ) --> 3808916725
-- ? hash({1, {2,3, {4,5,6}, 7}, 8.9},                   99        ) -->  526266621
-- </eucode>

constant HEX_DIGITS = "0123456789abcdef"

--**
-- calculates the SHA-256 of some bytes, as text.
--
-- Parameters:
--   # ##bytes## : a sequence of bytes, 0 to 255
--
-- Returns:
--   A **sequence**, 64 hexadecimal digits in lower case, as other programs and download
--   pages show it.
--
-- Comments:
--   Text with other characters than those of English has to be made bytes first, with
--   [[:utf8_encode]]. A sequence with anything but bytes in it is an error.
--
--   This is not a way to store passwords: it is fast, so many can be tried. Use
--   [[:hash_password]] for them.
--
-- Example 1:
-- <eucode>
-- puts(1, sha256("abc"))
-- -- ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad
-- </eucode>
--
-- See Also:
--   [[:sha256_file]], [[:hash]]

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
-- calculates the SHA-256 of a file.
--
-- Parameters:
--   # ##name## : a sequence, the name of the file
--
-- Returns:
--   An **object**, 64 hexadecimal digits in lower case, or -1 if the file cannot be read.
--
-- Example 1:
-- <eucode>
-- if not equal(sha256_file("neuphoria.zip"), expected) then
--     puts(1, "This is not the file it should be.\n")
-- end if
-- </eucode>
--
-- See Also:
--   [[:sha256]]

public function sha256_file(sequence name)
	integer fn = open(name, "rb")
	if fn = -1 then
		return -1
	end if
	sequence bytes = read_rest(fn)
	close(fn)
	return sha256(bytes)
end function

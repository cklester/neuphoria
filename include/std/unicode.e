--****
-- == Unicode
--
-- <<LEVELTOC level=2 depth=4>>
--
-- Text in any language: UTF-8 and UTF-16, upper and lower case, normal forms,
-- and the characters a reader sees. The tables are those of Unicode 18.0.
--
-- <eucode>
-- include std/unicode.e
--
-- sequence bytes = "Straße"                  -- 7 bytes, for ß has two
-- sequence text = utf8_decode(bytes)         -- 6 code points
-- puts(1, utf8_encode(upper_case(text)))     -- STRASSE
-- </eucode>
--
-- === Bytes and Code Points
--
-- Unicode gives every character a number, its **code point**, from 0 to
-- #10FFFF. A file, a web page or a network message holds text as bytes, and
-- **UTF-8** is the usual way to write code points as bytes: one byte for
-- ASCII, and two to four for anything else.
--
-- A Neuphoria sequence can hold either, and nothing in the sequence says which:
--
-- |= What                            |= "é€" is              |
-- | bytes, in UTF-8                  | ##{#C3, #A9, #E2, #82, #AC}## |
-- | code points                      | ##{#E9, #20AC}##        |
--
-- * **Bytes** are what you have after ##read_file##, ##gets## or ##http_get##,
--   and in a string written in a source file that is saved as UTF-8. They are
--   also what ##puts##, ##write_file## and [[:json_text]] need.
-- * **Code points** are what the routines here work on, apart from those that
--   read or write UTF-8 and UTF-16. ##length## counts them, and ##text[i]##
--   is a whole one.
--
-- So decode text when it comes in, work on code points, and encode it when it
-- goes out. Text that is only passed on, joined, or searched for other UTF-8
-- text can stay as bytes.
--
-- **Note** that ##puts## writes the low eight bits of each element. If you
-- give it code points, ##é## comes out as one byte that is not UTF-8, and
-- ##€## as a different character. Give it ##utf8_encode(text)##.
--
-- === Bad Input
--
-- There are two kinds, with one rule for each:
--
-- * **Bad data**, such as a file that is not UTF-8 or was cut short, never
--   stops a program. Each bad part becomes one [[:REPLACEMENT_CHARACTER]]
--   (U+FFFD), which is shown as a question mark in a diamond. [[:utf8_decode]]
--   can also keep the bytes. To refuse such data, ask [[:utf8_valid]] or
--   [[:utf8_error]] first.
-- * **Something that is not text**, such as 300 where a byte is expected, or
--   -1, 1.5 or a sequence where a code point is, is a mistake in the program,
--   and stops it with a message. Decoding text twice is found this way too, if
--   it has a code point above 255 in it.

namespace unicode

include std/error.e

-- Conversions and the rest are apart so that a translated program which only
-- converts text does not carry the tables: 130 KB (see source/be_unicode.c).
constant
	M_UTF = 121,
	M_UNICODE = 122

-- source/be_utf8.c has the same numbers
enum UTF8_DECODE, UTF8_ENCODE, UTF8_ERROR, UTF16_DECODE, UTF16_ENCODE

-- source/be_unicode.c has the same numbers
enum UPPER_CASE, LOWER_CASE, FOLD_CASE, NORMALIZE, CHARACTERS, VERSION

--****
-- === Constants

--**
-- what bad data is replaced by, U+FFFD
public constant REPLACEMENT_CHARACTER = #FFFD

--****
-- What [[:utf8_decode]] does with bytes that are not valid:

public constant
	REPLACE_BAD = 0, -- one [[:REPLACEMENT_CHARACTER]] for each bad part
	KEEP_BAD    = 1  -- each byte becomes the code point with its number

--****
-- Normal forms, for [[:normalize]]:

public constant
	NFD  = 0, -- decomposed: ##é## is ##e## and an accent
	NFC  = 1, -- composed: ##é## is one code point
	NFKD = 2, -- decomposed, and look-alikes replaced
	NFKC = 3  -- composed, and look-alikes replaced

constant
	A_BYTE = "a byte (0 to 255)",
	A_UNIT = "a UTF-16 unit (0 to #FFFF)",
	A_CODE_POINT = "a code point (0 to #10FFFF)"

-- result, or if it is the index of an element in s that a routine cannot take,
-- stops the program
function checked(object result, sequence s, sequence name, sequence what)
	if atom(result) then
		if sequence(s[result]) then
			error:crash("%s: element %d is a sequence, not %s", {name, result, what})
		end if
		error:crash("%s: element %d is %.15g, not %s", {name, result, s[result], what})
	end if
	return result
end function

function convert(integer operation, sequence s, sequence name, sequence what, integer bad = 0)
	return checked(machine_func(M_UTF, {operation, s, bad}), s, name, what)
end function

function change(integer operation, sequence text, sequence name, integer form = 0)
	return checked(machine_func(M_UNICODE, {operation, text, form}), text, name, A_CODE_POINT)
end function

--****
-- === UTF-8

--**
-- turns UTF-8 into code points.
--
-- Parameters:
--   # ##bytes## : a sequence of bytes
--   # ##bad## : what becomes of bytes that are not valid UTF-8. One of:
--     ** ##REPLACE_BAD##, the default: one [[:REPLACEMENT_CHARACTER]] for each
--        byte that cannot be there, and one for a character that stops too
--        soon. This is what web browsers do, and what the Unicode Standard
--        recommends.
--     ** ##KEEP_BAD##: each byte becomes the code point with its number. Text in
--        Latin-1, an old encoding of Western Europe, comes out right in most
--        cases, but there is no telling afterwards that it was not UTF-8.
--
-- Returns:
--   A **sequence** of code points.
--
-- Errors:
--   Stops the program if an element of ##bytes## is not a whole number from 0
--   to 255, or ##bad## is neither of the two.
--
-- Comments:
--   * Forms that are longer than necessary, surrogates (#D800 to #DFFF) and
--     numbers above #10FFFF are not valid UTF-8.
--   * A byte order mark at the start is kept, as #FEFF.
--
-- Example 1:
-- <eucode>
-- ? utf8_decode({'h', #C3, #A9, #E2, #82, #AC}) -- {104,233,8364}, "hé€"
-- ? utf8_decode({'h', #E9, '!'})                -- {104,65533,33}
-- ? utf8_decode({'h', #E9, '!'}, KEEP_BAD)      -- {104,233,33}, "hé!"
-- </eucode>
--
-- Example 2:
-- <eucode>
-- sequence text = utf8_decode(read_file("letter.txt"))
-- printf(1, "%d code points\n", length(text))
-- </eucode>
--
-- See Also:
--   [[:utf8_encode]], [[:utf8_valid]], [[:characters]]

public function utf8_decode(sequence bytes, integer bad = REPLACE_BAD)
	if bad != REPLACE_BAD and bad != KEEP_BAD then
		error:crash("utf8_decode: bad is %d, not REPLACE_BAD or KEEP_BAD", {bad})
	end if
	return convert(UTF8_DECODE, bytes, "utf8_decode", A_BYTE, bad)
end function

--**
-- turns code points into UTF-8.
--
-- Parameters:
--   # ##text## : a sequence of code points
--
-- Returns:
--   A **sequence** of bytes.
--
-- Errors:
--   Stops the program if an element of ##text## is not a whole number from 0
--   to #10FFFF.
--
-- Comments:
--   A surrogate (#D800 to #DFFF) is half of a character in UTF-16 and has no
--   UTF-8. It becomes [[:REPLACEMENT_CHARACTER]], so the result is always
--   valid.
--
-- Example 1:
-- <eucode>
-- puts(1, utf8_encode({#20AC, '5'})) -- €5
-- </eucode>
--
-- See Also:
--   [[:utf8_decode]]

public function utf8_encode(sequence text)
	return convert(UTF8_ENCODE, text, "utf8_encode", A_CODE_POINT)
end function

--**
-- tells whether a sequence is valid UTF-8.
--
-- Parameters:
--   # ##bytes## : a sequence of anything
--
-- Returns:
--   An **integer**, 1 if ##bytes## has only bytes in it and they are valid
--   UTF-8, else 0.
--
-- Example 1:
-- <eucode>
-- if not utf8_valid(bytes) then
--     puts(2, "This file is not UTF-8.\n")
-- end if
-- </eucode>
--
-- See Also:
--   [[:utf8_error]], [[:utf8_decode]]

public function utf8_valid(sequence bytes)
	return machine_func(M_UTF, {UTF8_ERROR, bytes, 0}) = 0
end function

--**
-- finds the first place where a sequence is not valid UTF-8.
--
-- Parameters:
--   # ##bytes## : a sequence of anything
--
-- Returns:
--   An **integer**, the index where the first bad character starts, or 0 if
--   there is none.
--
-- Example 1:
-- <eucode>
-- ? utf8_error({'a', #C3, #A9, #C3}) -- 4, a character that stops too soon
-- </eucode>
--
-- See Also:
--   [[:utf8_valid]]

public function utf8_error(sequence bytes)
	return machine_func(M_UTF, {UTF8_ERROR, bytes, 0})
end function

--**
-- tells whether something is a code point that text can have.
--
-- Parameters:
--   # ##x## : any object
--
-- Returns:
--   An **integer**, 1 if ##x## is a whole number from 0 to #10FFFF and not a
--   surrogate (#D800 to #DFFF), else 0.
--
-- Comments:
--   The number may still be one that Unicode has given to no character yet.

public function is_code_point(object x)
	if not integer(x) then
		return 0
	end if
	return (x >= 0 and x < #D800) or (x > #DFFF and x <= #10FFFF)
end function

--****
-- === UTF-16
--
-- Windows, Java and JavaScript hold text as **UTF-16**: one number of 16 bits
-- for most code points, and two, a surrogate pair, for those above #FFFF, such
-- as emoji.

--**
-- turns UTF-16 into code points.
--
-- Parameters:
--   # ##units## : a sequence of 16-bit numbers, such as [[:peek_wstring]] gives
--
-- Returns:
--   A **sequence** of code points.
--
-- Errors:
--   Stops the program if an element of ##units## is not a whole number from 0
--   to #FFFF.
--
-- Comments:
--   A surrogate without its other half becomes [[:REPLACEMENT_CHARACTER]].
--
-- See Also:
--   [[:utf16_encode]]

public function utf16_decode(sequence units)
	return convert(UTF16_DECODE, units, "utf16_decode", A_UNIT)
end function

--**
-- turns code points into UTF-16.
--
-- Parameters:
--   # ##text## : a sequence of code points
--
-- Returns:
--   A **sequence** of 16-bit numbers.
--
-- Errors:
--   Stops the program if an element of ##text## is not a whole number from 0
--   to #10FFFF.
--
-- Comments:
--   A surrogate in ##text## becomes [[:REPLACEMENT_CHARACTER]].
--
-- Example 1:
-- <eucode>
-- -- the W version of a Windows routine takes any text
-- atom user32 = open_dll("user32.dll")
-- integer MessageBoxW = define_c_func(user32, "MessageBoxW",
--     {C_POINTER, C_POINTER, C_POINTER, C_UINT}, C_INT)
-- atom message = allocate_wstring(utf16_encode(utf8_decode("Zażółć 😀")), 1)
-- c_func(MessageBoxW, {0, message, 0, 0})
-- </eucode>
--
-- See Also:
--   [[:utf16_decode]], [[:allocate_wstring]]

public function utf16_encode(sequence text)
	return convert(UTF16_ENCODE, text, "utf16_encode", A_CODE_POINT)
end function

--****
-- === Upper and Lower Case
--
-- These know every alphabet that has two cases. [[:upper]] and [[:lower]] in
-- ##std/text.e## are for ASCII: on //Windows// they also change some bytes above
-- 127, by the computer's code page, which **damages UTF-8 text**.
--
-- The result can be longer than the text, for the upper case of ##ß## is
-- ##SS##. What is right for one language only is left out: the ##i## without a
-- dot in Turkish, and the dots that Lithuanian keeps.

--**
-- changes text to upper case.
--
-- Parameters:
--   # ##text## : a sequence of code points
--
-- Returns:
--   A **sequence** of code points.
--
-- Errors:
--   Stops the program if an element of ##text## is not a whole number from 0
--   to #10FFFF.
--
-- Example 1:
-- <eucode>
-- sequence s = upper_case(utf8_decode("Straße, Łódź, Ωμέγα"))
-- puts(1, utf8_encode(s)) -- STRASSE, ŁÓDŹ, ΩΜΈΓΑ
-- </eucode>
--
-- See Also:
--   [[:lower_case]], [[:fold_case]]

public function upper_case(sequence text)
	return change(UPPER_CASE, text, "upper_case")
end function

--**
-- changes text to lower case.
--
-- Parameters:
--   # ##text## : a sequence of code points
--
-- Returns:
--   A **sequence** of code points.
--
-- Errors:
--   Stops the program if an element of ##text## is not a whole number from 0
--   to #10FFFF.
--
-- Comments:
--   The Greek ##Σ## becomes ##ς## at the end of a word and ##σ## elsewhere.
--
-- Example 1:
-- <eucode>
-- sequence s = lower_case(utf8_decode("ŁÓDŹ, ΟΔΟΣ"))
-- puts(1, utf8_encode(s)) -- łódź, οδος
-- </eucode>
--
-- See Also:
--   [[:upper_case]], [[:fold_case]]

public function lower_case(sequence text)
	return change(LOWER_CASE, text, "lower_case")
end function

--**
-- changes text so that two texts which differ only in case become equal.
--
-- Parameters:
--   # ##text## : a sequence of code points
--
-- Returns:
--   A **sequence** of code points, to compare or to sort by, not to show.
--
-- Errors:
--   Stops the program if an element of ##text## is not a whole number from 0
--   to #10FFFF.
--
-- Comments:
--   This does more than [[:lower_case]]: ##ß## becomes ##ss##, and both small
--   forms of the Greek ##Σ## become ##σ##.
--
-- Example 1:
-- <eucode>
-- -- the same text to a reader, whatever its case and normal form
-- function same_text(sequence a, sequence b)
--     return equal(normalize(fold_case(normalize(a, NFD)), NFC),
--                  normalize(fold_case(normalize(b, NFD)), NFC))
-- end function
--
-- ? same_text(utf8_decode("STRASSE"), utf8_decode("Straße")) -- 1
-- </eucode>
--
-- See Also:
--   [[:lower_case]], [[:normalize]]

public function fold_case(sequence text)
	return change(FOLD_CASE, text, "fold_case")
end function

--****
-- === Normal Forms
--
-- Some characters can be written in more than one way: ##é## is #E9, or
-- ##'e'## and then #301, an accent. They look the same but are not ##equal##.
-- To compare or look up text from different places, first bring it all into the
-- same **normal form**.

--**
-- brings text into a normal form.
--
-- Parameters:
--   # ##text## : a sequence of code points
--   # ##form## : one of:
--     ** ##NFC##, the default: composed, ##é## is #E9. The web uses this one.
--     ** ##NFD##: decomposed, ##é## is ##{'e', #301}##
--     ** ##NFKC## and ##NFKD##: the same, and look-alikes are replaced as well:
--        ##ﬁ## by ##fi##, ##²## by ##2##, and the wide ##Ａ## by ##A##. This is
--        good for searching, but it loses something, so keep the original.
--
-- Returns:
--   A **sequence** of code points.
--
-- Errors:
--   Stops the program if an element of ##text## is not a whole number from 0
--   to #10FFFF, or ##form## is not one of the four.
--
-- Comments:
--   Text is in a normal form if this leaves it as it is.
--
-- Example 1:
-- <eucode>
-- ? normalize({'e', #301})       -- {233}
-- ? normalize({#E9}, NFD)        -- {101,769}
-- puts(1, normalize({#FB01}, NFKC)) -- fi
-- </eucode>
--
-- See Also:
--   [[:fold_case]], [[:characters]]

public function normalize(sequence text, integer form = NFC)
	if form < NFD or form > NFKC then
		error:crash("normalize: the form is %d, not NFC, NFD, NFKC or NFKD", {form})
	end if
	return change(NORMALIZE, text, "normalize", form)
end function

--****
-- === Characters

--**
-- splits text into the characters that a reader sees.
--
-- Parameters:
--   # ##text## : a sequence of code points
--
-- Returns:
--   A **sequence** of sequences. Each has the code points of one character, and
--   all of them joined are ##text##.
--
-- Errors:
--   Stops the program if an element of ##text## is not a whole number from 0
--   to #10FFFF.
--
-- Comments:
--   * A character can have many code points: a letter and its accents, a flag,
--     or an emoji of a family. Use this to count characters, to cut text short
--     or to move a cursor, so that none of them is split.
--   * A carriage return and the line feed after it count as one.
--   * These are the //extended grapheme clusters// of
--     [[https://www.unicode.org/reports/tr29/|Unicode Standard Annex 29]].
--
-- Example 1:
-- <eucode>
-- sequence text = utf8_decode("🇳🇱 ok") -- a flag is two code points
-- ? length(text)                      -- 5
-- ? length(characters(text))          -- 4
-- </eucode>
--
-- Example 2:
-- <eucode>
-- -- the first ten characters
-- sequence c = characters(text)
-- if length(c) > 10 then
--     text = join(c[1..10], "")
-- end if
-- </eucode>
--
-- See Also:
--   [[:normalize]]

public function characters(sequence text)
	return change(CHARACTERS, text, "characters")
end function

--****
-- === Version

--**
-- gives the version of Unicode that these routines know.
--
-- Returns:
--   A **sequence**, such as ##"18.0.0"##.

public function unicode_version()
	return machine_func(M_UNICODE, {VERSION, "", 0})
end function

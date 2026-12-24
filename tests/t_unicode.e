-- std/unicode.e, and the runtime behind it (source/be_unicode.c)
include std/unicode.e
include std/convert.e
include std/io.e
include std/sequence.e
include std/unittest.e

-- The coverage run in CI interprets the interpreter, which is slow: there, only
-- one line in 25 of the Unicode Consortium's tests is used.
ifdef FEW_ROUNDS then
	constant STEP = 25
elsedef
	constant STEP = 1
end ifdef

constant BAD = REPLACEMENT_CHARACTER

------------------------------------------------------------------------- UTF-8

-- text and bytes are the same characters
procedure both_ways(sequence name, sequence text, sequence bytes)
	test_equal(name & ": decode", text, utf8_decode(bytes))
	test_equal(name & ": encode", bytes, utf8_encode(text))
	test_equal(name & ": valid", 1, utf8_valid(bytes))
	test_equal(name & ": no error", 0, utf8_error(bytes))
end procedure

both_ways("empty", "", "")
both_ways("ASCII", "plain text\n", "plain text\n")
both_ways("all of ASCII", series(0, 1, 128), series(0, 1, 128))
both_ways("one to four bytes", {'h', #E9, #20AC, #1F600, '!'},
	{'h', #C3, #A9, #E2, #82, #AC, #F0, #9F, #98, #80, '!'})
both_ways("first and last of two bytes", {#80, #7FF}, {#C2, #80, #DF, #BF})
both_ways("first and last of three bytes", {#800, #FFFF}, {#E0, #A0, #80, #EF, #BF, #BF})
both_ways("next to the surrogates", {#D7FF, #E000}, {#ED, #9F, #BF, #EE, #80, #80})
both_ways("first and last of four bytes", {#10000, #10FFFF},
	{#F0, #90, #80, #80, #F4, #8F, #BF, #BF})
both_ways("byte order mark", {#FEFF, 'a'}, {#EF, #BB, #BF, 'a'})
both_ways("a string in this file", "Zażółć", {'Z', 'a', #C5, #BC, #C3, #B3, #C5, #82, #C4, #87})
test_equal("the characters of that string", {'Z', 'a', #17C, #F3, #142, #107}, "Zażółć")

-- bytes are not valid at this index, and decode to text
procedure bad(sequence name, sequence bytes, integer index, sequence text)
	test_equal(name & ": decode", text, utf8_decode(bytes))
	test_equal(name & ": valid", 0, utf8_valid(bytes))
	test_equal(name & ": error", index, utf8_error(bytes))
end procedure

bad("Latin-1", {'h', #E9, '!'}, 2, {'h', BAD, '!'})
bad("a byte that continues nothing", {'a', #80, 'b'}, 2, {'a', BAD, 'b'})
bad("cut short after one byte", {'a', #E2}, 2, {'a', BAD})
bad("cut short after two bytes", {#E2, #82}, 1, {BAD})
bad("cut short after three bytes", {#F0, #9F, #98}, 1, {BAD})
bad("a new character too soon", {#F0, #9F, #C3, #A9}, 1, {BAD, #E9})
bad("too long a form of /", {#C0, #AF}, 1, {BAD, BAD})
bad("too long a form in three bytes", {#E0, #80, #AF}, 1, {BAD, BAD, BAD})
bad("too long a form in four bytes", {#F0, #8F, #BF, #BF}, 1, {BAD, BAD, BAD, BAD})
bad("a surrogate", {#ED, #A0, #80}, 1, {BAD, BAD, BAD})
bad("above 10FFFF", {#F4, #90, #80, #80}, 1, {BAD, BAD, BAD, BAD})
bad("bytes that UTF-8 never has", {#F5, #FF, #FE, #F8}, 1, {BAD, BAD, BAD, BAD})
-- table 3-11 of the Unicode Standard
bad("the standard's example", {#61, #F1, #80, #80, #E1, #80, #C2, #62, #80, #63, #80, #BF, #64},
	2, {#61, BAD, BAD, BAD, #62, BAD, #63, BAD, BAD, #64})

test_equal("keep bad: Latin-1", {'h', #E9, '!'}, utf8_decode({'h', #E9, '!'}, KEEP_BAD))
test_equal("keep bad: valid text", {'h', #E9, #20AC},
	utf8_decode({'h', #C3, #A9, #E2, #82, #AC}, KEEP_BAD))
test_equal("keep bad: cut short", {#E9, #F0, #9F, #98}, utf8_decode({#C3, #A9, #F0, #9F, #98}, KEEP_BAD))
test_equal("keep bad: cut short before a letter", {#E2, #82, 'a'}, utf8_decode({#E2, #82, 'a'}, KEEP_BAD))
test_equal("keep bad: every byte alone", series(#80, 1, 64), utf8_decode(series(#80, 1, 64), KEEP_BAD))

test_equal("valid: not bytes", 0, utf8_valid({'a', #20AC}))
test_equal("error: not bytes", 2, utf8_error({'a', #20AC}))
test_equal("valid: a sequence inside", 0, utf8_valid({"ab"}))
test_equal("error: a negative number", 1, utf8_error({-1}))
test_equal("error: a fraction", 3, utf8_error({'a', 'b', 1.5}))
test_equal("error: a number inside a character", 1, utf8_error({#C3, 300}))

test_equal("encode a surrogate", utf8_encode({BAD, 'a'}), utf8_encode({#D83D, 'a'}))

-- arithmetic can leave a whole number that is not an integer inside
constant HALF = 0.5
test_equal("whole numbers in atoms", {#C3, #A9, 'a'}, utf8_encode({#E9 * HALF * 2, 'a' * HALF * 2}))
test_equal("whole numbers in atoms: ASCII", "a", utf8_encode({'a' * HALF * 2}))
test_equal("whole numbers in atoms: decode", {#E9}, utf8_decode({#C3 * HALF * 2, #A9}))

-- every code point there and back
sequence every = {}
ifdef FEW_ROUNDS then
	every = series(0, 97, 500) & series(#E000, 97, 10000)
elsedef
	every = series(0, 1, #D800) & series(#E000, 1, #110000 - #E000)
end ifdef
test_equal("every code point in UTF-8", 1, equal(every, utf8_decode(utf8_encode(every))))
test_equal("every code point in UTF-16", 1, equal(every, utf16_decode(utf16_encode(every))))

constant CODE_POINTS = {0, 'a', #D7FF, #E000, #FFFE, #10FFFF},
	NO_CODE_POINTS = {#D800, #DFFF, #110000, -1, 1.5, "a"}
for i = 1 to length(CODE_POINTS) do
	test_true(sprintf("code point %x", CODE_POINTS[i]), is_code_point(CODE_POINTS[i]))
	test_false(sprintf("not a code point: number %d", i), is_code_point(NO_CODE_POINTS[i]))
end for

------------------------------------------------------------------------ UTF-16

test_equal("UTF-16 encode", {'a', #20AC, #D83D, #DE00}, utf16_encode({'a', #20AC, #1F600}))
test_equal("UTF-16 decode", {'a', #20AC, #1F600}, utf16_decode({'a', #20AC, #D83D, #DE00}))
test_equal("UTF-16 limits", {#D800, #DC00, #DBFF, #DFFF}, utf16_encode({#10000, #10FFFF}))
test_equal("UTF-16 empty", "", utf16_decode(utf16_encode("")))
test_equal("UTF-16 half at the end", {'a', BAD}, utf16_decode({'a', #D83D}))
test_equal("UTF-16 first half alone", {BAD, 'a'}, utf16_decode({#D83D, 'a'}))
test_equal("UTF-16 second half alone", {BAD, 'a'}, utf16_decode({#DE00, 'a'}))
test_equal("UTF-16 two first halves", {BAD, #1F600}, utf16_decode({#D83D, #D83D, #DE00}))
test_equal("UTF-16 encode a surrogate", {BAD}, utf16_encode({#D800}))

-------------------------------------------------------------------------- case

procedure change(sequence name, integer id, sequence before, sequence expected)
	test_equal(name, expected, call_func(id, {before}))
end procedure

constant
	UPPER = routine_id("upper_case"),
	LOWER = routine_id("lower_case"),
	FOLD = routine_id("fold_case")

change("upper: ASCII", UPPER, "Hello, World 1", "HELLO, WORLD 1")
change("lower: ASCII", LOWER, "Hello, World 1", "hello, world 1")
change("upper: nothing", UPPER, "", "")
change("upper: many alphabets", UPPER, "łódź ωμέγα привет ﬀ ա", "ŁÓDŹ ΩΜΈΓΑ ПРИВЕТ FF Ա")
change("lower: many alphabets", LOWER, "ŁÓDŹ ΩΜΈΓΑ ПРИВЕТ Ա", "łódź ωμέγα привет ա")
change("upper: one becomes two", UPPER, "Straße", "STRASSE")
change("upper: one becomes three", UPPER, "ΐ", {#399, #308, #301})
change("lower: capital sharp s", LOWER, "ẞ", "ß")
change("fold: sharp s", FOLD, "Straße STRASSE ẞ", "strasse strasse ss")
change("fold: sigma", FOLD, "ΟΔΟΣ οδος", "οδοσ οδοσ")
change("upper: above FFFF", UPPER, "𐐨", "𐐀")
change("lower: above FFFF", LOWER, "𐐀", "𐐨")
change("lower: I with a dot", LOWER, "İ", "i̇")
change("upper: no case", UPPER, "日本語 😀 123", "日本語 😀 123")

change("sigma ends a word", LOWER, "ΟΔΟΣ", "οδος")
change("sigma ends two words", LOWER, "ΟΔΟΣ ΟΔΟΣ", "οδος οδος")
change("sigma inside a word", LOWER, "ΣΑΣΑ", "σασα")
change("sigma alone", LOWER, "Σ", "σ")
change("two sigmas", LOWER, "ΑΣΣ", "ασς")
change("sigma after ASCII", LOWER, "AΣ", "aς")
change("sigma before a full stop and a letter", LOWER, "ΑΣ.Α", "ασ.α")
change("sigma before a full stop", LOWER, "ΑΣ.", "ας.")
change("sigma after a quote", LOWER, "'Σ", "'σ")

test_equal("upper: a surrogate stays", {#D800, 'A'}, upper_case({#D800, 'a'}))

------------------------------------------------------------------ normal forms

test_equal("compose", {#E9}, normalize({'e', #301}))
test_equal("decompose", {'e', #301}, normalize({#E9}, NFD))
test_equal("compatible: decompose", "fi2A", normalize({#FB01, #B2, #FF21}, NFKD))
test_equal("compatible: compose", {'f', 'i', #E9}, normalize({#FB01, 'e', #301}, NFKC))
test_equal("compatible characters stay in NFC", {#FB01, #B2}, normalize({#FB01, #B2}))
test_equal("nothing", "", normalize(""))
test_equal("ASCII", "abc", normalize("abc", NFKD))
test_equal("Hangul letters", {#AC01}, normalize({#1100, #1161, #11A8}))
test_equal("a mark first", {#301, 'e'}, normalize({#301, 'e'}))
test_equal("a surrogate stays", {#D800, #301}, normalize({#D800, #301}))

-- a long run of marks, in turn above (class 230) and below (220) the letter
constant MANY = 50000
sequence mixed = repeat(#30D, 2 * MANY)
for i = 2 to 2 * MANY by 2 do
	mixed[i] = #316
end for
test_equal("a long run of marks", 1, equal('a' & repeat(#316, MANY) & repeat(#30D, MANY), normalize('a' & mixed)))

function hex_list(sequence s)
	sequence out = split(s, ' ')
	for i = 1 to length(out) do
		out[i] = hex_text(out[i])
	end for
	return out
end function

-- the lines of a file in the folder unicode, without comments
function test_lines(sequence name)
	object lines = read_lines("unicode/" & name)
	if atom(lines) then
		test_fail("read unicode/" & name)
		return {}
	end if
	sequence out = {}
	for i = 1 to length(lines) by STEP do
		if length(lines[i]) and lines[i][1] != '#' then
			out = append(out, lines[i])
		end if
	end for
	return out
end function

-- Each line has a text and its four normal forms. The rules are those at the
-- top of the Unicode Consortium's NormalizationTest.txt.
integer listed_failures = 0
sequence first_failure = ""

procedure check(sequence line, sequence expected, sequence text, integer form)
	if not equal(expected, normalize(text, form)) then
		listed_failures += 1
		if length(first_failure) = 0 then
			first_failure = sprintf("form %d of %s", {form, line})
		end if
	end if
end procedure

procedure check_forms(sequence line, sequence c)
	for i = 1 to 5 do
		if i <= 3 then
			check(line, c[2], c[i], NFC)
			check(line, c[3], c[i], NFD)
		else
			check(line, c[4], c[i], NFC)
			check(line, c[5], c[i], NFD)
		end if
		check(line, c[4], c[i], NFKC)
		check(line, c[5], c[i], NFKD)
	end for
end procedure

sequence listed = repeat(0, #110000)

procedure official_normalization()
	sequence lines = test_lines("normalization.txt")
	test_true("normalization: enough lines", length(lines) * STEP > 8900)
	for i = 1 to length(lines) do
		sequence c = split(lines[i], ';')
		for k = 1 to 5 do
			if length(c[k]) then
				c[k] = hex_list(c[k])
			else
				c[k] = c[k - 1]
			end if
		end for
		if length(c[1]) = 1 then
			listed[c[1][1] + 1] = 1
		end if
		check_forms(lines[i], c)
	end for
	test_equal("normalization: the Unicode Consortium's tests", {0, ""}, {listed_failures, first_failure})
end procedure
official_normalization()

-- The lines that normalization.txt leaves out: a Hangul syllable is a first
-- consonant, a vowel and perhaps a last consonant.
procedure hangul()
	listed_failures = 0
	first_failure = ""
	for i = 0 to 11171 by STEP do
		sequence whole = {#AC00 + i}
		sequence parts = {#1100 + floor(i / 588), #1161 + floor(remainder(i, 588) / 28)}
		if remainder(i, 28) then
			parts &= #11A7 + remainder(i, 28)
		end if
		listed[#AC00 + i + 1] = 1
		check_forms(sprintf("%x", whole), {whole, whole, parts, whole, parts})
	end for
	test_equal("normalization: Hangul", {0, ""}, {listed_failures, first_failure})
end procedure
hangul()

-- Any code point that the tests do not list stays as it is. They are done all
-- at once, with a 0 after each so that none can combine with the next.
ifdef not FEW_ROUNDS then
	sequence rest = repeat(0, 2 * #110000)
	integer used = 0
	for c = 0 to #10FFFF do
		if not listed[c + 1] then
			rest[used + 1] = c
			used += 2
		end if
	end for
	rest = rest[1..used]
	for form = NFD to NFKC do
		test_equal(sprintf("normalization: all other code points, form %d", form), 1,
			equal(rest, normalize(rest, form)))
	end for
end ifdef

-------------------------------------------------------------------- characters

test_equal("characters: none", {}, characters(""))
test_equal("characters: ASCII", {"a", "b"}, characters("ab"))
test_equal("characters: accent", {{'e', #301}, "x"}, characters({'e', #301, 'x'}))
test_equal("characters: new lines", {"a", "\r\n", "\n", "b"}, characters("a\r\n\nb"))
test_equal("characters: flags", {{#1F1F3, #1F1F1}, {#1F1E7, #1F1EA}, {#1F1F3}},
	characters({#1F1F3, #1F1F1, #1F1E7, #1F1EA, #1F1F3}))
test_equal("characters: a family is one", 1, length(characters("👨‍👩‍👧‍👦")))
test_equal("characters: a skin tone", 1, length(characters("👍🏽")))

procedure official_characters()
	sequence lines = test_lines("graphemes.txt")
	test_true("characters: enough lines", length(lines) * STEP > 800)
	integer failures = 0
	sequence first = ""
	for i = 1 to length(lines) do
		sequence expected = split(lines[i], " / ")
		for k = 1 to length(expected) do
			expected[k] = hex_list(expected[k])
		end for
		if not equal(expected, characters(join(expected, ""))) then
			failures += 1
			if length(first) = 0 then
				first = lines[i]
			end if
		end if
	end for
	test_equal("characters: the Unicode Consortium's tests", {0, ""}, {failures, first})
end procedure
official_characters()

------------------------------------------------------------------------- other

test_equal("version", "18.0.0", unicode_version())

-- nothing to change gives the argument, and changing one leaves the other
sequence original = "abc"
sequence copy = utf8_decode(original)
copy[1] = 'x'
test_equal("the argument stays as it is", "abc", original)

test_report()

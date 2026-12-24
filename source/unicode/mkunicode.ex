-- (c) Copyright - See License.txt
--
-- mkunicode.ex: makes source/be_unicode_data.h, the tables that std/unicode.e
-- needs, from the files of the Unicode Character Database. README.md, beside
-- this file, says which files, and when and how to run it.
--
--   neu mkunicode.ex <folder of the database> <output .h>
--   neu mkunicode.ex -letters <folder of the database> <output .h>
--   neu mkunicode.ex -tests <folder of the database> <folder for the tests>

include std/convert.e
include std/filesys.e
include std/io.e
include std/sequence.e
include std/sort.e
include std/text.e

constant LAST = #10FFFF

-- the classes that decide where a character ends (UAX #29); be_unicode.c has
-- the same names in the same order
constant BREAK_CLASSES = {"Other", "CR", "LF", "Control", "Extend", "ZWJ",
	"Regional_Indicator", "Prepend", "SpacingMark", "L", "V", "T", "LV", "LVT",
	"Extended_Pictographic"}
constant CONJUNCT_CLASSES = {"None", "Linker", "Consonant", "Extend"}

constant HANGUL_FIRST = #AC00, HANGUL_LAST = #D7A3

function hex(sequence s)
	return hex_text(trim(s))
end function

function code_points(sequence s)
	sequence out = {}
	sequence words = split(trim(s), ' ', 1)
	for i = 1 to length(words) do
		out &= hex(words[i])
	end for
	return out
end function

-- the lines of a file of the database, without comments, split into fields
function read_fields(sequence folder, sequence name)
	object lines = read_lines(folder & SLASH & name)
	if atom(lines) then
		printf(2, "cannot read %s in %s\n", {name, folder})
		abort(1)
	end if
	sequence out = {}
	for i = 1 to length(lines) do
		sequence s = lines[i]
		integer comment = find('#', s)
		if comment then
			s = s[1..comment - 1]
		end if
		s = trim(s)
		if length(s) and s[1] != '@' then
			sequence fields = split(s, ';')
			for k = 1 to length(fields) do
				fields[k] = trim(fields[k])
			end for
			out = append(out, fields)
		end if
	end for
	return out
end function

-- {first, last} of "0041" or "0041..005A"
function range(sequence s)
	integer dots = match("..", s)
	if dots then
		return {hex(s[1..dots - 1]), hex(s[dots + 2..$])}
	end if
	return {hex(s), hex(s)}
end function

-- the version in the first line of a file, "# CaseFolding-18.0.0.txt"
function version_of(sequence folder)
	sequence line = read_lines(folder & SLASH & "CaseFolding.txt")
	line = line[1]
	return line[find('-', line) + 1 .. match(".txt", line) - 1]
end function

------------------------------------------------------------- reading the database

-- Each of these has an element for every code point c, at c + 1.
sequence
	combining = repeat(0, LAST + 1),     -- canonical combining class
	break_class = repeat(0, LAST + 1),   -- index in BREAK_CLASSES, less 1
	conjunct = repeat(0, LAST + 1),      -- index in CONJUNCT_CLASSES, less 1
	cased = repeat(0, LAST + 1),
	ignorable = repeat(0, LAST + 1),     -- Case_Ignorable
	second = repeat(0, LAST + 1),        -- can be joined to the character before it
	canonical = repeat({}, LAST + 1),    -- decompositions; {} is none
	compatible = repeat({}, LAST + 1),
	upper_of = repeat({}, LAST + 1),     -- {} is no change
	lower_of = repeat({}, LAST + 1),
	fold_of = repeat({}, LAST + 1)

procedure read_unicode_data(sequence folder)
	sequence data = read_fields(folder, "UnicodeData.txt")
	for i = 1 to length(data) do
		sequence f = data[i]
		integer c = hex(f[1]) + 1
		combining[c] = to_integer(f[4])
		if length(f[6]) then
			if f[6][1] = '<' then
				compatible[c] = code_points(f[6][find('>', f[6]) + 1 .. $])
			else
				canonical[c] = code_points(f[6])
			end if
		end if
		if length(f[13]) then
			upper_of[c] = code_points(f[13])
		end if
		if length(f[14]) then
			lower_of[c] = code_points(f[14])
		end if
	end for
end procedure

procedure read_case(sequence folder)
	sequence data = read_fields(folder, "SpecialCasing.txt")
	for i = 1 to length(data) do
		sequence f = data[i]
		-- A fifth field is a condition: a language, or the final sigma, which
		-- be_unicode.c sees to.
		if length(f) < 5 or length(f[5]) = 0 then
			integer c = hex(f[1]) + 1
			lower_of[c] = code_points(f[2])
			upper_of[c] = code_points(f[4])
		end if
	end for
	data = read_fields(folder, "CaseFolding.txt")
	for i = 1 to length(data) do
		sequence f = data[i]
		if find(f[2][1], "CF") then
			fold_of[hex(f[1]) + 1] = code_points(f[3])
		end if
	end for
end procedure

procedure read_properties(sequence folder)
	sequence data = read_fields(folder, "DerivedCoreProperties.txt")
	for i = 1 to length(data) do
		sequence f = data[i], r = range(f[1])
		for c = r[1] + 1 to r[2] + 1 do
			switch f[2] do
				case "Cased" then
					cased[c] = 1
				case "Case_Ignorable" then
					ignorable[c] = 1
				case "InCB" then
					conjunct[c] = find(f[3], CONJUNCT_CLASSES) - 1
			end switch
		end for
	end for
	data = read_fields(folder, "GraphemeBreakProperty.txt")
	for i = 1 to length(data) do
		sequence r = range(data[i][1])
		integer class = find(data[i][2], BREAK_CLASSES) - 1
		if class < 1 then
			printf(2, "GraphemeBreakProperty.txt has a new class, %s\n", {data[i][2]})
			abort(1)
		end if
		for c = r[1] + 1 to r[2] + 1 do
			break_class[c] = class
		end for
	end for
	data = read_fields(folder, "emoji-data.txt")
	for i = 1 to length(data) do
		if equal(data[i][2], "Extended_Pictographic") then
			sequence r = range(data[i][1])
			for c = r[1] + 1 to r[2] + 1 do
				if break_class[c] != 0 then
					printf(2, "U+%04x is a pictograph with a break class\n", c - 1)
					abort(1)
				end if
				break_class[c] = length(BREAK_CLASSES) - 1
			end for
		end if
	end for
end procedure

-- {first, second, composed} for each pair that composes, sorted
function compositions(sequence folder)
	sequence data = read_fields(folder, "CompositionExclusions.txt")
	sequence excluded = repeat(0, LAST + 1)
	for i = 1 to length(data) do
		excluded[hex(data[i][1]) + 1] = 1
	end for
	sequence out = {}
	for c = 1 to LAST + 1 do
		sequence d = canonical[c]
		if length(d) = 2 and not excluded[c] and combining[c] = 0
		and combining[d[1] + 1] = 0 then
			out = append(out, {d[1], d[2], c - 1})
			second[d[2] + 1] = 1
		end if
	end for
	-- the vowels and final consonants of Hangul, which be_unicode.c composes
	for c = #1161 to #1175 do
		second[c + 1] = 1
	end for
	for c = #11A8 to #11C2 do
		second[c + 1] = 1
	end for
	return sort(out)
end function

-- the whole decomposition of code point c, without the final reordering
function decompose(integer c, integer compat)
	sequence d = canonical[c + 1]
	if length(d) = 0 and compat then
		d = compatible[c + 1]
	end if
	if length(d) = 0 then
		return {c}
	end if
	sequence out = {}
	for i = 1 to length(d) do
		out &= decompose(d[i], compat)
	end for
	return out
end function

---------------------------------------------------------------- making the tables

-- Texts in the tables are UTF-16, in one array. A text that is there already
-- is used again.
sequence pool = {0}

function utf16(sequence s)
	sequence out = {}
	for i = 1 to length(s) do
		if s[i] > #FFFF then
			out &= {#D800 + floor((s[i] - #10000) / #400), #DC00 + remainder(s[i], #400)}
		else
			out &= s[i]
		end if
	end for
	return out
end function

-- the index in the C array of units
function in_pool(sequence units)
	integer at = match(units, pool)
	if at = 0 then
		at = length(pool) + 1
		pool &= units
	end if
	if at > #10000 then
		puts(2, "the pool of texts needs more than 16 bits\n")
		abort(1)
	end if
	return at - 1
end function

-- the number of x in the list of distinct records, from 0
function in_records(sequence records, object x)
	integer at = find(x, records)
	if at = 0 then
		records = append(records, x)
		at = length(records)
	end if
	return {records, at - 1}
end function

integer total = 0

procedure write_array(integer f, sequence ctype, sequence name, sequence values, integer bytes)
	printf(f, "\nstatic const %s %s[%d] = {", {ctype, name, length(values)})
	integer column = 100
	for i = 1 to length(values) do
		sequence s = sprintf("%d,", values[i])
		if column + length(s) > 96 then
			puts(f, "\n\t")
			column = 4
		end if
		puts(f, s)
		column += length(s)
	end for
	puts(f, "\n};\n")
	total += length(values) * bytes
end procedure

function c_type(sequence values)
	for i = 1 to length(values) do
		if values[i] > 255 then
			return {"uint16_t", 2}
		end if
	end for
	return {"uint8_t", 1}
end function

-- Writes values, which has an element for each code point, as two arrays:
-- name_block[c >> shift] is the number of a block of name_value. It uses the
-- block size that makes them smallest.
procedure write_trie(integer f, sequence name, sequence values)
	sequence best = {}
	integer best_size = -1, best_shift = 0
	sequence value_type = c_type(values)
	for shift = 4 to 8 do
		integer size = power(2, shift)
		sequence blocks = {}, index = {}
		for c = 1 to LAST + 1 by size do
			sequence r = in_records(blocks, values[c..c + size - 1])
			blocks = r[1]
			index &= r[2]
		end for
		sequence index_type = c_type(index)
		integer bytes = length(index) * index_type[2] + length(blocks) * size * value_type[2]
		if best_size = -1 or bytes < best_size then
			best_size = bytes
			best_shift = shift
			best = {index_type, index, join(blocks, {})}
		end if
	end for
	printf(f, "\n#define %s_SHIFT %d\n", {upper(name), best_shift})
	write_array(f, best[1][1], name & "_block", best[2], best[1][2])
	write_array(f, value_type[1], name & "_value", best[3], value_type[2])
end procedure

-- What a case mapping does to c: a number to add to it or, for more than one
-- code point, SPECIAL_CASE + the place in the pool of a length and the text.
constant SPECIAL_CASE = #1000000

function case_change(integer c, sequence changed)
	if length(changed) = 0 then
		return 0
	elsif length(changed) = 1 then
		return changed[1] - c
	end if
	sequence units = utf16(changed)
	return SPECIAL_CASE + in_pool(length(units) & units)
end function

procedure write_tables(sequence folder, sequence output)
	read_unicode_data(folder)
	read_case(folder)
	read_properties(folder)
	sequence pairs = compositions(folder)

	sequence
		property = repeat(0, LAST + 1), properties = {0},
		mapping = repeat(0, LAST + 1), mappings = {{0, 0, 0}},
		decomposition = repeat(0, LAST + 1),
		r
	for c = 0 to LAST do
		integer i = c + 1
		r = in_records(properties, combining[i] + break_class[i] * #100 +
			conjunct[i] * #1000 + cased[i] * #4000 + ignorable[i] * #8000 +
			second[i] * #10000)
		properties = r[1]
		property[i] = r[2]

		if length(upper_of[i]) or length(lower_of[i]) or length(fold_of[i]) then
			r = in_records(mappings, {case_change(c, upper_of[i]),
				case_change(c, lower_of[i]), case_change(c, fold_of[i])})
			mappings = r[1]
			mapping[i] = r[2]
		end if

		-- the lengths of both decompositions, then their texts. A length of 0
		-- is none; for the compatible one that means the canonical one serves.
		if length(canonical[i]) or length(compatible[i]) then
			sequence short = {}, long = utf16(decompose(c, 1))
			if length(canonical[i]) then
				short = utf16(decompose(c, 0))
			end if
			if equal(short, long) then
				long = {}
			end if
			decomposition[i] = in_pool((length(short) + #100 * length(long)) & short & long)
		end if
	end for

	integer f = open(output, "wb")
	if f = -1 then
		printf(2, "cannot write %s\n", {output})
		abort(1)
	end if
	puts(f, "/* Made by source/unicode/mkunicode.ex from the Unicode Character Database: do\n" &
		" * not edit. Its README.md says how to make it again. The data are\n" &
		" * Copyright (c) 1991-2026 Unicode, Inc., under source/unicode/LICENSE. */\n\n")
	printf(f, "#define UNICODE_VERSION_TEXT \"%s\"\n", {version_of(folder)})
	printf(f, "#define SPECIAL_CASE 0x%x\n", SPECIAL_CASE)

	write_trie(f, "property", property)
	write_array(f, "uint32_t", "properties", properties, 4)
	write_trie(f, "mapping", mapping)
	write_array(f, "int32_t", "mappings", join(mappings, {}), 4)
	write_trie(f, "decomposition", decomposition)
	write_array(f, "uint16_t", "pool", pool, 2)
	printf(f, "\n#define PAIRS %d\n", length(pairs))
	write_array(f, "uint32_t", "pairs", join(pairs, {}), 4)
	close(f)
	printf(1, "%s: %d bytes of tables, Unicode %s\n", {output, total, version_of(folder)})
end procedure

------------------------------------------------------------ what every program has

-- source/be_letters.c is in every program, so its tables are small: ranges.

-- The ranges of the code points c for which wanted[c + 1] is not 0. Two that follow
-- each other in a range are 1 apart, or 2 apart if the range is {first, last, 2}:
-- capital and small letters often take turns. In a range all have the same value.
function ranges(sequence wanted, integer turns)
	sequence out = {}
	integer c = 0
	while c <= LAST do
		object value = wanted[c + 1]
		if value then
			integer last = c, step = 1
			while last < LAST and wanted[last + 2] = value do
				last += 1
			end while
			if last = c and turns then
				while last + 2 <= LAST and wanted[last + 3] = value and wanted[last + 2] != value do
					last += 2
					step = 2
				end while
				-- the ones between them are for another range
				if step = 2 then
					for i = c to last by 2 do
						wanted[i + 1] = 0
					end for
					out = append(out, {c, last, step, value})
					c += 1
					continue
				end if
			end if
			out = append(out, {c, last, step, value})
			c = last + 1
		else
			c += 1
		end if
	end while
	return out
end function

procedure write_ranges(integer f, sequence name, sequence wanted, integer changes)
	sequence r = ranges(wanted, 1), values = {}
	for i = 1 to length(r) do
		values &= {r[i][1] * 2 + (r[i][3] = 2), r[i][2]}
		if changes then
			values &= r[i][4]
		end if
	end for
	write_array(f, "int32_t", name, values, 4)
end procedure

procedure write_letters(sequence folder, sequence output)
	sequence
		letter = repeat(0, LAST + 1), capital = letter, small = letter, shown = letter,
		to_upper = letter, to_lower = letter
	sequence data = read_fields(folder, "UnicodeData.txt")
	integer first = 0
	for i = 1 to length(data) do
		sequence f = data[i]
		integer c = hex(f[1])
		if match(", First>", f[2]) then
			first = c
			continue
		elsif not match(", Last>", f[2]) then
			first = c
		end if
		if f[3][1] = 'M' then
			-- vowels of Hindi, for example, and accents that stand by themselves
			letter[first + 1 .. c + 1] = 1
		end if
		if f[3][1] != 'C' and not find(f[3], {"Zl", "Zp"}) then
			shown[first + 1 .. c + 1] = 1
		end if
		if length(f[13]) then
			to_upper[c + 1] = hex(f[13]) - c
		end if
		if length(f[14]) then
			to_lower[c + 1] = hex(f[14]) - c
		end if
	end for
	-- these two join letters and emoji
	shown[#200C + 1] = 1
	shown[#200D + 1] = 1

	data = read_fields(folder, "DerivedCoreProperties.txt")
	for i = 1 to length(data) do
		sequence r = range(data[i][1])
		switch data[i][2] do
			case "Alphabetic" then
				letter[r[1] + 1 .. r[2] + 1] = 1
			case "Uppercase" then
				capital[r[1] + 1 .. r[2] + 1] = 1
			case "Lowercase" then
				small[r[1] + 1 .. r[2] + 1] = 1
		end switch
	end for

	integer f = open(output, "wb")
	if f = -1 then
		printf(2, "cannot write %s\n", {output})
		abort(1)
	end if
	puts(f, "/* Made by source/unicode/mkunicode.ex -letters from the Unicode Character\n" &
		" * Database: do not edit. README.md there says how to make it again. The data are\n" &
		" * Copyright (c) 1991-2026 Unicode, Inc., under source/unicode/LICENSE. */\n")
	write_ranges(f, "letters", letter, 0)
	write_ranges(f, "capitals", capital, 0)
	write_ranges(f, "small_letters", small, 0)
	write_ranges(f, "shown", shown, 0)
	write_ranges(f, "to_upper", to_upper, 1)
	write_ranges(f, "to_lower", to_lower, 1)
	close(f)
	printf(1, "%s: %d bytes of tables, Unicode %s\n", {output, total, version_of(folder)})
end procedure

--------------------------------------------------------------------- the tests

-- The normalization tests, shorter: no comments, a column left empty if it is
-- the same as the one before it, and without the lines for single Hangul
-- syllables, which are 11172 of the 20000 and follow a rule that t_unicode.e
-- has. The other file loses only its comments.
procedure write_tests(sequence folder, sequence output)
	sequence version = version_of(folder)
	sequence notice = "# From %s of the Unicode Character Database %s, by\n" &
		"# source/unicode/mkunicode.ex -tests. Copyright (c) 1991-2026 Unicode, Inc.:\n" &
		"# see source/unicode/LICENSE.\n"

	integer f = open(output & SLASH & "normalization.txt", "wb")
	printf(f, notice, {"NormalizationTest.txt", version})
	puts(f, "# source;NFC;NFD;NFKC;NFKD, where an empty field is the same as the one before.\n" &
		"# The lines for single Hangul syllables are left out: t_unicode.e makes them.\n")
	sequence data = read_fields(folder, "NormalizationTest.txt")
	integer count = 0
	for i = 1 to length(data) do
		sequence v = data[i][1..5]
		sequence s = code_points(v[1])
		if length(s) != 1 or s[1] < HANGUL_FIRST or s[1] > HANGUL_LAST then
			for k = 5 to 2 by -1 do
				if equal(v[k], v[k - 1]) then
					v[k] = ""
				end if
			end for
			puts(f, join(v, ';') & '\n')
			count += 1
		end if
	end for
	close(f)
	printf(1, "normalization.txt: %d of %d lines\n", {count, length(data)})

	f = open(output & SLASH & "graphemes.txt", "wb")
	printf(f, notice, {"GraphemeBreakTest.txt", version})
	puts(f, "# Code points; / is where one character ends and the next starts.\n")
	data = read_fields(folder, "GraphemeBreakTest.txt")
	sequence divided = {#C3, #B7}, joined = {#C3, #97} -- the division and times signs
	for i = 1 to length(data) do
		sequence words = split(data[i][1], ' ', 1), line = {}
		for k = 2 to length(words) - 1 do
			if equal(words[k], divided) then
				line = append(line, "/")
			elsif not equal(words[k], joined) then
				line = append(line, words[k])
			end if
		end for
		puts(f, join(line, ' ') & '\n')
	end for
	close(f)
	printf(1, "graphemes.txt: %d lines\n", length(data))
end procedure

sequence args = command_line()
args = args[3..$]
if length(args) = 3 and equal(args[1], "-tests") then
	write_tests(args[2], args[3])
elsif length(args) = 3 and equal(args[1], "-letters") then
	write_letters(args[2], args[3])
elsif length(args) = 2 then
	write_tables(args[1], args[2])
else
	puts(2, "neu mkunicode.ex <folder of the database> <output .h>\n" &
		"neu mkunicode.ex -letters <folder of the database> <output .h>\n" &
		"neu mkunicode.ex -tests <folder of the database> <folder for the tests>\n")
	abort(1)
end if

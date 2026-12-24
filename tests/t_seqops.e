-- The library routines that the runtime does the work for: see std/seqops.e
include std/unittest.e
include std/sort.e
include std/text.e
include std/sequence.e
include std/convert.e
include std/io.e
include std/filesys.e

-- sort()
integer seed = 11
function next(integer n)
	seed = remainder(seed * 1103 + 12345, 65521)
	return remainder(seed, n)
end function

function item(integer kind)
	switch kind do
	case 1 then return next(50) - 25
	case 2 then return (next(50) - 25) / 4
	case 3 then return repeat('a', next(12)) & repeat('b' + next(2), next(3))
	case 4 then return {next(3) + 253, next(3) + 254}
	case 5 then return "prefix__" & repeat(next(2), next(4))
	case 6 then return {next(2), {next(3)}, "x"}
	case 7 then return power(2, 58) * (next(9) - 4) + next(3)
	case else return item(1 + next(7))
	end switch
end function

-- the same elements, in the right order?
function bad_sort(sequence before, integer order)
	sequence after = sort(before, order), key = before
	if length(after) != length(before) then
		return "length"
	end if
	for i = 2 to length(after) do
		if compare(after[i - 1], after[i]) = order then
			return {"order", i, after}
		end if
	end for
	for i = 1 to length(after) do
		integer at = find(after[i], key)
		if at = 0 then
			return {"lost", i}
		end if
		key = remove(key, at)
	end for
	return 0
end function

for kind = 1 to 8 do
	object wrong = 0
	for n = 0 to 60 do
		sequence s = {}
		for i = 1 to n * (1 + 4 * (n > 50)) do
			s = append(s, item(kind))
		end for
		if equal(wrong, 0) then wrong = bad_sort(s, 1) end if
		if equal(wrong, 0) then wrong = bad_sort(s, -1) end if
		if equal(wrong, 0) then wrong = bad_sort(sort(s), 1) end if
		if equal(wrong, 0) then wrong = bad_sort(sort(s), -1) end if
	end for
	test_equal(sprintf("sort, kind %d", kind), 0, wrong)
end for
test_equal("a string that begins another", {"", {0}, {0, 0}, "a", "a" & 0, "ab"}, sort({"ab", {0, 0}, "a" & 0, "", "a", {0}}))
sequence unsorted = {3, 1, 2}
sequence sorted = sort(unsorted)
test_equal("the sequence given does not change", {3, 1, 2}, unsorted)
test_equal("sort a string", "aabnn", sort("banan"))

-- upper() and lower()
test_equal("upper", "ABC XYZ @[`{09", upper("abc XYZ @[`{09"))
test_equal("lower", "abc xyz @[`{09", lower("abc XYZ @[`{09"))
test_equal("upper, nested", {"AB", {"C", {}}, ""}, upper({"ab", {"c", {}}, ""}))
test_equal("lower, nested", {"ab", {"c", {}}, ""}, lower({"AB", {"C", {}}, ""}))
test_equal("upper, one character", 'Q', upper('q'))
test_equal("lower, one character", 'q', lower('Q'))
test_equal("upper, empty", "", upper(""))
test_equal("upper, control characters", {0, 9, 127, 'A'}, upper({0, 9, 127, 'a'}))
sequence accented = "caf" & #E9
test_equal("upper, other characters too", "CAF", head(upper(accented), 3))
test_equal("upper, sequence not changed", "caf" & #E9, accented)
set_encoding_properties("test", "ab", "xy")
test_equal("upper, own table", "xyc", upper("abc"))
set_encoding_properties("", "", "")
test_equal("upper, table gone", "ABC", upper("abc"))

-- join()
test_equal("join", "a, bc, ", join({"a", "bc", ""}, ", "))
test_equal("join by an atom", "a-b", join({"a", "b"}, '-'))
test_equal("join by nothing", "ab", join({"a", "b"}, ""))
test_equal("join atoms", {1, 0, 2.5, 0, 3}, join({1, 2.5, {3}}, 0))
test_equal("join one", "a", join({"a"}))
test_equal("join none", "", join({}))
test_equal("join nested", {{1}, 2, "x", {3}}, join({{{1}, 2}, {{3}}}, {"x"}))

-- reading files
constant NAME = "t_seqops.tmp"
function bytes(integer n)
	sequence s = repeat(0, n)
	for i = 1 to n do
		s[i] = remainder(i * 7 + floor(i / 251), 256)
	end for
	return s
end function
constant sizes = {0, 1, 2, 255, 256, 65535, 65536, 65537, 131072, 200000}
for i = 1 to length(sizes) do
	sequence data = bytes(sizes[i])
	write_file(NAME, data, BINARY_MODE)
	test_true(sprintf("read_file, %d bytes", sizes[i]), equal(data, read_file(NAME, BINARY_MODE)))
end for

-- gets(), a line at a time
function lines_of(sequence data)
	sequence s = {}
	write_file(NAME, data, BINARY_MODE)
	integer fn = open(NAME, "rb")
	object line
	while sequence(line) with entry do
		s = append(s, line)
	entry
		line = gets(fn)
	end while
	close(fn)
	return s
end function
test_equal("gets, nothing", {}, lines_of(""))
test_equal("gets, empty lines", {"\n", "\n"}, lines_of("\n\n"))
test_equal("gets, no end of line at the end", {"ab\n", "c\n"}, lines_of("ab\nc"))
test_equal("gets, CR LF", {"ab\r\n", "c\n"}, lines_of("ab\r\nc\r"))
test_equal("gets, only CR", {"\n"}, lines_of("\r"))
test_equal("gets, zero and high bytes", {{0, 255, 128, 10}, {26, 10}}, lines_of({0, 255, 128, 10, 26}))
for n = 253 to 259 do
	test_equal(sprintf("gets, %d characters", n), {repeat('x', n) & 10, "y\n"}, lines_of(repeat('x', n) & "\ny"))
end for
test_equal("gets, a very long line", {repeat('z', 100000) & 10, "\n", "q\n"}, lines_of(repeat('z', 100000) & "\n\nq\n"))
write_file(NAME, "one\ntwo\n\nfour")
test_equal("read_lines", {"one", "two", "", "four"}, read_lines(NAME))
integer fn = open(NAME, "r")
integer first = getc(fn)
test_equal("getc, then gets, then getc", {'o', "ne\n", 't'}, {first, gets(fn), getc(fn)})
test_equal("read_file, from the start whatever was read", "one\ntwo\n\nfour", read_file(fn))
close(fn)
delete_file(NAME)

-- split, trim and to_number
test_equal("split keeps empty parts", {"a", "", "b", ""}, split("a,,b,", ','))
test_equal("split without them", {"a", "b"}, split("a,,b,", ',', 1))
test_equal("split, limit", {"a", "b,c"}, split("a,b,c", ',', 0, 1))
test_equal("split, limit counts empty parts", {"b,c"}, split(",b,c", ',', 1, 1))
test_equal("split at a sequence", {"a", "-b", "-c"}, split("a---b---c", "--"))
test_equal("split at other things", {{1}, {2, {3}}}, split({1, {9}, 2, {3}}, {{9}}))
test_equal("split, atoms that are equal", {{1}, {2}}, split({1, 5.0, 2}, 5))
test_equal("split into many parts", repeat("ab", 1000) & {""}, split(join(repeat("ab", 1000), ',') & ',', ','))
test_equal("split_any", {"a", "b", "", "c"}, split_any("a,b;,c", ",;"))
test_equal("split_any, large characters", {"a", "b"}, split_any({'a', 8364, 'b'}, {8364, ','}))
test_equal("trim", {"a b", "", ""}, {trim("  a b\n"), trim("   "), trim("")})
test_equal("trim, what", {"  a", {2, {3}}}, {trim("  a--", '-'), trim({{1}, 2, {3}, {1}}, {{1}})})
test_equal("trim, positions", {{3, 4}, {4, 3}, 3, 4}, {trim("  ab ", , 1), trim("   ", , 1), trim_head("  ab ", , 1), trim_tail("  ab ", , 1)})
sequence whole = "as it is"
sequence kept = trim(whole)
kept[1] = 'A'
test_equal("trim gives a copy", "as it is", whole)
test_equal("to_number", {12, -12, 0.5, -12.5, 7, 0}, {to_number("12"), to_number("+12") * -1, to_number(".5"), to_number("-12.5"), to_number("7."), to_number("-")})
test_equal("to_number, more than digits", {1234567, 255, 0.12}, {to_number("1,234,567"), to_number("#FF"), to_number("12%")})
test_equal("to_number, large", {999999999999999999, 1e20}, {to_number("999999999999999999"), to_number("100000000000000000000")})
test_equal("to_number, where it is bad", {{12, 0}, 12, {3}, {12, 3}}, {to_number("12", 1), to_number("12", -1), to_number("12x", -1), to_number("12x", 1)})

-- counts that are not those of an element
function count_of( object n )
	return n
end function
constant HUGE = {9, 4294967298, 1e300}
for i = 1 to 3 do
	atom huge = count_of( HUGE[i] )
	sequence h = "text", t = "text", r = "text", a = "text"
	test_equal( sprintf( "head, all %d", i ), "text", head( h, huge ) )
	test_equal( sprintf( "tail, all %d", i ), "text", tail( t, huge ) )
	test_equal( sprintf( "remove, none %d", i ), "text", remove( r, huge ) )
	test_equal( sprintf( "remove, to the end %d", i ), "te", remove( r, 3, huge ) )
	test_equal( sprintf( "remove, all %d", i ), "", remove( r, 0, huge ) )
	test_equal( sprintf( "insert, at the end %d", i ), "text!", insert( a, '!', huge ) )
	h = head( h, huge )
	t = tail( t, huge )
	r = remove( r, 0, huge )
	a = remove( a, huge )
	test_equal( sprintf( "in place %d", i ), {"text", "text", "", "text"}, {h, t, r, a} )
end for
test_equal( "head, a fraction", "te", head( "text", 2.7 ) )
test_equal( "nothing divided by 0", {{}, {{}}}, {{} / 0, {{}} / 0} )

test_report()

-- Library routines, and changes of elements, with a lot of data. Each of these once took
-- time that grew with the square of the length. The test fails if one still does: that
-- would be minutes, where all together is about a second.

include std/unittest.e
include std/base64.e as base64
include std/data.e as data
include std/math.e
include std/primes.e
include std/regex.e as regex
include std/search.e
include std/sequence.e
include std/stats.e as stats
include std/text.e

constant N = 200_000

atom started = time()

procedure test_time(sequence name)
	test_true(name & " is quick", time() - started < 20)
	started = time()
end procedure

function numbers(integer n, integer step = 1)
	sequence s = repeat(0, n)
	for i = 1 to n do
		s[i] = i * step
	end for
	return s
end function

sequence all = numbers(N), even = numbers(N, 2)

-- a large set
test_equal("retain_all", even[1 .. N / 2], retain_all(even, all))
test_equal("filter in", even[1 .. N / 2], filter(all, "in", even))
test_equal("filter out", N / 2, length(filter(all, "out", even)))
test_equal("filter in, a string", "aaa", filter("abcabca" & repeat('d', 200), "in", repeat('a', 200)))
test_equal("mapping", all, mapping(even, even, all))
test_equal("mapping, only the first place counts", repeat(1, 200),
	mapping(repeat(5, 200), repeat(5, 200), all[1 .. 200]))
test_equal("mapping, to_set is short", {1, 2, 6} & repeat(0, 200),
	mapping({2, 4, 6} & repeat(0, 200), even[1 .. 200], {1, 2}))
test_equal("mapping within", {repeat(1, 150), "y"} & repeat(1, 150),
	mapping({repeat(2, 150), "y"} & repeat(2, 150), even[1 .. 150], all[1 .. 150]))
test_equal("1 and 1.0 are the same", repeat(1, 150),
	retain_all(all[1 .. 150] / 2, repeat(1, 150)))
test_equal("remove_dups", all, remove_dups(all & all, RD_INPLACE))
test_time("a large set")

-- replacing
sequence lines = join(repeat("some text", N / 10), "\r\n")
test_equal("match_replace", join(repeat("some text", N / 10), "|"), match_replace("\r\n", lines, "|"))
test_equal("match_replace, not all", "x-x-xababc", match_replace("ab", "abababab" & "abc", "x-", 2)
	[1 .. 4] & "xababc")
test_equal("match_replace, at the ends", "[b[", match_replace("a", "aba", "["))
test_equal("match_replace with nothing", "ab", match_replace("ab", "aabb" & "ab", "") )
test_equal("match_replace does not look at what it put there", "aab",
	match_replace("ab", "aabb", "a"))
test_equal("base64 with lines", repeat('a', N * 3), base64:decode(base64:encode(repeat('a', N * 3), 76)))

function capital(sequence found)
	return upper(found[1])
end function
test_equal("find_replace_callback", repeat_pattern("Ab ", N),
	regex:find_replace_callback(regex:new("a"), repeat_pattern("ab ", N), routine_id("capital")))
test_equal("find_replace_callback, empty matches", "-a-b",
	regex:find_replace_callback(regex:new("x*"), "ab", routine_id("dash")))
function dash(sequence found)
	return "-"
end function
test_time("replacing")

sequence wrapped = wrap(repeat_pattern("word ", N), 11)
test_equal("wrap", "word word\nword word\n", wrapped[1 .. 20])
test_equal("wrap, length", N * 5 - 1, length(wrapped))
test_time("wrap")

-- numbers
test_equal("movavg", numbers(N / 2 + 1) + N / 4 - 0.5, stats:movavg(all, N / 2))
test_equal("movavg, other elements", {1.5, 2, 4, 0, 0, 7},
	stats:movavg({1, 2, "a", 4, "b", "c", 7}, 2)[1 .. 3] & {0, 0, 7})
test_equal("movavg, a period without numbers", {1, 0, 3}, stats:movavg({1, "a", "b", 3}, 2))
test_equal("movavg, too few", {1.5}, stats:movavg({3, 3}, 4))
test_equal("movavg, one by one", {3, 1, 2}, stats:movavg({3, 1, 2}, 1))
atom infinite = fib(1_000_000_000)
test_equal("fib of a huge number", infinite, infinite + 1)
test_equal("next_prime far away", 1_000_000_007, next_prime(1_000_000_000))
test_equal("next_prime far away, itself", 1_000_000_007, next_prime(1_000_000_007))
test_equal("next_prime, a square", 1_018_091, next_prime(1009 * 1009))
test_time("numbers")

-- maps
neu:map old = {=>}, new = {=>}
for i = 1 to N do
	old[i] = i
	new[i] = -i
end for
neu:map found = data:changes(old, new)
test_equal("changes", N, length(found))
test_equal("changes, one", {"from" => 5, "to" => -5}, found[{5}])
test_equal("apply_changes", new, data:apply_changes(old, found))
test_equal("apply_changes, deep", {"a" => {"list" => new}},
	data:apply_changes({"a" => {"list" => old}},
		data:changes({"a" => {"list" => old}}, {"a" => {"list" => new}})))
test_equal("apply_changes, in their order", {"a" => {"x" => 2}, "b" => {"y" => 3}},
	data:apply_changes({"a" => 1}, {
		{"a"} => {"to" => {=>}}, {"a", "x"} => {"to" => 2}, {"b", "y"} => {"to" => 3},
		{"c", "z"} => {"from" => 1}, {"b", "q"} => {"from" => 1}}))
test_equal("apply_changes, elements taken away", {1, {4}, 9},
	data:apply_changes({1, 2, {3, 4}, 5}, {
		{2} => {"from" => 2}, {2, 1} => {"from" => 3}, {3} => {"to" => 9}}))

function by_two(integer i)
	return remainder(i, 2)
end function
neu:map groups = data:group_by(all, routine_id("by_two"))
test_equal("group_by", even[1 .. N / 2], groups[0])
test_equal("group_by, lengths", {N / 2, N / 2}, {length(groups[0]), length(groups[1])})
test_time("maps")

-- a sequence grows where it is, whatever type its variable has
type a_map(object x)
	return neu:map(x)
end type

type a_sequence(object x)
	return sequence(x)
end type

record box
	sequence items
	integer n = 0
end record

function own(integer i)
	return i
end function

procedure test_grow()
	neu:map m = {"x" => {}, "y" => {}, "z" => {"in" => {}}}
	a_map own_map = {"x" => {}}
	a_sequence own_sequence = {{}, {}}
	box b = box(items => {})
	sequence of box boxes = {b, b}
	sequence kept = {}

	for i = 1 to N do
		m["x"] &= i
		m["y"] = append(m["y"], i)
		m["z"]["in"] &= i
		own_map["x"] &= i
		own_sequence[own(2)] &= i
		b.items = append(b.items, i)
		b.items &= i
		boxes[own(2)].items &= i
		if i = 10 then
			kept = {m, own_map, own_sequence, b, boxes}
		end if
	end for
	test_equal("grow: map &=", all, m["x"])
	test_equal("grow: map append", all, m["y"])
	test_equal("grow: a map in a map", all, m["z"]["in"])
	test_equal("grow: own type of map", all, own_map["x"])
	test_equal("grow: own type of sequence", {{}, all}, own_sequence)
	test_equal("grow: record", 2 * N, length(b.items))
	test_equal("grow: records in a sequence", all, boxes[2].items)
	test_equal("grow: the other record is as it was", {}, boxes[1].items)
	-- what others hold does not change
	sequence ten = all[1 .. 10]
	test_equal("grow: copies are as they were", {{"x" => ten, "y" => ten, "z" => {"in" => ten}},
		{"x" => ten}, {{}, ten}}, kept[1 .. 3])
	test_equal("grow: a copy of a record", 20, length(kept[4].items))
	test_equal("grow: a copy of records", ten, kept[5][2].items)
end procedure
test_grow()
test_time("growing")

-- a queue: elements leave at the front
procedure test_queue()
	sequence q = all & 0.5, r = q, kept
	atom total = 0
	for i = 1 to N / 2 do
		total += q[1]
		q = remove(q, 1)
		r = tail(r, length(r) - 1)
		if i = 10 then
			kept = q
		end if
		if remainder(i, 4) = 0 then
			q = append(q, -i)
			q = prepend(q, 0)
			q = q[2 .. $]
		end if
	end for
	test_equal("queue: what left", (N / 2) * (N / 2 + 1) / 2, total)
	test_equal("queue: what is left", all[N / 2 + 1 .. $] & 0.5, q[1 .. N / 2 + 1])
	test_equal("queue: its end", -N / 2, q[$])
	test_equal("queue: tail", all[N / 2 + 1 .. $] & 0.5, r)
	test_equal("queue: a copy is as it was", all[11 .. $] & {0.5, -4, -8}, kept)
	while length(q) do
		q = remove(q, 1)
	end while
	test_equal("queue: empty", {}, q)
end procedure
test_queue()
test_time("queue")

test_report()

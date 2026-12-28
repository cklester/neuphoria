-- g[n] = append(g[n], x), and the same with prepend(), & and &=, add to the list
-- where it is, if only that element holds it (see OwnPlace() in be_runtime.c).
-- It must not show anywhere else, and the result must be what a copy would give.
include std/unittest.e
include std/rand.e

sequence g, other
object x
constant W = "word"

-- the outer list has another holder
g = {{1}, {2}}
other = g
g[1] = append(g[1], 5)
test_equal("outer shared: append", {{1, 5}, {2}}, g)
test_equal("outer shared: the other one", {{1}, {2}}, other)
g[1] = append(g[1], 6)
other = g
g[1] &= {7}
g[2] &= 8
g[2] = prepend(g[2], 0)
g[2] = 9 & g[2]
test_equal("outer shared later", {{1, 5, 6, 7}, {9, 0, 2, 8}}, g)
test_equal("outer shared later: the other one", {{1, 5, 6}, {2}}, other)

-- the inner list has another holder
g = {{1}, {2}}
x = g[1]
g[1] = append(g[1], 5)
g[1] = append(g[1], 6)
test_equal("inner shared: append", {{1, 5, 6}, {2}}, g)
test_equal("inner shared: the other one", {1}, x)
x = g[1]
g[1] &= {7, 8}
test_equal("inner shared: &=", {{1, 5, 6, 7, 8}, {2}}, g)
test_equal("inner shared: &=, the other one", {1, 5, 6}, x)
x = g[1]
g[1] = append(x, 9)      -- not a temporary: x stays
test_equal("through a variable", {1, 5, 6, 7, 8, 9}, g[1])
test_equal("through a variable: it stays", {1, 5, 6, 7, 8}, x)
g = repeat({W}, 3)       -- the elements hold one list
g[2] = append(g[2], W)
test_equal("the elements were one list", {{W}, {W, W}, {W}}, g)

-- from one element to another
g = {{1}, {2}}
g[1] = append(g[2], 3)
test_equal("to another element", {{2, 3}, {2}}, g)
g[2] = g[2] & g[1]
test_equal("from another element", {{2, 3}, {2, 2, 3}}, g)
integer n = 1
g[n] = append(g[n + 1], 4)
test_equal("to another element, by a variable", {{2, 2, 3, 4}, {2, 2, 3}}, g)

-- x refers to g, or to the list itself
g = {{1}, 3}
g[1] = append(g[1], g)
test_equal("append(g[1], g)", {{1, {{1}, 3}}, 3}, g)
g = {{1}, 3}
g[1] = append(g[1], g[1])
test_equal("append(g[1], g[1])", {{1, {1}}, 3}, g)
g = {{1}, 3}
g[1] = prepend(g[1], {g, g[1]})
test_equal("prepend(g[1], {g, g[1]})", {{{{{1}, 3}, {1}}, 1}, 3}, g)
g = {{1}, 3}
g[1] &= g
test_equal("g[1] &= g", {{1, {1}, 3}, 3}, g)
g = {{1}, 3}
g[1] = g[1] & g
test_equal("g[1] = g[1] & g", {{1, {1}, 3}, 3}, g)
g = {{1}, 3}
g[1] &= g[1]
test_equal("g[1] &= g[1]", {{1, 1}, 3}, g)
g = {{1}, 3}
g[1] &= {g[1], g}
test_equal("g[1] &= {g[1], g}", {{1, {1}, {{1}, 3}}, 3}, g)
g = {{{1, 2}}, 3}
g[1] &= g[1][1]
test_equal("g[1] &= g[1][1]", {{{1, 2}, 1, 2}, 3}, g)

g = {{{1}, 2}, 3}
g[1][1] = append(g[1][1], g[1])
test_equal("append(g[1][1], g[1])", {{{1, {{1}, 2}}, 2}, 3}, g)
g = {{{1}, 2}, 3}
g[1][1] &= g
test_equal("g[1][1] &= g", {{{1, {{1}, 2}, 3}, 2}, 3}, g)
g = {{{1}, 2}, 3}
g[1][1] = g[1][1] & g
test_equal("g[1][1] = g[1][1] & g", {{{1, {{1}, 2}, 3}, 2}, 3}, g)
g = {{{1}, 2}, 3}
g[1][1] &= g[1]
test_equal("g[1][1] &= g[1]", {{{1, {1}, 2}, 2}, 3}, g)
g = {{{1}, 2}, 3}
g[1][1] = g[1][1] & g[1]
test_equal("g[1][1] = g[1][1] & g[1]", {{{1, {1}, 2}, 2}, 3}, g)
g = {{{{1}}, 2}, 3}
g[1][1][1] &= g
test_equal("g[1][1][1] &= g", {{{{1, {{{1}}, 2}, 3}}, 2}, 3}, g)

-- two subscripts, and other holders at each level
g = {{{1}, {2}}, {{3}}}
other = g
sequence row = g[1]
x = g[1][2]
g[1][2] = append(g[1][2], W)
g[1][2] = append(g[1][2], W)
g[1][2] &= 4
g[1][2] &= {5}
g[1][2] = prepend(g[1][2], 0)
test_equal("two subscripts", {{{1}, {0, 2, W, W, 4, 5}}, {{3}}}, g)
test_equal("two subscripts: outer", {{{1}, {2}}, {{3}}}, other)
test_equal("two subscripts: middle", {{1}, {2}}, row)
test_equal("two subscripts: inner", {2}, x)

-- x changes g, or lets another variable hold it
function change(integer how)
	switch how do
		case 1 then other = g
		case 2 then g[1] = {100}
		case 3 then g = {{200}}
		case 4 then g[1] = append(g[1], 50)
		case 5 then x = g[1]
	end switch
	return how
end function
g = {{1}, 2}
g[1] = append(g[1], change(1))
test_equal("x shares g", {{1, 1}, 2}, g)
test_equal("x shares g: the other one", {{1}, 2}, other)
g[1] = append(g[1], change(2))
test_equal("x changes the element", {{1, 1, 2}, 2}, g)
g[1] = append(g[1], change(4))
test_equal("x adds to the element", {{1, 1, 2, 4}, 2}, g)
g[1] = append(g[1], change(5))
test_equal("x shares the element", {{1, 1, 2, 4, 5}, 2}, g)
test_equal("x shares the element: the other one", {1, 1, 2, 4}, x)
g[1] = append(g[1], change(3))
test_equal("x replaces g", {{1, 1, 2, 4, 5, 3}}, g)

-- the element waits in a temporary while x is worked out
g = {{1, 2, 3}, {4.5, 5.5}}
x = g[1] & change(2)
test_equal("& and a changed element", {1, 2, 3, 2}, x)
x = append(g[1], change(4)) & g[1] & change(2)
test_equal("& and an element that got longer", {100, 4, 100, 50, 2}, x)
x = {g[1], change(4), g[1], change(3), g}
test_equal("a list of changing elements", {{100}, 4, {100, 50}, 3, {{200}}}, x)
g = {{4.5, 5.5}}
x = g[1] + change(2)
test_equal("+ and a changed element", {6.5, 7.5}, x)
g = {{1.5}}
atom sum = g[1][1] + change(2) + g[1][1] * change(3)
test_equal("numbers of changing elements", 303.5, sum)

-- texts and lists of numbers, which can be stored in another way
g = {"abc", "", {1.5, 2.5}, {}}
other = g
g[1] &= 'd'
g[1] &= "ef"
g[1] = append(g[1], 'g')
g[1] = append(g[1], #20AC)
g[1] = prepend(g[1], '-')
g[2] &= "new"
g[2] = "x" & g[2]
g[3] &= 3.5
g[3] &= {4.5, 5}
g[3] = append(g[3], "text")
g[4] &= other[1]
g[4] &= 'z'
test_equal("texts and numbers", {"-abcdefg" & #20AC, "xnew", {1.5, 2.5, 3.5, 4.5, 5, "text"}, "abcz"}, g)
test_equal("texts and numbers: the other one", {"abc", "", {1.5, 2.5}, {}}, other)
g = {"abc"}
g[1] = append(g[1], "text")
g[1] = append(g[1], 1.5)
test_equal("a text becomes a list", {{'a', 'b', 'c', "text", 1.5}}, g)

-- a map as the outer one
object m = {"a" => {1}, "b" => {{2}}}
object m2 = m
m["a"] = append(m["a"], 5)
m["a"] = append(m["a"], 6)
m["a"] &= {7}
m["b"][1] = append(m["b"][1], 8)
test_equal("map", {1, 5, 6, 7}, m["a"])
test_equal("map, two subscripts", {2, 8}, m["b"][1])
test_equal("map: the other one", {1}, m2["a"])
test_equal("map: the other one, two subscripts", {{2}}, m2["b"])

-- a loop over the list goes on with what it was
g = {{1, 2, 3}}
integer turns = 0
for v in g[1] do
	g[1] = append(g[1], v)
	turns += 1
end for
test_equal("in a loop over the list", 3, turns)
test_equal("in a loop over the list: the list", {{1, 2, 3, 1, 2, 3}}, g)

-- parameters
function longer(sequence s, integer i)
	s[i] = append(s[i], W)
	s[i] = append(s[i], W)
	return s
end function
g = {{1}, {2}}
test_equal("parameter", {{1}, {2, W, W}}, longer(g, 2))
test_equal("parameter: the caller's", {{1}, {2}}, g)
function plus_word(sequence s)
	return append(s, W)
end function
procedure add_and_look(sequence s)
	g[1] = append(s, 3)
	test_equal("a list as a parameter", {1}, s)
end procedure
add_and_look(g[1])
g[1] = plus_word(g[1])
g[1] = plus_word(g[1])
test_equal("append in a function", {{1, 3, W, W}, {2}}, g)

-- a delete routine: the old list is let go of, and the new one has none
integer deleted = 0
procedure on_delete(object o)
	deleted += 1
end procedure
g = {delete_routine({1, W}, routine_id("on_delete"))}
g[1] = append(g[1], 2)
test_equal("delete routine: it ran", 1, deleted)
g[1] = append(g[1], 3)
g = {}
test_equal("delete routine: once", 1, deleted)
g = {{delete_routine({1}, routine_id("on_delete"))}}
for i = 1 to 100 do
	g[1] = append(g[1], i)
end for
test_equal("delete routine of an item: kept", 1, deleted)
g = {}
test_equal("delete routine of an item: ran", 2, deleted)

-- many steps, against lists that are always copied
function copy(object o)
	if atom(o) then return o end if
	sequence r = repeat(0, length(o))
	for i = 1 to length(o) do
		r[i] = copy(o[i])
	end for
	return r
end function
procedure many()
	sequence a = {{}, "", {{}, {1}}, {0.5}}, b = copy(a), holders = repeat({0, 0}, 5)
	sequence items = {1, 'x', 2.5, W, {}, {1, {2}}, #1F600, {'a'}, {1.5, 2.5}}
	integer wrong = 0
	set_rand(1228)
	for step = 1 to 20000 do
		integer i = rand(4), op = rand(6), j = rand(2)
		object item = items[rand(length(items))]
		if rand(12) = 1 then item = a[rand(4)] end if
		if rand(20) = 1 then holders[rand(5)] = {a, copy(a)} end if
		if rand(20) = 1 then holders[rand(5)] = {a[i], copy(a[i])} end if
		sequence plain
		if i = 3 then
			plain = b[3][j]
		else
			plain = b[i]
		end if
		object same = copy(item)
		switch op do
			case 1, 2 then
				plain = copy(append(plain, same))
				if i = 3 then a[i][j] = append(a[i][j], item) else a[i] = append(a[i], item) end if
			case 3 then
				plain = copy(prepend(plain, same))
				if i = 3 then a[i][j] = prepend(a[i][j], item) else a[i] = prepend(a[i], item) end if
			case 4 then
				plain = copy(plain & same)
				if i = 3 then a[i][j] &= item else a[i] &= item end if
			case 5 then
				plain = copy(plain & same)
				if i = 3 then a[i][j] = a[i][j] & item else a[i] = a[i] & item end if
			case 6 then
				plain = copy(same & plain)
				if i = 3 then a[i][j] = item & a[i][j] else a[i] = item & a[i] end if
		end switch
		if i = 3 then b[i][j] = plain else b[i] = plain end if
		if not equal(a, b) then
			wrong += 1
			exit
		end if
		if remainder(step, 50) = 0 then
			for h = 1 to 5 do
				if not equal(holders[h][1], holders[h][2]) then wrong += 1 end if
			end for
			-- before they become very large
			a = {{}, "", {{}, {1}}, {0.5}}
			b = copy(a)
		end if
	end for
	test_equal("many steps", 0, wrong)
end procedure
many()

-- and it does not copy: with a copy each time, this takes many seconds
procedure quick()
	sequence h = {{}, {{}}}
	atom t = time()
	for i = 1 to 200000 do
		h[1] = append(h[1], W)
		h[2][1] &= {W}
	end for
	t = time() - t
	test_equal("quick: lengths", {200000, 200000}, {length(h[1]), length(h[2][1])})
	test_true("quick", t < 3)
end procedure
quick()

-- length() lets go of the list at once: held until the end of the statement, or
-- longer, the list would be copied each time
procedure quick_length()
	sequence h = {{}, {{}}, {}}
	integer len
	atom a
	atom t = time()
	for i = 1 to 200000 do
		h[2][1] = append(h[2][1], length(h[2][1]))
	end for
	test_true("quick, length() inside", time() - t < 3)
	t = time()
	for i = 1 to 200000 do
		len = length(h[1])
		h[1] = append(h[1], len)
	end for
	test_true("quick, length() to an integer before", time() - t < 3)
	t = time()
	for i = 1 to 200000 do
		a = length(h[3])
		h[3] = append(h[3], a)
	end for
	test_true("quick, length() to an atom before", time() - t < 3)
	integer wrong = 0
	for i = 1 to 200000 do
		wrong += h[1][i] != i - 1 or h[2][1][i] != i - 1 or h[3][i] != i - 1
	end for
	test_equal("quick, length(): the values", 0, wrong)
end procedure
quick_length()

-- the length is that of the list before the assignment, and other uses still work
function lengths(sequence s, integer n = length(s[1]), integer m = length(s[1]) + length(s[2]))
	return {n, m}
end function
g = {{{7, 8, 9}, {1}}, {2, 3}}
g[1][1] = append(g[1][1], length(g[1][1]))
g[1][length(g[1])] = append(g[1][length(g[1])], length(g[1][1]) + length(g[1][1]))
g[1][1] &= length(g[1][1][1..2])
test_equal("length() of parts of the list", {{{7, 8, 9, 3, 2}, {1, 8}}, {2, 3}}, g)
test_equal("length() in defaults", {2, 4}, lengths(g))
test_equal("length() of an atom", 1, length(g[2][1]))

test_report()

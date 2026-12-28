-- g[i][j] = x, where x has g in it, or a list that is in g. The code goes into g to
-- the place of the element, and then puts x there. If x has a list that is on the
-- way, that list must stay as it was, or it would end up inside itself: printing it
-- would never end. See Assignment() in parser.e.
include std/unittest.e
include std/rand.e

sequence g, other
object x

function get()
	return g
end function
function same(object o)
	return o
end function

-- what a list was, with nothing shared
function copy(object o)
	if atom(o) or map(o) or string(o) then return o end if
	sequence r = repeat(0, length(o))
	for i = 1 to length(o) do
		r[i] = copy(o[i])
	end for
	return r
end function

-- equal() would not end for a list that contains itself, so look only so deep
function depth(object o, integer limit = 30)
	if atom(o) or limit = 0 then return 0 end if
	integer most = 0
	for i = 1 to length(o) do
		integer d = depth(o[i], limit - 1)
		if d > most then most = d end if
		if most = limit - 1 then exit end if
	end for
	return most + 1
end function
procedure is(sequence name, object wanted, object got)
	if depth(got) >= 30 then
		test_fail(name & ": it contains itself")
	else
		test_equal(name, wanted, got)
	end if
end procedure

constant G2 = {{{1}, 2}, 3}, G3 = {{{{1}, 2}, 3}, 4}, G4 = {{{{{1}}, 2}, 3}, 4}

-- two subscripts
g = copy(G2)  g[1][1] = g
is("= g", {{G2, 2}, 3}, g)
g = copy(G2)  g[1][1] = (g)
is("= (g)", {{G2, 2}, 3}, g)
g = copy(G2)  g[1][1] = {g}
is("= {g}", {{{G2}, 2}, 3}, g)
g = copy(G2)  g[1][1] = {g, g[1]}
is("= {g, g[1]}", {{{G2, G2[1]}, 2}, 3}, g)
g = copy(G2)  g[1][1] = {1, {g}, 2, 3}
is("= {1, {g}, 2, 3}", {{{1, {G2}, 2, 3}, 2}, 3}, g)
g = copy(G2)  g[1][1] = get()
is("= get()", {{G2, 2}, 3}, g)
g = copy(G2)  g[1][1] = same(g)
is("= same(g)", {{G2, 2}, 3}, g)
g = copy(G2)  g[1][1] = same(g[1])
is("= same(g[1])", {{G2[1], 2}, 3}, g)
g = copy(G2)  g[1][1] = g[1]
is("= g[1]", {{G2[1], 2}, 3}, g)
g = copy(G2)  g[1][1] = g[1..2]
is("= g[1..2]", {{G2, 2}, 3}, g)
g = copy(G2)  g[1][1] = g & 1
is("= g & 1", {{G2 & 1, 2}, 3}, g)
g = copy(G2)  g[1][1] = append(g[1][1], g)
is("append(g[1][1], g)", {{{1, G2}, 2}, 3}, g)
g = copy(G2)  g[1][1] = append(g[1][1], get())
is("append(g[1][1], get())", {{{1, G2}, 2}, 3}, g)
g = copy(G2)  g[1][1] = prepend(g[1][1], g)
is("prepend(g[1][1], g)", {{{G2, 1}, 2}, 3}, g)
g = copy(G2)  g[1][1] = repeat(g, 2)
is("repeat(g, 2)", {{{G2, G2}, 2}, 3}, g)
g = copy(G2)  g[1][1] &= {g}
is("&= {g}", {{{1, G2}, 2}, 3}, g)
g = copy(G2)  g[1][1] &= get()
is("&= get()", {{{1} & G2, 2}, 3}, g)

-- more subscripts
g = copy(G3)  g[1][1][1] = g
is("three: = g", {{{G3, 2}, 3}, 4}, g)
g = copy(G3)  g[1][1][1] = {g}
is("three: = {g}", {{{{G3}, 2}, 3}, 4}, g)
g = copy(G3)  g[1][1][1] = g[1]
is("three: = g[1]", {{{G3[1], 2}, 3}, 4}, g)
g = copy(G3)  g[1][1][1] = (g[1])
is("three: = (g[1])", {{{G3[1], 2}, 3}, 4}, g)
g = copy(G3)  g[1][1][1] = {g[1]}
is("three: = {g[1]}", {{{{G3[1]}, 2}, 3}, 4}, g)
g = copy(G3)  g[1][1][1] = g[1][1]
is("three: = g[1][1]", {{{G3[1][1], 2}, 3}, 4}, g)
g = copy(G3)  g[1][1][1] = g[1][1][1] & g
is("three: g[1][1][1] & g", {{{1 & G3, 2}, 3}, 4}, g)
g = copy(G3)  g[1][1][1] &= g
is("three: &= g", {{{1 & G3, 2}, 3}, 4}, g)
g = copy(G3)  g[1][1][1] &= g & 5
is("three: &= g & 5", {{{1 & G3 & 5, 2}, 3}, 4}, g)
g = copy(G3)  g[1][1][1] = g[1][1][1] & g[1]
is("three: g[1][1][1] & g[1]", {{{1 & G3[1], 2}, 3}, 4}, g)
g = copy(G3)  g[1][1][1] = g & g[1][1][1]
is("three: g & g[1][1][1]", {{{G3 & 1, 2}, 3}, 4}, g)
g = copy(G4)  g[1][1][1][1] = g[1][1]
is("four: = g[1][1]", {{{{G4[1][1]}, 2}, 3}, 4}, g)
g = copy(G4)  g[1][1][1][1] &= g[1]
is("four: &= g[1]", {{{{{1} & G4[1]}, 2}, 3}, 4}, g)
g = copy(G4)  g[1][1][1][1] &= (g[1])
is("four: &= (g[1])", {{{{{1} & G4[1]}, 2}, 3}, 4}, g)
g = copy(G4)  g[1][1][1][1] &= g[1][1]
is("four: &= g[1][1]", {{{{{1} & G4[1][1]}, 2}, 3}, 4}, g)
g = copy(G4)  g[1][1][1][1] = g[1][1][1][1] & g[1]
is("four: g[1][1][1][1] & g[1]", {{{{{1} & G4[1]}, 2}, 3}, 4}, g)

-- slices
g = copy(G2)  g[1][1..2] = g
is("slice = g", {G2, 3}, g)
g = copy(G2)  g[1][1..1] = {g}
is("slice = {g}", {{G2, 2}, 3}, g)
g = copy(G2)  g[1][1..2] = g[1]
is("slice = g[1]", G2, g)
g = copy(G2)  g[1][2..$] = {get()}
is("slice = {get()}", {{{1}, G2}, 3}, g)
g = copy(G3)  g[1][1][1..2] = g
is("slice, three: = g", {{G3, 3}, 4}, g)
g = copy(G3)  g[1][1][1..2] = g[1]
is("slice, three: = g[1]", {{G3[1], 3}, 4}, g)
g = copy(G3)  g[1][1][2..2] = {g[1]}
is("slice, three: = {g[1]}", {{{{1}, G3[1]}, 3}, 4}, g)
g = {{{1, 2}, 5}, 6}  g[1][1][1..2] += 10
is("slice +=", {{{11, 12}, 5}, 6}, g)

-- a map as the outer value, or in between
object m, before
m = {"a" => {1, 2}, "b" => 5}  before = {"a" => {1, 2}, "b" => 5}
m["a"][1] = {m}
test_equal("map = {m}", {"a" => {{before}, 2}, "b" => 5}, m)
m = {"a" => {1, 2}, "b" => 5}
m["a"][1] = m
test_equal("map = m", {"a" => {before, 2}, "b" => 5}, m)
m = {"a" => {{1}, 2}, "b" => 5}  before = {"a" => {{1}, 2}, "b" => 5}
m["a"][1] = append(m["a"][1], m)
test_equal("map: append", {"a" => {{1, before}, 2}, "b" => 5}, m)
m = {"a" => {{1}, 2}, "b" => 5}
m["a"][1] = m["a"]
test_equal("map = m[a]", {"a" => {before["a"], 2}, "b" => 5}, m)
g = {{"k" => {1}}, 3}  other = {{"k" => {1}}, 3}
g[1]["k"] = {g}
test_equal("map inside = {g}", {{"k" => {other}}, 3}, g)
g = {{"k" => {1}}, 3}
g[1]["k"] = g[1]
test_equal("map inside = g[1]", {{"k" => other[1]}, 3}, g)
g = {{"k" => {1}}, 3}
g[1]["k"][1] = g[1]
test_equal("map inside, three: = g[1]", {{"k" => {other[1]}}, 3}, g)
g = {{"k" => {1}}, 3}
g[1]["new"] = g
test_equal("map inside: a new key", {{"k" => {1}, "new" => other}, 3}, g)

-- private variables and parameters
function private(sequence s)
	sequence was = copy(s)
	s[1][1] = {s}
	sequence p = copy(was)
	p[1][1] = append(p[1][1], p)
	return {s, p}
end function
g = copy(G2)
x = private(g)
is("parameter", {{{G2}, 2}, 3}, x[1])
is("private", {{{1, G2}, 2}, 3}, x[2])
is("parameter: the caller's", G2, g)
x = private(copy(G2))
is("parameter, not shared", {{{G2}, 2}, 3}, x[1])

-- a variable that comes later
procedure use_later()
	later[1][1] = later
	is("later = later", {{G2, 2}, 3}, later)
	later = copy(G2)
	later[1][1] = {later}
	is("later = {later}", {{{G2}, 2}, 3}, later)
	later = copy(G3)
	later[$ - 1][$ - 1][$ - 1] = 9
	is("later: $", {{{9, 2}, 3}, 4}, later)
end procedure
procedure quick_later(integer n)
	later[1][n] = LATER_NUMBER
end procedure
sequence later = copy(G2)
constant LATER_NUMBER = 7

-- x changes g: the assignment goes to g as it is then, as with one subscript
integer i, j
function change(integer how)
	switch how do
		case 1 then g = {{{10}, 20}, 30}
		case 2 then g[1] = {{100}, 200}
		case 3 then g[2] = 300
		case 4 then other = g
		case 5 then other = g[1]
		case 6 then g[1][2] = 400
		case 7 then i = 2 j = 2
	end switch
	return how
end function
g = copy(G2)  g[1][1] = change(1)
is("x replaces g", {{1, 20}, 30}, g)
g = copy(G2)  g[1][1] = change(2)
is("x replaces g[1]", {{2, 200}, 3}, g)
g = copy(G2)  g[1][1] = {change(3)}
is("x changes the end of g", {{{3}, 2}, 300}, g)
g = copy(G2)  g[1][1] &= change(6)
is("x changes g[1]", {{{1, 6}, 400}, 3}, g)
g = copy(G2)  g[1][1] = change(4)
is("x shares g", {{4, 2}, 3}, g)
is("x shares g: the other one", G2, other)
g = copy(G2)  g[1][1] = append(g[1][1], change(5))
is("x shares g[1]", {{{1, 5}, 2}, 3}, g)
is("x shares g[1]: the other one", G2[1], other)
g = copy(G2)  g[1][change(2)] = 5
is("a subscript changes g", {{{100}, 5}, 3}, g)
g = copy(G2)  g[change(4) - 3][1] = 6
is("a subscript shares g", {{6, 2}, 3}, g)
is("a subscript shares g: the other one", G2, other)
g = {{1, 2}, {3, 4}}  i = 1  j = 1
g[i][j] = change(7)
is("x changes the subscripts", {{1, 2}, {3, 7}}, g)
-- (not even an error in x leaves anything behind)
g = copy(G2)
try
	g[1][1] = {g, g[99]}
catch e
	x = e
end try
is("an error in x", G2, g)

-- $ on the left side
g = {{1, 2, 3}, {{4, 5}, 6}}
g[$][1][$] = 50
g[$ - 1][$] = length(g)
g[2][$ - 1][$ - 1 .. $] = {40, 51}
g[$][$] += length(g) * 10 + length(g[$])
is("$", {{1, 2, 2}, {{40, 51}, 28}}, g)
other = g
g[g[1][$]][$ - (g[1][1] = 1)][$] &= 7
is("$ and other subscripts", {{1, 2, 2}, {{40, {51, 7}}, 28}}, g)
is("$: the other one", {{1, 2, 2}, {{40, 51}, 28}}, other)
m = {"a" => {{1, 2}, 3}}
m["a"][1][$] = 9
m["a"][$] &= 4
test_equal("$ in a map", {"a" => {{1, 9}, {3, 4}}}, m)

-- a small function that does the same: it can become part of the statement
function small()
	other[1][2] = 77
	return other[1][2]
end function
g = copy(G2)  other = copy(G2)
g[1][1] = small()
is("a function that assigns", {{77, 2}, 3}, g)
is("a function that assigns: the other one", {{{1}, 77}, 3}, other)
use_later()

-- a small procedure whose parameter is the variable that it changes
procedure put(sequence s)
	g[1][1] = s
end procedure
procedure add(sequence s)
	g[1][1][1] &= s
end procedure
procedure change_and_look(sequence s)
	g[1] = 5
	x = s
end procedure
g = copy(G2)  put(g)
is("a parameter: = g", {{G2, 2}, 3}, g)
g = copy(G2)  put(g[1])
is("a parameter: = g[1]", {{G2[1], 2}, 3}, g)
g = copy(G3)  add(g)
is("a parameter: &= g", {{{1 & G3, 2}, 3}, 4}, g)
g = copy(G3)  add(g[1])
is("a parameter: &= g[1]", {{{1 & G3[1], 2}, 3}, 4}, g)
g = copy(G2)  change_and_look(g)
is("a parameter keeps its value", G2, x)
g = copy(G3)
for v in g do
	g[1][1][1] = v
	exit
end for
is("the variable of a loop", {{{G3[1], 2}, 3}, 4}, g)
g = {{1, 2, 3}, 4}
g[1][$] = 5
is("$ after a loop", {{1, 2, 5}, 4}, g)

-- many steps, against lists that are always copied
procedure many()
	sequence a = {}, b = {}
	integer wrong = 0
	set_rand(1228)
	for step = 1 to 20000 do
		if remainder(step, 4) = 1 then
			a = {{{{1}, 2}, {3, {4}}}, {{5, 6}, {{7}, 8}}}
			b = copy(a)
		end if
		integer p = rand(2), q = rand(2), r = rand(2), s = rand(2), u = rand(2)
		object v, w
		switch rand(6) do
			case 1 then v = {a}			w = {b}
			case 2 then v = a[s]		w = b[s]
			case 3 then v = a[s][u]		w = b[s][u]
			case 4 then v = {a[s], a}	w = {b[s], b}
			case 5 then v = a & a[s]	w = b & b[s]
			case 6 then v = {a[s][u]}	w = {b[s][u]}
		end switch
		if rand(2) = 1 then v = 0 end if -- (then only what is below holds it)
		w = copy(w)
		object old = b[p][q][r]
		sequence was = b
		switch rand(12) do
			case 1 then a[p][q][r] = a					w = was
			case 2 then a[p][q][r] = {a[s], a}			w = {was[s], was}
			case 3 then a[p][q][r] = a[s]				w = was[s]
			case 4 then a[p][q][r] = a[s][u]			w = was[s][u]
			case 5 then a[p][q][r] &= a					w = old & was
			case 6 then a[p][q][r] &= a[s]				w = old & was[s]
			case 7 then a[p][q][r] = a[p][q][r] & a		w = old & was
			case 8 then a[p][q][r] = a[p][q][r] & a[s]	w = old & was[s]
			case 9 then a[p][q][r] = a[s] & a[p][q][r]	w = was[s] & old
			case 10 then a[p][q][r] = {a[s][u]} & a[s]	w = {was[s][u]} & was[s]
			case 11 then a[p][q][r..r] = {a[s]}			w = was[s]
			case 12 then a[p][q][r] &= a[s][u]			w = old & was[s][u]
		end switch
		b[p][q][r] = 0 -- (so that nothing below is shared)
		b = copy(b)
		b[p][q][r] = copy(w)
		if depth(a) >= 30 or not equal(a, b) then
			wrong += 1
			exit
		end if
	end for
	test_equal("many steps", 0, wrong)
end procedure
many()

-- nothing is copied that nobody else holds: with a copy each time, these take
-- many seconds
later = {repeat(0, 200000), repeat(0, 200000)} & repeat(0, 100000)
procedure many_later()
	atom t = time()
	for n = 1 to 20000 do
		quick_later(n)
	end for
	test_true("quick, with later names", time() - t < 3)
end procedure
many_later()

function plus_length(sequence s)
	return length(s) + length(g)
end function
constant BIG = 200000
g = {{repeat(0, BIG), {}}}
procedure quick(integer how)
	atom t = time()
	for n = 1 to 100000 do
		switch how do
			case 1 then g[1][1][n] = n
			case 2 then g[1][1][n] += length(g)
			case 3 then g[1][1][$ - 1] = n
			case 4 then g[1][2] = append(g[1][2], length(g))
			case 5 then g[1][2] = append(g[1][2], plus_length("a word"))
			case 6 then g[1][2] &= plus_length("a word")
			case 7 then g[1][1][n] = get_one(n)
			case 8 then g[1][1][n..n + 1] = {n, n}
		end switch
	end for
	test_true(sprintf("quick %d", how), time() - t < 3)
end procedure
integer count = 0
function get_one(integer n)
	count += g[1][1][n]  -- it looks at g
	return n
end function
for how = 1 to 8 do
	quick(how)
end for
test_equal("quick: lengths", {BIG, 300000}, {length(g[1][1]), length(g[1][2])})

test_report()

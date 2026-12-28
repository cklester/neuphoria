-- A routine may change a variable through a routine or variable that comes later in the
-- program. Translated programs went on with the old value; and an assignment such as
-- x[1][f()] = 9 was lost, when a later f() changed x.
include std/unittest.e

integer reg = 0
procedure run(integer a)
	set_later(a)
end procedure
procedure run_deeper(integer a)
	run(a)
end procedure
procedure set_later(integer a)
	reg = a
end procedure

run(300)
test_equal("through a later routine", 300, reg)
run_deeper(301)
test_equal("through one more", 301, reg)
reg = 5
run_deeper(302)
test_equal("after a new value", 302, reg)

-- a caller that comes before all of them
function first(integer n)
	reg = 1
	if n then
		return second(n - 1)
	end if
	return reg
end function
function second(integer n)
	reg = 2
	integer deeper = first(n)
	return deeper * 10 + reg
end function
reg = 7
test_equal("calls in a circle", 11, first(1))
test_equal("and the variable", 1, reg)

-- a variable that comes after the routine
procedure change()
	later += 1
end procedure
integer later = 10
change()
test_equal("a later variable", 11, later)
later = 20
change()
test_equal("again", 21, later)
procedure change_deeper()
	change()
end procedure
later = 30
change_deeper()
test_equal("and deeper", 31, later)

-- subscripts: the assignment goes to x as it is after the call
sequence x = {{1, 2}, {3, 4}}
procedure index()
	x[1][new_x()] = 9
end procedure
procedure value()
	x[1][1] = new_x()
end procedure
procedure value_deeper()
	x[1][1] = through()
end procedure
function through()
	return new_x()
end function
function new_x()
	x = {{5, 6}, {7, 8}}
	return 2
end function
procedure index_deeper()
	x[1][through()] = 9
end procedure
index()
test_equal("a later function as an index", {{5, 9}, {7, 8}}, x)
x = {{1, 2}, {3, 4}}
value()
test_equal("as the value", {{2, 6}, {7, 8}}, x)
x = {{1, 2}, {3, 4}}
value_deeper()
test_equal("through another", {{2, 6}, {7, 8}}, x)
x = {{1, 2}, {3, 4}}
index_deeper()
test_equal("as an index, through another", {{5, 9}, {7, 8}}, x)

-- A small function is copied to where it is called. If it stored to a list in a list, a
-- translated program then put its result in that list too.
sequence rows = {{1, 2, 3}}, others = {{1, 2, 3}}
map table = {"a" => {1, 2, 3}}
function change_others()
	others[1][3] = 9
	return 7
end function
rows[1][2] = change_others()
test_equal("the result goes in its own list", {{{1, 7, 3}}, {{1, 2, 9}}}, {rows, others})
rows[1][2] += change_others()
test_equal("with +=", {{{1, 14, 3}}, {{1, 2, 9}}}, {rows, others})
rows[1][1..2] = change_others()
test_equal("a slice", {{{7, 7, 3}}, {{1, 2, 9}}}, {rows, others})
table["a"][2] = change_others()
test_equal("a map", {{1, 7, 3}, {{1, 2, 9}}}, {table["a"], others})

test_report()

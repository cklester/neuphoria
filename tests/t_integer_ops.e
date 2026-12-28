-- Arithmetic and subscripts whose result goes straight into a variable declared
-- integer. The interpreter does the work and the type check in one instruction
-- there (PLUS_I, MINUS_I, PLUS1_I, RHS_SUBS_I; see IsDeclaredInteger() in
-- source/emit.e). A declared integer may hold a value that has a delete
-- routine, which is stored as a double, so these instructions may assume
-- nothing about how their operands, or the value they replace, are stored.
include std/unittest.e

ifdef BITS64 then
	constant BIG = 0x3FFFFFFFFFFFFFFF
elsedef
	constant BIG = 1073741823
end ifdef

integer cleaned = 0
sequence cleaned_values = {}

procedure on_delete(object x)
	cleaned += 1
	cleaned_values &= x
end procedure

-- a whole number with a delete routine
function guarded(atom x)
	return delete_routine(x, routine_id("on_delete"))
end function

-- a value the front end cannot work out in advance
function v(object x)
	return x
end function

type small(integer x)
	return x < 1000
end type

-- plain integers
procedure plain()
	integer a = v(7), b = v(5), r
	sequence s = {10, 20, 30}
	r = a + b
	test_equal("integer + integer", 12, r)
	r = a - b
	test_equal("integer - integer", 2, r)
	r = a + 1
	test_equal("integer + 1", 8, r)
	r += 1
	test_equal("r += 1", 9, r)
	r += a
	test_equal("r += a", 16, r)
	r -= a
	test_equal("r -= a", 9, r)
	r = s[b - 3]
	test_equal("subscript", 20, r)
	r = s[r / 10]
	test_equal("subscript that uses its own target", 20, r)
end procedure
plain()

-- whole numbers stored as doubles, and fractions that add up to whole numbers
procedure doubles()
	atom half = v(2.5), five = half * 2
	integer one = v(1), r
	sequence s = {half * 4, half * 2}
	r = five + one
	test_equal("double + integer", 6, r)
	r = one + five
	test_equal("integer + double", 6, r)
	r = half + half
	test_equal("fraction + fraction", 5, r)
	r = five - one
	test_equal("double - integer", 4, r)
	r = one - five
	test_equal("integer - double", -4, r)
	r = five + 1
	test_equal("double + 1", 6, r)
	r = s[1]
	test_equal("a double in a sequence", 10, r)
	r += 1
	test_equal("and one more", 11, r)
end procedure
doubles()

-- the ends of the range of integers
procedure limits()
	integer hi = v(BIG - 1), lo = v(-BIG), r
	r = hi + 1
	test_equal("largest, + 1", BIG, r)
	r = hi + v(1)
	test_equal("largest, + integer", BIG, r)
	r = lo - 1
	test_equal("smallest, - 1", -BIG - 1, r)
	r = v(BIG) + lo
	test_equal("largest + smallest", 0, r)
	atom x = hi
	x += 2
	test_false("one past the largest is not an integer", integer(x))
end procedure
limits()

-- the value being replaced has a delete routine: it must run, once
procedure replaced()
	integer a = v(7), r
	sequence s = {10, 20}

	cleaned = 0
	r = guarded(100)
	r = a + a
	test_equal("replaced by a sum", {14, 1}, {r, cleaned})
	r = guarded(101)
	r = a - 2
	test_equal("replaced by a difference", {5, 2}, {r, cleaned})
	r = guarded(102)
	r = a + 1
	test_equal("replaced by + 1", {8, 3}, {r, cleaned})
	r = guarded(103)
	r = s[2]
	test_equal("replaced by an element", {20, 4}, {r, cleaned})
	r = guarded(104)
	r += 1
	test_equal("r += 1 on itself", {105, 5}, {r, cleaned})
	r = guarded(105)
	r += a
	test_equal("r += a on itself", {112, 6}, {r, cleaned})
	r = guarded(106)
	r -= a
	test_equal("r -= a on itself", {99, 7}, {r, cleaned})
end procedure
cleaned_values = {}
replaced()
test_equal("each delete routine got its own value",
	{100, 101, 102, 103, 104, 105, 106}, cleaned_values)

-- an operand has a delete routine: using it must not run it
procedure operands()
	integer g = guarded(50), h = guarded(8), r
	cleaned = 0
	r = g + h
	test_equal("sum of two", {58, 0}, {r, cleaned})
	r = g - h
	test_equal("difference of two", {42, 0}, {r, cleaned})
	r = g + 1
	test_equal("one more than one", {51, 0}, {r, cleaned})
	r = 1 + g
	test_equal("1 + one", {51, 0}, {r, cleaned})
	test_equal("the operands are unchanged", {50, 8}, {g, h})
end procedure
operands()
test_equal("both run when the procedure returns", 2, cleaned)

-- a value that has a delete routine is shared, not copied, by each way to
-- store it in another variable. The elements do not come from guarded():
-- translated code keeps the result of an inlined function until the block
-- around the call ends, so their delete routines would run later.
procedure elements()
	sequence s = {delete_routine(60, routine_id("on_delete")), 1}
	integer r
	cleaned = 0
	r = s[1]
	s = {}
	test_equal("the variable keeps the element alive", {60, 0}, {r, cleaned})
	r = 0
	test_equal("until it is replaced", 1, cleaned)
end procedure
elements()

procedure element_in_loop()
	sequence s = {delete_routine(1, routine_id("on_delete")),
		delete_routine(2, routine_id("on_delete")), 3}
	integer r = 0, total = 0
	cleaned = 0
	for i = 1 to 3 do
		r = s[i]
		total += r
	end for
	test_equal("elements in a loop", {6, 0}, {total, cleaned})
	r = s[2]
	s = {}
	test_equal("only the element in use is left", {2, 1}, {r, cleaned})
	r = 0
	test_equal("and then none", 2, cleaned)
end procedure
element_in_loop()

procedure copies()
	integer a = guarded(7), b
	object o = guarded(8)
	cleaned = 0
	b = a
	a = 0
	test_equal("a copy of an integer variable", {7, 0}, {b, cleaned})
	b = o
	test_equal("the copy is replaced", {8, 1}, {b, cleaned})
	o = 0
	test_equal("a copy of an object variable", {8, 1}, {b, cleaned})
	b = 0
	test_equal("that copy is replaced", 2, cleaned)
end procedure
copies()

-- the same in loops, where a miscounted reference would show up as damage
procedure many()
	integer r = 0, total = 0
	sequence s = repeat(0, 10)
	cleaned = 0
	for i = 1 to 1000 do
		s[remainder(i, 10) + 1] = guarded(i)
		r = s[remainder(i, 10) + 1]
		r += 1
		total += r
		total -= 1
	end for
	test_equal("total", 500500, total)
	s = {}
	r = 0
	test_equal("each delete routine ran", 1000, cleaned)
end procedure
many()

-- a type based on integer
procedure user_type()
	small r = guarded(70)
	integer a = v(5)
	cleaned = 0
	r = a + a
	test_equal("user-defined type, sum", {10, 1}, {r, cleaned})
	r += 1
	test_equal("user-defined type, += 1", 11, r)
	r = r - a
	test_equal("user-defined type, difference", 6, r)
end procedure
user_type()

without type_check
procedure unchecked()
	integer a = v(5), r = guarded(80)
	atom half = v(2.5)
	cleaned = 0
	r = a + a
	test_equal("without type_check, sum", {10, 1}, {r, cleaned})
	r = half + half
	test_equal("without type_check, doubles", 5, r)
	small t = guarded(90)
	t = a - 1
	test_equal("without type_check, user-defined type", {4, 2}, {t, cleaned})
end procedure
unchecked()

-- An integer variable that gets a double with a whole value: a translated program
-- took it for a double afterwards, and crashed
integer whole = 7
function next_half(atom unused)
	whole = remainder(whole * 3, 1e20)
	return whole / 2
end function
test_equal("a double becomes an integer when it is assigned #1", 10.5, next_half(0))
test_equal("a double becomes an integer when it is assigned #2", 31.5, next_half(0))

test_report()

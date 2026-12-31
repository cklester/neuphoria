-- neu and a translated program must give the same answers. Each of these did not: programs
-- made at random found them.
include std/unittest.e
include std/machine.e

function thing(object x) -- so that nothing is known of the value
	return x
end function

function message(integer r, sequence args)
	try
		object x = call_func(r, args)
		return {"no error", x}
	catch e
		return e.message
	end try
end function

-- constants that are too large for 32 bits, together or alone
test_equal("two large constants added", thing(4294967294), 2147483647 + 2147483647)
test_equal("one doubled", thing(2147483648), 1073741824 * 2.0)
test_equal("a constant with a known variable", thing(-3221225471), -1073741824 - 2147483647)
integer known = 2147483647
test_equal("a known variable", thing(2147483657), known + 10)

-- products of large constants
test_equal("a product beyond an integer", thing(4294967296) * thing(1e18), 4294967296 * 1e18)
test_equal("a product that was 0", thing(9007199254740992) * thing(1073741824), 9007199254740992 * 1073741824)
test_equal("a negative one", -9671406556917033397649408, -9007199254740992 * 1073741824)
test_true("a product that fits is an integer", integer(65536 * 65536))
test_equal("and every digit of it is right", thing(18014398777917441), 134217729 * 134217729)
test_equal("the largest that fits", thing(4611686018427387903), 2305843009213693951 * 2 + 1)

-- not of a fraction, in a condition
function not_fraction(integer i)
	if not (i * -0.5) then
		return "zero"
	end if
	return "not zero"
end function
test_equal("not of a fraction", "not zero", not_fraction(3))
test_equal("not of a fraction that is 0", "zero", not_fraction(0))

-- a fraction divided by 0
constant DIVIDED = "attempt to divide by 0"
function divide_atom(atom a, object x)
	a /= integer(x)
	return a
end function
function divide(atom a, atom b)
	return a / b
end function
function divide_whole(atom a, integer b)
	return a / b
end function
test_equal("a fraction / 0", DIVIDED, message(routine_id("divide_whole"), {2.5, 0}))
test_equal("a fraction / a comparison", DIVIDED, message(routine_id("divide_atom"), {2.5, 1.5}))
test_equal("a whole number / 0", DIVIDED, message(routine_id("divide_whole"), {7, 0}))
test_equal("a fraction / 0.0", DIVIDED, message(routine_id("divide"), {2.5, thing(0.5) - 0.5}))
test_equal("a number / 0.0", DIVIDED, message(routine_id("divide"), {2, thing(0.5) * 0}))
test_equal("no 0", {"no error", 1.25}, message(routine_id("divide_whole"), {2.5, 2}))

-- a sequence is no condition, on the right of and too
constant CONDITION = "a condition must be a number, not a list, a map or a routine. To ask whether two values are the same, use =="
function if_and(object a, object b)
	if a and b then
		return "yes"
	end if
	return "no"
end function
function while_and(object a, object b)
	while a and b do
		return "yes"
	end while
	return "no"
end function
function if_or(object a, object b)
	if a or b then
		return "yes"
	end if
	return "no"
end function
test_equal("1 and a sequence", CONDITION, message(routine_id("if_and"), {1, {1}}))
test_equal("1.5 and an empty sequence", CONDITION, message(routine_id("if_and"), {1.5, ""}))
test_equal("while 1 and a sequence", CONDITION, message(routine_id("while_and"), {1, {0.5, 1}}))
test_equal("0 or a sequence", CONDITION, message(routine_id("if_or"), {0, {1}}))
test_equal("0 and a sequence", {"no error", "no"}, message(routine_id("if_and"), {0, {1}}))
test_equal("1 and 0.5", {"no error", "yes"}, message(routine_id("if_and"), {1, 0.5}))

-- and, or: a sequence on the right only, when the left settles it
test_equal("a large number or a sequence", 1, thing(1e10 or {{1, 2}, 0, "a"}))
test_equal("in a sum", {0}, {1 - (1e10 or {{1, 2}, 0})})
test_equal("0 and a sequence, in a product", 0, 5 * (0 and {1, 2}))
function either_way(atom a)
	return {(a or {0, 3}) + 1, (a and {0, 3}) + 1}
end function
test_equal("settled by the left", {2, {1, 2}}, either_way(1.5))
test_equal("not settled by the left", {{1, 2}, 1}, either_way(0))

-- a character has no elements, and trying to change them leaves the text as it was
function change_character(sequence text)
	try
		text[1][1] = "x"
	catch e
		return {string(text), text}
	end try
	return "no error"
end function
test_equal("still a text", {1, "abc"}, change_character("abc"))

-- a default value that uses another parameter: of its own call, not of the call around it
constant other = "global"
function pair(object a, object b = a)
	return {a, b}
end function
function with_other(object a, object b = {a, other}, object c = b)
	return {a, b, c}
end function
function outer(object a, object b, object other = a, object d = 0)
	return {a, b, other, d}
end function
test_equal("nested, the second argument", {1, {2, 2}, 1, 0}, outer(1, pair(2)))
test_equal("nested, the last argument", {1, 2, 3, {4.5, 4.5}}, outer(1, 2, 3, pair(thing(4.5))))
test_equal("nested, after a default value", {"a", "b", "a", {"c", "c"}}, outer("a", "b", , pair("c")))
test_equal("nested, with names", {1, {3, 3}, 1, {4, 4}}, outer(1, d => pair(4), b => pair(a => 3)))
test_equal("nested in itself", {{1, 1}, {1, 1}}, pair(pair(1)))
test_equal("three deep", {5, {6, {7, 7}}, 5, 0}, outer(5, pair(6, pair(7))))
test_equal("a global with the name of another call's parameter",
	{1, {2, {2, "global"}, {2, "global"}}, 1, {3, {3, "global"}, 4}},
	outer(1, with_other(2), , with_other(3, , 4)))
test_equal("the default value is a call too", {1, {1, 1}}, calls(1))
function calls(object b, object a = pair(b))
	return {b, a}
end function
test_equal("a function that comes later", {5, {6, 6, {6, 6}}, {{6, 6, {6, 6}}, 5}}, later(5, later(6)))
function later(object q, object r = q, object s = {r, q})
	return {q, r, s}
end function
function lengths(sequence s, integer n = own_length(s & s), integer m = length(s))
	return {n, m}
end function
function own_length(sequence s, integer n = length(s))
	return n
end function
test_equal("the same name in a call in the default value", {6, 3}, lengths("abc"))
test_equal("and in another call", {1, {6, 3}}, pair(1, lengths("abc")))
function calculated(integer x)
	return {pair(x + 1), pair(x & "abc"), outer(x, 2, pair(x + 0.5))}
end function
test_equal("a calculated argument, used twice", {{6, 6}, {"\x05abc", "\x05abc"}, {5, 2, {5.5, 5.5}, 0}},
	calculated(5))

-- an "or" in a default value, after a longer one: neu refused the program
function short(sequence a = pair({pair(1), pair("q")}, pair("n")), object b = {pair(1), pair(2)}, integer c = (8 or 9))
	return c
end function
test_equal("or in a default value", 1, short())

-- a calculated subscript that is used again, to check the type of the field
record person
	string name
	integer age = 3
	sequence list = {}
end record
sequence of person staff = {person(name => "Al"), person(name => "Bo")}
map by_name = {"al" => person(name => "Al")}
function change(object n)
	staff[thing(n)].name &= "x"
	staff[thing(n)].name[1] = 'Z'
	staff[thing(n)].age += 1
	staff[thing(n)].list &= 5
	staff[thing(n)].list[$] += 1
	staff[thing(n)].list[1..$] = {7}
	return {staff[n].name, staff[n].age, staff[n].list}
end function
test_equal("a field of an element", {"Zox", 4, {7}}, change(2))
test_equal("with a subscript that is no integer", {"Zlx", 4, {7}}, change(1.0 + thing(0)))
function change_in_map(sequence key)
	by_name[key & "l"].name &= "x"
	by_name[key & "l"].name &= tail("abc", 1)
	return by_name["al"].name
end function
test_equal("a field of an element of a map", "Alxc", change_in_map("a"))

-- numbers that are too large for poke2 and so on, and what is no number at all
constant memory = allocate(64)
function poke_it(integer size, object value)
	switch size do
		case 1 then
			poke(memory, value)
		case 2 then
			poke2(memory, value)
		case 4 then
			poke4(memory, value)
		case 8 then
			poke8(memory, value)
	end switch
	return peek({memory, 1})
end function
for size in {2, 4, 8} do
	sequence too_large = sprintf("poke%d is limited to 64-bit numbers", size)
	test_equal(sprintf("poke%d of 1e300", size), too_large, message(routine_id("poke_it"), {size, 1e300}))
	test_equal(sprintf("poke%d of {-1e300}", size), too_large, message(routine_id("poke_it"), {size, {-1e300}}))
	test_equal(sprintf("poke%d of a fraction", size), {"no error", {7}}, message(routine_id("poke_it"), {size, 7.9}))
	test_equal(sprintf("poke%d of fractions", size), {"no error", {254}}, message(routine_id("poke_it"), {size, {-2.5, 1.5}}))
end for
for size in {1, 2, 4, 8} do
	test_equal(sprintf("poke%d of a sequence in a sequence", size), "sequence to be poked must only contain atoms",
		message(routine_id("poke_it"), {size, {1, {2, 3}}}))
end for
free(memory)

test_report()

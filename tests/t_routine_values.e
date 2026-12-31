-- Functions and procedures as values

include std/unittest.e
include std/error.e
include std/sort.e
include std/utils.e
include std/hash.e

with type_check

-- the name comes before the function
constant EARLY = twice
sequence early_table = {twice, plus, say}
map by_name = {"twice" => twice, "plus" => plus}
test_equal("name before the function", 14, EARLY(7))

function twice(object x)
	return x * 2
end function

function plus(object a, object b)
	return a + b
end function

function nothing()
	return "none"
end function

type even(integer x)
	return remainder(x, 2) = 0
end type

sequence said = {}
procedure say(object x)
	said = append(said, x)
end procedure

procedure say_nothing()
	said = append(said, "nothing")
end procedure

record button
	string text
	routine on_click
end record

function message_of(routine f, sequence args)
	try
		return call_func(f, args)
	catch e
		return e["message"]
	end try
end function

-- what kind of value it is
object f = twice
test_true("routine(function)", routine(f))
test_true("routine(procedure)", routine(say))
test_true("routine(type)", routine(even))
test_false("no integer", integer(f))
test_false("no atom", atom(f))
test_false("no sequence", sequence(f))
test_false("no map", neu:map(f))
test_equal("object()", 5, object(f))
test_equal("object(name)", 5, object(twice))
function kind(object x)
	if object(x) = 5 then
		return "routine"
	elsif object(x) = 4 then
		return "map"
	elsif object(x) = 3 then
		return "sequence"
	end if
	return "number"
end function
test_equal("object() in a condition", {"routine", "map", "sequence", "number"},
	{kind(twice), kind({1 => 2}), kind({1}), kind(1.5)})
test_false("a sequence is no routine", routine({1}))
test_false("a map is no routine", routine({=>}))
test_false("-1 is no routine", routine(-1))
test_false("a fraction is no routine", routine(0.5))
test_true("a routine id is", routine(routine_id("twice")))

-- comparing
test_true("== itself", f == twice)
test_false("== another", f == plus)
test_true("!= another", not (f == plus))
test_equal("equal()", 1, equal(f, twice))
test_false("not equal to its id", f == routine_id("twice"))
test_equal("compare()", 0, compare(f, twice))
test_equal("order by name", -1, compare(plus, twice))
test_equal("after a number", 1, compare(f, 1e300))
test_equal("after a sequence", 1, compare(f, {f}))
test_equal("after a map", 1, compare(f, {=>}))
test_equal("before: number", -1, compare(5, f))
test_equal("before: sequence", -1, compare("text", f))
test_equal("before: map", -1, compare({1 => 2}, f))
test_equal("in a sequence", 0, compare({1, f}, {1, twice}))
test_equal("find()", 2, find(plus, early_table))
test_equal("find() in a text", 0, find(f, "abc"))
test_equal("sort()", {1, "a", plus, twice}, sort({twice, "a", plus, 1}))
test_equal("hash()", hash(f, HSIEH30), hash(twice, HSIEH30))

-- printing
test_equal("%v", "twice", sprintf("%v", {f}))
test_equal("%v in a list", "{1,twice,plus}", sprintf("%v", {{1, f, plus}}))
test_equal("in text", "it is plus", $"it is {plus}")

-- calling
test_equal("one argument", 8, f(4))
f = plus
test_equal("two", 7, f(3, 4))
f = nothing
test_equal("none", "none", f())
test_equal("subscript after it", 'o', f()[2])
test_equal("in an expression", 11, 1 + EARLY(2 + EARLY(1)) + 2)
test_equal("in a condition", 1, iif(EARLY(1) = 2 and EARLY(2) > 3, 1, 0))
f = even
test_equal("a type", {1, 0}, {f(2), f(3)})
f = say
f("hello")
f = say_nothing
f()
f = twice
f(3) -- the result is dropped
f("abc")
test_equal("statements", {"hello", "nothing"}, said)

object from_id = routine_id("plus")
test_equal("by routine id", 5, from_id(2, 3))
test_equal("call_func()", 5, call_func(plus, {2, 3}))
call_proc(say, {"again"})
test_equal("call_proc()", "again", said[$])

-- in other values
test_equal("from a sequence", 6, call_func(early_table[1], {3}))
test_equal("from a map", 9, call_func(by_name["plus"], {4, 5}))
map names = {twice => "twice", plus => "plus"}
test_equal("as a key", "plus", names[plus])
test_equal("as a key, changed", "two", with_key(names, twice, "two")[twice])

function with_key(map m, object key, object value)
	m[key] = value
	return m
end function

button b = button(text => "OK", on_click => say)
test_true("in a record", b.on_click == say)
routine press = b.on_click
press("pressed")
test_equal("from a record", "pressed", said[$])
test_true("an id in a record", button(button(text => "OK", on_click => routine_id("say"))))
test_false("no number in a record", button({"text" => "OK", "on_click" => -1}))

-- as an argument, a default value, and in the function itself
function apply_twice(routine g, object x)
	return g(g(x))
end function
test_equal("argument", 20, apply_twice(twice, 5))
test_equal("itself in itself", 32, apply_twice(twice, apply_twice(twice, 2)))

function with_default(object x, routine g = twice, object more = g(x))
	return {g(x), more}
end function
test_equal("default", {10, 10}, with_default(5))
test_equal("no default", {{1}, {1}}, with_default(1, as_list))
function with_late_default(object x, routine g = as_list)
	return g(x)
end function
test_equal("default that comes later", {5}, with_late_default(5))
function as_list(object x)
	return {x}
end function

function countdown(routine g, integer n, sequence done)
	if n = 0 then
		return done
	end if
	return g(g, n - 1, done & n)
end function
test_equal("recursion through a variable", {5, 4, 3, 2, 1}, countdown(countdown, 5, {}))
function swap_down(routine g, object a, object z, integer n)
	-- its own parameters are the arguments, in another order
	if n = 0 then
		return {a, z}
	end if
	return g(g, z, a, n - 1) & n
end function
test_equal("arguments that are its parameters", {"z", "a", 1, 2, 3}, swap_down(swap_down, "a", "z", 3))

-- a call before the variable is declared
function calls_later(object x)
	later_procedure(x)
	later_function(x)
	return later_function(x)
end function
routine later_function = twice, later_procedure = say
test_equal("a variable that comes later", 18, calls_later(9))
test_equal("and its procedure", 9, said[$])

-- a procedure among the private variables of a routine with the same names
function private_routine(object x)
	routine local = twice
	object r = local(x)
	local = as_list
	return {r, local(r)}
end function
test_equal("private", {6, {6}}, private_routine(3))

-- values with references, over and over
sequence kept = {}
for i = 1 to 1000 do
	object g = iif(remainder(i, 2), twice, as_list)
	kept = append(kept, {g, g({i, 0.5, "text"})[1], g})
end for
test_equal("many", {twice, {2, 1.0, "text" * 2}[1], twice}, {kept[1][1], kept[1][2], kept[1][3]})
kept = {}
test_equal("still there", 10, EARLY(5))

-- errors
function error_of(integer which)
	object x = 1, g = twice
	try
		switch which do
			case 1 then x = g + 1
			case 2 then x = -g
			case 3 then x = g[1]
			case 4 then g[1] = 5
			case 5 then x = g(1, 2)
			case 6 then g = say x = g(1)
			case 7 then g = {1} x = g(1)
			case 8 then g = -1 x = g(1)
			case 9 then x = append(g, 1)
			case 10 then x = sprintf("%d", {g})
			case 11 then integer i = g
			case 12 then sequence s = g
			case 13 then routine r = 0.5
			case 14 then routine r = "twice"
			case 15 then if g then end if
			case 16 then g()
			case 17 then x = call_func(g, {1, 2})
			case 18 then x = call_func({1}, {1, 2})
			case 19 then x = length(g)
			case 20 then atom a = g
			case 21 then map m = g
			case 22 then x = g[1..2]
			case 23 then for i in g do end for
			case 24 then throw(g)
			case 25 then x = g < 3
			case 26 then x = g & 3 return x == {twice, 3}
		end switch
	catch e
		return e["message"]
	end try
	return {"no error", x}
end function

sequence expected = {
	"cannot be used in arithmetic",
	"cannot be used in arithmetic",
	"attempt to subscript a routine",
	"attempt to subscript a routine",
	"twice() takes 1 argument, not 2",
	"say() does not return a value",
	"only a routine can be called, and this is",
	"only a routine can be called, and this is -1",
	"must be a sequence",
	"a routine cannot be printed with",
	"type_check failure, i is the routine twice",
	"type_check failure, s is the routine twice",
	"type_check failure, r is 0.5",
	"type_check failure, r is \"twice\"",
	"a condition must be a number",
	"twice() takes 1 argument, not 0",
	"should pass 1 argument",
	"a function or its routine id was expected, not a sequence",
	"",
	"type_check failure, a is the routine twice",
	"type_check failure, m is the routine twice",
	"slice",
	"goes through a list, not a routine",
	"throw()",
	"cannot be used in arithmetic"
}
for i = 1 to length(expected) do
	object message = error_of(i)
	if i != 19 then
		test_true(sprintf("error %d: %v", {i, message}), sequence(message) and match(expected[i], message) > 0)
	end if
end for
test_equal("g & 3", 1, error_of(26))

-- default values that name something further on, and default values in default values
function short_code(string a = sprintf("%d", {2}), map b = {"key" => {0, 0}, 2 => {}}, object c = further)
	return c
end function
test_equal("a default value names a later function", {1, 3}, {equal(further, short_code()), call_func(short_code(), {2})})
function first_of(object a, object b)
	return a
end function
function inner(object a, object b = first_of(further, further), object c = {1, 2, 3, FURTHER, further(4)})
	return {b, c}
end function
function outer(object a = inner(1), object b = inner(further(1)))
	return {a, b}
end function
function further(object x)
	return x + 1
end function
constant FURTHER = 7
test_equal("a default value in a default value", repeat({further, {1, 2, 3, 7, 5}}, 2), outer())

-- a function has no elements: assigning to one is an error, and changes nothing
sequence holds = {{further, 1}, further}
map held = {"a" => further}
procedure into(integer n)
	switch n do
		case 1 then holds[2][4] = 1
		case 2 then holds[1][1][2] = 1
		case 3 then holds[2][1..2] = 1
		case 4 then holds[2][1] &= 1
		case 5 then held["a"][1] = 1
		case 6 then holds[1][1][2][3] = 1
	end switch
end procedure
for i = 1 to 6 do
	object message = ""
	try
		into(i)
	catch e
		message = e.message
	end try
	test_true(sprintf("into a function %d: %v", {i, message}), match("a routine", message) > 0)
	test_equal(sprintf("into a function %d changes nothing", {i}), {{{further, 1}, further}, {"a" => further}}, {holds, held})
end for

-- a routine id that was computed as a decimal number
object computed = routine_id("further") + 0.5
computed -= 0.5
test_equal("a routine id of 2.0", {3, 3, 1}, {call_func(computed, {2}), computed(2), routine(computed)})
test_false("2.5 is no routine", routine(computed + 0.5))

test_report()

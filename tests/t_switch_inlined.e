-- A function with a switch over names of an enum, small enough to be inlined where it is
-- called. All the calls shared one table of values, and the first one changed it.
include std/unittest.e
enum A, B, C
function name(integer x)
	switch x do
		case A then
			return "A"
		case B then
			return "B"
	end switch
	return "?"
end function
function any(object x)
	switch x do
		case B then
			return "B"
		case C then
			return "C"
	end switch
	return "?"
end function
test_equal("a literal", "A", name(1))
test_equal("another", "B", name(2))
test_equal("none", "?", name(3))
integer i = 2
test_equal("an integer variable", "B", name(i))
object o = 1
test_equal("an object variable", "A", name(o))
test_equal("through its id", "B", call_func(routine_id("name"), {2}))
test_equal("an object parameter", {"?", "B", "C"}, {any(1), any(i), any(3)})
test_report()

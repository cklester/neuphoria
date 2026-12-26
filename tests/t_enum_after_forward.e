-- The first assignment after enum_after_forward.e replaced the last one in that file, so
-- one of the names got the other's value, or none.
include std/unittest.e
include enum_after_forward.e
enum A, B, C = 10, E
test_equal("the enum", {1, 2, 10, 11}, {A, B, C, E})
test_equal("the constant before it", {"a", "b"}, D)
test_equal("the forward call", 2, f(""))

enum by 2 F, G, H = 7, I
enum by * 3 J, K, L
test_equal("by", {{1, 3, 7, 9}, {1, 3, 9}}, {{F, G, H, I}, {J, K, L}})

function name(integer x)
	switch x do
		case A then
			return "A"
		case B then
			return "B"
		case E then
			return "E"
	end switch
	return "?"
end function
test_equal("a switch with names of an enum", {"A", "B", "E", "?"}, {name(1), name(2), name(11), name(10)})

test_report()

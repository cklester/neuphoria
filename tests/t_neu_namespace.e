-- neu: names what is built in, as eu: does
include std/unittest.e
include std/map.e

function length(object x)
	return "mine"
end function
test_equal("neu: and eu: are the built-in one", {"mine", 3, 3}, {length("abc"), neu:length("abc"), eu:length("abc")})
test_equal("neu:map is the built-in type", {1, 0}, {neu:map({1 => 2}), neu:map({1, 2})})
neu:map m = {"a" => 1}
test_equal("a variable of that type", 1, m["a"])
eu:map same = m
test_equal("eu:map is the same type", m, same)

integer neu = 5
neu += 1
test_equal("neu is still a name to use", 6, neu)
test_equal("and the namespace too", 2, neu:length({neu, 0}))
test_equal("built-in routines have no routine_id", {-1, -1}, {routine_id("neu:puts"), routine_id("eu:puts")})

test_report()

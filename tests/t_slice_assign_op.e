-- s[a .. b] op= value, with bounds that are worked out in the statement. A program made
-- with neuc threw the bounds away before it stored the result, and crashed.
include std/unittest.e

sequence s = {1, 2, 3, 4, 5, 6}, nested = {{1, 2, 3, 4}, "abc"}
integer one = length({0})

procedure add(sequence what, integer start)
	s[start + 1 .. start + length(what)] += what
end procedure
add({10, 20}, 2)
test_equal("in a procedure", {1, 2, 13, 24, 5, 6}, s)
add({0.5, 0.25}, 0)
test_equal("with decimals", {1.5, 2.25, 13, 24, 5, 6}, s)
add({}, 3)
test_equal("nothing", {1.5, 2.25, 13, 24, 5, 6}, s)
s[one + 1 .. one + 2] *= 2
test_equal("one number for all", {1.5, 4.5, 26, 24, 5, 6}, s)
s[one * 1.5 + 1 .. one + 2.5] -= 1
test_equal("bounds with a fraction", {1.5, 3.5, 25, 24, 5, 6}, s)
s[$ - one .. $] -= {5, 6}
test_equal("from the end", {1.5, 3.5, 25, 24, 0, 0}, s)
nested[one][one + 1 .. one + 2] += {100, 200}
test_equal("in a sequence in a sequence", {{1, 102, 203, 4}, "abc"}, nested)
nested[one + 1][one .. length(nested)] -= 32
test_equal("text", {{1, 102, 203, 4}, "ABc"}, nested)

function local_one(sequence x, integer from)
	for i = 1 to 3 do
		x[from + i .. from + i + 1] += i / 2
	end for
	return x
end function
test_equal("a private variable, in a loop", {0, 0.5, 1.5, 2.5, 1.5, 0}, local_one(repeat(0, 6), 1))
test_report()

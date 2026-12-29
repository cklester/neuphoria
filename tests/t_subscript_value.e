-- [ ] after any value, and slices without a start or an end
include std/unittest.e

function numbers( object x = 5 )
	return {x, "abc", {1, 2, {30, 40}}}
end function

test_equal( "after a call", 5, numbers()[1] )
test_equal( "more than one", {'b', 40}, {numbers()[2][2], numbers()[3][3][2]} )
test_equal( "$ after a call", {'c', 40}, {numbers()[2][$], numbers()[$][$][$]} )
test_equal( "a slice of a call", "bc", numbers()[2][2..3] )
test_equal( "after ( )", 'c', ("ab" & "cd")[3] )
test_equal( "after { }", 8, {7, 8, 9}[2] )
test_equal( "after a text", 'b', "abc"[2] )
test_equal( "after a map", 5, {"k" => 5}["k"] )
integer one = 1
test_equal( "after a text with values", "b1", $"ab{one}"[2..] )
sequence s = {1, 2, 3, 4, 5}
test_equal( "calls in subscripts", {2, 3}, {s[numbers( 2 )[1]], s[length( numbers()[2] )]} )
test_equal( "$ is the innermost list", 3, s[length( "abc"[1..$] )] )
test_equal( "of a routine that comes later", {3, 4}, {later( 3 )[1], later( 3 )[$]} )
function later( integer x )
	return {x, x + 1}
end function

test_equal( "s[i..]", {{3, 4, 5}, {5}, {}}, {s[3..], s[5..], s[6..]} )
test_equal( "s[..i]", {{1, 2}, {}}, {s[..2], s[..0]} )
test_equal( "s[..]", s, s[..] )
test_equal( "a slice of a slice", {3, 4}, s[2..4][2..] )
s[4..] = 0
test_equal( "s[i..] = x", {1, 2, 3, 0, 0}, s )
s[..2] = {8, 9}
test_equal( "s[..i] = x", {8, 9, 3, 0, 0}, s )
s[4..] += 1
test_equal( "s[i..] += x", {8, 9, 3, 1, 1}, s )
sequence g = {{1, 2, 3}, {4, 5, 6}}
g[2][2..] = 0
g[1][..1] = 7
g[$][$] += 5
test_equal( "in a list in a list", {{7, 2, 3}, {4, 0, 5}}, g )

test_report()

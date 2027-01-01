-- a % b is remainder(a, b), and %= goes with it
include std/unittest.e

integer seven = 7, three = 3
test_equal( "integers", 1, seven % three )
test_equal( "no spaces", 1, seven%three )
test_equal( "constants", 1, 7 % 3 )
test_equal( "the sign of the first one", -1, -7 % 3 )
test_equal( "the sign of the first one 2", 1, 7 % -3 )
test_equal( "fractions", 1.5, 5.5 % 2 )
test_equal( "on lists", {1, 2, 0}, {1, 2, 3} % 3 )
test_equal( "lists on both sides", {1, 0}, {7, 8} % {3, 2} )

-- as * and /: before + and -, and from left to right
test_equal( "before +", 11, 10 + seven % three )
test_equal( "after *", 2, 2 * seven % three * 2 - 2 )
test_equal( "left to right", 2, 20 % 6 % 4 )
test_equal( "before comparisons", 1, seven % 2 = 1 )

integer n = 17
n %= 10
test_equal( "%=", 7, n )
atom a = 7.5
a %= 2
test_equal( "%= on an atom", 1.5, a )
sequence s = {{10, 11}, {12, 13}}
s[2][1] %= 5
test_equal( "%= on an element", {{10, 11}, {2, 13}}, s )
s[1] %= 3
test_equal( "%= on a list in a list", {{1, 2}, {2, 13}}, s )
s = {10, 11, 12, 13}
s[2..3] %= 4
test_equal( "%= on a slice", {10, 3, 0, 13}, s )
map m = {"a" => 9}
m["a"] %= 5
test_equal( "%= on a value of a map", 4, m["a"] )
record clock
	integer minute = 0
end record
clock c = clock( minute => 59 )
c.minute = (c.minute + 1) % 60
test_equal( "a field", 0, c.minute )
c.minute += 75
c.minute %= 60
test_equal( "%= on a field", 15, c.minute )

function even( integer x, integer step = 10 % 4 )
	return x % step = 0
end function
test_equal( "in a routine, and as a default value", {1, 0}, {even( 4 ), even( 5 )} )

integer count = 0
for i = 1 to 100 do
	if i % 15 = 0 then
		count += 1
	end if
end for
test_equal( "in a loop", 6, count )

-- in a text % starts a format, as before
test_equal( "a format", "3.14", $"{3.14159 %.2f}" )
test_equal( "a format after an expression", "1.50", $"{a %.2f}" )
test_equal( "in braces or a list within a value it is a remainder", "{1,2}", $"{ {7 % 3, 2} }" )
test_equal( "a plain text", "100%", sprintf( "%d%%", 100 ) )

-- a big number, past what fits in an integer of 32 bits
atom big = power( 2, 52 ) + 1
test_equal( "a big number", remainder( big, 1000 ), big % 1000 )

test_report()

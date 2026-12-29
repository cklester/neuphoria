-- a == b, and what and/or skip
include std/unittest.e

test_equal( "== of numbers", {1, 0, 1}, {1 == 1, 1 == 2, 2 == 2.0} )
test_equal( "== of texts", {1, 0, 0, 1}, {"abc" == "abc", "abc" == "abd", "doggo" == "cat", "" == {}} )
test_equal( "== of lists in lists", 1, {1, {2, "x"}} == {1, {2.0, "x"}} )
test_equal( "== of a number and a text", 0, 'a' == "a" )
test_equal( "== of maps", {1, 0}, {{"a" => 1} == {"a" => 1}, {"a" => 1} == {"a" => 2}} )
test_equal( "== comes after + and &", {1, 1}, {2 + 3 == 5, "a" & "b" == "ab"} )
test_equal( "not and ==", 1, not ("a" == "b") )
sequence word = "cat"
integer found = 0
if word == "cat" and not (word == "doggo") then
	found = 1
end if
test_equal( "== in a condition", 1, found )
while word == "cat" do
	word = "dog"
end while
test_equal( "== in a loop", "dog", word )

sequence seen = {}
function see( object x )
	seen = append( seen, x )
	return x
end function

function both( object a, object b )
	return a and see( b )
end function

function either( object a, object b )
	return a or see( b )
end function

test_equal( "and", {0, 0, 1, 0}, {both( 0, 1 ), both( 0.0, 2 ), both( 5, 3 ), both( 0.5, 0 )} )
test_equal( "and skips the right side after 0", {3, 0}, seen )
seen = {}
test_equal( "or", {1, 1, 1, 0}, {either( 1, 1 ), either( 0.5, 2 ), either( 0, 3 ), either( 0, 0 )} )
test_equal( "or skips the right side after another number", {3, 0}, seen )
seen = {}
test_equal( "and with a list on the left", {0, 1}, both( {0, 1}, 5 ) )
test_equal( "or with a list on the left", {0, 1}, either( {0, 1}, 0 ) )
test_equal( "with a list on the right", {0, 1}, both( 1, {0, 3} ) )
test_equal( "a list on the left skips nothing", {5, 0, {0, 3}}, seen )

sequence empty = {}
integer ok = length( empty ) and empty[1] = 2
test_equal( "a guard in an assignment", 0, ok )
ok = length( empty ) = 0 or empty[1]
test_equal( "a guard with or", 1, ok )
function first_is( sequence s, object x )
	return length( s ) > 0 and s[1] == x
end function
test_equal( "a guard in a return", {0, 1}, {first_is( {}, 1 ), first_is( {"a"}, "a" )} )
test_equal( "a guard in an argument", {0, 7}, {length( empty ) and empty[1], 7} )
test_equal( "a row of them, from left to right", {1, 0, 1, 0}, {0 or 0 or 7, 1 and 2 and 0, 0 and 1 or 1, 1 or 1 and 0} )
atom half = 0.5
test_equal( "with fractions", {0, 1, 1}, {half * 0 and 1, half - 0.5 or half, not (half and 0)} )

-- small enough to be copied into the place that calls them
function either_of( object a, object b )
	return a or b
end function
function three( object a, object b, object c )
	return a and b or c
end function
function kept( object a, object b )
	object z = a and b
	return z or a
end function
test_equal( "or in a small function", {1, 1, 1, {1, 1}, 0},
	{either_of( 0, 1 ), either_of( 1, 0 ), either_of( 0.5, {1, 2} ), either_of( {0, 1}, {1, 1} ), either_of( 0, 0 )} )
test_equal( "both in a small function", {1, 0, 1, {0, 1}, {0, 1}},
	{three( 0, 1, 2 ), three( 1, 0, 0 ), three( 1, 2, "x" ), three( 0, 2, {0, 2} ), three( {0, 1}, {1, 1}, 0 )} )
test_equal( "a result that is used again", {0, {1, 1}, {1, 0}}, {kept( 0, 1 ), kept( 1, {0, 1} ), kept( {1, 0}, 2 )} )
object result = either_of( 0, {1, 2} )
result = either_of( 3, "abc" )
test_equal( "into a variable that has a list", 1, result )

-- in conditions, where a fraction on the left is a temp that has to be let go
sequence passed = {}
for i = 1 to 4 do
	integer k = 0
	if (i * half) and i > 2 then
		k += 1
	end if
	if (half * i - 1) or i = 2 then
		k += 2
	end if
	if (half * i - 1) and (half * i - 1.5) and i then
		k += 4
	end if
	if ((half * i - 1) or (half * i - 1.5)) and (half * i - 2 or i = 3) then
		k += 8
	end if
	passed &= k
end for
test_equal( "fractions in conditions", {14, 10, 11, 7}, passed )

test_report()

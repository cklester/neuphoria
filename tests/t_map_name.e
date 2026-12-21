-- "map" is the name of a type, but programs may still use it for things of their own
include std/unittest.e

for map = 1 to 2 do
	test_equal( "a loop variable at the top level", integer( map ), 1 )
end for
test_true( "and then the type again", map( { 1 => 2 } ) )

function parameter( integer map )
	return map * 2
end function
test_equal( "a parameter", 8, parameter( 4 ) )

function local()
	integer map = 5
	for i = 1 to 2 do
		map += i
	end for
	return map
end function
test_equal( "a local variable", 8, local() )

function counted()
	integer n = 0
	for map = 1 to 3 do
		n += map
	end for
	return n
end function
test_equal( "a loop variable", 6, counted() )

function map( sequence s, integer f )
	return s & f
end function
test_equal( "a function", { 1, 2 }, map( { 1 }, 2 ) )
test_true( "eu:map is still the type", eu:map( {=>} ) )

test_report()

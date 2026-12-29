-- A list or map that is given to a routine is a value: what the routine does to its
-- parameter does not change the variable of the caller. These routines are small enough
-- for their code to be put in the place of the call.
include std/unittest.e

sequence q = {{1, 2}, 3, {4, {5, 6}}}
constant Q = q
map m = {"in" => {"x" => 1, "y" => 2}, "n" => 1}
constant M = m

function set_1( sequence s, object x )
	s[1] = x
	return s
end function
function add_1( sequence s, object x )
	s[2] += x
	return s
end function
function set_2( sequence s, object x )
	s[1][2] = x
	return s
end function
function add_2( sequence s, object x )
	s[1][2] += x
	return s
end function
function set_3( sequence s, object x )
	s[3][2][1] = x
	return s
end function
function set_slice( sequence s, object x )
	s[1][1..2] = x
	return s
end function
function join_2( sequence s, object x )
	s[1] &= x
	return s
end function
function set_map( map s, object x )
	s["in"]["x"] = x
	return s
end function
function add_map( map s, object x )
	s["in"]["x"] += x
	return s
end function
function set_self( sequence s )
	s[1][1] = s
	return length( s )
end function

test_equal( "x[i] = y", {9, 3, Q[3]}, set_1( q, 9 ) )
test_equal( "x[i] += y", {{1, 2}, 12, Q[3]}, add_1( q, 9 ) )
test_equal( "x[i][j] = y", {{1, 9}, 3, Q[3]}, set_2( q, 9 ) )
test_equal( "x[i][j] += y", {{1, 11}, 3, Q[3]}, add_2( q, 9 ) )
test_equal( "x[i][j][k] = y", {{1, 2}, 3, {4, {9, 6}}}, set_3( q, 9 ) )
test_equal( "x[i][j..k] = y", {{9, 9}, 3, Q[3]}, set_slice( q, 9 ) )
test_equal( "x[i] &= y", {{1, 2, 9}, 3, Q[3]}, join_2( q, 9 ) )
test_equal( "x[i][j] = x", 3, set_self( q ) )
test_equal( "the list is as it was", Q, q )
test_equal( "a map in a map", {"in" => {"x" => 9, "y" => 2}, "n" => 1}, set_map( m, 9 ) )
test_equal( "a map in a map, +=", {"in" => {"x" => 10, "y" => 2}, "n" => 1}, add_map( m, 9 ) )
test_equal( "the map is as it was", M, m )

-- What comes out of a list that a call gives must not go away with that list.
without inline
function fresh( atom x )
	return {{x, repeat( x, 3 )}, {x + .5, {x + .25}}, x * 1.5, {"in" => {"x" => {x}}}}
end function
with inline
function noise()
	return {repeat( 77, 3 ), {78.5}, {{79}}}
end function
for i = 1 to 3 do
	test_equal( "one", {i, i & i & i}, fresh( i )[1] )
	test_equal( "two", repeat( i, 3 ), fresh( i )[1][2] )
	test_equal( "three", i, fresh( i )[1][2][3] )
	test_equal( "not whole", i + .25, fresh( i )[2][2][1] )
	test_equal( "in a sum", i * 1.5 + i + .5, fresh( i )[3] + fresh( i )[2][1] )
	test_equal( "in a map", {i}, fresh( i )[4]["in"]["x"] )
	test_equal( "several at once", {repeat( i, 3 ), repeat( 77, 3 ), i + .25}, {fresh( i )[1][2], noise()[1], fresh( i )[2][2][1]} )
end for
object kept = fresh( 4 )[1][2], other = fresh( 5 )[2][2]
kept[1] = 0
test_equal( "kept", {{0, 4, 4}, {5.25}}, {kept, other} )
test_equal( "a list as it is written", 3, {1, {2, 3}}[2][2] )

test_report()

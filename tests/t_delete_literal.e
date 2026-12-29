-- delete_routine() with a value that is written in the program, or that a variable has:
-- it makes a copy if something else holds the value, which has to stay as it is.
include std/unittest.e

integer cleaned = 0
procedure clean( object x )
	cleaned += 1
end procedure
constant id = routine_id( "clean" )

procedure literals( integer i )
	sequence list = {1, 2}
	list[1] = delete_routine( {1}, id )
	list[2] = delete_routine( 1.5, id )
	map m = {"v" => 1, "w" => 0}
	m["v"] = delete_routine( {1}, id )
	m.w = delete_routine( {"a" => 1}, id )
	object text = delete_routine( "abc", id )
	if not equal( {list, m, text}, {{{1}, 1.5}, {"v" => {1}, "w" => {"a" => 1}}, "abc"} ) then
		cleaned += 1000000
	end if
end procedure

-- what is freed too early would be used again by these
sequence others = {}
function wrong_others()
	integer wrong = 0
	for i = 1 to length( others ) do
		wrong += not equal( others[i], {i, i / 7, "x"} )
	end for
	return wrong
end function

for i = 1 to 3000 do
	literals( i )
	others = append( others, {i, i / 7, "x"} )
end for
test_equal( "literals", {15000, 0}, {cleaned, wrong_others()} )

sequence kept = {}
constant NAME = "constant", WIDE = "\u20ac uro"
procedure variables( integer i )
	sequence s = "abc" & i, t = {i}, u = {i / 3, "in a list"}
	map m = {"a" => i}
	atom n = i + 0.5
	kept = {s, t, m, n, u}
	object a = delete_routine( s, id ), b = delete_routine( t, id ), c = delete_routine( NAME, id ),
		d = delete_routine( m, id ), e = delete_routine( n, id ), f = delete_routine( WIDE, id ),
		g = delete_routine( u[2], id ), h = delete_routine( i, id )
	if not equal( {a, b, c, d, e, f, g, h}, {s, t, NAME, m, n, WIDE, u[2], i} )
	or not equal( kept, {"abc" & i, {i}, {"a" => i}, i + 0.5, {i / 3, "in a list"}} ) then
		cleaned += 1000000
	end if
	s = delete_routine( s, id )
	t = delete_routine( delete_routine( t, id ), id )
	n = delete_routine( n, id )
end procedure
cleaned = 0
for i = 1 to 3000 do
	variables( i )
end for
test_equal( "variables", {36000, 0, {"abc" & 3000, {3000}, {"a" => 3000}, 3000.5, {1000, "in a list"}}, "constant", "\u20ac uro"},
	{cleaned, wrong_others(), kept, NAME, WIDE} )

test_report()

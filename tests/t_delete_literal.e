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

ifdef EUI then
	-- (in a translated program, delete_routine() does not copy the value of a variable yet)
	sequence kept = {}
	constant NAME = "constant"
	procedure variables( integer i )
		sequence s = "abc" & i, t = {i}
		kept = {s, t}
		object a = delete_routine( s, id ), b = delete_routine( t, id ), c = delete_routine( NAME, id )
		if not equal( {a, b, c, s, t}, {"abc" & i, {i}, "constant", kept[1], kept[2]} ) then
			cleaned += 1000000
		end if
	end procedure
	cleaned = 0
	for i = 1 to 3000 do
		variables( i )
	end for
	test_equal( "variables", {9000, 0, {"abc" & 3000, {3000}}, "constant"}, {cleaned, wrong_others(), kept, NAME} )
end ifdef

test_report()

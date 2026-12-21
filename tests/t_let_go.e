-- Values must go away when nothing refers to them any more. Each one here has a
-- clean-up routine, which tells when it does. Translated programs used to keep some.
include std/unittest.e
include std/eumem.e
include std/map.e
include std/math.e

integer cleaned = 0
integer last = 0
procedure clean( object x )
	cleaned += 1
	if sequence( x ) then
		if integer( x[1] ) then
			last = x[1]
		end if
	end if
end procedure
procedure clean_and_look( object x )
	cleaned += length( x ) > 0
end procedure
constant
	CLEAN = routine_id( "clean" ),
	LOOK = routine_id( "clean_and_look" )

function thing( integer i )
	return delete_routine( { i, i }, CLEAN )
end function

-- eu.ex keeps the last value a little longer, so one may be missing, or be left
-- from the test before. (The translator does not know that the clean-up routines
-- change this variable: read it in a routine.)
procedure check( sequence what, integer expected )
	if abs( cleaned - expected ) <= 1 then
		test_pass( what )
	else
		test_equal( what, expected, cleaned )
	end if
	cleaned = 0
end procedure

function same( object x )
	return x
end function

function last_cleaned()
	return last
end function

-- too long to be inlined
integer n = 0
procedure ignore( object x )
	for i = 1 to 2 do n += i end for
	for i = 1 to 2 do n += i end for
	for i = 1 to 2 do n += i end for
end procedure
function count( object x )
	for i = 1 to 2 do n += i end for
	for i = 1 to 2 do n += i end for
	return length( x )
end function

procedure overwrite()
	object c = 0
	for i = 1 to 10 do
		c = delete_routine( i, CLEAN )
	end for
end procedure
overwrite()
check( "integers with a clean-up routine, overwritten", 10 )

procedure unused()
	for i = 1 to 10 do
		ignore( thing( i ) )
		call_proc( routine_id( "ignore" ), { thing( i ) } )
	end for
end procedure
unused()
check( "passed to a routine that does not use it", 20 )

procedure inlined()
	for i = 1 to 10 do
		n += count( same( thing( i ) ) )
		if count( same( thing( i ) ) ) = 2 then
			object x = same( same( thing( i ) ) )
			n += count( x )
		end if
	end for
end procedure
inlined()
check( "returned by an inlined function", 30 )

function inlined_and_returned( integer i )
	if i > 5 then
		return same( thing( i ) )
	end if
	object x = thing( i )
	return { count( same( x ) ), same( x ) }
end function
last = 0
for i = 1 to 10 do
	object x = inlined_and_returned( i )
	test_not_equal( sprintf( "not too early %d", i ), i, last_cleaned() )
	x = 0
end for
check( "returned from inside other code", 10 )

procedure inside( integer look )
	for i = 1 to 10 do
		object x = { thing( i ) }
		if look then
			x = delete_routine( x, LOOK )
		else
			x = delete_routine( x, CLEAN )
		end if
		x = 0
	end for
end procedure
inside( 0 )
check( "inside something with a clean-up routine", 20 )
inside( 1 )
check( "and the routine looks at it", 20 )

procedure nested_maps()
	for i = 1 to 100 do
		map:map m = map:new()
		map:nested_put( m, { "a", "b", "c" }, thing( i ) )
	end for
end procedure
nested_maps()
check( "maps in maps", 100 )
test_true( "their places are used again", length( eumem:ram_space ) < 10 )

test_report()

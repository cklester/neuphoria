-- std/map.e keeps its entries in built-in maps. source/bootstrap/std/map.e is
-- the std/map.e of before that: here both do the same random work.
include std/unittest.e
include std/map.e as new
include ../source/bootstrap/std/map.e as old
include std/sort.e

atom seed = 987654
function next( integer n )
	seed = remainder( seed * 16807, 2147483647 )
	return remainder( seed, n ) + 1
end function

function key( integer k )
	switch remainder( k, 5 ) do
		case 0 then return k
		case 1 then return sprintf( "key%d", k )
		case 2 then return { k, { k + 0.25 }, "abc" }
		case 3 then return repeat( 'a', k )
		case else return k + 0.5
	end switch
end function

constant OPS = { new:PUT, new:PUT, new:ADD, new:SUBTRACT, new:MULTIPLY, new:DIVIDE, new:APPEND, new:CONCAT, new:LEAVE }

sequence ranges = { 5, 60, 900 }
for r = 1 to length( ranges ) do
	new:map n = new:new(), n_copy = new:new()
	old:map o = old:new(), o_copy = old:new()
	integer wrong = 0, n_same, o_same
	for i = 1 to 20000 do
		object k = key( next( ranges[r] ) )
		integer op = OPS[next( length( OPS ) )]
		object val = next( 9 )
		if next( 4 ) = 1 then
			val = { val, 1 }
		end if
		object now = old:get( o, k, 0 )
		if next( 100 ) < 30 then
			new:remove( n, k )
			old:remove( o, k )
		else
			-- leave out what is an error in both, or grows without end
			if op = new:MULTIPLY or op = new:DIVIDE then
				if not old:has( o, k ) then
					op = new:PUT
				end if
			end if
			if op != new:PUT and op != new:LEAVE then
				if sequence( now ) then
					if op != new:APPEND and op != new:CONCAT then
						val = 3
					end if
					if length( now ) > 20 then
						op = new:PUT
					end if
				elsif op = new:APPEND then
					op = new:CONCAT
				end if
			end if
			new:put( n, k, val, op )
			old:put( o, k, val, op )
		end if
		wrong += not equal( new:get( n, k, "none" ), old:get( o, k, "none" ) )
		k = key( next( ranges[r] ) )
		wrong += new:has( n, k ) != old:has( o, k )
		wrong += new:size( n ) != old:size( o )
		if remainder( i, 500 ) = 0 then
			wrong += not equal( new:pairs( n, 1 ), old:pairs( o, 1 ) )
			wrong += not equal( new:keys( n, 1 ), old:keys( o, 1 ) )
			wrong += not equal( sort( new:values( n ) ), sort( old:values( o ) ) )
			-- the copies of last time have not changed
			wrong += not equal( new:pairs( n_copy, 1 ), old:pairs( o_copy, 1 ) )
			n_same = new:compare( n, n_copy )
			o_same = old:compare( o, o_copy )
			wrong += n_same != o_same
			n_copy = new:copy( n )
			o_copy = old:copy( o )
			wrong += new:compare( n, n_copy ) != 1 or new:compare( n, n ) != 0
		end if
		if remainder( i, 7000 ) = 0 then
			new:clear( n )
			old:clear( o )
		end if
	end for
	test_equal( sprintf( "the same results with %d keys", ranges[r] ), 0, wrong )
end for

-- A handle is a reference
new:map a = new:new(), b = a
new:put( a, "x", 1 )
test_equal( "two variables, one map", 1, new:get( b, "x" ) )
b = new:copy( a )
new:put( b, "x", 2 )
test_equal( "but a copy is separate", { 1, 2 }, { new:get( a, "x" ), new:get( b, "x" ) } )
test_equal( "keys are in the order added", { "x", 3, 1, 2 }, new:keys( new:new_from_kvpairs( { { "x", 0 }, { 3, 0 }, { 1, 0 }, { 2, 0 } } ) ) )

-- Clean-up routines that use maps, including the one being changed
integer cleaned = 0
new:map busy = new:new()
procedure clean( object x )
	cleaned += 1
	new:put( busy, sprintf( "cleaned%d", cleaned ), cleaned )
	new:map more = new:new()
	new:put( more, 1, 1 )
	for i = 1 to 50 do
		new:put( busy, { i, cleaned }, new:copy( more ) )
	end for
end procedure
constant clean_id = routine_id( "clean" )
for i = 1 to 40 do
	new:put( busy, i, delete_routine( { i }, clean_id ) )
end for
for i = 1 to 40 do
	switch remainder( i, 4 ) do
		case 0 then new:remove( busy, i )
		case 1 then new:put( busy, i, 0 )
		case 2 then new:put( busy, i, 5, new:APPEND )
		case else new:put( busy, i, "gone" )
	end switch
end for
integer found = 0
for i = 1 to cleaned do
	found += new:get( busy, sprintf( "cleaned%d", i ) ) = i
	found += new:get( new:get( busy, { 50, i } ), 1 ) = 1
end for
test_equal( "clean-up while the map is changed", { 1, 1 }, { cleaned >= 30, found = 2 * cleaned } )

test_report()

-- The runtime's map engine (source/be_map.c), by itself and against std/map.
include std/unittest.e
include std/map.e
include std/sort.e

constant M_MAP_ENGINE = 114
enum NEW, SHARE, RELEASE, GET, HAS, PUT, REMOVE, SIZE, KEYS, VALUES, PAIRS, EQUAL, CHECK
constant MISSING = -1

function engine( integer operation, atom m, object a = 0, object b = 0 )
	return machine_func( M_MAP_ENGINE, { operation, m, a, b } )
end function

-- Order, updates and removal, through sizes with and without an index
sequence sizes = { 0, 1, 4, 5, 8, 9, 10, 11, 100, 3000 }
for s = 1 to length( sizes ) do
	integer n = sizes[s]
	atom m = engine( NEW, 0 )
	sequence keys = {}, values = {}
	for i = 1 to n do
		object k = i * 7
		if remainder( i, 2 ) then
			k = sprintf( "key%d", i )
		end if
		m = engine( PUT, m, k, i )
		keys = append( keys, k )
		values &= i
	end for
	test_equal( sprintf( "%d entries: check", n ), 0, engine( CHECK, m ) )
	test_equal( sprintf( "%d entries: size", n ), n, engine( SIZE, m ) )
	test_equal( sprintf( "%d entries: keys are in the order added", n ), keys, engine( KEYS, m ) )
	for i = 1 to n by 3 do
		m = engine( PUT, m, keys[i], { i } )
		values[i] = { i }
	end for
	test_equal( sprintf( "%d entries: updates keep the order", n ), keys, engine( KEYS, m ) )
	test_equal( sprintf( "%d entries: values", n ), values, engine( VALUES, m ) )
	integer wrong = 0
	for i = 1 to n do
		wrong += not equal( values[i], engine( GET, m, keys[i], MISSING ) )
		wrong += engine( HAS, m, -i )
	end for
	-- from the front, as a queue is emptied
	for i = 1 to n do
		m = engine( REMOVE, m, keys[i] )
		wrong += engine( HAS, m, keys[i] )
		if n < 200 then
			wrong += engine( CHECK, m ) != 0
			wrong += not equal( keys[i + 1 .. $], engine( KEYS, m ) )
		end if
	end for
	test_equal( sprintf( "%d entries: get, has and remove", n ), 0, wrong )
	test_equal( sprintf( "%d entries: empty at the end", n ), { 0, 0, {} },
		{ engine( CHECK, m ), engine( SIZE, m ), engine( PAIRS, m ) } )
	engine( RELEASE, m )
end for

-- Which keys are the same, in small and in indexed maps
for extra = 0 to 20 by 20 do
	atom m = engine( NEW, 0 )
	for i = 1 to extra do
		m = engine( PUT, m, { i }, 0 )
	end for
	sequence where = sprintf( " (%d others)", extra )
	atom one = 0.5
	one *= 2
	atom big = power( 2, 70 )
	m = engine( PUT, m, 1, "int" )
	m = engine( PUT, m, 1.5, "fraction" )
	m = engine( PUT, m, big, "big" )
	m = engine( PUT, m, "", "empty" )
	m = engine( PUT, m, { 1, 2.5, { "x", {} } }, "nested" )
	test_equal( "1.0 is 1" & where, "int", engine( GET, m, one ) )
	test_equal( "a fraction" & where, "fraction", engine( GET, m, 3 / 2 ) )
	test_equal( "a number too big for an integer" & where, "big", engine( GET, m, power( 2, 69 ) * 2 ) )
	test_equal( "the empty sequence" & where, "empty", engine( GET, m, {} ) )
	test_equal( "a nested key holding 1.0" & where, "nested",
		engine( GET, m, { one, 5 / 2, { "x", "" } } ) )
	test_equal( "{1} is not 1, nor is 2 or -1" & where, { extra > 0, 0, 0, 0 },
		{ engine( HAS, m, { 1 } ), engine( HAS, m, 2 ), engine( HAS, m, -1 ), engine( HAS, m, { 1, 2.5 } ) } )
	atom inf = 1e308 * 10
	atom nan = inf - inf
	m = engine( PUT, m, inf, "inf" )
	m = engine( PUT, m, nan, "nan" )
	m = engine( PUT, m, -nan, "nan again" )
	test_equal( "infinity" & where, "inf", engine( GET, m, inf ) )
	test_equal( "minus infinity" & where, MISSING, engine( GET, m, -inf, MISSING ) )
	test_equal( "every NaN is one key" & where, "nan again", engine( GET, m, nan ) )
	test_equal( "and the map is sound" & where, { 0, extra + 7 }, { engine( CHECK, m ), engine( SIZE, m ) } )
	engine( RELEASE, m )
end for

-- Changing one of two references leaves the other as it was
for n = 5 to 50 by 45 do
	atom a = engine( NEW, 0 )
	for i = 1 to n do
		a = engine( PUT, a, i, i )
	end for
	atom b = engine( SHARE, a )
	b = engine( REMOVE, b, "absent" )
	test_true( "removing nothing copies nothing", a = b )
	b = engine( PUT, b, 1, "changed" )
	test_false( "a shared map is copied when changed", a = b )
	b = engine( PUT, b, "new", 0 )
	b = engine( REMOVE, b, 2 )
	test_equal( "the original is unchanged", { n, 1, 2, MISSING },
		{ engine( SIZE, a ), engine( GET, a, 1 ), engine( GET, a, 2 ), engine( GET, a, "new", MISSING ) } )
	test_equal( "the copy has the changes", { n, "changed", MISSING, 0 },
		{ engine( SIZE, b ), engine( GET, b, 1 ), engine( GET, b, 2, MISSING ), engine( GET, b, "new", MISSING ) } )
	test_equal( "both are sound", { 0, 0 }, { engine( CHECK, a ), engine( CHECK, b ) } )
	test_false( "and not equal", engine( EQUAL, a, b ) )
	atom c = engine( SHARE, b )
	b = engine( REMOVE, b, 3 )
	test_equal( "removing from a shared map too", { 3, MISSING },
		{ engine( GET, c, 3 ), engine( GET, b, 3, MISSING ) } )
	engine( RELEASE, a ) engine( RELEASE, b ) engine( RELEASE, c )
end for

-- Equal maps, whatever the order
atom x = engine( NEW, 0 ), y = engine( NEW, 100 )
for i = 1 to 30 do
	x = engine( PUT, x, i, { i } )
	y = engine( PUT, y, 31 - i, { 31 - i } )
end for
test_true( "equal in another order", engine( EQUAL, x, y ) )
y = engine( PUT, y, 7, { 7, 7 } )
test_false( "one value differs", engine( EQUAL, x, y ) )
engine( RELEASE, x ) engine( RELEASE, y )

-- Every reference is given back, once: count the clean-ups of values and keys.
integer cleaned = 0
procedure clean( object o )
	cleaned += 1
end procedure
constant clean_id = routine_id( "clean" )
procedure references()
	atom m = engine( NEW, 0 )
	for i = 1 to 100 do
		m = engine( PUT, m, delete_routine( sprintf( "k%d", i ), clean_id ), delete_routine( { i }, clean_id ) )
	end for
	test_equal( "nothing is cleaned while the map holds it", 0, cleaned )
	m = engine( PUT, m, "k1", 0 )
	test_equal( "replacing a value drops it", 1, cleaned )
	m = engine( REMOVE, m, "k2" )
	test_equal( "removing drops the key and the value", 3, cleaned )
	atom other = engine( SHARE, m )
	other = engine( PUT, other, "k3", 0 )
	other = engine( REMOVE, other, "k4" )
	test_equal( "but not while another map has them", 3, cleaned )
	engine( RELEASE, other )
	test_equal( "nor when the copy goes", 3, cleaned )
	m = engine( PUT, m, delete_routine( 5, clean_id ), 0 )
	test_equal( "a number with a clean-up is kept alive as a key", 3, cleaned )
	engine( RELEASE, m )
	test_equal( "all are cleaned at the end, once", 201, cleaned )
end procedure
references()

-- The same random work on the engine and on std/map
atom seed = 4242
function next( integer n )
	seed = remainder( seed * 16807, 2147483647 )
	return remainder( seed, n ) + 1
end function
function key( integer k )
	switch remainder( k, 4 ) do
		case 0 then return k
		case 1 then return sprintf( "key%d", k )
		case 2 then return { k, { k + 0.25 }, "abc" }
		case else return k + 0.5
	end switch
end function
sequence ranges = { 6, 40, 3000 }
for r = 1 to length( ranges ) do
	map:map std = map:new()
	atom m = engine( NEW, 0 ), snapshot = engine( SHARE, m )
	sequence snapshot_pairs = {}
	integer wrong = 0
	for i = 1 to 60000 do
		object k = key( next( ranges[r] ) )
		-- grow for a while, then shrink, and so on
		if next( 100 ) <= 35 + 30 * remainder( floor( i / 6000 ), 2 ) then
			map:put( std, k, i )
			m = engine( PUT, m, k, i )
		else
			map:remove( std, k )
			m = engine( REMOVE, m, k )
		end if
		k = key( next( ranges[r] ) )
		wrong += map:get( std, k, MISSING ) != engine( GET, m, k, MISSING )
		wrong += map:size( std ) != engine( SIZE, m )
		if remainder( i, 1000 ) = 0 then
			wrong += engine( CHECK, m ) != 0
			wrong += not equal( sort( map:pairs( std ) ), sort( engine( PAIRS, m ) ) )
			wrong += not equal( snapshot_pairs, engine( PAIRS, snapshot ) )
			engine( RELEASE, snapshot )
			snapshot = engine( SHARE, m )
			snapshot_pairs = engine( PAIRS, m )
		end if
	end for
	test_equal( sprintf( "agrees with std/map on %d keys", ranges[r] ), 0, wrong )
	engine( RELEASE, m )
	engine( RELEASE, snapshot )
end for

test_report()

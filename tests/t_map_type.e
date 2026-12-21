-- The built-in map type: literals, subscripts and std/data.e
include std/unittest.e
include std/data.e
include std/sort.e
include std/text.e
include std/pretty.e
include std/serialize.e
include std/json.e
include ../source/bootstrap/std/map.e as old

constant M_MAP = 115, CHECK_STORAGE = 8
constant MISSING = -1

function sound( eu:map m )
	return machine_func( M_MAP, { CHECK_STORAGE, m } ) = 0
end function

-- Literals and types
object nothing = {=>}
eu:map player = { "name" => "Ann", "hp" => 100, $ }
constant PRICES = { "tea" => 2.5, 7 => { 1, 2 }, { 1 } => {=>} }
test_equal( "length", { 0, 2, 3 }, { length( nothing ), length( player ), length( PRICES ) } )
test_equal( "types of a map", { 1, 0, 0, 0, 4 },
	{ eu:map( player ), sequence( player ), atom( player ), integer( player ), object( player ) } )
test_equal( "map() of other things", { 0, 0, 0 }, { eu:map( 1 ), eu:map( 1.5 ), eu:map( "map" ) } )
test_equal( "elements of a literal", { 2.5, { 1, 2 }, {=>} }, { PRICES["tea"], PRICES[7], PRICES[{ 1 }] } )
test_equal( "the last of two equal keys counts", { 2, "b" }, { length( { 1 => "a", 2 => 0, 1 => "b" } ), data:get( { 1 => "a", 1 => "b" }, 1, 0 ) } )
integer calls = 0
function call_no()
	calls += 1
	return calls
end function
test_equal( "literals are evaluated from left to right", { { 1, 2 }, { 3, 4 } },
	data:pairs( { call_no() => call_no(), call_no() => call_no() } ) )

-- Maps are values
eu:map before = player
player["hp"] -= 10
player["level"] = 3
test_equal( "changing a copy leaves the original", { 100, 2, 90, 3 },
	{ before["hp"], length( before ), player["hp"], length( player ) } )
function damage( eu:map m, integer n )
	m["hp"] -= n
	return m
end function
test_equal( "a parameter is a copy", { 85, 90 }, { data:get( damage( player, 5 ), "hp", 0 ), player["hp"] } )
player = damage( player, 5 )
test_equal( "but its result can be assigned", 85, player["hp"] )
test_equal( "remove", { "name", "level" }, data:keys( remove( player, "hp" ) ) )
test_equal( "remove leaves the original", 85, player["hp"] )
player = remove( player, "hp" )
player = remove( player, "no such key" )
test_equal( "remove in place", { "name", "level" }, data:keys( player ) )

-- Nesting
object world = { "units" => { { "at" => { 1, 2 } }, { "at" => { 3, 4 } } }, "size" => { "x" => 5 } }
object old_world = world
world["units"][2]["at"][1] = 30
world["size"]["x"] *= 2
world["size"]["y"] = 7
test_equal( "nested assignment", { 30, 10, 7 }, { world["units"][2]["at"][1], world["size"]["x"], world["size"]["y"] } )
test_equal( "leaves the original", { 3, 5, 1 },
	{ old_world["units"][2]["at"][1], old_world["size"]["x"], length( old_world["size"] ) } )
test_equal( "a slice inside a map", { 4 }, world["units"][2]["at"][2..2] )
world["units"][1]["at"][1..2] = { 8, 9 }
test_equal( "assigning a slice inside a map", { 8, 9 }, world["units"][1]["at"] )
world["size"]["x"] &= 11
test_equal( "&= on an element", { 10, 11 }, world["size"]["x"] )
world["self"] = world
test_equal( "a map in itself is a copy", { 3, 2 }, { length( world ), length( world["self"] ) } )
world["self"]["self"] = world["self"]
test_equal( "one level down too", 2, length( world["self"]["self"] ) )
sequence units = repeat( { "hp" => 1 }, 3 )
units[2]["hp"] = 5
test_equal( "a map in a sequence", { 1, 5, 1 }, { units[1]["hp"], units[2]["hp"], units[3]["hp"] } )

-- Every way to say it, with a variable that has held a sequence too
object any = { 1, 2, 3 }
any[2] = 20
test_equal( "a sequence first", { 1, 20, 3 }, any )
any = { 1 => "a", 2 => "b" }
any[2] = 20
any[1] &= "c"
test_equal( "then a map", { "ac", 20, 2 }, { any[1], any[2], length( any ) } )
for i = 1 to 3 do
	any[i * 1.5] = i
end for
test_equal( "then more keys", { 1, 2, 3, 5 }, { any[1.5], any[3], any[4.5], length( any ) } )
any = remove( any, 3 )
test_false( "removed", data:has( any, 3 ) )
any = remove( { 1, 2, 3 }, 2 )
test_equal( "a sequence again", { 1, 3 }, any )

-- Whole maps in other operations
test_true( "equal, whatever the order", equal( { 1 => 2, 3 => 4 }, { 3 => 4, 1 => 2 } ) )
test_false( "a value differs", equal( { 1 => 2 }, { 1 => 3 } ) )
test_false( "a map is not a sequence", equal( {=>}, {} ) )
test_equal( "compare", { 1, 1, -1, 0, -1 }, { compare( {=>}, 5 ), compare( {=>}, "abc" ), compare( { 1, {=>} }, { 1, { 1 => 1 } } ),
	compare( { 1 => {=>} }, { 1 => {=>} } ), compare( { 1 => 5 }, { 1 => 6 } ) } )
test_equal( "sorting", { 1, "a", {=>}, { 1 => 1 } }, sort( { { 1 => 1 }, {=>}, "a", 1 } ) )
test_equal( "find", { 2, 0, 3 }, { find( { 1 => 2 }, { 0, { 1 => 2 } } ), find( {=>}, { 0, {} } ), find( {=>}, { {=>}, 0, {=>} }, 2 ) } )
test_equal( "& takes a map for one element", { 3, 2, 2 },
	{ length( { 1, 2 } & { 1 => 1, 2 => 2 } ), length( { 1 => 1 } & 0 ), length( {=>} & {=>} ) } )
test_equal( "append, prepend and insert", { { {=>} }, { { 1 => 1 }, 5 }, { 1, { 1 => 1, 2 => 2 }, 2 } },
	{ append( {}, {=>} ), prepend( { 5 }, { 1 => 1 } ), insert( { 1, 2 }, { 1 => 1, 2 => 2 }, 2 ) } )
switch player do
	case 1 then test_fail( "switch" )
	case "a" then test_fail( "switch" )
	case else test_pass( "switch" )
end switch
test_equal( "sprintf %s of an element", "Ann 3", sprintf( "%s %d", { player["name"], player["level"] } ) )

-- std/data.e
test_equal( "has", { 1, 0 }, { data:has( PRICES, "tea" ), data:has( PRICES, "te" ) } )
test_equal( "get", { 2.5, "none", {=>} }, { data:get( PRICES, "tea", 0 ), data:get( PRICES, "te", "none" ), data:get( PRICES, { 1 }, 0 ) } )
test_equal( "keys", { "tea", 7, { 1 } }, data:keys( PRICES ) )
test_equal( "values", { 2.5, { 1, 2 }, {=>} }, data:values( PRICES ) )
test_equal( "pairs and back", PRICES, data:from_pairs( data:pairs( PRICES ) ) )
test_equal( "from no pairs", {=>}, data:from_pairs( {} ) )

-- Maps in the rest of the standard library
object nested = { 1 => { 2, "ab" }, "key" => { 0.1 => -5 }, "none" => {=>} }
test_equal( "sprint", "{1=>{2,{97,98}},{107}=>{0.1=>-5},{110}=>{=>}}",
	sprint( { 1 => { 2, "ab" }, "k" => { 0.1 => -5 }, "n" => {=>} } ) )
test_equal( "pretty_sprint", "{\n  1 => {\n    2,\n    \"ab\"\n  },\n  \"key\" => {0.1 => -5},\n  \"none\" => {=>}\n}",
	pretty_sprint( nested, { 2 } ) )
sequence restored = deserialize( serialize( nested ) )
test_equal( "serialize", { nested, length( serialize( nested ) ) + 1 }, restored )
test_equal( "json_text", "{\"name\":\"Ann\",\"at\":{\"x\":1.5}}", json_text( { "name" => "Ann", "at" => { "x" => 1.5 } } ) )

-- Which keys are the same, in small and in indexed maps
for extra = 0 to 20 by 20 do
	eu:map m = {=>}
	for i = 1 to extra do
		m[{ i }] = 0
	end for
	sequence where = sprintf( " (%d others)", extra )
	atom one = 0.5
	one *= 2
	atom inf = 1e308 * 10
	atom nan = inf - inf
	m[1] = "int"
	m[1.5] = "fraction"
	m[power( 2, 70 )] = "big"
	m[""] = "empty"
	m[{ 1, 2.5, { "x", {} } }] = "nested"
	m[{ "a" => 1, "b" => one }] = "map"
	m[inf] = "inf"
	m[nan] = "nan"
	m[-nan] = "nan again"
	test_equal( "1.0 is 1" & where, "int", m[one] )
	test_equal( "a fraction" & where, "fraction", m[3 / 2] )
	test_equal( "a number too big for an integer" & where, "big", m[power( 2, 69 ) * 2] )
	test_equal( "the empty sequence" & where, "empty", m[{}] )
	test_equal( "a nested key holding 1.0" & where, "nested", m[{ one, 5 / 2, { "x", "" } }] )
	test_equal( "a map as a key" & where, "map", m[{ "b" => 1, "a" => 1 }] )
	test_equal( "infinity" & where, { "inf", 0 }, { m[inf], data:has( m, -inf ) } )
	test_equal( "every NaN is one key" & where, "nan again", m[nan] )
	test_equal( "{1} is not 1, nor is 2 or -1" & where, { extra > 0, 0, 0, 0 },
		{ data:has( m, { 1 } ), data:has( m, 2 ), data:has( m, -1 ), data:has( m, { 1, 2.5 } ) } )
	test_equal( "and the map is sound" & where, { 1, extra + 8 }, { sound( m ), length( m ) } )
end for

-- Order and emptying from the front, through sizes with and without an index
sequence sizes = { 0, 1, 4, 5, 8, 9, 10, 11, 100, 3000 }
for s = 1 to length( sizes ) do
	integer n = sizes[s], wrong = 0
	eu:map m = {=>}
	sequence list = {}
	for i = 1 to n do
		object k = i * 7
		if remainder( i, 2 ) then
			k = sprintf( "key%d", i )
		end if
		m[k] = i
		list = append( list, k )
	end for
	for i = 1 to n by 3 do
		m[list[i]] = { i }
	end for
	test_equal( sprintf( "%d entries: keys are in the order added", n ), list, data:keys( m ) )
	eu:map all = m
	for i = 1 to n do
		m = remove( m, list[i] )
		wrong += data:has( m, list[i] )
		if n < 200 then
			wrong += not sound( m )
			wrong += not equal( list[i + 1 .. $], data:keys( m ) )
		end if
	end for
	test_equal( sprintf( "%d entries: emptied", n ), { 0, {=>}, n, 1 }, { wrong, m, length( all ), sound( all ) } )
end for

-- Every reference is given back, once: count the clean-ups of values and keys.
integer cleaned = 0
procedure clean( object o )
	cleaned += 1
end procedure
constant clean_id = routine_id( "clean" )
procedure references()
	eu:map m = {=>}
	for i = 1 to 100 do
		m[delete_routine( sprintf( "k%d", i ), clean_id )] = delete_routine( { i }, clean_id )
	end for
	test_equal( "nothing is cleaned while the map holds it", 0, cleaned )
	m["k1"] = 0
	test_equal( "replacing a value drops it", 1, cleaned )
	m = remove( m, "k2" )
	test_equal( "removing drops the key and the value", 3, cleaned )
	eu:map other = m
	other["k3"] = 0
	other = remove( other, "k4" )
	test_equal( "but not while another map has them", 3, cleaned )
	other = {=>}
	test_equal( "nor when the copy goes", 3, cleaned )
	m = {=>}
	test_equal( "all are cleaned at the end, once", 200, cleaned )
	cleaned = 0
	m = delete_routine( { 1 => { 2 => 3 } }, clean_id )
	other = m
	m = {=>}
	test_equal( "a map with a clean-up, still in use", 0, cleaned )
	other = {=>}
	test_equal( "and no longer", 1, cleaned )
	m = delete_routine( { 1 => 2 }, clean_id )
	delete( m )
	test_equal( "delete()", 2, cleaned )
end procedure
references()

-- Deep nesting is freed without recursion
object deep = {=>}
for i = 1 to 300000 do
	deep = { 1 => deep }
end for
deep = 0
test_pass( "a very deep map is freed" )

-- The same random work on this type and on the old std/map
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
	old:map std = old:new()
	eu:map m = {=>}, snapshot = m
	sequence snapshot_pairs = {}
	integer wrong = 0
	for i = 1 to 60000 do
		object k = key( next( ranges[r] ) )
		-- grow for a while, then shrink, and so on
		if next( 100 ) <= 35 + 30 * remainder( floor( i / 6000 ), 2 ) then
			old:put( std, k, i )
			m[k] = i
		else
			old:remove( std, k )
			m = remove( m, k )
		end if
		k = key( next( ranges[r] ) )
		wrong += old:get( std, k, MISSING ) != data:get( m, k, MISSING )
		wrong += old:size( std ) != length( m )
		if remainder( i, 1000 ) = 0 then
			wrong += not sound( m )
			wrong += not equal( sort( old:pairs( std ) ), sort( data:pairs( m ) ) )
			wrong += not equal( snapshot_pairs, data:pairs( snapshot ) )
			snapshot = m
			snapshot_pairs = data:pairs( m )
		end if
	end for
	test_equal( sprintf( "agrees with the old std/map on %d keys", ranges[r] ), 0, wrong )
end for

-- Sequences are hashed and compared eight elements at a time. Equal keys must be found
-- whatever their length and however their elements are stored.
function long_keys()
	eu:map m = {=>}
	sequence keys = {}, fills = {'a', 65535, 65536, -1, 0, 1.5, {1}, "xy", 1e300}
	for n = 0 to 33 do
		for f = 1 to length( fills ) do
			-- all alike, then different in one place
			sequence key = repeat( fills[f], n )
			keys = append( keys, key )
			if n then
				key[1 + remainder( n * 7, n )] = 'z'
				keys = append( keys, key )
				key[$] = 70000
				keys = append( keys, key )
			end if
		end for
	end for
	for i = 1 to length( keys ) do
		m[keys[i]] = i
	end for
	for i = 1 to length( keys ) do
		sequence key = {}, was = keys[i]
		for j = 1 to length( was ) do
			object x = was[j]
			if integer( x ) then
				x = (x + 0.5) - 0.5 -- the same number, perhaps stored as a double
			end if
			key = append( key, x )
		end for
		if not data:has( m, key ) or not equal( keys[m[key]], was ) then
			return key
		end if
		if data:has( m, append( key, 'q' ) ) then
			return {"should not be there", key}
		end if
	end for
	return machine_func( M_MAP, {CHECK_STORAGE, m} )
end function
test_equal( "long sequences as keys", 0, long_keys() )

-- equal() only asks whether values are the same, compare() also which is first
neu:map inner = {"a" => {1, 2.5, "x"}, "b" => {}}, twin = {"b" => {}, "a" => {1, 2.5, "x"}}
object lists = {inner, {inner, "tail"}}, twins = {twin, {twin, "tail"}}
test_true("equal lists with maps", equal(lists, twins))
test_equal("compare agrees", 0, compare(lists, twins))
test_false("a longer list is different", equal(lists, append(twins, 1)))
twin["a"] = {1, 2.5, "y"}
test_false("one letter is different", equal(lists, {twin, {inner, "tail"}}))
test_true("whole numbers made from doubles", equal({1, {2}}, {0.5 * 2, {2.5 - 0.5}}))
test_equal("match finds a list with a map", 2, match({inner, 7}, {0, inner, 7}))

test_report()

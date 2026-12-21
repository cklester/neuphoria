-- How std/map finds its slots: lookups that miss must always end, and maps
-- whose keys keep changing must not slow down.
include std/unittest.e
include std/map.e
include std/sort.e

-- A map filled to the size it was created with used to have keys that were
-- never found to be missing: the search only reached half of the slots, then
-- used slot 0 when they were all taken.
integer wrong = 0
sequence caps = { 8, 10, 21, 42, 85 }
for c = 1 to length( caps ) do
	integer cap = caps[c]
	for trial = 1 to 600 do
		map:map m = map:new( cap )
		for i = 1 to cap do
			map:put( m, trial * 1000 + i, i )
		end for
		for i = 1 to cap do
			wrong += map:get( m, trial * 1000 + i, 0 ) != i
		end for
		for i = 100 to 140 do
			wrong += map:has( m, trial * 1000 + i )
		end for
		wrong += map:size( m ) != cap
	end for
end for
test_equal( "maps filled to their initial size find every key and no other", 0, wrong )

-- Add a key and remove the oldest, over and over. The slots of removed keys
-- were never freed, so in the end every search went through all of them.
-- 2000 searches should take about a millisecond; they took several seconds.
map:map q = map:new( 20000 )
for i = 1 to 10 do
	map:put( q, i, i )
end for
for i = 11 to 40000 do
	map:put( q, i, i )
	map:remove( q, i - 10 )
end for
atom t = time()
wrong = 0
for i = 1 to 2000 do
	wrong += map:has( q, -i )
end for
test_true( "searching stays fast after many removals", time() - t < 1 )
test_equal( "no removed key is found", 0, wrong )
test_equal( "the remaining keys are right",
	{ 39991, 39992, 39993, 39994, 39995, 39996, 39997, 39998, 39999, 40000 }, map:keys( q, 1 ) )
map:clear( q )
test_equal( "clear empties the map", {}, map:pairs( q ) )
map:put( q, "a", 1 )
test_equal( "a cleared map can be used again", { { "a", 1 } }, map:pairs( q ) )

-- Do the same random work on a map and on a plain sequence.
constant KEYS = 300, ABSENT = -1
atom seed = 12345
function next( integer n )
	seed = remainder( seed * 16807, 2147483647 )
	return remainder( seed, n ) + 1
end function
function key( integer k )
	switch remainder( k, 3 ) do
		case 0 then return k
		case 1 then return sprintf( "key%d", k )
		case else return k + 0.5
	end switch
end function

map:map m = map:new()
sequence model = repeat( ABSENT, KEYS )
integer live = 0
wrong = 0
for i = 1 to 60000 do
	integer k = next( KEYS )
	integer op = next( 100 )
	if op <= 40 then
		live += model[k] = ABSENT
		model[k] = i
		map:put( m, key( k ), i )
	elsif op <= 80 then
		live -= model[k] != ABSENT
		model[k] = ABSENT
		map:remove( m, key( k ) )
	elsif op <= 90 and model[k] != ABSENT then
		model[k] += 1
		map:put( m, key( k ), 1, map:ADD )
	elsif i > 30000 and op = 100 and next( 20 ) = 1 then
		map:rehash( m )
	end if
	wrong += map:get( m, key( k ), ABSENT ) != model[k]
	wrong += map:has( m, key( k ) ) != ( model[k] != ABSENT )
	wrong += map:size( m ) != live
end for
sequence expected = {}
for k = 1 to KEYS do
	if model[k] != ABSENT then
		expected = append( expected, { key( k ), model[k] } )
	end if
end for
test_equal( "a map agrees with a sequence after random changes", 0, wrong )
test_equal( "and holds the same pairs", sort( expected ), sort( map:pairs( m ) ) )

test_report()

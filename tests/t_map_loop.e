-- for key => value in map do
include std/unittest.e
include std/data.e

map letters = {"a" => 1, "b" => 2, "c" => 3, "d" => 4}

-- at the top level
sequence seen = {}
for k => v in letters do
	seen = append( seen, {k, v} )
end for
test_equal( "every entry, in order", data:pairs( letters ), seen )

-- the same names again, as in other loops
seen = {}
for k => v in {3 => 4, 1.5 => {}} do
	seen &= {k, v}
end for
test_equal( "a literal, the names again", {3, 4, 1.5, {}}, seen )

for k => v in {=>} do
	test_fail( "an empty map has no entries" )
end for

for in => out in {5 => 6} do
	test_equal( "in is just a name", {5, 6}, {in, out} )
end for

for i = 1 to 2 do
	integer sum = 0
	for k => v in letters do
		sum += v * i
	end for
	test_equal( sprintf( "in another loop %d", i ), 10 * i, sum )
end for

function pairs_of( map m )
	sequence s = {}
	for k => v in m do
		s = append( s, {k, v} )
	end for
	return s
end function
test_equal( "in a function", data:pairs( letters ), pairs_of( letters ) )
test_equal( "and again", {{1, 2}}, pairs_of( {1 => 2} ) )
test_equal( "and with nothing", {}, pairs_of( {=>} ) )

function steps()
	sequence s = {}
	for k => v in {1 => 10, 2 => 20, 3 => 30, 4 => 40, 5 => 50} do
		sequence local = {k}
		if k = 2 then
			continue
		elsif k = 4 then
			exit
		end if
		s = append( s, local & v )
	end for
	return s
end function
test_equal( "continue and exit", {{1, 10}, {3, 30}}, steps() )

function again()
	integer tries = 0
	sequence s = {}
	for k => v in {1 => 10, 2 => 20} do
		tries += 1
		s &= v + tries
		if tries < 3 then
			retry
		end if
	end for
	return s
end function
test_equal( "retry", {11, 12, 13, 24}, again() )

function find_value( map m, object x )
	for k => v in m do
		if equal( v, x ) then
			return k
		end if
	end for
	return "none"
end function
test_equal( "return from inside", "c", find_value( letters, 3 ) )
test_equal( "return after the end", "none", find_value( letters, 9 ) )
test_equal( "return a value from inside another", {"b", "none"},
	{find_value( {"a" => {1}, "b" => {2}}, {2} ), find_value( {=>}, 0 )} )

function nested( map outer )
	sequence s = {}
	for k => m in outer label "outer" do
		for k2 => v in m do
			if v = 0 then
				continue "outer"
			elsif v < 0 then
				exit "outer"
			end if
			s = append( s, {k, k2, v} )
		end for
		s = append( s, k )
	end for
	return s
end function
test_equal( "one in another, with labels", {{1, "x", 1}, {1, "y", 2}, 1, {2, "x", 3}, {3, "x", 4}},
	nested( {1 => {"x" => 1, "y" => 2}, 2 => {"x" => 3, "y" => 0, "z" => 5}, 3 => {"x" => 4, "y" => -1}, 4 => {"x" => 9}} ) )

function doubled( map m )
	for k => v in m do
		m[k] = v * 2
		m[{k}] = v
		if v = 1 then
			m = remove( m, "b" )
		end if
	end for
	return m
end function
test_equal( "the loop sees the map as it was",
	{"a" => 2, {"a"} => 1, "b" => 4, {"b"} => 2, "c" => 6, {"c"} => 3, "d" => 8, {"d"} => 4}, doubled( letters ) )
test_equal( "and the map given does not change", {1, 2, 3, 4}, data:values( letters ) )

function depth( object m )
	integer deepest = 0
	if not map( m ) then
		return 0
	end if
	for k => v in m do
		integer d = depth( v )
		if d > deepest then
			deepest = d
		end if
		if k != 0 then
			return -1
		end if
	end for
	return deepest + 1
end function
test_equal( "a function that calls itself", 4, depth( {0 => {0 => {0 => {0 => 1}}}} ) )

function gaps()
	map m = {=>}
	integer sum = 0
	for i = 1 to 1000 do
		m[i] = i
	end for
	for i = 1 to 1000 do
		if remainder( i, 3 ) then
			m = remove( m, i )
		end if
	end for
	for k => v in m do
		if k != v or remainder( k, 3 ) then
			return -1
		end if
		sum += v
	end for
	return sum
end function
test_equal( "a map with removed entries", 3 * 333 * 334 / 2, gaps() )

function grouped( sequence words )
	map groups = {=>}
	for i = 1 to length( words ) do
		sequence w = words[i]
		groups[length( w )] = append( data:get( groups, length( w ), {} ), w )
	end for
	sequence s = {}
	for size => group in groups do
		s = append( s, {size, length( group )} )
	end for
	return s
end function
test_equal( "group words by length", {{2, 3}, {3, 2}, {1, 1}}, grouped( {"to", "the", "a", "be", "of", "and"} ) )

-- the entries are let go when the loop ends, or is left
integer cleaned = 0
procedure clean( object x )
	cleaned += 1
end procedure
constant CLEAN = routine_id( "clean" )
function make( integer n )
	map m = {=>}
	for i = 1 to n do
		m[i] = delete_routine( {i}, CLEAN )
	end for
	return m
end function
function cleaned_so_far()
	return cleaned
end function
procedure leave( integer how )
	for k => v in make( 5 ) do
		if k = 3 then
			if how = 1 then
				exit
			elsif how = 2 then
				return
			end if
		end if
	end for
end procedure
for how = 1 to 3 do
	leave( how )
end for
make( 1 ) -- (eu.ex keeps the last result a little longer)
test_true( "nothing is kept", cleaned_so_far() >= 15 )

-- has() and get(), which have instructions of their own
function look( map m, object k )
	object v = 7
	v = data:get( m, k, v )
	integer there = data:has( m, k )
	if data:has( m, k ) and equal( data:get( m, k, "no" ), v ) then
		there += 10
	end if
	k = data:get( m, k, k )
	return {v, there, k, data:get( m, "no", {data:get( m, "b", 0 ), data:has( m, "b" )} )}
end function
test_equal( "get and has, a key", {1, 11, 1, {2, 1}}, look( letters, "a" ) )
test_equal( "get and has, no key", {7, 0, {"zz"}, {2, 1}}, look( letters, {"zz"} ) )
test_equal( "get and has, an integer key", {{5}, 11, {5}, {0, 0}}, look( {2 => {5}}, 2.0 ) )

-- room
map roomy = data:with_room( 1000 ), small = data:with_room( 0 )
test_equal( "an empty map with room", {=>}, roomy )
for i = 1 to 3000 do
	roomy[i] = i
	small[i] = i
end for
test_equal( "room makes no other difference", small, roomy )
test_equal( "its storage is sound", 0, machine_func( 115, {8, roomy} ) )
test_equal( "a size that makes no sense", {=>}, data:with_room( -5 ) )

-- a routine that calls itself through call_func() while it goes through a map
function walk( map m, integer depth )
	sequence found = {}
	for key => value in m do
		if depth then
			found = append( found, {key, call_func( routine_id("walk"), {m, depth - 1} ), value} )
		else
			found = append( found, {key, value} )
		end if
	end for
	return found
end function
test_equal( "a loop inside itself by call_func()",
	{{"a", {{"a", 1}, {"b", 2}}, 1}, {"b", {{"a", 1}, {"b", 2}}, 2}},
	call_func( routine_id("walk"), {{"a" => 1, "b" => 2}, 1} ) )

test_report()

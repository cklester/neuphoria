-- for element in list do, and for place, element in list do
include std/unittest.e
include std/data.e as data

constant names = {"Ann", "Bob", "Cy"}

-- at the top level
object seen = {}
for name in names do
	seen = append( seen, name )
end for
test_equal( "every element, in order", names, seen )

seen = {}
for i, name in names do
	seen &= {i, name}
end for
test_equal( "with places, the name again", {1, "Ann", 2, "Bob", 3, "Cy"}, seen )

for x in {} do
	test_fail( "an empty list has no elements" )
end for
for i, x in "" do
	test_fail( "nor has an empty text" )
end for

for in in {5} do
	test_equal( "in is just a name", 5, in )
end for
for in, x in {6} do
	test_equal( "as a place too", {1, 6}, {in, x} )
end for
integer in = 3
test_equal( "and as a variable", 3, in )

function elements( object list )
	sequence s = {}
	for x in list do
		s = append( s, x )
	end for
	return s
end function
function places( object list )
	sequence s = {}
	for i, x in list do
		s = append( s, {i, x} )
	end for
	return s
end function
function by_hand( sequence list )
	sequence s = {}
	for i = 1 to length( list ) do
		s = append( s, {i, list[i]} )
	end for
	return s
end function

-- the ways in which a list can be kept
sequence halves = repeat( 0.5, 100 ), wide = "na\u00EFve \u4E16\u754C \U0001F600"
for i = 1 to 100 do
	halves[i] = i / 2
end for
sequence kinds = {{}, {1}, "text", wide, wide[1..5], halves, halves * 1.5, halves * 2, sqrt( halves ),
	{1.5, "a", {2, {3}}, {=>}, {"k" => 1}, -1, 1e300}, repeat( 7, 1000 ), repeat( 0.1, 3 ) + 0.2, {{}}}
for i, list in kinds do
	test_equal( sprintf( "elements %d", i ), list, elements( list ) )
	test_equal( sprintf( "places %d", i ), by_hand( list ), places( list ) )
end for
function kinds_of( sequence list )
	sequence s = {}
	for x in list do
		s &= object( x )
	end for
	return s
end function
test_equal( "whole numbers and fractions", {2, 1, 2, 1}, kinds_of( {0.5, 1, 1.5, 2} * 1 ) )

function total( sequence list )
	atom sum = 0
	for x in list do
		sum += x
	end for
	return sum
end function
test_equal( "a list of decimals", 2525, total( halves ) )
test_equal( "one that is calculated", 5050, total( halves * 2 ) )
test_equal( "decimals of its own", halves, elements( halves ) ) -- none is changed by the next

-- the same through a variable of any type, and by counting
function sums( sequence list )
	atom a = 0, b = 0, c = 0
	for x in list do
		a += x
		b = b + x * 2 - sqrt( x )
	end for
	for i = 1 to length( list ) do
		object x = list[i]
		c += x / 2
	end for
	return {a, b, c}
end function
test_equal( "sums of whole numbers and fractions", {10.25, 16, 5.125}, sums( {4, 6.25, 0} ) )
test_equal( "sums of nothing", {0, 0, 0}, sums( {} ) )

function kept( sequence list )
	object first = 0, last = 0
	for i, x in list do
		if i = 1 then
			first = x
		end if
		last = x
	end for
	return {first, last}
end function
test_equal( "an element that is kept stays as it is", {0.75, 75}, kept( halves * 1.5 ) )

integer calls = 0
function once()
	calls += 1
	return {1, 2, 3}
end function
for x in once() do
	calls += 10
end for
test_equal( "the list is worked out once", 31, calls )

function changed( sequence list )
	sequence s = {}
	for i, x in list do
		list[i] = 0
		list = append( list, x )
		if i = 2 then
			list = {}
			list = {x, x, x}
		end if
		s = append( s, x )
	end for
	return {s, list}
end function
test_equal( "the loop sees the list as it was", {{1, 2, 3}, {2, 2, 0, 3}}, changed( {1, 2, 3} ) )
sequence given = {4.5, 5.5}
test_equal( "decimals too", {{4.5, 5.5}, {5.5, 5.5, 5.5}}, changed( given ) )
test_equal( "and the list given does not change", {4.5, 5.5}, given )

function steps()
	sequence s = {}
	for i, x in {10, 20, 30, 40, 50} do
		sequence local = {i}
		if i = 2 then
			continue
		elsif x = 40 then
			exit
		end if
		s = append( s, local & x )
	end for
	return s
end function
test_equal( "continue and exit", {{1, 10}, {3, 30}}, steps() )

function again()
	integer tries = 0
	sequence s = {}
	for x in {10, 20} do
		tries += 1
		s &= x + tries
		if tries < 3 then
			retry
		end if
	end for
	return s
end function
test_equal( "retry", {11, 12, 13, 24}, again() )

function place_of( sequence list, object it )
	for i, x in list do
		if equal( x, it ) then
			return i
		end if
	end for
	return 0
end function
test_equal( "return from inside", {2, 0}, {place_of( names, "Bob" ), place_of( names, "Di" )} )

function nested( sequence rows )
	sequence s = {}
	for r, row in rows label "rows" do
		for x in row do
			if x = 0 then
				continue "rows"
			elsif x < 0 then
				exit "rows"
			end if
			s = append( s, {r, x} )
		end for
		for i = 1 to 2 do
			for x in {i} do
				s &= x
			end for
		end for
	end for
	return s
end function
test_equal( "one in another, with labels", {{1, 7}, {1, 8}, 1, 2, {2, 9}, {3, 5}},
	nested( {{7, 8}, {9, 0, 1}, {5, -1}, {6}} ) )

function same_names( sequence x )
	sequence s = {}
	for x2 in x do
		s &= x2
	end for
	for i, x2 in x do
		s &= x2 * i
	end for
	for i = 1 to 2 do
		s &= i
	end for
	return s
end function
test_equal( "the names again", {3, 4, 3, 8, 1, 2}, same_names( {3, 4} ) )

function flat( object x )
	sequence s = {}
	if atom( x ) then
		return {x}
	end if
	for part in x do
		s &= flat( part )
		if equal( part, 99 ) then
			return s & -1
		end if
	end for
	return s
end function
test_equal( "a function that calls itself", {1, 2, 3, 4.5, 99, -1, 5}, flat( {1, {2, {3, 4.5}, {99, 6}}, 5} ) )

function walk( sequence list, integer depth )
	sequence found = {}
	for i, x in list do
		if depth then
			found = append( found, {i, call_func( routine_id("walk"), {list, depth - 1} ), x} )
		else
			found &= i * x
		end if
	end for
	return found
end function
test_equal( "a loop inside itself by call_func()", {{1, {3, 8}, 3}, {2, {3, 8}, 4}},
	call_func( routine_id("walk"), {{3, 4}, 1} ) )

-- the elements are let go when the loop ends, or is left
integer cleaned = 0
procedure clean( object x )
	cleaned += 1
end procedure
function make( integer n )
	sequence list = {}
	for i = 1 to n do
		list = append( list, delete_routine( {i}, routine_id( "clean" ) ) )
	end for
	return list
end function
procedure leave( integer how )
	for i, x in make( 5 ) do
		if i = 3 then
			if how = 1 then
				exit
			elsif how = 2 then
				return
			end if
		end if
	end for
end procedure
for how in {1, 2, 3} do
	leave( how )
end for
make( 1 ) -- (eu.ex keeps the last result a little longer)
test_true( "nothing is kept", cleaned >= 15 )

function until_error( sequence list )
	integer done = 0
	for i, x in list do
		try
			done += 1 / x
		catch e
			done += 100
		end try
	end for
	try
		for x in list do
			done += 1000
			if x = 0 then
				throw( "zero" )
			end if
		end for
	catch e
		return {done, e["message"]}
	end try
	return done
end function
test_equal( "with a try", {2103, "zero"}, until_error( {1, 0, 0.5} ) )

-- an element's own type
procedure typed()
	for word in {"a", "bc"} do
		string s = word
		sequence t = word & '!'
		test_equal( "a text is a text", {1, '!'}, {string( s ), t[$]} )
	end for
	for i, n in {5, 6} do
		integer k = n + i
		test_equal( "a whole number", n + i, k )
	end for
end procedure
typed()

test_report()

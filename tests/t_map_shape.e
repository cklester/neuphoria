-- Maps that are made with names, such as records, share the list of their keys (struct
-- map_shape in source/be_map.h). They have to do all that other maps do.
include std/rand.e
include std/unittest.e

constant M_MAP = 115, CHECK_STORAGE = 8

function sound( object x )
	return machine_func( M_MAP, {CHECK_STORAGE, x} ) = 0
end function

-- the same map, but made a key at a time, so that it shares no list of keys
function plain( map x )
	map found = {=>}
	for key => value in x do
		found["" & key] = value
	end for
	return found
end function

function pairs_of( map x )
	sequence found = {}
	for key => value in x do
		found = append( found, {key, value} )
	end for
	return found
end function

function keys_of( map x )
	sequence found = {}
	for key => value in x do
		found = append( found, key )
	end for
	return found
end function

function has( map x, object key )
	return find( key, keys_of( x ) ) != 0
end function

map a = {"x" => 1, "y" => 2.5, "z" => "text"}
map b = plain( a )
test_equal( "the same as another map", a, b )
test_equal( "and the other way round", b, a )
test_equal( "compare", 0, compare( a, b ) )
test_equal( "hash", hash( a, 0 ), hash( b, 0 ) )
test_equal( "another order", a, {"z" => "text", "x" => 1, "y" => 2.5} )
test_equal( "another value", 0, equal( a, {"x" => 1, "y" => 2.5, "z" => "texT"} ) )
test_equal( "another key", 0, equal( a, {"x" => 1, "y" => 2.5, "w" => "text"} ) )
test_equal( "as a key", 7, {a => 7}[b] )
test_equal( "order", compare( plain( {"x" => 1} ), plain( {"x" => 2} ) ), compare( {"x" => 1}, {"x" => 2} ) )
test_equal( "pairs", pairs_of( b ), pairs_of( a ) )
test_equal( "keys", keys_of( b ), keys_of( a ) )
test_equal( "a name twice", {{"x", 2}}, pairs_of( {"x" => 1, "x" => 2} ) )

-- one place in the program that sees maps with different keys
function read_x( map from )
	return from.x
end function
function write_x( map x, object value )
	x.x = value
	return x
end function
sequence kinds = {{"x" => 1}, {"y" => 0, "x" => 2}, {"a" => 0, "b" => 0, "c" => 0, "x" => 3}, plain( {"q" => 1, "x" => 4} ),
	{"x" => 5, "y" => 0}, {"x" => 6}}
for round = 1 to 3 do
	for i = 1 to length( kinds ) do
		test_equal( "read in one place", i, read_x( kinds[i] ) )
		map changed = write_x( kinds[i], {i} )
		test_equal( "written in one place", {{i}, i, 1}, {changed.x, kinds[i].x, sound( changed )} )
	end for
end for
function message( map from )
	try
		return read_x( from )
	catch e
		return e.message
	end try
end function
test_equal( "a map without it", `key "x" is not in the map`, message( {"y" => 1, "z" => 2} ) )

-- a new key, or one less, in one of two that share
map c = a
c["w"] = 9
test_equal( "one more", {4, 3, 9, 1, "text"}, {length( c ), length( a ), c.w, c.x, c.z} )
map d = remove( a, "y" )
test_equal( "one less", {{{"x", 1}, {"z", "text"}}, 3}, {pairs_of( d ), length( a )} )
d["y"] = 0
test_equal( "back at the end", {"x", "z", "y"}, keys_of( d ) )
test_true( "all are sound", sound( a ) and sound( b ) and sound( c ) and sound( d ) )

-- clean-up routines run once, when the last map with the value goes
integer cleaned = 0
procedure clean( object x )
	cleaned += 1
end procedure
procedure make_some()
	map one = {"v" => delete_routine( 1.5, routine_id( "clean" ) ), "n" => 1}
	map two = one
	two.n = 2
	one["more"] = 3
	one.v = 0
	test_equal( "not yet", {0, 1.5}, {cleaned, two.v} )
	two.v = 0
	test_equal( "now", 1, cleaned )
	two.v = delete_routine( {1}, routine_id( "clean" ) )
end procedure
make_some()
test_equal( "and at the end of a routine", 2, cleaned )

-- made again and again, with values that are lists, in a routine that calls itself
function tree( integer depth )
	if depth = 0 then
		return {"left" => 0, "right" => 0, "size" => 1}
	end if
	map left = tree( depth - 1 ), right = tree( depth - 1 )
	return {"left" => left, "right" => right, "size" => left.size + right.size + 1}
end function
map grown = tree( 8 )
test_equal( "a tree", {511, 255, 1}, {grown.size, grown.left.size, sound( grown.right )} )

-- 8 keys are searched one by one, and more have an index; more than 64 are not shared
function count_wrong( map x, integer n )
	map y = plain( x )
	integer wrong = not equal( x, y ) + (length( x ) != n) + not sound( x )
	for i = 1 to n do
		sequence name = sprintf( "k%d", i )
		wrong += x[name] != i
		map changed = x
		changed[name] = -i
		wrong += (changed[name] != -i) + (x[name] != i) + not sound( changed )
		changed = remove( changed, name )
		wrong += has( changed, name ) + (length( changed ) != n - 1) + not sound( changed )
	end for
	return wrong + has( x, "k0" ) + has( x, 5 )
end function
test_equal( "8 keys", 0, count_wrong( {"k1" => 1, "k2" => 2, "k3" => 3, "k4" => 4, "k5" => 5, "k6" => 6, "k7" => 7, "k8" => 8}, 8 ) )
test_equal( "9 keys", 0, count_wrong( {"k1" => 1, "k2" => 2, "k3" => 3, "k4" => 4, "k5" => 5, "k6" => 6, "k7" => 7, "k8" => 8, "k9" => 9}, 9 ) )
test_equal( "64 keys", 0, count_wrong( {"k1" => 1, "k2" => 2, "k3" => 3, "k4" => 4, "k5" => 5, "k6" => 6, "k7" => 7, "k8" => 8, "k9" => 9,
	"k10" => 10, "k11" => 11, "k12" => 12, "k13" => 13, "k14" => 14, "k15" => 15, "k16" => 16, "k17" => 17, "k18" => 18,
	"k19" => 19, "k20" => 20, "k21" => 21, "k22" => 22, "k23" => 23, "k24" => 24, "k25" => 25, "k26" => 26, "k27" => 27,
	"k28" => 28, "k29" => 29, "k30" => 30, "k31" => 31, "k32" => 32, "k33" => 33, "k34" => 34, "k35" => 35, "k36" => 36,
	"k37" => 37, "k38" => 38, "k39" => 39, "k40" => 40, "k41" => 41, "k42" => 42, "k43" => 43, "k44" => 44, "k45" => 45,
	"k46" => 46, "k47" => 47, "k48" => 48, "k49" => 49, "k50" => 50, "k51" => 51, "k52" => 52, "k53" => 53, "k54" => 54,
	"k55" => 55, "k56" => 56, "k57" => 57, "k58" => 58, "k59" => 59, "k60" => 60, "k61" => 61, "k62" => 62, "k63" => 63,
	"k64" => 64}, 64 ) )
test_equal( "65 keys", 0, count_wrong( {"k1" => 1, "k2" => 2, "k3" => 3, "k4" => 4, "k5" => 5, "k6" => 6, "k7" => 7, "k8" => 8, "k9" => 9,
	"k10" => 10, "k11" => 11, "k12" => 12, "k13" => 13, "k14" => 14, "k15" => 15, "k16" => 16, "k17" => 17, "k18" => 18,
	"k19" => 19, "k20" => 20, "k21" => 21, "k22" => 22, "k23" => 23, "k24" => 24, "k25" => 25, "k26" => 26, "k27" => 27,
	"k28" => 28, "k29" => 29, "k30" => 30, "k31" => 31, "k32" => 32, "k33" => 33, "k34" => 34, "k35" => 35, "k36" => 36,
	"k37" => 37, "k38" => 38, "k39" => 39, "k40" => 40, "k41" => 41, "k42" => 42, "k43" => 43, "k44" => 44, "k45" => 45,
	"k46" => 46, "k47" => 47, "k48" => 48, "k49" => 49, "k50" => 50, "k51" => 51, "k52" => 52, "k53" => 53, "k54" => 54,
	"k55" => 55, "k56" => 56, "k57" => 57, "k58" => 58, "k59" => 59, "k60" => 60, "k61" => 61, "k62" => 62, "k63" => 63,
	"k64" => 64, "k65" => 65}, 65 ) )

-- random changes to a map that shares its keys, and the same to one that does not
set_rand( 5 )
integer wrong = 0
for game = 1 to 300 do
	map x = {"a" => 1, "b" => {2}, "c" => 3.5, "d" => "four"}, y = plain( x ), old = x
	for i = 1 to 12 do
		sequence key = {'a' + rand( 6 ) - 1}
		switch rand( 4 ) do
			case 1, 2 then
				x[key] = i
				y[key] = i
			case 3 then
				x = remove( x, key )
				y = remove( y, key )
			case 4 then
				old = x
		end switch
		wrong += not equal( x, y ) or not equal( pairs_of( x ), pairs_of( y ) ) or not sound( x ) or not sound( old )
			or hash( x, 0 ) != hash( y, 0 )
	end for
end for
test_equal( "random changes", 0, wrong )

test_report()

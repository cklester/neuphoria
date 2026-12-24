include std/unittest.e
include std/search.e
include std/sequence.e as sq
include std/sort.e
include std/text.e
include std/io.e
include std/get.e
include std/serialize.e as ser
include std/convert.e

-- What is a string: text in quotes, and what is made of it
test_true( "a literal", string( "abc" ) )
test_true( "an empty literal", string( "" ) )
test_true( "every language", string( "é中😀" ) )
test_false( "a list of characters", string( {'a', 'b'} ) )
test_false( "an empty list", string( {} ) )
test_false( "a number", string( 'a' ) )
test_false( "bytes", string( x"616263" ) )
test_false( "a map", string( {=>} ) )

-- A string and the list of its characters are the same value
test_equal( "equal", {97, 98, 99}, "abc" )
test_equal( "compare", 0, compare( "abc", {97, 98, 99} ) )
test_equal( "hash", hash( {97, 98, 99}, 0 ), hash( "abc", 0 ) )
test_equal( "find", 2, find( {98}, {"a", "b"} ) )
map m = {=>}
m["key"] = 1
m[{107, 101, 121}] = 2
test_equal( "one key of a map", {1, 2}, {length( m ), m["key"]} )

-- What stays a string
sequence t = "hello"
integer comma = ','
test_true( "slice", string( t[2..3] ) )
test_true( "empty slice", string( t[2..1] ) )
test_true( "head", string( head( t, 2 ) ) )
test_true( "head 0", string( head( t, 0 ) ) )
test_true( "tail", string( tail( t, 2 ) ) )
test_true( "tail 0", string( tail( t, 0 ) ) )
test_true( "remove", string( remove( t, 2 ) ) )
test_true( "remove all", string( remove( t, 1, 5 ) ) )
test_true( "remove at the ends", string( remove( t, 1 ) ) and string( remove( t, 5 ) ) )
test_true( "string & string", string( t & " world" ) )
test_true( "string & character", string( t & comma ) )
test_true( "character & string", string( comma & t ) )
test_true( "characters between strings", string( t & comma & ' ' & t ) )
test_true( "characters before a string", string( comma & ' ' & t ) )
test_true( "append", string( append( t, comma ) ) )
test_true( "prepend", string( prepend( t, comma ) ) )
test_true( "insert", string( insert( t, comma, 2 ) ) )
test_true( "splice", string( splice( t, "xy", 2 ) ) )
test_true( "replace", string( replace( t, "xy", 2, 3 ) ) )
test_true( "sprintf", string( sprintf( "%d %s", {5, "x"} ) ) )
test_true( "sprint", string( sprint( {1, 2} ) ) )
test_true( "reverse", string( sq:reverse( t ) ) )
test_true( "sort", string( sort( t ) ) )
test_true( "upper", string( upper( t ) ) )
test_true( "trim", string( trim( "  a " ) ) )
test_true( "match_replace", string( match_replace( "l", t, "LL" ) ) )
test_true( "find_replace", string( find_replace( 'l', t, 'L' ) ) )
test_true( "to_string", string( to_string( 5 ) ) )
sequence parts = split( "a,b", "," )
test_true( "split", string( parts[1] ) and string( parts[2] ) )
test_true( "join", string( join( {"a", "b"}, "," ) ) )
parts = command_line()
test_true( "command_line", string( parts[1] ) )

-- What becomes a list
test_false( "string & list", string( t & {1, 2} ) )
test_false( "string & fraction", string( t & 1.5 ) )
test_false( "string & negative", string( t & -1 ) )
test_false( "arithmetic", string( t + 1 ) )
test_false( "a comparison", string( t = 'l' ) )

-- Storing into text that a sequence variable has
t[1] = 'J'
test_true( "store a character", string( t ) and equal( t, "Jello" ) )
sequence u = t
u[1] = #4E2D
test_true( "store a wide character", string( u ) and equal( u, "中ello" ) )
u[2] = #1F600
test_true( "store a wider character", string( u ) and equal( u, "中😀llo" ) )
test_equal( "the other one is as it was", "Jello", t )
sequence nested = {"abc", {1}}
nested[1][2] = #1F600
test_true( "store a wider character in an element", string( nested[1] ) )
test_equal( "store a wider character in an element 2", "a😀c", nested[1] )
u = t
u[1] = 3.5
test_false( "store a fraction", string( u ) )
test_equal( "store a fraction 2", {3.5, 'e', 'l', 'l', 'o'}, u )
test_true( "the other one is still a string", string( t ) )
u = t
u[2..3] = "EL"
test_true( "store a slice", string( u ) and equal( u, "JELlo" ) )
u[2..3] = {1, 2}
test_false( "store a list in a slice", string( u ) )
u = "abc"
u[2] += 1
test_true( "add to a character", string( u ) and equal( u, "acc" ) )

-- Variables of the type string
string s = "abc"
s = {65, 66}
test_true( "a list of characters becomes a string", string( s ) and equal( s, "AB" ) )
s = {}
test_true( "an empty list becomes a string", string( s ) )
s = "abc"
s[1] = 'x'
s &= "def"
s = s & {'g'}
test_true( "still a string", string( s ) and equal( s, "xbcdefg" ) )

function message_of( integer what )
	string v = "abc"
	try
		switch what do
			case 1 then
				v = 5
			case 2 then
				v = {65, 3.5}
			case 3 then
				v[2] = 3.5
			case 4 then
				v[2] = "x"
			case 5 then
				v[1..2] = {1, -2}
			case 6 then
				v[1] = #110000
			case 7 then
				v = v & {{}}
		end switch
	catch e
		return match( "type_check failure, v is", e["message"] ) > 0
	end try
	return 0
end function
for i = 1 to 7 do
	test_true( sprintf( "not a string %d", i ), message_of( i ) )
end for

procedure takes( string x, integer n )
	test_true( sprintf( "parameter %d", n ), string( x ) )
end procedure
sequence list = {65, 66}
takes( list, 1 )
takes( "ab", 2 )
test_false( "the list that was given is still a list", string( list ) )

function gives()
	string x = {'a', 'b'}
	return x
end function
test_true( "a function's string", string( gives() ) )

type short( string x )
	return length( x ) < 4
end type
short sh = {65}
test_true( "a type of a string", string( sh ) )
test_true( "a type of a string 2", short( "abc" ) )
test_false( "a type of a string 3", short( "abcd" ) )

-- How it is written
test_equal( "sprint text", "\"abc\"", sprint( "abc" ) )
test_equal( "sprint list", "{97,98,99}", sprint( {97, 98, 99} ) )
test_equal( "sprint both", `{"a",{97},{}}`, sprint( {"a", {97}, {}} ) )
test_equal( "sprint escapes", `"\"\\\n\t\r"`, sprint( "\"\\\n\t\r" ) )
test_equal( "sprint a control character", `"\x01"`, sprint( "\x01" ) )
object back = value( sprint( {"q\"\\\n\x01é😀", {97}, ""} ) )
test_equal( "read again", {GET_SUCCESS, {"q\"\\\n\x01é😀", {97}, ""}}, back[1..2] )
test_equal( "read again: kinds", {1, 0, 1},
	{string( back[2][1] ), string( back[2][2] ), string( back[2][3] )} )

-- Saved and read again
back = ser:deserialize( ser:serialize( {"abc", {97}, "é😀", ""} ) )
back = back[1]
test_equal( "serialize", {"abc", {97}, "é😀", ""}, back )
test_equal( "serialize: kinds", {1, 0, 1, 1},
	{string( back[1] ), string( back[2] ), string( back[3] ), string( back[4] )} )

-- Lists that are the same text as a string keep their own value
constant LETTERS = {'a', 'b', 'c'}, TEXT = "abc"
test_equal( "constants", {0, 1}, {string( LETTERS ), string( TEXT )} )
test_true( "a 0 in it", string( "a\0b" ) )
test_equal( "a 0 in it 2", {97, 0, 98}, "a\0b" )

object any = delete_routine( "abc", routine_id( "gone" ) )
integer went = 0
procedure gone( object x )
	went += length( x )
end procedure
test_equal( "with a delete routine", "abc", any )
any = 0
test_equal( "deleted", 3, went )

-- tail() of all of a sequence, into the same variable
sequence whole = {1.5, 2}
whole &= 3
whole = tail( whole, 3 )
sequence other = {4, 5, 6}
test_equal( "tail of all", {1.5, 2, 3}, whole )

test_report()

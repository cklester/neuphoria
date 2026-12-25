-- values inside a text: $"Total: {n}"
include std/unittest.e
include std/text.e

integer n = 3
atom price = 2.5
string name = "Ann"
map ages = {"Ann" => 31, "Bob" => 27}
sequence list = {10, 20, 30}

test_equal( "a number", "Total: 3", $"Total: {n}" )
test_equal( "only a value", "3", $"{n}" )
test_equal( "no value", "just text", $"just text" )
test_equal( "nothing", "", $"" )
test_equal( "values next to each other", "3Ann2.5", $"{n}{name}{price}" )
test_equal( "calculated", "3 * 2.5 = 7.5", $"{n} * {price} = {n * price}" )
test_equal( "blanks around it", "[3]", $"[{ n }]" )
test_equal( "a call", "ANN has 3", $"{upper(name)} has {length(name)}" )
test_equal( "quotes in a value", "31, ab", $"{ages["Ann"]}, {"a" & "b"}" )
test_equal( "a quote in the text", "\"3\"\t\\", $"\"{n}\"\t\\" )
test_equal( "a place in a list", "20 30 {20,30}", $"{list[2]} {list[$]} {list[2..3]}" )
test_equal( "a list is a value too", "{1,3} {}", $"{ {1, n} } { {} }" )
test_equal( "one in another", "a <b 3> c", $"a {$"<b {n}>"} c" )
test_equal( "a namespace", "ANN", $"{text:upper( name )}" )

-- braces of the text itself
test_equal( "braces", "{} {3} {n}", $"{{}} {{{n}}} {{n}}" )
test_equal( "percent signs", "100% %d %3%", $"100% %d %{n}%" )

-- printf codes
test_equal( "decimals", "2.50", $"{price %.2f}" )
test_equal( "zeros and hexadecimal", "0003 FF|  3|3  |", $"{n %04d} {255 %x}|{n %3d}|{n %-3d}|" )
test_equal( "a text with room", "[Ann  ][  Ann]", $"[{name %-5s}][{name%5s}]" )
test_equal( "a code after a call", "3.33 of 10", $"{10 / 3 %.2f} of {10}" )

-- how each kind of value looks
test_equal( "a list", "{1,2.5,\"x\",{}}", $"{ {1, 2.5, "x", {}} }" )
test_equal( "a list of characters is not a text", "{65,66}", $"{ {65, 66} }" )
test_equal( "a map", "{\"a\"=>{1,2}}", $"{ {"a" => {1, 2}} }" )
test_equal( "an empty map and an empty text", "{=>} ", $"{ {=>} } {""}" )
test_equal( "numbers", "-5 0.1 1e+20 0.3333333333", $"{-5} {0.1} {1e20} {1/3}" )
test_equal( "letters of any language", "\u4E16\u754C \u00E9 3", $"\u4E16\u754C {"\u00E9"} {n}" )
test_true( "it is a string", string( $"{n}" ) )

-- the same with sprintf() itself
test_equal( "%v", "Ann 3 {1,\"b\"} {=>}", sprintf( "%v %v %v %v", {name, n, {1, "b"}, {=>}} ) )
test_equal( "one value", "7", sprintf( "%v", 7 ) )

function greet( string who, sequence what = $"hello, {who}!" )
	return what
end function
test_equal( "a parameter that is left out", "hello, Bob!", greet( "Bob" ) )
test_equal( "one that isn't", "hi 3", greet( "Bob", $"hi {n}" ) )

function later_values()
	return $"{later( 2 )} {LATER} {n}"
end function
constant LATER = "z"
function later( integer x )
	return "y" & "y"
end function
test_equal( "names that come later", "yy z 3", later_values() )

function lines( sequence words )
	sequence s = ""
	for i, w in words do
		s &= $"{i}. {w}\n"
	end for
	return s
end function
test_equal( "in a loop", "1. a\n2. bc\n", lines( {"a", "bc"} ) )
sequence long = repeat( 'x', 5000 )
test_equal( "a long one", "<" & long & ">", $"<{long %s}>" )
test_equal( "a list of characters as a text", "[-----]", $"[{repeat( '-', 5 ) %s}]" )

function short( integer x )
	if x > 0 and equal( $"{x}", "1" ) then
		return 1
	end if
	return 0
end function
test_equal( "in a condition", {0, 1, 0}, {short( 0 ), short( 1 ), short( 2 )} )

ifdef NEVER then
	puts( 1, $"{n} {{ {not_there %.2f}" )
elsifdef EUI then
	test_equal( "after code that is left out", "3", $"{n}" )
end ifdef

constant FIXED = $"{1 + 1} {"two"}"
test_equal( "a constant", "2 two", FIXED )
sequence dollar = {1, 2, $}
test_equal( "the $ of a list", {1, 2}, dollar )

test_report()

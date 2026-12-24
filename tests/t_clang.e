-- Sums that clang 22 compiles wrongly when it may use jump threading: a translated
-- program had 0 for floor(88 + 88 / 2). See gcc_options in source/buildsys.e.

include std/unittest.e

function given( object x )
	return x
end function

function one_and_a_half( object x )
	atom size, more, count
	size = given( x )
	count = given( 6 ) + 1
	if count * 16 + 8 > size then
		more = floor( size + size / 2 )
		return {size, more, count}
	end if
	return 0
end function
test_equal( "even", {88, 132, 7}, one_and_a_half( 88 ) )
test_equal( "odd", {87, 130, 7}, one_and_a_half( 87 ) )
test_equal( "fraction", {88.5, 132, 7}, one_and_a_half( 88.5 ) )
test_equal( "negative", {-88, -132, 7}, one_and_a_half( -88 ) )
test_equal( "negative odd", {-87, -131, 7}, one_and_a_half( -87 ) )
test_equal( "zero", {0, 0, 7}, one_and_a_half( 0 ) )

test_report()

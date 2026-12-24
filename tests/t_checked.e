-- A program without a try finds its errors too when it is translated. (Do not
-- include anything here that has a try.)

include std/unittest.e
include std/error.e

function element( sequence s, integer i )
	return s[i]
end function

function at_the_end( object x )
	test_pass( "a wrong subscript stops the program" )
	test_report()
	abort( 0 )
	return x
end function
crash_file( "" ) -- no ex.err
crash_routine( routine_id( "at_the_end" ) )

? element( {1, 2}, 5 )
test_fail( "a wrong subscript stops the program" )
test_report()

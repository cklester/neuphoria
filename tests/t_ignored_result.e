-- The result of a function that is called as a statement goes at once

include std/unittest.e

integer made = 0, gone = 0

procedure count( object x )
	gone += 1
end procedure

function counted( integer n )
	made += 1
	return delete_routine( {n, n + 1}, routine_id( "count" ) )
end function

procedure check( sequence name, integer how_many )
	test_equal( name & ", made", how_many, made )
	test_equal( name & ", gone", how_many, gone )
	made = 0
	gone = 0
end procedure

procedure in_loop( integer n )
	for i = 1 to n do
		counted( i )
		test_equal( "gone before the next statement", made, gone )
	end for
	if n > 100 then
		in_loop( n - 1 ) -- (so that it is not put in line)
	end if
end procedure
in_loop( 10 )
check( "in a loop", 10 )

for i = 1 to 10 do
	counted( i )
end for
check( "at the top level", 10 )

procedure ahead( integer n )
	for i = 1 to n do
		defined_later( i )
	end for
	if n > 100 then
		ahead( n - 1 )
	end if
end procedure

function defined_later( integer n )
	return counted( n )
end function
ahead( 10 )
check( "a function that comes later", 10 )

procedure in_try( integer n )
	for i = 1 to n do
		try
			counted( i )
		catch e
			test_fail( "no error" )
		end try
	end for
end procedure
in_try( 10 )
check( "in a try", 10 )

function returns( integer n )
	try
		counted( n )
		return counted( n )
	catch e
		return 0
	end try
end function

procedure in_try_with_return( integer n )
	for i = 1 to n do
		returns( i )
	end for
	if n > 100 then
		in_try_with_return( n - 1 )
	end if
end procedure
in_try_with_return( 10 )
check( "in a try, before a return", 20 )

test_report()

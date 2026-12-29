-- f(name => value)
include std/unittest.e

function f( integer a, integer b = a * 10, integer c = b + 1 )
	return {a, b, c}
end function

test_equal( "one name", {1, 10, 5}, f( 1, c => 5 ) )
test_equal( "another order", {2, 20, 1}, f( c => 1, a => 2 ) )
test_equal( "defaults use the named ones", {4, 40, 41}, f( a => 4 ) )
integer c = 99
test_equal( "a variable of that name", {1, 2, 99}, f( 1, 2, c => c ) )
test_equal( "within each other", {1, 3, 4}, f( b => 3, a => f( a => 1 )[1] ) )
test_equal( "an = is a comparison still", {1, 0, 1}, f( 1, c = 5 ) )

sequence seen = {}
function see( integer n )
	seen &= n
	return n
end function
test_equal( "each gets its own", {2, 3, 1}, f( c => see( 1 ), a => see( 2 ), b => see( 3 ) ) )
test_equal( "worked out as written", {1, 2, 3}, seen )

sequence said = ""
procedure say( sequence name, integer size = 3, integer bold = 0 )
	said = sprintf( "%s %d %d", {name, size, bold} )
end procedure
say( "x", bold => 1 )
test_equal( "a procedure", "x 3 1", said )
say( size => 8, name => "y" )
test_equal( "a procedure, another order", "y 8 0", said )

function g( object x = f( 1, c => 7 ), integer y = f( c => 3, a => 2 )[2] + 1 )
	return {x, y}
end function
test_equal( "in default values", {{1, 10, 7}, 21}, g() )
test_equal( "in default values, one given", {{1, 10, 7}, 4}, g( y => 4 ) )

test_equal( "a routine that comes later", {1, 2, 3}, later( 1, z => 3 ) )
test_equal( "a routine that comes later, another order", {2, 3, 1}, later( z => 1, x => 2 ) )
function from_within()
	return later( z => 5, y => 6, x => 7 )
end function
test_equal( "from a routine", {7, 6, 5}, from_within() )
function later( integer x, integer y = x + 1, integer z = 0 )
	return {x, y, z}
end function

integer size = 4
test_equal( "a text over lines", "one 4\n  {two} \"q\" \\n", $"""
one {size}
  {{two}} "q" \n
""" )
test_equal( "a text over lines, indented", "one 4\n  two\n", $"""
____one {size}
      two
    """ )
test_equal( "on one line", "4", $"""{size}""" )

test_report()

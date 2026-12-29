-- g[n] = x where the type of g comes later in the file, or is not known to hold lists:
-- the assignment has to look at what g holds (a number used to crash the program)
include std/unittest.e
include std/map.e

later number = 5, fraction = 5.5, list = {1, 2}
map handle = map:new()

function message_of( integer which )
	try
		switch which do
			case 1 then
				number[1] = 1
			case 2 then
				fraction[1] = 1
			case 3 then
				handle["a"] = 1
			case 4 then
				list[3] = 1
		end switch
	catch e
		return e["message"]
	end try
	return "no error"
end function

for i = 1 to 3 do
	test_true( sprintf( "subscript of a number, %d", i ), begins( "attempt to subscript an atom", message_of( i ) ) )
end for
test_true( "outside the list", begins( "subscript value 3", message_of( 4 ) ) )
test_equal( "the numbers are as they were", {5, 5.5}, {number, fraction} )
list[2] = 7
test_equal( "a list is changed", {1, 7}, list )

function begins( sequence start, sequence text )
	return length( text ) >= length( start ) and equal( start, text[1..length( start )] )
end function

type later( object x )
	return 1
end type

test_report()

-- a finally does its work, and the error still ends the program
procedure p( sequence s, integer i )
	try
		? s[i]
	finally
		puts( 1, "cleaned up\n" )
	end try
end procedure
p( {1, 2}, 5 )

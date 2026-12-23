-- a throw in a catch is not for the try that it belongs to
procedure again( object value )
	throw( value & 2 )
end procedure

try
	throw( "one" )
catch problem
	again( problem["value"] )
end try

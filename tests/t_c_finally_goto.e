-- goto cannot skip a finally
procedure p()
	try
		goto "out"
	finally
		? 1
	end try
	label "out"
end procedure
p()

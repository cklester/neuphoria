-- a finally cannot be left by return
function f()
	try
		return 1
	finally
		return 2
	end try
end function
? f()

include std/unittest.e
with type_check

-- MINUS_I must reject a result that is not an integer

function v(object x)
	return x
end function

sequence a = v({5,6})
integer b = v(2)
integer aInteger = 0

aInteger = a - b

test_fail("should not be able to put a sequence in an integer")

test_report()

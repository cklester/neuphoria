include std/unittest.e
with type_check

-- PLUS1_I must reject a result that is not an integer

function v(object x)
	return x
end function

atom a = v(1.25)
integer aInteger = 0

aInteger = a + 1

test_fail("should not be able to put a fraction in an integer")

test_report()

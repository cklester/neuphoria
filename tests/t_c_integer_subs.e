include std/unittest.e
with type_check

-- RHS_SUBS_I must reject an element that is not an integer

function v(object x)
	return x
end function

sequence a = v({1,{2,3}})
integer aInteger = 0

aInteger = a[2]

test_fail("should not be able to put a sequence in an integer")

test_report()

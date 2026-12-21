-- A top-level call of a routine that is not known yet, just before another
-- routine. The code that cleans up after the call ended up in that routine,
-- which freed the call's own arguments if it was called for one of them.
include std/unittest.e

sequence got = {}
atom t = 100

-- a type that is called as a statement
number_or_pair({t + 59, 1})
type number_or_pair(object x)
	return atom(x) or length(x) = 2
end type

keep("one", {t + 59, 1}, first({{5, 6}}))
function first(sequence s)
	return s[1]
end function

procedure keep(sequence name, object a, object b)
	got = append(got, {name, a, b})
	got = append(got, loop_free(3)) -- so that it is not inlined
end procedure

keep("two", t + 0.5, second({{5, 6}, {t + 7, 8}}))
function second(sequence s)
	return s[2]
end function

function loop_free(integer n)
	if n then
		return loop_free(n - 1)
	end if
	return n
end function

test_equal("arguments of a forward call", {{"one", {159, 1}, {5, 6}}, 0, {"two", 100.5, {107, 8}}, 0}, got)
test_equal("and in one", {t + 59, 90, 0.5, 1}, third({1, 2, {159, 90, 0.5, 1}}))
function third(sequence s)
	return s[3]
end function

test_report()

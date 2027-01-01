-- neuc leaves out a branch that it knows is never taken, and the routines that are only
-- used there. It looks at the program several times, and could know it the first times
-- but not the last: then it called routines that were not there, and nothing was linked.
-- So this is about the translated test. (A routine that is put inline is not called.)
include std/unittest.e
without inline

-- 1. a value that may have a delete routine is let go, which may change any variable.
-- (This comes first: no value has one until neuc has seen something that gives it one.)
integer by_delete = 5
procedure never_by_delete()
	test_fail("after a value is let go")
end procedure
function something()
	by_delete = 6
	return {1, 2}
end function
object result = call_func(routine_id("something"), {})
by_delete = 0
result = 1
if by_delete then
	never_by_delete()
end if
test_equal("after a value is let go", {0, 1}, {by_delete, result})

-- 2. a variable that only gets a value in a routine that is not used
integer not_set
procedure not_used()
	not_set = 0
end procedure
procedure never_not_set()
	test_fail("without a value")
end procedure
procedure uses_not_set()
	if not_set then
		never_not_set()
	end if
end procedure
if length(command_line()) > 1000 then
	uses_not_set()
end if
test_pass("without a value")

-- 3. a variable that the routine of a delete_routine() may change
integer by_cleanup = 5
procedure never_by_cleanup()
	test_fail("changed by a cleanup")
end procedure
procedure cleanup(object x)
	by_cleanup = length(x)
end procedure
by_cleanup = 0
if by_cleanup then
	never_by_cleanup()
end if
test_equal("changed by a cleanup", 0, by_cleanup)
object cleaned = delete_routine({1, 2, 3}, routine_id("cleanup"))
cleaned = 0
test_equal("the cleanup has run", 3, by_cleanup)

-- 4. a loop that never runs, or once at most: its variable has one value only, but
-- needs a name in C
procedure short_loops()
	integer n = 0
	for i = 1 to length({}) do
		n += i
	end for
	for i = 3 to 3 do
		n += i
	end for
	for i = 3 to 2 do
		n += i
	end for
	sequence none = {}
	for i = 1 to length(none) do
		n += i * 10
	end for
	test_equal("loops that hardly run", 3, n)
end procedure
short_loops()

test_report()

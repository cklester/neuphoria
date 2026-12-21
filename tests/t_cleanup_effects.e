-- A routine attached with delete_routine can run in any statement that
-- releases the last reference to a sequence or an atom. The translator
-- used to keep what it knew about a variable across such a statement, so
-- translated code read the value from before the cleanup ran. These tests
-- read the variables the cleanups change directly, right after the
-- statement that runs them.
include std/unittest.e

integer cleaned = 0
sequence log = {}
atom total = 0

procedure count_clean(object x)
	cleaned += 1
end procedure
constant COUNT_CLEAN = routine_id("count_clean")

procedure log_clean(object x)
	log &= length(x)
	total += 0.5
end procedure
constant LOG_CLEAN = routine_id("log_clean")

-- assigning to a sequence variable releases its old value
sequence c
c = delete_routine(repeat(1.5, 20), COUNT_CLEAN)
c = c + 1
test_equal("cleanup runs when arithmetic replaces the sequence", 1, cleaned)
c = {}
test_equal("cleanup runs when the sequence is reassigned", 1, cleaned)

cleaned = 0
c = delete_routine({1, 2, 3}, COUNT_CLEAN)
c = "abc"
test_equal("cleanup runs when a literal replaces the sequence", 1, cleaned)

-- assigning to an atom variable releases its old value
cleaned = 0
atom a = delete_routine(2.5, COUNT_CLEAN)
a = 1
test_equal("cleanup runs when an atom is reassigned", 1, cleaned)

-- an integer value becomes an atom when a cleanup is attached
cleaned = 0
a = delete_routine(7, COUNT_CLEAN)
a = 0
test_equal("cleanup runs for an integer value", 1, cleaned)

-- delete() runs the cleanup at once
cleaned = 0
a = delete_routine(3.25, COUNT_CLEAN)
delete(a)
test_equal("delete() runs the cleanup", 1, cleaned)

-- a private variable is released when its routine returns
procedure hold()
	sequence s = delete_routine(repeat(0, 5), COUNT_CLEAN)
	s[1] = 1
end procedure
cleaned = 0
hold()
test_equal("cleanup runs when a routine returns", 1, cleaned)


-- a cleanup that changes a sequence and an atom
log = {}
total = 0
c = delete_routine({4, 5}, LOG_CLEAN)
test_equal("log is empty before the release", 0, length(log))
c = {}
test_equal("cleanup appends to a sequence", 1, length(log))
test_equal("cleanup receives the value", {2}, log)
test_equal("cleanup changes an atom", 0.5, total)

-- in a loop the old value is released by each assignment
cleaned = 0
for i = 1 to 3 do
	c = delete_routine(repeat(i, 3), COUNT_CLEAN)
end for
test_equal("cleanups in a loop", 2, cleaned)
c = {}
test_equal("cleanup after the loop", 3, cleaned)

test_report()

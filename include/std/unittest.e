--****
-- # Unit tests
--
-- Compares what your routines give with what they should give. Put the tests of a file in a small
-- program of its own:
--
-- ```
-- include std/unittest.e
--
-- test_equal("two words", {"one", "two"}, split("one two"))
-- test_equal("an empty text", {}, split(""))
-- test_true("7 is odd", remainder(7, 2))
--
-- test_report()
-- ```
--
-- Run it with `neu`, or run all your tests at once with [eutest](../tools/eutest.md). That page also
-- shows how to write good tests, and how to test that a program stops with an error.
--
-- A test that passes shows nothing. One that fails tells what was wrong, and the others still run:
--
-- ```text
--   failed: an empty text, expected: {} but got: {""}
--   3 tests run, 2 passed, 1 failed, 67% success
-- ```
--
-- If an error stops the program, that counts as a failed test too, and you get the summary.
--
-- These switches come after the name of the test file:
--
-- | Switch | The same as |
-- | --- | --- |
-- | `-all` | `set_test_verbosity(TEST_SHOW_ALL)` |
-- | `-failed` | `set_test_verbosity(TEST_SHOW_FAILED_ONLY)` |
-- | `-wait` | `set_wait_on_summary(1)` |
-- | `-accumulate` | `set_accumulate_summary(1)` |
-- | `-log` | writes each result to `unittest.log`, for `eutest` |

namespace unittest

include std/console.e
include std/filesys.e
include std/io.e
include std/math.e
include std/pretty.e
include std/data.e as data
include std/error.e

--****
-- ## How much to show
--
-- For [`set_test_verbosity`].

--
-- Public Variables
--

-- Verbosity values
public enum
	--** nothing but the summary, if a test has failed
	TEST_QUIET = 0,
	--** the tests that fail, as at the start
	TEST_SHOW_FAILED_ONLY,
	--** all tests, and always the summary
	TEST_SHOW_ALL

--
-- Private variables
--

atom time_start = time(), time_test = time()

integer test_count = 0, tests_passed = 0, tests_failed = 0
sequence filename
integer verbose = TEST_SHOW_FAILED_ONLY

integer abort_on_fail = 0
integer wait_on_summary = 0
integer accumulate_on_summary = 0
integer log_fh = 0

--
-- Private utility functions
--

procedure add_log(object data)
	if log_fh = 0 then
		return
	end if

	puts(log_fh, "entry = ")
	pretty:pretty_print(log_fh, data, {2, 2, 1, 78, "%d", "%.15g"})
	puts(log_fh, "\n")
	io:flush(log_fh)
end procedure

procedure test_failed(sequence name, object a, object b, integer TF = 0)
	if verbose >= TEST_SHOW_FAILED_ONLY then
		printf(2, "  failed: %s, expected: ", {name})
		if TF then
			if not equal(a,0) then
				puts(2, "TRUE")
			else
				puts(2, "FALSE")
			end if
		else
			pretty:pretty_print(2, a, {2,2,1,78,"%d", "%.15g"})
		end if
		puts(2, " but got: ")
		if TF and integer(b) then
			if not equal(b,0) then
				puts(2, "TRUE")
			else
				puts(2, "FALSE")
			end if
		else
			pretty:pretty_print(2, b, {2,2,1,78,"%d", "%.15g"})
		end if
		puts(2, "\n")
	end if

	tests_failed += 1

	add_log({ "failed", name, a, b, time() - time_test })
	time_test = time()

	if abort_on_fail then
		puts(2, "Abort On Fail set.\n")
		abort(2)
	end if
end procedure

procedure test_passed(sequence name)
	if verbose >= TEST_SHOW_ALL then
		printf(2, "  passed: %s\n", {name})
	end if

	tests_passed += 1

	add_log({ "passed", name, time() - time_test })
	time_test = time()
end procedure

--
-- Global Testing Functions
--

--****
-- ## Settings

--**
-- Says how much the tests show.
--
-- Parameters:
-- - `verbosity`: `TEST_QUIET`, `TEST_SHOW_FAILED_ONLY` or `TEST_SHOW_ALL`
--
-- See Also:
-- [`test_report`]

public procedure set_test_verbosity(atom verbosity)
	verbose = verbosity
end procedure

--**
-- Says whether [`test_report`] waits for a key before the program ends. That helps if the program has
-- a window of its own, which closes then.
--
-- Parameters:
-- - `to_wait`: 1 to wait, or 0, as at the start
--
-- See Also:
-- [`test_report`]

public procedure set_wait_on_summary(integer to_wait)
	wait_on_summary = to_wait
end procedure

--**
-- Says whether [`test_report`] adds a line to the file `unittest.dat`.
--
-- Parameters:
-- - `accumulate`: 1 to do that, or 0, as at the start
--
-- Comments:
-- The line is `{tests, failed, "file"}`, such as `{12,0,"t_words.e"}`.

public procedure set_accumulate_summary(integer accumulate)
	accumulate_on_summary = accumulate
end procedure

--**
-- Says whether the program stops at the first test that fails.
--
-- Parameters:
-- - `abort_test`: 1 to stop, or 0, as at the start, to go on
--
-- Returns:
-- What was set before.
--
-- Comments:
-- Then the program ends with the exit code 2, and without a summary.

public function set_test_abort(integer abort_test)
	integer tmp = abort_on_fail
	abort_on_fail = abort_test

	return tmp
end function

--****
-- ## The end

--**
-- Shows how many tests have passed and failed, and **ends the program**. Call it after the last test.
--
-- Comments:
-- It only shows something if a test has failed, or with `TEST_SHOW_ALL`. The program ends with the
-- exit code 1 if a test has failed, and otherwise with 0.
--
-- Everything that the tests show goes to the error output, number 2.
--
-- See Also:
-- [`set_test_verbosity`]

public procedure test_report()
	atom score
	integer fh
	sequence fname
	sequence respc

	if tests_failed > 0 or verbose >= TEST_SHOW_ALL then
		if test_count = 0 then
			score = 100
		else
			score = (tests_passed / test_count) * 100
		end if

		respc = sprintf("%1.f%%", score)
		if equal(respc, "100%") then
			if tests_failed > 0 then
				-- this can happen when the number of tests is huge and the number of fails is tiny.
				respc = "99.99%" -- Cannot have 100% if any tests failed.
			end if
		end if
		printf(2, "  %d tests run, %d passed, %d failed, %s success\n",
			{test_count, tests_passed, tests_failed, respc})
	end if

	if accumulate_on_summary then
		fname = command_line()
		if equal(fname[1], fname[2]) then
			fname = fname[1]
		else
			fname = fname[2]
		end if
		fh = open("unittest.dat", "a")
		printf(fh, "{%d,%d,\"%s\"}\n", {test_count, tests_failed, fname})
		close(fh)
	end if

	add_log({ "summary", test_count, tests_failed, tests_passed, time() - time_start })

	if log_fh != 0 then
		close( log_fh )
		log_fh = 0
	end if
	
	if match("t_c_", filename) = 1 then
		puts(2, "  test should have failed but was a success\n")
		if wait_on_summary then
			console:maybe_any_key("Press a key to exit")
		end if
		abort(0)
	else
		if wait_on_summary then
			console:maybe_any_key("Press a key to exit")
		end if
		abort(tests_failed > 0)
	end if
end procedure

procedure record_result(integer success, sequence name, object a, object b, integer TF = 0)
	test_count += 1

	if success then
		test_passed(name)
	else
		test_failed(name, a, b, TF)
	end if
end procedure

--****
-- ## Tests

-- Equal, but for what is lost in calculations with fractions
function near(object a, object b)
	if equal(a, b) then
		return 1
	elsif atom(a) and atom(b) then
		if integer(a) and integer(b) then
			return 0
		end if
		atom difference = math:abs(a - b)
		return difference < 1e-9 or difference < 1e-12 * math:max({math:abs(a), math:abs(b)})
	elsif map(a) and map(b) then
		if length(a) != length(b) then
			return 0
		end if
		for key => value in a do
			if not data:has(b, key) or not near(value, b[key]) then
				return 0
			end if
		end for
		return 1
	elsif atom(a) or atom(b) or map(a) or map(b) or length(a) != length(b) then
		return 0
	end if
	for i = 1 to length(a) do
		if not near(a[i], b[i]) then
			return 0
		end if
	end for
	return 1
end function

--**
-- Passes if two values are equal.
--
-- Parameters:
-- - `name`: the name of the test, which is shown if it fails
-- - `expected`: what it should be
-- - `outcome`: what it is, mostly a call of the routine that you test
--
-- Comments:
-- Calculations with fractions are seldom exact: `0.1 + 0.2` is not quite `0.3`. So a difference below
-- 0.000000001 does not count, and for large numbers neither does one after the twelfth digit. This
-- holds for numbers inside sequences and maps too. Two whole numbers have to be exactly equal.
--
-- Example 1:
-- ```
-- test_equal("half of 7", 3.5, 7 / 2)
-- test_equal("sum", 0.3, 0.1 + 0.2)
-- ```
--
-- See Also:
-- [`test_not_equal`], [`test_true`]

public procedure test_equal(sequence name, object expected, object outcome)
	record_result(near(expected, outcome), name, expected, outcome)
end procedure

--**
-- Passes if two values are not equal. A difference that [`test_equal`] would not count is not enough.
--
-- Parameters:
-- - `name`: the name of the test
-- - `a`: what it should not be
-- - `b`: what it is
--
-- See Also:
-- [`test_equal`]

public procedure test_not_equal(sequence name, object a, object b)
	integer success = not near(a, b)
	a = "anything but '" & pretty:pretty_sprint( a, {2,2,1,78,"%d", "%.15g"}) & "'"
	record_result(success, name, a, b)
end procedure

--**
-- Passes if a value is not 0.
--
-- Parameters:
-- - `name`: the name of the test
-- - `outcome`: the value. A sequence is not 0, even an empty one.
--
-- Example 1:
-- ```
-- test_true("there is a letter", find('b', "abc"))
-- ```
--
-- See Also:
-- [`test_false`], [`assert`]

public procedure test_true(sequence name, object outcome)
	record_result(not equal(outcome,0), name, 1, outcome, 1 )
end procedure

--**
-- Passes if a value is not 0, as [`test_true`]. If it is 0, the program stops here with an error.
--
-- Parameters:
-- - `name`: the name of the test, which is also the message of the error
-- - `outcome`: the value
--
-- Comments:
-- Use it where the tests after it make no sense if this one fails. The two can also be the other way
-- round: `assert(x > 0, "x is positive")`.
--
-- See Also:
-- [`test_true`]

public procedure assert(object name, object outcome)
	if sequence(name) then
		test_true(name, outcome)
		if equal(outcome,0) then
			error:crash(name)
		end if
	else
		test_true(outcome, name)
		if equal(name,0) then
			error:crash(outcome)
		end if
	end if
end procedure

--**
-- Passes if a value is 0.
--
-- Parameters:
-- - `name`: the name of the test
-- - `outcome`: the value
--
-- See Also:
-- [`test_true`]

public procedure test_false(sequence name, object outcome)
	record_result(equal(outcome, 0), name, 0, outcome, 1)
end procedure

--**
-- Always fails. Put it where the program should not come.
--
-- Parameters:
-- - `name`: the name of the test
--
-- Example 1:
-- ```
-- try
--     ? 1 / 0
--     test_fail("dividing by 0 is an error")
-- catch e
--     test_pass("dividing by 0 is an error")
-- end try
-- ```
--
-- See Also:
-- [`test_pass`]

public procedure test_fail(sequence name)
	record_result(0, name, 1, 0, 1)
end procedure

--**
-- Always passes. Put it where the program should come.
--
-- Parameters:
-- - `name`: the name of the test
--
-- See Also:
-- [`test_fail`]

public procedure test_pass(sequence name)
	record_result(1, name, 1, 1, 1)
end procedure

sequence cmd = command_line()
filename = filesys:filename(cmd[2])

for i = 3 to length(cmd) do
	if equal(cmd[i], "-all") then
		set_test_verbosity(TEST_SHOW_ALL)
	elsif equal(cmd[i], "-failed") then
		set_test_verbosity(TEST_SHOW_FAILED_ONLY)
	elsif equal(cmd[i], "-wait") then
		set_wait_on_summary(1)
	elsif equal(cmd[i], "-accumulate") then
		set_accumulate_summary(1)
	elsif equal(cmd[i], "-log") then
		log_fh = open("unittest.log", "a")
		if log_fh = -1 then
			puts(2,"Cannot open unittest.log for append.\n")
			abort(1)
		end if
		add_log({"file", filename})
	end if
end for

ifdef not CRASH then



function test_crash( object o )
	test_fail( "unittesting crashed" )
	test_report()
	o = 0
	return o
end function
error:crash_routine( routine_id( "test_crash" ) )

end ifdef

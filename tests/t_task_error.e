-- what is written about an error when several tasks are in the same routine, and
-- when the error file cannot be made
include std/cmdline.e
include std/error.e
include std/filesys.e
include std/io.e
include std/os.e
include std/unittest.e

function ran(object ignored)
	object written = write_file("task_error.ran", "yes")
	return 0
end function

integer started = 0
function deepest(integer k)
	if k = 2 and started = 3 then
		return 1 / (k - 2)
	end if
	task_yield()
	return deepest(k)
end function

procedure work(integer k, integer deep)
	integer mine = k * 1000 + deep
	started += deep
	if deep then
		work(k, deep - 1)
	else
		mine += deepest(k)
	end if
end procedure

sequence cmd = command_line()
if find("--tasks", cmd) then
	crash_file("task_error.err")
	for i = 3 to 1 by -1 do
		task_schedule(task_create(routine_id("work"), {i, 1}), 1)
	end for
	while 1 do
		task_yield()
	end while
elsif find("--quiet", cmd) then
	crash_file("")
	crash_routine(routine_id("ran"))
	crash("on purpose")
elsif find("--no-file", cmd) then
	crash_file("no_such_folder/task_error.err")
	crash_routine(routine_id("ran"))
	crash("on purpose")
end if

function run(sequence option)
	sequence command = build_commandline({cmd[1]} & option_switches() & {cmd[2], option})
	if equal(cmd[1], cmd[2]) then
		command = build_commandline({cmd[1], option})
	end if
	object ignored = delete_file("task_error.ran")
	command &= " > task_error.out 2>&1"
	ifdef WINDOWS then
		-- system_exec does not use a shell here
		command = "cmd /c \"" & command & "\""
	end ifdef
	integer code = system_exec(command, 2)
	object text = read_file("task_error.out")
	ignored = delete_file("task_error.out")
	if atom(text) then
		text = ""
	end if
	return {code, text, file_exists("task_error.ran")}
end function

integer interpreted = not equal(cmd[1], cmd[2])
sequence r = run("--quiet")
test_equal("crash_file(\"\"): the exit code", 1, r[1])
test_true("crash_file(\"\"): crash routines run", r[3])
test_false("crash_file(\"\"): nothing is written", match("on purpose", r[2]) and interpreted)

r = run("--no-file")
test_equal("no error file: the exit code", 1, r[1])
test_true("no error file: crash routines run", r[3])
test_true("no error file: the message is shown", match("on purpose", r[2]))

ifdef EUI then
	r = run("--tasks")
	test_equal("tasks: the exit code", 1, r[1])
	test_false("tasks: no second error", match("signal", r[2]))
	object report = read_file("task_error.err")
	test_true("tasks: a report", sequence(report))
	if sequence(report) then
		-- each task's part of the report has the values of that task
		sequence parts = {}
		integer at = match(" TASK ID ", report)
		while at do
			integer next_at = match(" TASK ID ", report, at + 1)
			if next_at then
				parts = append(parts, report[at .. next_at])
			else
				parts = append(parts, report[at .. $])
			end if
			at = next_at
		end while
		integer seen = 0
		for i = 1 to length(parts) do
			for k = 1 to 3 do
				integer own = match(sprintf("mine = %d000", k), parts[i]) and
					match(sprintf("mine = %d001", k), parts[i])
				if own then
					seen += 1
					for other = 1 to 3 do
						if other != k then
							test_false(sprintf("tasks: nothing of %d in the part of %d", {other, k}),
								match(sprintf("mine = %d00", other), parts[i]))
						end if
					end for
				end if
			end for
		end for
		test_equal("tasks: all three are there", 3, seen)
	end if
end ifdef

object ignored = delete_file("task_error.ran")
ignored = delete_file("task_error.err")
ignored = delete_file("ex_crash.err")

test_report()

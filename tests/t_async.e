-- std/async.e: jobs, timers and events
include std/async.e
include std/os.e
include std/task.e
include std/unittest.e
include std/error.e
include std/cmdline.e
include std/filesys.e
include std/io.e

-- this program starts itself again, to see what a wait without end does
function on_crash(object ignored)
	abort(7) -- or it would wait for a key
	return 0
end function
constant cmd = command_line()
if find("--stuck", cmd) then
	crash_file("")
	crash_routine(routine_id("on_crash"))
	object never = wait_for(new_event())
	abort(0)
end if

procedure fail_late(sequence message, atom wait)
	wait_for(after(wait))
	throw(message)
end procedure

if find("--unwatched", cmd) then
	-- its error stops the program, though this goes on
	crash_file("unwatched.err")
	async(routine_id("fail_late"), {"nobody looks", 0})
	wait_for(after(5))
	abort(0)
elsif find("--dropped", cmd) then
	-- the same for a job that was kept for a while
	crash_file("unwatched.err")
	object kept = async(routine_id("fail_late"), {"nobody looks", 0})
	wait_for(after(0.1))
	kept = 0
	wait_for(after(5))
	abort(0)
end if

sequence trace_ = ""

function twice(object x, atom wait = 0)
	if wait then
		wait_for(after(wait))
	end if
	return x * 2
end function

procedure note(sequence s, atom wait)
	wait_for(after(wait))
	trace_ &= s
end procedure

-- Tests must not count on short times: a busy machine, or macOS, can stop a
-- program for longer than that at any point.

-- a turn for all others that can go on
procedure let_others_go()
	for i = 1 to 20 do
		task_yield()
	end for
end procedure

-- a job's result
atom j = async(routine_id("twice"), {21, 0})
test_false("a job has not begun when async() returns", is_done(j))
test_equal("a function's result", 42, wait_for(j))
test_true("is_done()", is_done(j))
test_equal("again", 42, wait_for(j))
j = async(routine_id("twice"), {{1, {2.5}}, 0.02})
test_equal("a sequence, after a wait", {2, {5}}, wait_for(j))
j = async(routine_id("note"), {"p", 0})
test_equal("a procedure's result", 0, wait_for(j))
test_equal("the procedure ran", "p", trace_)
function nothing()
	return "none"
end function
test_equal("no arguments", "none", wait_for(async(routine_id("nothing"))))

-- several at once, in the order they end
trace_ = ""
atom t0 = time()
sequence list = {}
for i = 1 to 5 do
	list = append(list, async(routine_id("note"), {'0' + i & "", 0.6 - i * 0.1}))
end for
test_equal("wait_all()", {0, 0, 0, 0, 0}, wait_all(list))
test_equal("they ran together", "54321", trace_)
test_true("and took as long as the longest", time() - t0 < 1.45)
list = {}
for i = 1 to 300 do
	list = append(list, async(routine_id("twice"), {i, 0.01}))
end for
list = wait_all(list)
integer right = 0
for i = 1 to 300 do
	right += list[i] = i * 2
end for
test_equal("300 jobs", 300, right)
test_equal("wait_all() of nothing", {}, wait_all({}))

-- timers that are all overdue wake those who wait in the order they were due
integer parked = 0
procedure note_at(sequence s, atom wait)
	atom timer = after(wait)
	parked += 1
	wait_for(timer)
	trace_ &= s
end procedure
procedure note_limit(sequence s, atom event, atom wait)
	parked += 1
	object x = wait_for(event, wait)
	trace_ &= s
end procedure
trace_ = ""
atom silent = new_event()
list = {async(routine_id("note_at"), {"d", 0.4}), async(routine_id("note_at"), {"b", 0.2}),
	async(routine_id("note_limit"), {"c", silent, 0.3}), async(routine_id("note_at"), {"a", 0.1})}
while parked < 4 do
	task_yield()
end while
t0 = time()
while time() < t0 + 0.6 do
	-- as if the machine were asleep: no other task has a turn
end while
wait_all(list)
test_equal("the order of overdue timers", "abcd", trace_)

-- timers and time limits
t0 = time()
test_equal("a timer", 0, wait_for(after(0.2)))
test_true("not too early", time() - t0 > 0.15)
test_true("not too late", time() - t0 < 10)
atom long = after(30)
t0 = time()
test_true("a time limit", timed_out(wait_for(long, 0.1)))
test_true("in time", time() - t0 < 10)
test_false("the timer goes on", is_done(long))
cancel(long)
test_true("a cancelled timer", was_cancelled(wait_for(long)))
test_false("cancelled is not timed out", timed_out(CANCELLED))
test_equal("wait_all() with a limit", {0, TIMED_OUT}, wait_all({after(0.05), after(30)}, 0.3))
test_equal("after(0)", 0, wait_for(after(0)))

-- wait_any()
list = {after(1), async(routine_id("twice"), {4, 0.05}), after(30)}
test_equal("wait_any()", {2, 8}, wait_any(list))
list = {list[1], list[3]}
test_equal("wait_any(), the next", {1, 0}, wait_any(list))
test_equal("wait_any(), a limit", TIMED_OUT, wait_any({list[2]}, 0.05))

-- events
atom e = new_event()
test_false("no signal", is_done(e))
signal(e)
signal(e, "two")
test_true("a signal", is_done(e))
test_equal("the first signal", 0, wait_for(e))
test_equal("the second", "two", wait_for(e))
test_equal("no third", TIMED_OUT, wait_for(e, 0.02))
procedure send(atom event, integer n)
	for i = 1 to n do
		signal(event, i)
		wait_for(after(0.01))
	end for
	signal(event, "end")
end procedure
j = async(routine_id("send"), {e, 5})
sequence got = {}
while 1 do
	object x = wait_for(e)
	if sequence(x) then
		exit
	end if
	got &= x
end while
test_equal("values through an event", {1, 2, 3, 4, 5}, got)
wait_for(j)
integer woken = 0
procedure one_signal(atom event)
	if not was_cancelled(wait_for(event)) then
		woken += 1
	end if
end procedure
list = {async(routine_id("one_signal"), {e}), async(routine_id("one_signal"), {e})}
let_others_go()
signal(e)
let_others_go()
test_equal("one signal, one wait", 1, woken)
cancel(e)
wait_all(list)
test_equal("cancel() lets the other go", 1, woken)
signal(e)
test_true("a cancelled event stays so", was_cancelled(wait_for(e)))

-- cancelling a job
sequence log_ = {}
function long_job()
	object r = wait_for(after(30))
	log_ = append(log_, {was_cancelled(r), cancelled()})
	r = wait_for(after(30))    -- at once too
	log_ = append(log_, {was_cancelled(r), was_cancelled(wait_any({after(30)}))})
	return "over"
end function
j = async(routine_id("long_job"), {})
let_others_go()
t0 = time()
cancel(j)
test_true("a cancelled job", was_cancelled(wait_for(j)))
let_others_go()
test_equal("the job could tidy up", {{1, 1}, {1, 1}}, log_)
test_true("at once", time() - t0 < 10)
test_true("it stays cancelled", was_cancelled(wait_for(j)))
j = async(routine_id("long_job"), {})
cancel(j)
let_others_go()
test_equal("cancelled before it began", 2, length(log_))
test_true("its result", was_cancelled(wait_for(j)))
j = async(routine_id("twice"), {1, 0})
wait_for(j)
cancel(j)
test_equal("cancel() when it is over", 2, wait_for(j))
test_false("cancelled() outside a job", cancelled())

-- a job that calculates
integer rounds = 0
procedure busy()
	while not cancelled() do
		rounds += 1
		task_yield()
	end while
	trace_ = "stopped"
end procedure
j = async(routine_id("busy"), {})
t0 = time()
while rounds <= 1000 and time() < t0 + 10 do
	wait_for(after(0.05))
end while
cancel(j)
let_others_go()
test_equal("a busy job sees cancelled()", "stopped", trace_)
test_true("timers work beside it, and it is not slowed", rounds > 1000)

-- jobs in jobs, and waits in nested and recursive calls
function tree(integer n)
	if n = 0 then
		wait_for(after(0.01))
		return 1
	end if
	atom left = async(routine_id("tree"), {n - 1})
	integer here = tree(n - 1)
	return here + wait_for(left)
end function
test_equal("a tree of jobs", 64, tree(6))

-- handles
function drops()
	async(routine_id("note"), {"kept going", 0.02})
	return 0
end function
trace_ = ""
drops()
t0 = time()
while length(trace_) = 0 and time() < t0 + 10 do
	wait_for(after(0.02))
end while
test_equal("a job nobody holds", "kept going", trace_)
function pair()
	return {after(0), {async(routine_id("twice"), {5, 0})}}
end function
j = async(routine_id("pair"), {})
object p = wait_for(j)
test_equal("operations in a result", 10, wait_for(p[2][1]))
j = 0
p = 0
wait_for(after(0.01))
test_true("still in order", 1)

-- beside ordinary tasks
integer frames = 0, stop_frames = 0
atom ten_frames = new_event()
procedure frame_loop()
	while not stop_frames do
		frames += 1
		if frames = 10 then
			signal(ten_frames)
		end if
		task_yield()
	end while
end procedure
atom ft = task_create(routine_id("frame_loop"), {})
task_schedule(ft, {0.01, 0.02})
-- No count of frames in a fixed time: macOS can sleep for several times as
-- long as it was asked to.
atom frames_start = time()
test_false("a real-time task goes on", timed_out(wait_for(ten_frames, 10)))
test_true("and keeps its pace", time() - frames_start >= 0.05)
stop_frames = 1

-- jobs that fail
function message_of(object job)
	try
		return {"no error", wait_for(job)}
	catch e
		return e["message"]
	end try
end function

j = async(routine_id("fail_late"), {"too bad", 0.02})
test_equal("an error goes to who waits", "too bad", message_of(j))
test_equal("again", "too bad", message_of(j))
test_true("is_done()", is_done(j))
j = async(routine_id("fail_late"), {"earlier", 0})
while not is_done(j) do
	wait_for(after(0.01))
end while
test_equal("an error from before the wait", "earlier", message_of(j))

map got_error = {=>}
try
	wait_for(async(routine_id("twice"), {"abc" & 1.5, "x"}))
catch problem
	got_error = problem
end try
test_equal("where it happened", "twice", got_error["stack"][1]["routine"])

procedure pass_on()
	wait_for(async(routine_id("fail_late"), {"deep", 0.01}))
end procedure
test_equal("through a job that waits for a job", "deep", message_of(async(routine_id("pass_on"))))

function all_of(sequence jobs_)
	try
		return wait_all(jobs_)
	catch e
		return e["message"]
	end try
end function
test_equal("wait_all()", "second", all_of({async(routine_id("twice"), {1, 0}),
	async(routine_id("fail_late"), {"second", 0.01}), async(routine_id("fail_late"), {"third", 0.03})}))

procedure first_of()
	object x = wait_any({async(routine_id("fail_late"), {"first", 0.01}), after(1)})
end procedure
test_equal("wait_any()", "first", message_of(async(routine_id("first_of"))))

procedure fail_after(atom event)
	wait_for(event)
	throw("after the limit")
end procedure
atom go_on = new_event()
object limited = async(routine_id("fail_after"), {go_on})
test_true("a timeout first", timed_out(wait_for(limited, 0.01)))
limited = 0 -- somebody waited: they do not want it any more
signal(go_on)
j = async(routine_id("fail_late"), {"cancelled", 0.02})
wait_for(after(0))
cancel(j)
test_equal("a cancelled job does not fail", {"no error", CANCELLED}, message_of(j))

sequence noted = {}
procedure note_error(object e)
	noted = append(noted, e["message"])
end procedure
procedure until_noted(integer n)
	atom stop_at = time() + 10
	while length(noted) < n and time() < stop_at do
		wait_for(after(0.01))
	end while
end procedure
test_equal("on_job_error()", -1, on_job_error(routine_id("note_error")))
async(routine_id("fail_late"), {"lost", 0.01})
object dropped_later = async(routine_id("fail_late"), {"dropped", 0})
until_noted(1)
while not is_done(dropped_later) do
	wait_for(after(0.01))
end while
test_equal("only the lost one", {"lost"}, noted)
dropped_later = 0
until_noted(2)
test_equal("and the dropped one", {"lost", "dropped"}, noted)
test_equal("on_job_error(-1)", routine_id("note_error"), on_job_error(-1))

-- Jobs whose timers are due again before all others had their turn must not keep
-- a task that only yields from going on.
integer all_busy = 0, done = 0, turns = 0
procedure often_due()
	for i = 1 to 30 do
		all_busy = all_busy or i = 3 -- before that there are gaps
		wait_for(after(0.001))
		atom till = time() + 0.002
		while time() < till do
		end while
	end for
	done = 1 -- and with fewer jobs too
end procedure
procedure only_yields()
	while not done do
		turns += all_busy
		task_yield()
	end while
end procedure
sequence crowd = {}
for i = 1 to 5 do
	crowd = append(crowd, async(routine_id("often_due")))
end for
crowd = append(crowd, async(routine_id("only_yields")))
object all_done = wait_all(crowd)
test_true(sprintf("a task that yields goes on while others are woken (%d turns)", turns), turns >= 20)

t0 = time()
while length(task_list()) > 1 and time() < t0 + 10 do
	task_yield()
end while
test_true("is_alone()", is_alone())
test_equal("no tasks are left behind", 1, length(task_list()))

sequence myself = {cmd[1]}
ifdef not EUC then
	myself &= option_switches() & {cmd[2]}
end ifdef
sequence stuck_command = build_commandline(myself & {"--stuck"})
ifdef WINDOWS then
	stuck_command = "cmd /c " & stuck_command & " > NUL 2> NUL"
elsedef
	stuck_command &= " > /dev/null 2> /dev/null"
end ifdef
-- 7 from on_crash(), or 1 with neu's -batch
procedure stops_program(sequence how)
	sequence line = build_commandline(myself & {how})
	object ignored = delete_file("unwatched.err")
	ifdef WINDOWS then
		line = "cmd /c " & line & " > NUL 2> NUL"
	elsedef
		line &= " > /dev/null 2> /dev/null"
	end ifdef
	test_equal(how & ": the program stops", 1, system_exec(line, 2))
	object text = read_file("unwatched.err", TEXT_MODE)
	if atom(text) then
		text = "no report"
	end if
	test_true(how & ": the message", match("nobody looks", text) > 0)
	ifdef not EUC then
		-- a translated program only knows the place of an error that was caught
		test_true(how & ": the place", match("fail_late", text) > 0)
	end ifdef
	ignored = delete_file("unwatched.err")
end procedure
stops_program("--unwatched")
stops_program("--dropped")
test_true("a wait that nothing can end is an error", find(system_exec(stuck_command, 2), {1, 7}) > 0)

-- a wrong procedure for errors is told at once, not at the first error
for wrong in {"x", -2, routine_id("twice"), routine_id("nothing")} do
	integer told = 0
	try
		on_job_error(wrong)
	catch e_
		told = 1
	end try
	test_true("on_job_error() of something else", told)
end for

test_report()

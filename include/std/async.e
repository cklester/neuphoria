--****
-- == Asynchronous Work
--
-- <<LEVELTOC level=2 depth=4>>
--
-- Start work that takes time, and wait for it without stopping the rest of
-- the program.
--
-- <eucode>
-- include std/async.e
-- include std/net/webclient.e
--
-- function check(sequence url)
--     sequence r = http_get(url)      -- only this job waits here
--     if is_error(r) then
--         return url & ": " & r[2]
--     end if
--     return sprintf("%s: %d", {url, r[HTTP_STATUS]})
-- end function
--
-- sequence jobs = {}
-- for i = 1 to length(sites) do
--     jobs = append(jobs, async(check, {sites[i]}))
-- end for
-- sequence results = wait_all(jobs)
-- </eucode>
--
-- === How it works
--
-- [[:async]] starts a routine as a **job** and returns at once. [[:wait_for]]
-- waits for a job, a timer ([[:after]]) or an event ([[:new_event]]). These
-- three are called **operations**. While one task waits, the others run.
--
-- Everything here is built on Euphoria's tasks, which take turns on one
-- processor. So:
-- * Any routine can wait, and nothing about the way it is called changes. Its
--   caller waits too, and so does its caller's caller, up to the start of the
--   job.
-- * Two jobs never run at the same moment. A variable can only change under
--   you while you wait or call ##task_yield##.
-- * A job that calculates for a long time without waiting holds up all the
--   others. Call ##task_yield## in its loop.
--
-- === With a window
--
-- The loop that draws the window must not wait: start jobs from it instead,
-- and call ##task_yield## once for each frame to give them their turn.
--
-- <eucode>
-- atom job = 0
-- while not WindowShouldClose() do
--     BeginDrawing()
--     if GuiButton({20, 20, 100, 30}, "Check") then
--         job = async(check, {url})
--     end if
--     if GuiButton({130, 20, 100, 30}, "Cancel") and job then
--         cancel(job)
--     end if
--     EndDrawing()
--     task_yield()
-- end while
-- </eucode>
--
-- === When the program ends
--
-- A program ends when its main part does, even if there are jobs left. Use
-- [[:wait_all]] to let them finish.
--
-- === When a job fails
--
-- An error in a job goes to whoever waits for it: [[:wait_for]] has the error
-- then, as if it had called the routine itself. A ##try## around it catches it:
--
-- <eucode>
-- atom job = async(check, {site})
-- try
--     puts(1, wait_for(job))
-- catch problem
--     puts(1, site & ": " & problem["message"])
-- end try
-- </eucode>
--
-- If the program lets go of a job without ever waiting for it, its error stops
-- the program, as it does anywhere else. Use [[:on_job_error]] to have it go to
-- a routine of yours instead. The error of a job that you keep waits for you, so
-- do look at every job that you keep. What goes wrong in a job after it was
-- cancelled is ignored.
--

namespace async

include std/error.e
include std/map.e
include std/sort.e

constant M_ROUTINE_INFO = 114

-- an operation
enum
	O_KIND,
	O_DONE,    -- it has its result
	O_VALUE,   -- the result; an event's signals that nobody has taken yet
	O_TASK,    -- a job's task, or -1 when it has ended
	O_DUE,     -- when a timer is due
	O_KEPT,    -- 0 once the program has no more use for it
	O_FAILED,  -- 1 if a job's result is an error
	O_WAITED   -- 1 once someone waited for a job: its error is theirs

enum JOB, TIMER, EVENT

map:map ops = map:new()       -- id -> operation
map:map jobs = map:new()      -- task -> id of its job
atom next_id = 1

-- Operations the program has let go of. The delete routine may run at any
-- moment, in the middle of a change to the maps too, so it only makes a note.
sequence dropped = {}

-- a waiting task
enum W_TASK, W_IDS, W_UNTIL
sequence waiters = {}

sequence timers = {}          -- ids
sequence pollers = {}         -- functions

-- the task that wakes the others
atom watcher = -1
integer woken = 0             -- how many were woken and have not had their turn yet
integer stuck = 0             -- nothing could wake anyone any more

--****
-- === Results

public constant
	--** what [[:wait_for]] returns if the operation was cancelled, or the job
	-- that waits
	CANCELLED = {-2000, "cancelled"},
	--** what [[:wait_for]] returns when its time is up
	TIMED_OUT = {-2001, "timed out"}

--**
-- tells whether a result means that the time was up.
--
-- Parameters:
--   # ##result## : an object from [[:wait_for]], [[:wait_any]] or
--     [[:wait_all]]
--
-- Returns:
--   An **integer**, 1 if it does and 0 if not.

public function timed_out(object result)
	return equal(result, TIMED_OUT)
end function

--**
-- tells whether a result means that the work was cancelled.
--
-- Parameters:
--   # ##result## : an object from [[:wait_for]], [[:wait_any]] or
--     [[:wait_all]], or from a function that waits, such as ##http_get##
--
-- Returns:
--   An **integer**, 1 if it does and 0 if not.
--
-- See Also:
--   [[:cancel]], [[:cancelled]]

public function was_cancelled(object result)
	return equal(result, CANCELLED)
end function

-- Operations ---------------------------------------------------------------

procedure on_drop(object id)
	dropped &= id + 0 -- a new number: the object itself is about to be freed
end procedure
constant ON_DROP = on_drop

function new_op(integer kind, object value, atom due = 0)
	atom id = next_id
	next_id += 1
	map:put(ops, id, {kind, 0, value, -1, due, 1, 0, 0})
	return id
end function

-- what the program gets: the id, as a number that tells when it is let go of
function handle(atom id)
	return delete_routine(id, ON_DROP)
end function

procedure forget_timer(atom id)
	integer k = find(id, timers)
	if k then
		timers = eu:remove(timers, k)
	end if
end procedure

-- For an error that nobody can get any more: a task without a try, so that it
-- stops the program.
procedure fail(object problem)
	throw(problem)
end procedure
constant FAIL = fail

object error_routine = -1

procedure nobody_waits(sequence op)
	if op[O_FAILED] and not op[O_WAITED] then
		if equal(error_routine, -1) then
			task_schedule(task_create(FAIL, {op[O_VALUE]}), 1)
		else
			call_proc(error_routine, {op[O_VALUE]})
		end if
	end if
end procedure

procedure sweep()
	while length(dropped) do
		atom id = dropped[$]
		dropped = dropped[1 .. $ - 1]
		sequence op = map:get(ops, id)
		if op[O_KIND] = JOB and op[O_TASK] != -1 then
			op[O_KEPT] = 0 -- run_job() forgets it
			map:put(ops, id, op)
		else
			forget_timer(id)
			map:remove(ops, id)
			nobody_waits(op)
		end if
	end while
end procedure

function op_id(object x, sequence name)
	if atom(x) then
		if map:has(ops, x + 0) then
			return x + 0
		end if
	end if
	error:crash(name & ": this is not a job, a timer or an event")
end function

-- op_id() for one that somebody waits for
function wait_id(object x, sequence name)
	atom id = op_id(x, name)
	sequence op = map:get(ops, id)
	if op[O_KIND] = JOB and not op[O_WAITED] then
		op[O_WAITED] = 1
		map:put(ops, id, op)
	end if
	return id
end function

procedure wake(integer w)
	atom t = waiters[w][W_TASK]
	waiters = eu:remove(waiters, w)
	woken += 1
	task_schedule(t, 1)
end procedure

procedure wake_those_for(atom id)
	for w = length(waiters) to 1 by -1 do
		if find(id, waiters[w][W_IDS]) then
			wake(w)
		end if
	end for
end procedure

procedure finish(atom id, object value)
	sequence op = map:get(ops, id)
	if op[O_DONE] then
		return
	end if
	op[O_DONE] = 1
	op[O_VALUE] = value
	map:put(ops, id, op)
	forget_timer(id)
	wake_those_for(id)
end procedure

-- {value} if there is one to take, or {} if not. Throws the error of a job that
-- failed.
function take(atom id)
	sequence op = map:get(ops, id)
	if op[O_DONE] then
		if op[O_FAILED] then
			throw(op[O_VALUE])
		end if
		return {op[O_VALUE]}
	end if
	if op[O_KIND] = EVENT then
		if length(op[O_VALUE]) then
			object value = op[O_VALUE][1]
			op[O_VALUE] = op[O_VALUE][2 .. $]
			map:put(ops, id, op)
			return {value}
		end if
	elsif op[O_KIND] = TIMER then
		if time() >= op[O_DUE] then
			finish(id, 0)
			return {0}
		end if
	end if
	return {}
end function

-- The watcher --------------------------------------------------------------

constant LONGEST = 0.05 -- seconds between two looks

-- While others work, the watcher looks often for a short time after it woke
-- somebody, as a visitor who got an answer may soon ask again. Otherwise it looks
-- seldom, to leave the time to the others.
constant OFTEN = 0.0001, SELDOM = 0.002, LIVELY = 0.005
atom lively_until = 0

function pause_for_others()
	atom now = time()
	if woken then
		lively_until = now + LIVELY
	end if
	if now < lively_until then
		return OFTEN
	end if
	return SELDOM
end function

-- can a task run, other than this one and the watcher?
function others_active()
	sequence all = task_list()
	atom me = task_self()
	for i = 1 to length(all) do
		if all[i] != me and all[i] != watcher then
			if task_status(all[i]) = 1 then
				return 1
			end if
		end if
	end for
	return 0
end function

-- when the next timer or time limit is due, or 0 if there is none
function next_due()
	atom due = 0
	for i = 1 to length(timers) do
		sequence op = map:get(ops, timers[i])
		if due = 0 or op[O_DUE] < due then
			due = op[O_DUE]
		end if
	end for
	for w = 1 to length(waiters) do
		atom t = waiters[w][W_UNTIL]
		if t and (due = 0 or t < due) then
			due = t
		end if
	end for
	return due
end function

-- This task runs while there is something to watch. It is a real-time task,
-- so that Euphoria's scheduler puts the program to sleep between its turns
-- when no other task has anything to do.
procedure watch()
	while 1 do
		woken = 0
		sweep()

		-- Several can be due, when the system slept for longer than it was asked
		-- to. The task that is woken last has its turn first, so go from the
		-- latest to the earliest.
		atom now = time()
		sequence over = {}
		for i = 1 to length(timers) do
			sequence op = map:get(ops, timers[i])
			if now >= op[O_DUE] then
				over = append(over, {op[O_DUE], timers[i], TIMER})
			end if
		end for
		for w = 1 to length(waiters) do
			atom t = waiters[w][W_UNTIL]
			if t and now >= t then
				over = append(over, {t, waiters[w][W_TASK], 0})
			end if
		end for
		if length(over) > 1 then
			over = sort(over)
		end if
		for i = length(over) to 1 by -1 do
			if over[i][3] = TIMER then
				finish(over[i][2], 0)
			else
				for w = 1 to length(waiters) do
					if waiters[w][W_TASK] = over[i][2] then
						wake(w)
						exit
					end if
				end for
			end if
		end for

		atom due = next_due()
		atom pause = LONGEST
		if due then
			pause = due - time()
			if pause < 0.001 then
				pause = 0.001
			elsif pause > LONGEST then
				pause = LONGEST
			end if
		end if

		integer polled = length(pollers), idle = not others_active()
		if polled then
			-- With nothing else to do, a poller can wait for what it watches,
			-- and so see it at once.
			atom patience = 0
			if idle then
				patience = pause
				if polled > 1 then
					patience = 0.002
				end if
			end if
			sequence working = {}, asked = pollers
			for i = 1 to polled do
				if call_func(asked[i], {patience}) then
					working &= asked[i]
				end if
			end for
			pollers = working
			pause = 0
			if not idle then
				pause = pause_for_others()
			end if
		end if

		if length(waiters) = 0 and length(timers) = 0 and length(pollers) = 0 then
			-- end, so that task_list() has only the program's own tasks
			watcher = -1
			return
		else
			if not polled and not due and idle and not others_active() then
				-- let the task that waits tell: its call stack shows where
				stuck = 1
				wake(1)
			end if
			if pause = 0 and others_active() then
				pause = pause_for_others() -- or they would never have a turn
			end if
			task_schedule(task_self(), {pause, pause})
		end if
		task_yield()
	end while
end procedure
constant WATCH = watch

-- have the watcher look as soon as this task gives up its turn
procedure look_soon()
	if watcher = -1 then
		watcher = task_create(WATCH, {})
		task_schedule(watcher, {0.002, 0.002})
	end if
	-- Not before all who were woken had a turn: those whom it wakes go first, so
	-- that a few busy ones could keep the others waiting.
	if woken = 0 then
		task_schedule(watcher, {0, 0})
	end if
end procedure

--****
-- === Waiting

-- the operation of the job that is running, or 0
function this_job()
	return map:get(jobs, task_self(), 0)
end function

--**
-- tells whether the job that is running was cancelled.
--
-- Returns:
--   An **integer**, 1 if it was. 0 if not, or if no job is running.
--
-- Comments:
--   Only a job that calculates for a long time needs this. One that waits
--   learns it from the result of the wait: see [[:cancel]].
--
-- Example 1:
-- <eucode>
-- function count_primes(integer limit)
--     integer n = 0
--     for i = 2 to limit do
--         n += is_prime(i)
--         if remainder(i, 1000) = 0 then
--             task_yield()
--             if cancelled() then
--                 return 0
--             end if
--         end if
--     end for
--     return n
-- end function
-- </eucode>
--
-- See Also:
--   [[:cancel]], [[:was_cancelled]]

public function cancelled()
	atom id = this_job()
	if id = 0 then
		return 0
	end if
	-- a job that is not over has its result only if it was cancelled
	sequence op = map:get(ops, id)
	return op[O_DONE]
end function

function time_limit(atom timeout, sequence name)
	if timeout < 0 then
		error:crash(name & ": the timeout is negative")
	end if
	if timeout = 0 then
		return 0
	end if
	return time() + timeout
end function

-- let the others run until one of these operations may be over
procedure park(sequence ids, atom stop_at)
	atom me = task_self()
	if me = watcher then
		error:crash("wait_for: a poller cannot wait")
	end if
	waiters = append(waiters, {me, ids, stop_at})
	look_soon()
	task_suspend(me)
	task_yield()
	if woken then
		woken -= 1
	end if
	if stuck then
		stuck = 0
		error:crash("wait_for: nothing is left that could end this wait")
	end if
	for w = length(waiters) to 1 by -1 do
		-- something else than this file woke the task
		if waiters[w][W_TASK] = me then
			waiters = eu:remove(waiters, w)
		end if
	end for
end procedure

--**
-- waits for a job, a timer or an event, while other tasks run.
--
-- Parameters:
--   # ##op## : an atom, from [[:async]], [[:after]] or [[:new_event]]
--   # ##timeout## : an atom, the most seconds to wait, or 0, the default,
--     for no limit
--
-- Returns:
--   An **object**:
--   * for a job, what its function returned, or 0 for a procedure
--   * for a timer, 0
--   * for an event, the value it was signalled with
--   * [[:TIMED_OUT]] when the time is up. The operation goes on, and you can
--     wait for it again.
--   * [[:CANCELLED]] if the operation was cancelled, or the job that called
--     ##wait_for## was
--
-- Comments:
--   If the job failed, ##wait_for## has its error. A ##try## can catch it, any
--   number of times.
--
--   Several tasks can wait for the same job or timer, and it can be waited
--   for again when it is over: each gets the result. An event is different:
--   each signal goes to one wait.
--
--   If no task is left that could end the wait, the program stops with an
--   error message.
--
--   A task that was scheduled in real time is a time-shared one after it
--   waited.
--
-- Example 1:
-- <eucode>
-- wait_for(after(0.5))     -- half a second
--
-- object r = wait_for(job, 10)
-- if timed_out(r) then
--     cancel(job)
-- end if
-- </eucode>
--
-- See Also:
--   [[:wait_any]], [[:wait_all]], [[:is_done]]

public function wait_for(object op, atom timeout = 0)
	atom id = wait_id(op, "wait_for"), stop_at = time_limit(timeout, "wait_for")
	while 1 do
		sequence got = take(id)
		if length(got) then
			return got[1]
		end if
		if cancelled() then
			return CANCELLED
		end if
		if stop_at and time() >= stop_at then
			return TIMED_OUT
		end if
		park({id}, stop_at)
	end while
end function

--**
-- waits for the first of several operations.
--
-- Parameters:
--   # ##list## : a sequence of operations
--   # ##timeout## : an atom, the most seconds to wait, or 0 for no limit
--
-- Returns:
--   A **sequence**, ##{index, result}##: which one of the list it was, and its
--   result as from [[:wait_for]]. Or [[:TIMED_OUT]] when the time is up, or
--   [[:CANCELLED]] if the job that called ##wait_any## was cancelled.
--
-- Comments:
--   If several are over, it is the first of them in the list. To wait for
--   the next, remove that one.
--
-- Example 1:
-- <eucode>
-- while length(jobs) do
--     sequence r = wait_any(jobs)
--     show(r[2])
--     jobs = remove(jobs, r[1])
-- end while
-- </eucode>
--
-- See Also:
--   [[:wait_for]], [[:wait_all]]

public function wait_any(sequence list, atom timeout = 0)
	atom stop_at = time_limit(timeout, "wait_any")
	if length(list) = 0 then
		error:crash("wait_any: the list is empty")
	end if
	sequence ids = {}
	for i = 1 to length(list) do
		ids &= wait_id(list[i], "wait_any")
	end for
	while 1 do
		for i = 1 to length(ids) do
			sequence got = take(ids[i])
			if length(got) then
				return {i, got[1]}
			end if
		end for
		if cancelled() then
			return CANCELLED
		end if
		if stop_at and time() >= stop_at then
			return TIMED_OUT
		end if
		park(ids, stop_at)
	end while
end function

--**
-- waits for all of several operations.
--
-- Parameters:
--   # ##list## : a sequence of operations
--   # ##timeout## : an atom, the most seconds to wait for all of them
--     together, or 0 for no limit
--
-- Returns:
--   A **sequence**, the results in the order of the list. Those that were not
--   over when the time was up have [[:TIMED_OUT]] as theirs.
--
-- Comments:
--   If one of the jobs failed, ##wait_all## has its error, and returns nothing.
--   The others go on, and what goes wrong in those is ignored. To get the results of those, wait for each job on its own.
--
-- See Also:
--   [[:wait_for]], [[:wait_any]]

public function wait_all(sequence list, atom timeout = 0)
	atom stop_at = time_limit(timeout, "wait_all")
	sequence results = {}, ids = {}
	for i = 1 to length(list) do
		ids &= wait_id(list[i], "wait_all")
	end for
	for i = 1 to length(ids) do
		atom id = ids[i]
		while 1 do
			sequence got = take(id)
			if length(got) then
				results = append(results, got[1])
				exit
			end if
			if cancelled() then
				results = append(results, CANCELLED)
				exit
			end if
			if stop_at and time() >= stop_at then
				results = append(results, TIMED_OUT)
				exit
			end if
			park({id}, stop_at)
		end while
	end for
	return results
end function

--**
-- tells whether [[:wait_for]] would return at once. It does not wait.
--
-- Parameters:
--   # ##op## : an atom, an operation
--
-- Returns:
--   An **integer**, 1 if the operation is over, or, for an event, if there is
--   a signal to take. 0 if not.
--
-- Example 1:
-- <eucode>
-- -- once for each frame
-- if job and is_done(job) then
--     show(wait_for(job))
--     job = 0
-- end if
-- </eucode>

public function is_done(object op)
	sequence o = map:get(ops, op_id(op, "is_done"))
	if o[O_DONE] then
		return 1
	elsif o[O_KIND] = EVENT then
		return length(o[O_VALUE]) > 0
	elsif o[O_KIND] = TIMER then
		return time() >= o[O_DUE]
	end if
	return 0
end function

--****
-- === Operations

procedure run_job(atom id, routine rid, integer is_procedure, sequence args)
	object result = 0
	sweep()
	sequence op = map:get(ops, id)
	if op[O_DONE] then
		-- cancelled before it began
	elsif not op[O_KEPT] and equal(error_routine, -1) then
		-- nobody can wait for it: no try, so that the report of an error has
		-- the values of its variables
		if is_procedure then
			call_proc(rid, args)
		else
			result = call_func(rid, args)
		end if
	else
		try
			if is_procedure then
				call_proc(rid, args)
			else
				result = call_func(rid, args)
			end if
		catch problem
			result = problem
			op = map:get(ops, id)
			if not op[O_DONE] then
				op[O_FAILED] = 1
				map:put(ops, id, op)
			end if
		end try
	end if
	finish(id, result)
	if watcher != -1 then
		look_soon()
	end if
	map:remove(jobs, task_self())
	op = map:get(ops, id)
	if op[O_KEPT] then
		op[O_TASK] = -1
		map:put(ops, id, op)
	else
		map:remove(ops, id)
		if equal(error_routine, -1) and op[O_FAILED] and not op[O_WAITED] then
			throw(op[O_VALUE])
		end if
		nobody_waits(op)
	end if
end procedure
constant RUN_JOB = run_job

--**
-- has a procedure told of the errors of jobs that nobody waits for.
--
-- Parameters:
--   # ##rid## : a procedure with one parameter,
--     the error, or -1 for such errors to stop the program again
--
-- Returns:
--   An **integer**, what was set before.
--
-- Comments:
--   For a program that must keep running. The procedure should write the error
--   down, and must not wait.
--
-- Example 1:
-- <eucode>
-- procedure note_error(map problem)
--     puts(2, error_text(problem) & "\n")
-- end procedure
-- integer before = on_job_error(note_error)
-- </eucode>
--
-- See Also:
--   [[:async]], [[:error_text]]

public function on_job_error(object rid)
	object before = error_routine
	error_routine = rid
	return before
end function

--**
-- starts a routine as a job, and returns without waiting for it.
--
-- Parameters:
--   # ##rid## : a function or a procedure
--   # ##args## : a sequence, its arguments. All of them: the routine's
--     default values are not filled in.
--
-- Returns:
--   An **atom**, the job. [[:wait_for]] gives its result, and [[:cancel]]
--   stops it. You need not keep it, nor free it.
--
-- Comments:
--   The job starts when this task waits or yields for the first time.
--
--   The same routine can run as many jobs at once as you like. Each has its
--   own parameters and local variables.
--
--   Keep the job in an ##atom## or an ##object##, not in an ##integer##.
--
-- Example 1:
-- <eucode>
-- atom job = async(http_get, {"https://example.com/", {}, 30})
-- -- something else in the meantime
-- sequence r = wait_for(job)
-- </eucode>
--
-- See Also:
--   [[:wait_for]], [[:wait_all]], [[:cancel]]

public function async(object rid, sequence args = {})
	object info = machine_func(M_ROUTINE_INFO, rid)
	if atom(info) then
		error:crash("async: %v is not a function or a procedure", {rid})
	end if
	if length(args) != info[2] then
		error:crash("async: %s() takes %d arguments, but %d were given",
			{info[3], info[2], length(args)})
	end if
	sweep()
	atom id = new_op(JOB, 0)
	atom t = task_create(RUN_JOB, {id, rid, info[1], args})
	sequence op = map:get(ops, id)
	op[O_TASK] = t
	map:put(ops, id, op)
	map:put(jobs, t, id)
	task_schedule(t, 1)
	return handle(id)
end function

--**
-- makes a timer.
--
-- Parameters:
--   # ##seconds## : an atom, the seconds until it is over
--
-- Returns:
--   An **atom**, the timer.
--
-- Comments:
--   ##wait_for(after(2))## makes only the current task wait, where
--   ##sleep(2)## stops the whole program.
--
-- Example 1:
-- <eucode>
-- while not cancelled() do
--     check_all()
--     wait_for(after(60))
-- end while
-- </eucode>
--
-- See Also:
--   [[:wait_for]]

public function after(atom seconds)
	if seconds < 0 then
		error:crash("after: the number of seconds is negative")
	end if
	sweep()
	atom id = new_op(TIMER, 0, time() + seconds)
	timers &= id
	return handle(id)
end function

--**
-- makes an event, which one part of a program can wait for and another signal.
--
-- Returns:
--   An **atom**, the event.
--
-- Comments:
--   Signals are kept until somebody waits for them, in the order they came.
--   So an event is also a way to hand values from one job to another.
--
-- Example 1:
-- <eucode>
-- atom clicked = new_event()
--
-- -- in the call-back of a button
-- signal(clicked)
--
-- -- in a job
-- wait_for(clicked)
-- </eucode>
--
-- See Also:
--   [[:signal]], [[:wait_for]]

public function new_event()
	sweep()
	return handle(new_op(EVENT, {}))
end function

--**
-- signals an event. It never waits.
--
-- Parameters:
--   # ##event## : an atom from [[:new_event]]
--   # ##value## : an object that [[:wait_for]] shall return
--
-- Comments:
--   This is safe in a call-back from a C library.
--
--   Nothing happens if the event was cancelled.
--
-- See Also:
--   [[:new_event]]

public procedure signal(object event, object value = 0)
	atom id = op_id(event, "signal")
	sequence op = map:get(ops, id)
	if op[O_KIND] != EVENT then
		error:crash("signal: this is not an event")
	end if
	if op[O_DONE] then
		return
	end if
	op[O_VALUE] = append(op[O_VALUE], value)
	map:put(ops, id, op)
	wake_those_for(id)
end procedure

--**
-- cancels an operation.
--
-- Parameters:
--   # ##op## : an atom, a job, a timer or an event
--
-- Comments:
--   Those who wait for the operation get [[:CANCELLED]] at once, as do those
--   who wait for it later.
--
--   A job is not cut off in the middle, so that it can put things in order.
--   Instead, what it waits for ends at once with [[:CANCELLED]], and so does
--   every wait after that. ##http_get## stops its download then, and returns
--   the same. So a job that returns when a wait or a request fails needs
--   nothing more. One that calculates can ask [[:cancelled]].
--
--   Jobs that it started go on, unless you cancel them too.
--
--   Nothing happens if the operation is over.
--
-- See Also:
--   [[:cancelled]], [[:was_cancelled]]

public procedure cancel(object op)
	atom id = op_id(op, "cancel")
	sequence o = map:get(ops, id)
	finish(id, CANCELLED)
	if o[O_KIND] = JOB then
		for w = 1 to length(waiters) do
			if waiters[w][W_TASK] = o[O_TASK] then
				wake(w)
				exit
			end if
		end for
	end if
end procedure

--****
-- === For libraries
--
-- These are for a library that makes its own kind of work wait here, as
-- ##std/net/webclient.e## does.

--**
-- has a function called again and again while tasks wait.
--
-- Parameters:
--   # ##rid## : a function. It gets the most
--     seconds it may wait, which is 0 when other tasks have work to do. It
--     returns 1 while there is something left to watch. After it returned 0
--     it is not called any more, until ##add_poller## is called again.
--
-- Comments:
--   The function looks whether its work has made progress, and calls
--   [[:signal]] for what is over. It must not call [[:wait_for]].
--
--   Nothing happens if the function is there already.

public procedure add_poller(routine rid)
	if not find(rid, pollers) then
		pollers = append(pollers, rid)
	end if
	look_soon()
end procedure

--**
-- tells whether no other task has anything to do, now or later, so that the
-- current one may as well stop the whole program while it waits.
--
-- Returns:
--   An **integer**, 1 if so and 0 if not.

public function is_alone()
	return length(pollers) = 0 and next_due() = 0 and not others_active()
end function

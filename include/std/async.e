--****
-- # Jobs in the background
--
-- Starts work that takes time, such as a download, and waits for it while the rest of the program goes
-- on.
--
-- ```
-- include std/async.e
-- include std/net/webclient.e
--
-- function check(sequence url)
--     sequence r = http_get(url)          -- only this job waits here
--     if is_error(r) then
--         return url & ": " & r[2]
--     end if
--     return sprintf("%s: %d", {url, r[HTTP_STATUS]})
-- end function
--
-- sequence jobs = {}
-- for site in {"https://example.com/", "https://example.org/"} do
--     jobs = append(jobs, async(check, {site}))
-- end for
-- for answer in wait_all(jobs) do
--     puts(1, answer & "\n")
-- end for
-- ```
--
-- ## How it works
--
-- You can wait for three things:
--
-- | | Made by | Is over |
-- | --- | --- | --- |
-- | a **job** | [`async`] | when its routine returns |
-- | a **timer** | [`after`] | when its time has passed |
-- | an **event** | [`new_event`] | when somebody calls [`signal`] |
--
-- [`wait_for`] waits for one of them. Meanwhile the others run.
--
-- Jobs are [tasks](task.md), which take turns on one processor. So:
--
-- - Any routine can wait. Those who called it wait too, up to the start of the job.
-- - Two jobs never run at the same moment. A variable can only change while you wait, or call
--   [`task_yield`].
-- - A job that calculates for a long time holds up all others. Call [`task_yield`] in its loop.
--
-- ## With a window
--
-- The loop that draws the window must not wait. Start jobs from it, and call [`task_yield`] once for each
-- picture, so that they get their turn:
--
-- ```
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
-- ```
--
-- ## When the program ends
--
-- The program ends when its main part does, even if there are jobs left. Use [`wait_all`] to let them
-- finish.
--
-- ## When a job fails
--
-- An error in a job goes to whoever waits for it, as if they had called the routine themselves. So `try`
-- catches it:
--
-- ```
-- atom job = async(check, {site})
-- try
--     puts(1, wait_for(job))
-- catch problem
--     puts(1, site & ": " & problem["message"])
-- end try
-- ```
--
-- | If nobody waits for the job | Its error |
-- | --- | --- |
-- | you did not keep it | stops the program, or goes to your [`on_job_error`] |
-- | you still keep it in a variable | stays there until you wait, so nobody hears of it |
-- | you cancelled it | is ignored |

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
integer in_round = 0          -- the watcher looks again once all others had a turn
integer stuck = 0             -- nothing could wake anyone any more

--****
-- ## Results

public constant
	--** what [`wait_for`] gives after [`cancel`]
	CANCELLED = {-2000, "cancelled"},
	--** what [`wait_for`] gives when its time is up
	TIMED_OUT = {-2001, "timed out"}

--**
-- Tells whether the time was up.
--
-- Parameters:
-- - `result`: what [`wait_for`], [`wait_any`] or one item of [`wait_all`] gave
--
-- Returns:
-- 1 if it was, or 0.

public function timed_out(object result)
	return equal(result, TIMED_OUT)
end function

--**
-- Tells whether the work was cancelled.
--
-- Parameters:
-- - `result`: what [`wait_for`], [`wait_any`] or one item of [`wait_all`] gave, or a function that waits,
--   such as [`http_get`]
--
-- Returns:
-- 1 if it was, or 0.
--
-- See Also:
-- [`cancel`], [`cancelled`]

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
	if time() < lively_until then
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
			if woken then
				-- Those who were woken go before a task that only yielded. If this
				-- looked again at a set time, it could wake the next ones first,
				-- each time, and that task would never go on. So it takes its turn
				-- in the same line: it looks again when all had theirs.
				lively_until = time() + LIVELY
				in_round = 1
				task_schedule(task_self(), 1)
			else
				if pause = 0 and others_active() then
					pause = pause_for_others() -- or they would never have a turn
				end if
				task_schedule(task_self(), {pause, pause})
			end if
		end if
		task_yield()
		in_round = 0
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
	if woken = 0 and not in_round then
		task_schedule(watcher, {0, 0})
	end if
end procedure

--****
-- ## Waiting

-- the operation of the job that is running, or 0
function this_job()
	return map:get(jobs, task_self(), 0)
end function

--**
-- Tells whether the job that runs now was cancelled.
--
-- Returns:
-- 1 if it was. 0 if not, or outside of a job.
--
-- Comments:
-- Only a job that calculates for a long time needs this. One that waits learns it from what the wait
-- returns: see [`cancel`].
--
-- Example:
-- ```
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
-- ```
--
-- See Also:
-- [`cancel`], [`was_cancelled`]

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
-- Waits for a job, a timer or an event, while the others run.
--
-- Parameters:
-- - `op`: the job, timer or event
-- - `timeout`: the most seconds to wait, or 0 for no limit
--
-- Returns:
-- An object:
--
-- | For | Value |
-- | --- | --- |
-- | a job | what its function returned, or 0 for a procedure |
-- | a timer | 0 |
-- | an event | the value from [`signal`] |
-- | anything, when the time is up | [`TIMED_OUT`]. It goes on, and you can wait again. |
-- | anything that was cancelled | [`CANCELLED`]. You get this too if the job that waits was cancelled. |
--
-- Comments:
-- You can wait for the same job or timer several times, and from several places: each gets the result. Of
-- an event, each signal goes to one of those who wait.
--
-- A task with times, from [`task_schedule`], has none any more after it waited.
--
-- Errors:
-- If the job failed, you get its error. It is also an error if nothing is left that could end the wait.
--
-- Example:
-- ```
-- wait_for(after(0.5))               -- half a second
--
-- object r = wait_for(job, 10)
-- if timed_out(r) then
--     cancel(job)
-- end if
-- ```
--
-- See Also:
-- [`wait_any`], [`wait_all`], [`is_done`]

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
-- Waits for the first of several jobs, timers and events.
--
-- Parameters:
-- - `list`: a sequence of them, not empty
-- - `timeout`: the most seconds to wait, or 0 for no limit
--
-- Returns:
-- A sequence, `{index, result}`: its place in the list, and what [`wait_for`] would give. Or [`TIMED_OUT`]
-- or [`CANCELLED`], as with [`wait_for`].
--
-- Comments:
-- If several are over, you get the one that is first in the list. Remove it to wait for the next.
--
-- Example:
-- ```
-- while length(jobs) do
--     sequence r = wait_any(jobs)
--     show(r[2])
--     jobs = remove(jobs, r[1])
-- end while
-- ```
--
-- See Also:
-- [`wait_for`], [`wait_all`]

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
-- Waits for all of several jobs, timers and events.
--
-- Parameters:
-- - `list`: a sequence of them
-- - `timeout`: the most seconds to wait for all together, or 0 for no limit
--
-- Returns:
-- A sequence, the results in the order of the list. Those that were not over in time have [`TIMED_OUT`].
--
-- Errors:
-- If one of the jobs failed, you get its error and no results. The others go on, and their errors are
-- ignored. To see how each one ended, call [`wait_for`] for each.
--
-- See Also:
-- [`wait_for`], [`wait_any`]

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
-- Tells whether [`wait_for`] would return at once. It does not wait.
--
-- Parameters:
-- - `op`: the job, timer or event
--
-- Returns:
-- 1 if it is over, or for an event, if there is a signal to take. Otherwise 0.
--
-- Example:
-- ```
-- -- once for each picture
-- if job and is_done(job) then
--     show(wait_for(job))
--     job = 0
-- end if
-- ```
--
-- See Also:
-- [`wait_for`]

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
-- ## Jobs, timers and events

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
-- Says which procedure gets the errors of jobs that nobody waits for. Without one, such an error stops the
-- program.
--
-- Parameters:
-- - `rid`: a procedure with one parameter, the error, or -1 for none
--
-- Returns:
-- What was set before.
--
-- Comments:
-- This is for a program that has to keep running. The procedure should write the error down. It must not
-- wait.
--
-- Example:
-- ```
-- procedure note_error(map problem)
--     puts(2, error_text(problem) & "\n")
-- end procedure
-- on_job_error(note_error)
-- ```
--
-- See Also:
-- [`async`], [`error_text`]

public function on_job_error(object rid)
	if not equal(rid, -1) then
		object info = machine_func(M_ROUTINE_INFO, rid)
		if atom(info) or not info[1] or info[2] != 1 then
			error:crash("on_job_error: this is not a procedure with one parameter")
		end if
	end if
	object before = error_routine
	error_routine = rid
	return before
end function

--**
-- Starts a routine as a job, and returns without waiting for it.
--
-- Parameters:
-- - `rid`: a function or a procedure
-- - `args`: a sequence with the values for its parameters. It has to have all of them, also those with a
--   default.
--
-- Returns:
-- An atom, the job, for [`wait_for`] and [`cancel`]. You need not free it.
--
-- Comments:
-- It begins when you wait or call [`task_yield`] for the first time.
--
-- The same routine can run as many times at once as you like. Each has its own copy of the variables in
-- it.
--
-- Keep the job in an `atom` or an `object`, not in an `integer`.
--
-- Example:
-- ```
-- atom job = async(http_get, {"https://example.com/", {}, 30})
-- -- something else in the meantime
-- sequence r = wait_for(job)
-- ```
--
-- See Also:
-- [`wait_for`], [`wait_all`], [`cancel`]

public function async(object rid, sequence args = {})
	object info = machine_func(M_ROUTINE_INFO, rid)
	if atom(info) then
		error:crash("async: %v is not a function or a procedure", {rid})
	end if
	if length(args) != info[2] then
		error:crash("async: %s() takes %d arguments, not %d",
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
-- Makes a timer.
--
-- Parameters:
-- - `seconds`: how long until it is over
--
-- Returns:
-- An atom, the timer.
--
-- Comments:
-- `wait_for(after(2))` makes only this task wait. `sleep(2)` stops all of them.
--
-- Example:
-- ```
-- while not cancelled() do
--     check_all()
--     wait_for(after(60))
-- end while
-- ```
--
-- See Also:
-- [`wait_for`], [`sleep`]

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
-- Makes an event, so that one part of the program can wait for another.
--
-- Returns:
-- An atom, the event.
--
-- Comments:
-- Signals are kept until somebody waits for them, in the order they came. So an event also hands values
-- from one job to another.
--
-- Example:
-- ```
-- atom clicked = new_event()
--
-- -- when a button is pressed
-- signal(clicked)
--
-- -- in a job
-- wait_for(clicked)
-- ```
--
-- See Also:
-- [`signal`], [`wait_for`]

public function new_event()
	sweep()
	return handle(new_op(EVENT, {}))
end function

--**
-- Signals an event. It does not wait.
--
-- Parameters:
-- - `event`: the event, from [`new_event`]
-- - `value`: what [`wait_for`] shall return
--
-- Comments:
-- A call-back from a C library can use this.
--
-- Nothing happens if the event was cancelled.
--
-- See Also:
-- [`new_event`]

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
-- Cancels a job, a timer or an event.
--
-- Parameters:
-- - `op`: the job, timer or event
--
-- Comments:
-- Whoever waits for it gets [`CANCELLED`] at once, and so does whoever waits later. Nothing happens if it
-- is over already.
--
-- A job is not cut off in the middle, so that it can tidy up. Instead, whatever it waits for ends with
-- [`CANCELLED`], now and from then on. [`http_get`] stops its download and returns the same. So a job that
-- returns when a wait or a download fails needs nothing more. One that calculates can ask [`cancelled`].
--
-- Jobs that it started go on, unless you cancel them too.
--
-- See Also:
-- [`cancelled`], [`was_cancelled`]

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
-- ## For libraries
--
-- For a library that has its own kind of work to wait for, as `std/net/webclient.e` does.

--**
-- Has a function called again and again while tasks wait.
--
-- Parameters:
-- - `rid`: the function. It gets the most seconds it may wait, which is 0 when other tasks have work to do.
--   It returns 1 while there is something left to watch. After a 0 it is not called any more, until you add
--   it again.
--
-- Comments:
-- The function looks whether its work has come further, and calls [`signal`] for what is over. It must not
-- call [`wait_for`].
--
-- Nothing happens if the function is there already.

public procedure add_poller(routine rid)
	if not find(rid, pollers) then
		pollers = append(pollers, rid)
	end if
	look_soon()
end procedure

--**
-- Tells whether no other task has anything to do, now or later. Then this one may as well stop the whole
-- program while it waits.
--
-- Returns:
-- 1 if so, or 0.

public function is_alone()
	return length(pollers) = 0 and next_due() = 0 and not others_active()
end function

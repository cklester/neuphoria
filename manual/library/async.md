<!-- Made from include/std/async.e by source/make_library.neu: change the comments there -->
# Jobs in the background

```euphoria
include std/async.e
```

Its namespace is `async`.

Starts work that takes time, such as a download, and waits for it while the rest of the program goes
on.

```euphoria
include std/async.e
include std/net/webclient.e

function check(sequence url)
    sequence r = http_get(url)          -- only this job waits here
    if is_error(r) then
        return url & ": " & r[2]
    end if
    return sprintf("%s: %d", {url, r[HTTP_STATUS]})
end function

sequence jobs = {}
for site in {"https://example.com/", "https://example.org/"} do
    jobs = append(jobs, async(check, {site}))
end for
for answer in wait_all(jobs) do
    puts(1, answer & "\n")
end for
```

- [How it works](#how-it-works)
- [With a window](#with-a-window)
- [When the program ends](#when-the-program-ends)
- [When a job fails](#when-a-job-fails)
- [Results](#results): [`timed_out`](#timed_out), [`was_cancelled`](#was_cancelled)
- [Waiting](#waiting): [`cancelled`](#cancelled), [`wait_for`](#wait_for), [`wait_any`](#wait_any), [`wait_all`](#wait_all), [`is_done`](#is_done)
- [Jobs, timers and events](#jobs-timers-and-events): [`on_job_error`](#on_job_error), [`async`](#async), [`after`](#after), [`new_event`](#new_event), [`signal`](#signal), [`cancel`](#cancel)
- [For libraries](#for-libraries): [`add_poller`](#add_poller), [`is_alone`](#is_alone)

## How it works

You can wait for three things:

| | Made by | Is over |
| --- | --- | --- |
| a **job** | [`async`] | when its routine returns |
| a **timer** | [`after`] | when its time has passed |
| an **event** | [`new_event`] | when somebody calls [`signal`] |

[`wait_for`] waits for one of them. Meanwhile the others run.

Jobs are [tasks](task.md), which take turns on one processor. So:

- Any routine can wait. Those who called it wait too, up to the start of the job.
- Two jobs never run at the same moment. A variable can only change while you wait, or call
  [`task_yield`].
- A job that calculates for a long time holds up all others. Call [`task_yield`] in its loop.

## With a window

The loop that draws the window must not wait. Start jobs from it, and call [`task_yield`] once for each
picture, so that they get their turn:

```euphoria
atom job = 0
while not WindowShouldClose() do
    BeginDrawing()
    if GuiButton({20, 20, 100, 30}, "Check") then
        job = async(check, {url})
    end if
    if GuiButton({130, 20, 100, 30}, "Cancel") and job then
        cancel(job)
    end if
    EndDrawing()
    task_yield()
end while
```

## When the program ends

The program ends when its main part does, even if there are jobs left. Use [`wait_all`] to let them
finish.

## When a job fails

An error in a job goes to whoever waits for it, as if they had called the routine themselves. So `try`
catches it:

```euphoria
atom job = async(check, {site})
try
    puts(1, wait_for(job))
catch problem
    puts(1, site & ": " & problem["message"])
end try
```

| If nobody waits for the job | Its error |
| --- | --- |
| you did not keep it | stops the program, or goes to your [`on_job_error`] |
| you still keep it in a variable | stays there until you wait, so nobody hears of it |
| you cancelled it | is ignored |

## Results

| Name | Meaning |
| --- | --- |
| `CANCELLED` | what [`wait_for`] gives after [`cancel`] |
| `TIMED_OUT` | what [`wait_for`] gives when its time is up |

### timed_out

```euphoria
function timed_out(object result)
```

Tells whether the time was up.

**Parameters:**

- `result`: what [`wait_for`], [`wait_any`] or one item of [`wait_all`] gave

**Returns:** 1 if it was, or 0.

### was_cancelled

```euphoria
function was_cancelled(object result)
```

Tells whether the work was cancelled.

**Parameters:**

- `result`: what [`wait_for`], [`wait_any`] or one item of [`wait_all`] gave, or a function that waits,
  such as [`http_get`]

**Returns:** 1 if it was, or 0.

**See also:** [`cancel`], [`cancelled`]

## Waiting

### cancelled

```euphoria
function cancelled()
```

Tells whether the job that runs now was cancelled.

**Returns:** 1 if it was. 0 if not, or outside of a job.

Only a job that calculates for a long time needs this. One that waits learns it from what the wait
returns: see [`cancel`].

**Example:**

```euphoria
function count_primes(integer limit)
    integer n = 0
    for i = 2 to limit do
        n += is_prime(i)
        if remainder(i, 1000) = 0 then
            task_yield()
            if cancelled() then
                return 0
            end if
        end if
    end for
    return n
end function
```

**See also:** [`cancel`], [`was_cancelled`]

### wait_for

```euphoria
function wait_for(object op, atom timeout = 0)
```

Waits for a job, a timer or an event, while the others run.

**Parameters:**

- `op`: the job, timer or event
- `timeout`: the most seconds to wait, or 0 for no limit

**Returns:** An object:

| For | Value |
| --- | --- |
| a job | what its function returned, or 0 for a procedure |
| a timer | 0 |
| an event | the value from [`signal`] |
| anything, when the time is up | [`TIMED_OUT`]. It goes on, and you can wait again. |
| anything that was cancelled | [`CANCELLED`]. You get this too if the job that waits was cancelled. |

You can wait for the same job or timer several times, and from several places: each gets the result. Of
an event, each signal goes to one of those who wait.

A task with times, from [`task_schedule`], has none any more after it waited.

**Errors:** If the job failed, you get its error. It is also an error if nothing is left that could end the wait.

**Example:**

```euphoria
wait_for(after(0.5))               -- half a second

object r = wait_for(job, 10)
if timed_out(r) then
    cancel(job)
end if
```

**See also:** [`wait_any`], [`wait_all`], [`is_done`]

### wait_any

```euphoria
function wait_any(sequence list, atom timeout = 0)
```

Waits for the first of several jobs, timers and events.

**Parameters:**

- `list`: a sequence of them, not empty
- `timeout`: the most seconds to wait, or 0 for no limit

**Returns:** A sequence, `{index, result}`: its place in the list, and what [`wait_for`] would give. Or [`TIMED_OUT`]
or [`CANCELLED`], as with [`wait_for`].

If several are over, you get the one that is first in the list. Remove it to wait for the next.

**Example:**

```euphoria
while length(jobs) do
    sequence r = wait_any(jobs)
    show(r[2])
    jobs = remove(jobs, r[1])
end while
```

**See also:** [`wait_for`], [`wait_all`]

### wait_all

```euphoria
function wait_all(sequence list, atom timeout = 0)
```

Waits for all of several jobs, timers and events.

**Parameters:**

- `list`: a sequence of them
- `timeout`: the most seconds to wait for all together, or 0 for no limit

**Returns:** A sequence, the results in the order of the list. Those that were not over in time have [`TIMED_OUT`].

**Errors:** If one of the jobs failed, you get its error and no results. The others go on, and their errors are
ignored. To see how each one ended, call [`wait_for`] for each.

**See also:** [`wait_for`], [`wait_any`]

### is_done

```euphoria
function is_done(object op)
```

Tells whether [`wait_for`] would return at once. It does not wait.

**Parameters:**

- `op`: the job, timer or event

**Returns:** 1 if it is over, or for an event, if there is a signal to take. Otherwise 0.

**Example:**

```euphoria
-- once for each picture
if job and is_done(job) then
    show(wait_for(job))
    job = 0
end if
```

**See also:** [`wait_for`]

## Jobs, timers and events

### on_job_error

```euphoria
function on_job_error(object rid)
```

Says which procedure gets the errors of jobs that nobody waits for. Without one, such an error stops the
program.

**Parameters:**

- `rid`: a procedure with one parameter, the error, or -1 for none

**Returns:** What was set before.

This is for a program that has to keep running. The procedure should write the error down. It must not
wait.

**Example:**

```euphoria
procedure note_error(map problem)
    puts(2, error_text(problem) & "\n")
end procedure
on_job_error(note_error)
```

**See also:** [`async`], [`error_text`]

### async

```euphoria
function async(object rid, sequence args = {})
```

Starts a routine as a job, and returns without waiting for it.

**Parameters:**

- `rid`: a function or a procedure
- `args`: a sequence with the values for its parameters. It has to have all of them, also those with a
  default.

**Returns:** An atom, the job, for [`wait_for`] and [`cancel`]. You need not free it.

It begins when you wait or call [`task_yield`] for the first time.

The same routine can run as many times at once as you like. Each has its own copy of the variables in
it.

Keep the job in an `atom` or an `object`, not in an `integer`.

**Example:**

```euphoria
atom job = async(http_get, {"https://example.com/", {}, 30})
-- something else in the meantime
sequence r = wait_for(job)
```

**See also:** [`wait_for`], [`wait_all`], [`cancel`]

### after

```euphoria
function after(atom seconds)
```

Makes a timer.

**Parameters:**

- `seconds`: how long until it is over

**Returns:** An atom, the timer.

`wait_for(after(2))` makes only this task wait. `sleep(2)` stops all of them.

**Example:**

```euphoria
while not cancelled() do
    check_all()
    wait_for(after(60))
end while
```

**See also:** [`wait_for`], [`sleep`]

### new_event

```euphoria
function new_event()
```

Makes an event, so that one part of the program can wait for another.

**Returns:** An atom, the event.

Signals are kept until somebody waits for them, in the order they came. So an event also hands values
from one job to another.

**Example:**

```euphoria
atom clicked = new_event()

-- when a button is pressed
signal(clicked)

-- in a job
wait_for(clicked)
```

**See also:** [`signal`], [`wait_for`]

### signal

```euphoria
procedure signal(object event, object value = 0)
```

Signals an event. It does not wait.

**Parameters:**

- `event`: the event, from [`new_event`]
- `value`: what [`wait_for`] shall return

A call-back from a C library can use this.

Nothing happens if the event was cancelled.

**See also:** [`new_event`]

### cancel

```euphoria
procedure cancel(object op)
```

Cancels a job, a timer or an event.

**Parameters:**

- `op`: the job, timer or event

Whoever waits for it gets [`CANCELLED`] at once, and so does whoever waits later. Nothing happens if it
is over already.

A job is not cut off in the middle, so that it can tidy up. Instead, whatever it waits for ends with
[`CANCELLED`], now and from then on. [`http_get`] stops its download and returns the same. So a job that
returns when a wait or a download fails needs nothing more. One that calculates can ask [`cancelled`].

Jobs that it started go on, unless you cancel them too.

**See also:** [`cancelled`], [`was_cancelled`]

## For libraries

For a library that has its own kind of work to wait for, as `std/net/webclient.e` does.

### add_poller

```euphoria
procedure add_poller(routine rid)
```

Has a function called again and again while tasks wait.

**Parameters:**

- `rid`: the function. It gets the most seconds it may wait, which is 0 when other tasks have work to do.
  It returns 1 while there is something left to watch. After a 0 it is not called any more, until you add
  it again.

The function looks whether its work has come further, and calls [`signal`] for what is over. It must not
call [`wait_for`].

Nothing happens if the function is there already.

### is_alone

```euphoria
function is_alone()
```

Tells whether no other task has anything to do, now or later. Then this one may as well stop the whole
program while it waits.

**Returns:** 1 if so, or 0.

[`CANCELLED`]: #results
[`TIMED_OUT`]: #results
[`after`]: #after
[`async`]: #async
[`cancel`]: #cancel
[`cancelled`]: #cancelled
[`error_text`]: error.md#error_text
[`http_get`]: net-webclient.md#http_get
[`is_done`]: #is_done
[`new_event`]: #new_event
[`on_job_error`]: #on_job_error
[`signal`]: #signal
[`sleep`]: os.md#sleep
[`task_schedule`]: task.md#task_schedule
[`task_yield`]: task.md#task_yield
[`wait_all`]: #wait_all
[`wait_any`]: #wait_any
[`wait_for`]: #wait_for
[`was_cancelled`]: #was_cancelled

<!-- Made from include/std/async.e by source/make_library.neu: change the comments there -->
# Jobs in the background

```euphoria
include std/async.e
```

Its namespace is `async`.

Start work that takes time, and wait for it without stopping the rest of
the program.

```euphoria
include std/async.e
include std/net/webclient.e

function check(sequence url)
    sequence r = http_get(url)      -- only this job waits here
    if is_error(r) then
        return url & ": " & r[2]
    end if
    return sprintf("%s: %d", {url, r[HTTP_STATUS]})
end function

sequence jobs = {}
for i = 1 to length(sites) do
    jobs = append(jobs, async(check, {sites[i]}))
end for
sequence results = wait_all(jobs)
```

- [How it works](#how-it-works)
- [With a window](#with-a-window)
- [When the program ends](#when-the-program-ends)
- [When a job fails](#when-a-job-fails)
- [Results](#results): [`timed_out`](#timed_out), [`was_cancelled`](#was_cancelled)
- [Waiting](#waiting): [`cancelled`](#cancelled), [`wait_for`](#wait_for), [`wait_any`](#wait_any), [`wait_all`](#wait_all), [`is_done`](#is_done)
- [Operations](#operations): [`on_job_error`](#on_job_error), [`async`](#async), [`after`](#after), [`new_event`](#new_event), [`signal`](#signal), [`cancel`](#cancel)
- [For libraries](#for-libraries): [`add_poller`](#add_poller), [`is_alone`](#is_alone)

## How it works

[`async`] starts a routine as a **job** and returns at once. [`wait_for`]
waits for a job, a timer ([`after`]) or an event ([`new_event`]). These
three are called **operations**. While one task waits, the others run.

Everything here is built on Neuphoria's tasks, which take turns on one
processor. So:

- Any routine can wait, and nothing about the way it is called changes. Its
  caller waits too, and so does its caller's caller, up to the start of the
  job.
- Two jobs never run at the same moment. A variable can only change under
  you while you wait or call `task_yield`.
- A job that calculates for a long time without waiting holds up all the
  others. Call `task_yield` in its loop.

## With a window

The loop that draws the window must not wait: start jobs from it instead,
and call `task_yield` once for each frame to give them their turn.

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

A program ends when its main part does, even if there are jobs left. Use
[`wait_all`] to let them finish.

## When a job fails

An error in a job goes to whoever waits for it: [`wait_for`] has the error
then, as if it had called the routine itself. A `try` around it catches it:

```euphoria
atom job = async(check, {site})
try
    puts(1, wait_for(job))
catch problem
    puts(1, site & ": " & problem["message"])
end try
```

If the program lets go of a job without ever waiting for it, its error stops
the program, as it does anywhere else. Use [`on_job_error`] to have it go to
a routine of yours instead. The error of a job that you keep waits for you, so
do look at every job that you keep. What goes wrong in a job after it was
cancelled is ignored.

## Results

| Name | Meaning |
| --- | --- |
| `CANCELLED` | What [`wait_for`] returns if the operation was cancelled, or the job that waits |
| `TIMED_OUT` | What [`wait_for`] returns when its time is up |

### timed_out

```euphoria
function timed_out(object result)
```

Tells whether a result means that the time was up.

**Parameters:**

- `result`: an object from [`wait_for`], [`wait_any`] or
  [`wait_all`]

**Returns:** An integer, 1 if it does and 0 if not.

### was_cancelled

```euphoria
function was_cancelled(object result)
```

Tells whether a result means that the work was cancelled.

**Parameters:**

- `result`: an object from [`wait_for`], [`wait_any`] or
  [`wait_all`], or from a function that waits, such as `http_get`

**Returns:** An integer, 1 if it does and 0 if not.

**See also:** [`cancel`], [`cancelled`]

## Waiting

### cancelled

```euphoria
function cancelled()
```

Tells whether the job that is running was cancelled.

**Returns:** An integer, 1 if it was. 0 if not, or if no job is running.

Only a job that calculates for a long time needs this. One that waits
learns it from the result of the wait: see [`cancel`].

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

Waits for a job, a timer or an event, while other tasks run.

**Parameters:**

- `op`: an atom, from [`async`], [`after`] or [`new_event`]
- `timeout`: an atom, the most seconds to wait, or 0, the default,
  for no limit

**Returns:** An object:

- for a job, what its function returned, or 0 for a procedure
- for a timer, 0
- for an event, the value it was signalled with
- [`TIMED_OUT`] when the time is up. The operation goes on, and you can
  wait for it again.
- [`CANCELLED`] if the operation was cancelled, or the job that called
  `wait_for` was

If the job failed, `wait_for` has its error. A `try` can catch it, any
number of times.

Several tasks can wait for the same job or timer, and it can be waited
for again when it is over: each gets the result. An event is different:
each signal goes to one wait.

If no task is left that could end the wait, the program stops with an
error message.

A task that was scheduled in real time is a time-shared one after it
waited.

**Example:**

```euphoria
wait_for(after(0.5))     -- half a second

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

Waits for the first of several operations.

**Parameters:**

- `list`: a sequence of operations
- `timeout`: an atom, the most seconds to wait, or 0 for no limit

**Returns:** A sequence, `{index, result}`: which one of the list it was, and its
result as from [`wait_for`]. Or [`TIMED_OUT`] when the time is up, or
[`CANCELLED`] if the job that called `wait_any` was cancelled.

If several are over, it is the first of them in the list. To wait for
the next, remove that one.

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

Waits for all of several operations.

**Parameters:**

- `list`: a sequence of operations
- `timeout`: an atom, the most seconds to wait for all of them
  together, or 0 for no limit

**Returns:** A sequence, the results in the order of the list. Those that were not
over when the time was up have [`TIMED_OUT`] as theirs.

If one of the jobs failed, `wait_all` has its error, and returns nothing.
The others go on, and what goes wrong in those is ignored. To get the results of those, wait for each job on its own.

**See also:** [`wait_for`], [`wait_any`]

### is_done

```euphoria
function is_done(object op)
```

Tells whether [`wait_for`] would return at once. It does not wait.

**Parameters:**

- `op`: an atom, an operation

**Returns:** An integer, 1 if the operation is over, or, for an event, if there is
a signal to take. 0 if not.

**Example:**

```euphoria
-- once for each frame
if job and is_done(job) then
    show(wait_for(job))
    job = 0
end if
```

## Operations

### on_job_error

```euphoria
function on_job_error(object rid)
```

Has a procedure told of the errors of jobs that nobody waits for.

**Parameters:**

- `rid`: a procedure with one parameter,
  the error, or -1 for such errors to stop the program again

**Returns:** An integer, what was set before.

For a program that must keep running. The procedure should write the error
down, and must not wait.

**Example:**

```euphoria
procedure note_error(map problem)
    puts(2, error_text(problem) & "\n")
end procedure
integer before = on_job_error(note_error)
```

**See also:** [`async`], [`error_text`]

### async

```euphoria
function async(object rid, sequence args = {})
```

Starts a routine as a job, and returns without waiting for it.

**Parameters:**

- `rid`: a function or a procedure
- `args`: a sequence, its arguments. All of them: the routine's
  default values are not filled in.

**Returns:** An atom, the job. [`wait_for`] gives its result, and [`cancel`]
stops it. You need not keep it, nor free it.

The job starts when this task waits or yields for the first time.

The same routine can run as many jobs at once as you like. Each has its
own parameters and local variables.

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

- `seconds`: an atom, the seconds until it is over

**Returns:** An atom, the timer.

`wait_for(after(2))` makes only the current task wait, where
`sleep(2)` stops the whole program.

**Example:**

```euphoria
while not cancelled() do
    check_all()
    wait_for(after(60))
end while
```

**See also:** [`wait_for`]

### new_event

```euphoria
function new_event()
```

Makes an event, which one part of a program can wait for and another signal.

**Returns:** An atom, the event.

Signals are kept until somebody waits for them, in the order they came.
So an event is also a way to hand values from one job to another.

**Example:**

```euphoria
atom clicked = new_event()

-- in the call-back of a button
signal(clicked)

-- in a job
wait_for(clicked)
```

**See also:** [`signal`], [`wait_for`]

### signal

```euphoria
procedure signal(object event, object value = 0)
```

Signals an event. It never waits.

**Parameters:**

- `event`: an atom from [`new_event`]
- `value`: an object that [`wait_for`] shall return

This is safe in a call-back from a C library.

Nothing happens if the event was cancelled.

**See also:** [`new_event`]

### cancel

```euphoria
procedure cancel(object op)
```

Cancels an operation.

**Parameters:**

- `op`: an atom, a job, a timer or an event

Those who wait for the operation get [`CANCELLED`] at once, as do those
who wait for it later.

A job is not cut off in the middle, so that it can put things in order.
Instead, what it waits for ends at once with [`CANCELLED`], and so does
every wait after that. `http_get` stops its download then, and returns
the same. So a job that returns when a wait or a request fails needs
nothing more. One that calculates can ask [`cancelled`].

Jobs that it started go on, unless you cancel them too.

Nothing happens if the operation is over.

**See also:** [`cancelled`], [`was_cancelled`]

## For libraries

These are for a library that makes its own kind of work wait here, as
`std/net/webclient.e` does.

### add_poller

```euphoria
procedure add_poller(routine rid)
```

Has a function called again and again while tasks wait.

**Parameters:**

- `rid`: a function. It gets the most
  seconds it may wait, which is 0 when other tasks have work to do. It
  returns 1 while there is something left to watch. After it returned 0
  it is not called any more, until `add_poller` is called again.

The function looks whether its work has made progress, and calls
[`signal`] for what is over. It must not call [`wait_for`].

Nothing happens if the function is there already.

### is_alone

```euphoria
function is_alone()
```

Tells whether no other task has anything to do, now or later, so that the
current one may as well stop the whole program while it waits.

**Returns:** An integer, 1 if so and 0 if not.

[`CANCELLED`]: #results
[`TIMED_OUT`]: #results
[`after`]: #after
[`async`]: #async
[`cancel`]: #cancel
[`cancelled`]: #cancelled
[`error_text`]: error.md#error_text
[`is_done`]: #is_done
[`new_event`]: #new_event
[`on_job_error`]: #on_job_error
[`signal`]: #signal
[`wait_all`]: #wait_all
[`wait_any`]: #wait_any
[`wait_for`]: #wait_for
[`was_cancelled`]: #was_cancelled

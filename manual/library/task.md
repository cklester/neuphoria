<!-- Made from include/std/task.e by source/make_library.neu: change the comments there -->
# Tasks

```euphoria
include std/task.e
```

Its namespace is `task`.

Several procedures that take turns, each at its own pace: for a game, or anything else that happens
again and again. [Multitasking](../guides/multitasking.md) explains it with examples. For work that
takes time and then is done, such as a download, [`std/async.e`](async.md) is easier.

All of these routines but [`task_delay`] are part of the language, and need no `include`.

```euphoria
procedure blink(string name, integer times)
    for i = 1 to times do
        printf(1, "%s %d\n", {name, i})
        task_yield()                     -- until the next turn
    end for
end procedure

atom lamp = task_create(blink, {"lamp", 3})
task_schedule(lamp, {0.1, 0.12})         -- every 0.1 to 0.12 seconds
while task_status(lamp) = 1 do
    task_yield()
end while
```

The program itself is a task too, with the number 0. When it ends, all others end with it.

A shared library made with `neuc -dll` or `-so` cannot have tasks: `neuc` gives an error.

## Routines

### task_delay

```euphoria
procedure task_delay(atom delaytime)
```

Waits, while the other tasks go on.

**Parameters:**

- `delaytime`: how long, in seconds, such as `0.5`

[`sleep`] stops all tasks for that time.

**Example:**

```euphoria
include std/task.e
task_delay(0.5)
```

**See also:** [`sleep`], [`task_yield`]

### task_clock_start

```euphoria
procedure task_clock_start()
```

Lets the clock of the tasks run again, after [`task_clock_stop`].

Each task goes on as if no time had passed.

**Example:**

```euphoria
include std/os.e
-- a pause in a game, until somebody presses a key
task_clock_stop()
while get_key() = -1 do
    sleep(0.01)
end while
task_clock_start()
```

**See also:** [`task_clock_stop`]

### task_clock_stop

```euphoria
procedure task_clock_stop()
```

Stops the clock of the tasks, for a pause. Tasks that are scheduled with times then get no turn.

Tasks without times go on, and so does [`time`].

**See also:** [`task_clock_start`], [`task_suspend`]

### task_create

```euphoria
function task_create(integer rid, sequence args)
```

Makes a task from a procedure. It does not run before [`task_schedule`].

**Parameters:**

- `rid`: the procedure, such as `blink`, or its [`routine_id`]
- `args`: a sequence with the values for its parameters. It has to have all of them, also those with a
  default.

**Returns:** An atom, the number of the task. No other task ever gets the same one.

**Errors:** It is an error if `rid` is a function, or if the number of values is wrong. In a program made with
`neuc`, there can be at most 12.

Many tasks can use the same procedure. Each has its own copy of the variables in it. The variables
outside of procedures belong to all of them.

The task is over when its procedure ends.

**Example:**

```euphoria
procedure move(string ship, integer speed)
    while 1 do
        -- ... move it
        task_yield()
    end while
end procedure

atom first = task_create(move, {"Enterprise", 5})
atom second = task_create(move, {"Reliant", 3})
```

**See also:** [`task_schedule`], [`task_yield`]

### task_list

```euphoria
function task_list()
```

Returns the numbers of all tasks that are not over, in a sequence. 0, the program itself, is one of
them.

**See also:** [`task_status`]

### task_schedule

```euphoria
procedure task_schedule(atom task_id, object schedule)
```

Starts a task, or changes how often it gets a turn.

**Parameters:**

- `task_id`: the task, from [`task_create`]
- `schedule`: one of these:

| `schedule` | The task |
| --- | --- |
| `{min, max}` | gets a turn every `min` to `max` seconds |
| a whole number from 1 | gets a turn whenever no other task is due. The number is how many turns it may have in a row |

The first turn of a task with times comes after `min` seconds. It never comes sooner, but it can come
later than `max`, if another task takes long. Leave some room between the two, so that all tasks fit
in more easily. Tasks with times go before the others.

With a `min` below 0.001, the task gets several turns in a row instead, so that there are about as
many per second as you ask for.

The program itself starts as a task with the number 1, for one turn at a time. You can schedule it as
well: it is task 0.

**Errors:** It is an error if the task is over, if the number is below 1, or if `min` is larger than `max`.

**Example:**

```euphoria
procedure work()
    task_yield()
end procedure
atom slow = task_create(work, {}), busy = task_create(work, {})
task_schedule(slow, {4, 5})      -- every 4 to 5 seconds
task_schedule(busy, 10)          -- up to 10 turns in a row
```

**See also:** [`task_create`], [`task_yield`], [`task_suspend`]

### task_self

```euphoria
function task_self()
```

Returns the number of the task that runs now.

**Example:**

```euphoria
? task_self()      -- 0
```

**See also:** [`task_create`]

### task_status

```euphoria
function task_status(atom task_id)
```

Tells whether a task can still get a turn.

**Parameters:**

- `task_id`: the number of the task

**Returns:**

| Value | The task |
| --- | --- |
| 1 | gets turns |
| 0 | waits for [`task_schedule`]: it is new, or [`task_suspend`] has stopped it |
| -1 | is over, or never was |

**See also:** [`task_list`]

### task_suspend

```euphoria
procedure task_suspend(atom task_id)
```

Stops a task, until [`task_schedule`] starts it again.

**Parameters:**

- `task_id`: the number of the task

This is also how to end a task: never schedule it again.

A task can stop itself. Then it goes on until its next [`task_yield`].

If no task is left that gets turns, the program ends.

**Errors:** It is an error if the task is over.

**Example:**

```euphoria
task_suspend(task_self())
```

**See also:** [`task_schedule`], [`task_clock_stop`]

### task_yield

```euphoria
procedure task_yield()
```

Ends the turn of this task, so that others get one. The task goes on after this line when it is its
turn again.

Only here, and where a routine waits, such as [`task_delay`], does another task get a turn. So:

- Call it often enough. A task that calculates for a second holds up all others for a second.
- Do not call it in the middle of a change that others should not see half done.

The variables of the procedure stay as they are. Those outside of procedures can have changed.

It can be anywhere, also in a routine that the task calls.

**See also:** [`task_schedule`], [`task_create`]

[`routine_id`]: machine.md#routine_id
[`sleep`]: os.md#sleep
[`task_clock_start`]: #task_clock_start
[`task_clock_stop`]: #task_clock_stop
[`task_create`]: #task_create
[`task_delay`]: #task_delay
[`task_list`]: #task_list
[`task_schedule`]: #task_schedule
[`task_status`]: #task_status
[`task_suspend`]: #task_suspend
[`task_yield`]: #task_yield
[`time`]: datetime.md#time

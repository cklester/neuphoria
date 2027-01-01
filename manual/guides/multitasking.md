# Multitasking

A program can do several things at once: download ten pages while its window still reacts, or move ten ships while you type. Each of these is a **task**.

Tasks take turns. Only one runs at any moment, and it goes on until it waits for something, or says that others may have a turn. So a variable never changes while your task is using it, and you need no locks.

Tasks do not make a long calculation faster, because they all use one processor. They help a program that has to *wait*.

There are two ways to work with them:

- **Jobs**, for work that takes time and then is done. Take these unless you need the other.
- **Tasks on a clock**, for things that happen again and again at a steady pace, mostly in games.

## Jobs

[async] starts a function as a job, and returns at once. [wait_for] waits for the job, and returns what the function returned:

```euphoria
include std/async.e

function download(string name, atom seconds)
    wait_for(after(seconds))           -- here the others go on
    return $"{name} is done"
end function

atom first = async(download, {"first", 0.5})
atom second = async(download, {"second", 0.3})
puts(1, "Both are running\n")
puts(1, wait_for(first) & "\n")        -- first is done
puts(1, wait_for(second) & "\n")       -- second is done
```

This takes 0.5 seconds, not 0.8. Here `after(0.5)` stands for real work that waits, such as [http_get], which lets the other jobs go on too.

| To | Write |
| --- | --- |
| wait for all in a list, and get a list of results | `wait_all(jobs)` |
| wait for the first one of a list | `wait_any(jobs)` |
| wait 2 seconds, while the others go on | `wait_for(after(2))` |
| wait for a job, but at most 10 seconds | `wait_for(job, 10)` |
| know whether the time was up | `timed_out(result)` |
| know whether a job is done, without waiting | `is_done(job)` |
| stop a job | `cancel(job)` |

The program ends when its main part ends, even if jobs are still running. So wait for those that matter.

### If a job fails

Its error comes out where you wait for it. There you can catch it:

```euphoria
function divide(atom a, atom b)
    return a / b
end function

atom job = async(divide, {1, 0})
try
    ? wait_for(job)
catch e
    puts(1, e.message & "\n")          -- attempt to divide by 0
end try
```

### Long calculations

A job that calculates without ever waiting holds up all the others. Call [task_yield] now and then, to let them have a turn:

```euphoria
function add_up(integer limit)
    atom sum = 0
    for i = 1 to limit do
        sum += i
        if remainder(i, 10000) = 0 then
            task_yield()
        end if
    end for
    return sum
end function

? wait_for(async(add_up, {100000}))    -- 5000050000
```

Some things stop the whole program until they are done: `sleep()`, waiting for a line from the keyboard, and a long request to SQLite. Instead of `sleep(2)`, use `wait_for(after(2))`.

### With a window

The loop that draws a window must not wait. Start the jobs from it, and call `task_yield()` once for each picture, so that they get their turns. The start of `include/std/async.e` has an example.

### Telling a job something

An **event** lets one part of the program wait for another. A value can go with it:

```euphoria
atom order = new_event()

procedure cook()
    string dish = wait_for(order)
    puts(1, $"Cooking {dish}\n")       -- Cooking soup
end procedure

atom kitchen = async(cook)
signal(order, "soup")
wait_for(kitchen)
```

## Tasks on a clock

In a game, a ship moves every 0.2 seconds, and a light blinks every half second. Make a task for each, and say how often it gets a turn:

```euphoria
integer running = 2

procedure tick(string name, integer times)
    for i = 1 to times do
        printf(1, "%s %d\n", {name, i})
        task_yield()                   -- until the next turn
    end for
    running -= 1
end procedure

atom ship = task_create(tick, {"ship", 4})
atom light = task_create(tick, {"light", 2})
task_schedule(ship, {0.2, 0.25})       -- every 0.2 to 0.25 seconds
task_schedule(light, {0.5, 0.6})

while running do
    task_yield()
end while
```

It shows ship 1, ship 2, light 1, ship 3, ship 4 and light 2.

- [task_create] makes a task from a procedure. It does not run yet.
- [task_schedule] starts it. The two numbers are the shortest and the longest time between two turns. With a little room between them, all tasks fit in more easily.
- [task_yield] ends the turn. The next one goes on right after it, with all variables of the procedure as they were.

If you give `task_schedule` a single number, such as `1`, the task has no clock. It runs whenever the others leave time for it. A higher number gives it more turns in a row.

| To | Use |
| --- | --- |
| stop a task, for good or until it is scheduled again | [task_suspend] |
| stop the clock of all tasks, for a pause in a game | [task_clock_stop], [task_clock_start] |
| know whether a task still exists | [task_status] |

The main part of the program is a task too. The others only run when it calls `task_yield()` or waits, and all end when it does.

Many tasks can use the same procedure. Each has its own copy of the variables inside it. Variables outside of procedures belong to all of them.

[async]: ../library/async.md#async
[http_get]: ../library/net-webclient.md#http_get
[task_clock_start]: ../library/task.md#task_clock_start
[task_clock_stop]: ../library/task.md#task_clock_stop
[task_create]: ../library/task.md#task_create
[task_schedule]: ../library/task.md#task_schedule
[task_status]: ../library/task.md#task_status
[task_suspend]: ../library/task.md#task_suspend
[task_yield]: ../library/task.md#task_yield
[wait_for]: ../library/async.md#wait_for

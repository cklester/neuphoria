# Debugging and profiling

What to do when a program stops with an error, when it does something else than you want, and when it is too slow.

## When it stops with an error

Neuphoria shows the place, what went wrong, and the calls that led there:

```
C:\shop\jobs.neu:7 in function price_of()
subscript value 9 is out of bounds, reading from a sequence of length 3 - in subscript #1 of 'PRICES'

... called from C:\shop\jobs.neu:13 in procedure bill()

... called from C:\shop\jobs.neu:19

--> See ex.err
```

So line 7 failed, in `price_of`, which was called at line 13, in `bill`, which was called at line 19. The mistake is often not where the program stopped, but in one of the calls.

**The file `ex.err`** has the same, and the values of the variables too:

```
C:\shop\jobs.neu:7 in function price_of()
subscript value 9 is out of bounds, reading from a sequence of length 3 - in subscript #1 of 'PRICES'
    i = 9
    seen = 1

... called from C:\shop\jobs.neu:13 in procedure bill()
    items = {3,9}
    total = 1.2
    item = 9
```

It is in the folder from which you started the program, and each error writes a new one.

With `with trace` at the top of the program, `ex.err` also lists the last 25 lines that ran.

[crash_file] gives the file another name, and [crash_message] shows a message of your own to the person at the computer, in place of the error.

To go on after an error, use [try]. A program made by `neuc` shows less: see [Errors in a translated program]. So look for mistakes with `neu`.

## When it does the wrong thing

### Show the values

The quickest way is to let the program say what it does:

```euphoria
? total                                    -- any value
puts(2, $"item {item}, total {total}\n")   -- with words. 2 is the output for errors
```

To keep such lines in the program, but only use them when you look for a mistake, put them in an [ifdef].

### Let the program check itself

The earlier a wrong value is found, the closer you are to the mistake.

- Give variables and parameters the narrowest type: `integer` rather than `atom`, and `string` rather than `sequence`.
- Make [types of your own][types], such as `hour`, for values that have limits.
- Stop the program when something cannot be right, with [crash]: `crash("no price for item %d", i)`.
- Ask for more [warnings]: `neu -strict game.neu` shows them all, such as variables that are never used.

A type can also find out who gives a variable a strange value. This one stops the program when 99 arrives, and the calls in the message tell where it came from:

```euphoria
type score(integer x)
    return x != 99
end type
```

## Step by step: trace

`trace(1)` shows the program line by line, while it runs:

```euphoria
with trace          -- outside of routines: the lines after it can be traced
trace(1)            -- start here
```

`trace(1)` can be anywhere, also in an `if`, to start only when it gets interesting:

```euphoria
if total < 0 then
    trace(1)
end if
```

The screen shows the program, with the next line marked, and below it the variables that changed last. This needs `neu` in a terminal.

| Key | What it does |
| --- | --- |
| Enter | runs the marked line, and goes into the routines that it calls |
| ↓ or `j` | runs as far as the next line below. So it does not go into a routine, and runs a loop to its end |
| `?` | asks for the name of a variable, and shows its value, also if it is long |
| F1 or `1` | shows the output of the program. F2 or `2` goes back |
| `q` | goes on without showing, up to the next `trace(1)` |
| `Q` | goes on to the end of the program |
| `!` | stops the program, and writes `ex.err` |

When the program reads what you type, its own screen appears. `get_key` then waits up to 8 seconds for a key.

`without trace` leaves out the routines after it, so that you do not have to step through them. That is useful for your types.

| Call | What it does |
| --- | --- |
| `trace(0)` | stops |
| `trace(1)` | shows the program |
| `trace(2)` | the same without colours |
| `trace(3)` | writes the lines to a file |

### Trace file

`trace(3)` writes each line to the file `ctrace.out`, before it runs. So you can see how far a program came that ended without any message, for instance in a C library:

```
a.neu:3	? 1
a.neu:4	poke(1, 5)

=== THE END ===
```

The file keeps the last 500 lines. When it is full, it starts again at the top, so the last line is the one before `=== THE END ===`, and the oldest comes after that.
`neu -trace-lines 5000` keeps more.

This is the only kind of tracing that works in a program made by `neuc`. It makes a program much slower.

## Profiling

A profile shows where a program spends its time, or how often each line runs. Only `neu` makes one.

```euphoria
with profile
integer n = 0
for i = 1 to 1000 do
    if remainder(i, 3) = 0 then
        n += i
    end if
end for
```

When the program ends, the file `ex.pro` has the lines again, with the number of times that each one ran:

```
       |integer n = 0
     1 |for i = 1 to 1000 do
  1000 |    if remainder(i, 3) = 0 then
   333 |        n += i
       |    end if
  1000 |end for
```

Lines without a number did not run, or have nothing to do, such as `end if`. So a profile also shows which parts of a program you have never tried.

### Time

`with profile_time` shows how much of the time each line took, in percent. It works on Windows only:

```
-- Time profile based on 144 samples.

       |    for i = 1 to n do
100.00 |        x += sqrt(i)
       |    end for
```

About 100 times a second, it notes which line is running. So let the program run for some seconds, or the numbers mean little. There is room for 25,000 notes; `with profile_time 100000` makes more, if `ex.pro` says that it was not enough.

A program can have only one of the two kinds at a time.

### Only a part

`profile(0)` stops the counting, and `profile(1)` goes on with it:

```euphoria
with profile_time
profile(0)

procedure explosion()
    profile(1)
    -- what you want to know about
    profile(0)
end procedure
```

On other systems, and for a program made by `neuc`, measure the time yourself:

```euphoria
atom start = time()
explosion()
puts(2, $"{time() - start %.3f} seconds\n")
```

See [Performance tips] for what to do then.

[crash]: ../../include/std/error.e
[crash_file]: ../../include/std/error.e
[crash_message]: ../../include/std/error.e
[Errors in a translated program]: translator.md#errors-in-a-translated-program
[ifdef]: ../language/ifdef.md#your-own-words
[Performance tips]: performance.md
[try]: ../language/errors.md
[types]: ../language/types.md#types-of-your-own
[warnings]: ../language/with.md#warnings

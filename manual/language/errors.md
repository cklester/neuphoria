# Errors

A run-time error, such as dividing by zero, normally ends the program with a message that tells the place, and with more in the file `ex.err`: see [Debugging].
With `try`, the program can go on instead:

```euphoria
for i = 1 to length(jobs) do
    try
        run(jobs[i])
    catch problem
        puts(2, $"job {i} failed: {problem.message}\n")
    end try
end for
```

If an error happens after `try`, also in a routine that is called there, the rest of that part is skipped, and the part after `catch` runs. Without an error, that part is skipped.

`try`, `catch`, `finally` and `throw` are not reserved: a program can still have variables with these names.

## When to use it

Check first, with `if`, what you expect to go wrong. It is clearer, and deals with the problem where it happens:

```euphoria
integer fn = open("notes.txt", "r")
if fn = -1 then
    puts(1, "Cannot open notes.txt\n")
end if
```

Use `try` for what you cannot check, or do not expect, in a program that has to go on:

- around each job or message of a program that handles many. The web server in `std/net/server.e` does it for your handlers already
- around code that is not yours
- when something has to stop that is many calls deep, and only the start of it knows what to do then
- with `finally`, to clean up whatever happens

## The error

The name after `catch` is a variable that exists until `end try`. You cannot assign to it. It holds a map:

| Key | Value |
| --- | --- |
| `"message"` | what went wrong, as text |
| `"value"` | what was given to `throw`. For other errors, the message |
| `"routine"` | the routine where it happened |
| `"file"`, `"line"` | the place |
| `"stack"` | that place, then the place where the routine was called, and so on: a list of maps with `"routine"`, `"file"` and `"line"`. At most 100 |

[error_text] of `std/error.e` makes a text of the message and all places, for a log:

```
subscript value 9 is out of bounds, reading from a sequence of length 3
    at jobs.neu:12 in price_of()
    at jobs.neu:30 in run()
```

## Causing one: throw

`throw` makes an error of your own. Give it a text, or any other value:

```euphoria
try
    throw({"code" => 404, "page" => "/cats"})
catch problem
    ? problem["value"]["code"]     -- 404
end try
```

Without a `try` around it, `throw` ends the program with the message, as [crash] does.

To catch only some errors, throw the others again. They keep their message, value and place:

```euphoria
try
    save(order)
catch problem
    if not (problem["value"] == "disk full") then
        throw(problem)
    end if
    ask_for_another_disk()
end try
```

## Cleaning up: finally

What comes after `finally` always runs: when all went well, when an error was caught, when it was not, and also when `return`, `exit`, `continue`, `retry` or `break` leaves the `try`.
So it is the place to close files and the like:

```euphoria
function first_line(string name)
    integer fn = open(name, "r")
    if fn = -1 then
        return -1
    end if
    try
        return parse(gets(fn))     -- parse() may fail
    finally
        close(fn)
    end try
end function
```

A `try` has a `catch`, a `finally`, or both, with the `catch` first.

- The value after `return` is worked out before the `finally` runs, which cannot change it any more.
- An error in the `finally` takes the place of the one that was on its way.
- `return`, `exit`, `continue`, `retry` and `break` cannot leave a `finally`.
- It does not run if the program ends in the `try`, as with [abort].

## What is not caught

- **`abort`** ends the program, as always.
- **Damage to memory**, such as a [poke] at a wrong address. Nothing in memory can be relied on after that.
- **An error in a routine that C code calls** (see [call_back]), unless the `try` is in that routine, or in one that it calls.
- **An error in another task.** A `try` belongs to one task.

## Good to know

- What was done before the error stays done.
- If a variable with a built-in type got a wrong value, it is set to 0, or to an empty sequence, string or map. A variable with a type of your own keeps the wrong value, so give it another one.
- `goto` can leave a `try` without a `finally`, but never enter one.
- A `try` costs next to nothing when there is no error, so it can be in a loop.
- In a program that `neuc` made, `"file"` has no folder, and `"line"` is 0 if it is not known. See [Errors in a translated program].

[abort]: ../library/error.md#abort
[call_back]: ../library/dll.md#call_back
[crash]: ../library/error.md#crash
[Debugging]: ../guides/debugging.md
[error_text]: ../library/error.md#error_text
[Errors in a translated program]: ../guides/translator.md#errors-in-a-translated-program
[poke]: ../library/machine.md#poke

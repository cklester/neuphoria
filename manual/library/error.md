<!-- Made from include/std/error.e by source/make_library.neu: change the comments there -->
# Errors and warnings

```euphoria
include std/error.e
```

Its namespace is `error`.

To stop a program because something is wrong, and to choose what the user sees then. How a program
can go on after an error is in [Errors](../language/errors.md).

| To | Use |
|---|---|
| stop with an error | [`crash`] |
| stop without one | [`abort`] |
| show the user a message of your own | [`crash_message`] |
| save something before the program ends | [`crash_routine`] |
| write an error to a log | [`error_text`] |

## Routines

### crash

```euphoria
procedure crash(sequence fmt, object data={})
```

Stops the program with an error.

**Parameters:**

- `fmt`: the message. It can have codes such as `%d` and `%s`, as for [`printf`]
- `data`: the values for the codes

The message goes to the screen and to the file `ex.err`, with the place in the program. A
[try statement](../language/errors.md) can catch the error, as any other.

Write `%%` for a percent sign.

**Example:**

```text
if not file_exists(name) then
    crash("There is no file %s", {name})
end if
```

**See also:** [`abort`], [`crash_message`], [`crash_file`], [try statement](../language/errors.md)

### crash_message

```euphoria
procedure crash_message(sequence msg)
```

Sets what the user sees if an error ends the program.

**Parameters:**

- `msg`: the text, with a new line at its end. An empty text brings back the usual message

The file `ex.err` still has the real error.

**Example:**

```euphoria
crash_message("Sorry, something went wrong. Please send us the file ex.err.\n")
crash_message("")     -- as usual again
```

**See also:** [`crash_file`], [`crash_routine`]

### crash_file

```euphoria
procedure crash_file(sequence file_path)
```

Sets the file that gets the details if an error ends the program.

**Parameters:**

- `file_path`: the name of the file. With an empty text nothing is written, to the screen neither

Without this, it is `ex.err` in the current folder.

**Example:**

```euphoria
crash_file("myprog.log")
crash_file("ex.err")     -- as usual again
```

**See also:** [`crash_message`], [`crash`]

### abort

```euphoria
procedure abort(atom error)
```

Ends the program at once.

**Parameters:**

- `error`: the exit code of the program, from 0 to 255: 0 if all went well, another number if not

Open files are closed. `abort` is not an error: a `try` does not catch it.

Whoever started the program can look at the code: [`system_exec`] returns it, and in a batch file
it is `%errorlevel%`. A program that runs to its end has 0, and one that an error ended has 1.

**Example:**

```text
if length(files) = 0 then
    puts(2, "Which file?\n")
    abort(1)
end if
```

**See also:** [`crash`], [`system_exec`]

### warning_file

```euphoria
procedure warning_file(object file_path)
```

Sets where warnings go.

**Parameters:**

- `file_path`: the name of a file. 0 is the screen, as usual, and -1 is for no warnings

Warnings are shown when the program ends. A program made with `neuc` has none: there, `neuc`
shows them.

**Example:**

```euphoria
warning_file("warnings.txt")
warning_file(0)     -- to the screen again
```

**See also:** [`warning`], [with / without](../language/with.md)

### warning

```euphoria
procedure warning(sequence message)
```

Gives a warning about the program that is being read.

**Parameters:**

- `message`: a text between quotes, or a constant with one

The warning is there as soon as Neuphoria reads this line, whether the line runs or not. It is for
whoever works on the program, not for its users. `without warning` turns it off.

Use it in a library, for a routine that should no longer be used. Anyone who includes the file
gets the warning.

**Example:**

```text
public function old_price(atom x)
    warning("old_price() will go: use price()")
    return price(x)
end function
```

```text
Warning { custom }:
	old_price() will go: use price()
```

**See also:** [`warning_file`], [with / without](../language/with.md)

### crash_routine

```euphoria
procedure crash_routine(object func)
```

Sets a function to call when an error ends the program.

**Parameters:**

- `func`: the function. It gets one parameter, which is always 0

Use it to save work, or to write a note to a log. The program ends afterwards in any case. To go on
after an error, use a [try statement](../language/errors.md).

There can be several. The last one that was set comes first. If one returns something else than
0, the others are not called. You cannot take one away.

The file `ex.err` is complete by then, so the function can read it.

**Example:**

```text
function save_work(integer unused)
    write_file("rescued.txt", document)
    return 0
end function
crash_routine(save_work)
```

**See also:** [`crash_message`], [`crash_file`], [Debugging](../guides/debugging.md)

### error_text

```euphoria
function error_text(object problem)
```

Gives an error as text: its message, and the places in the program that led to it.

**Parameters:**

- `problem`: what a `catch` got

**Returns:** The text. It has several lines, and no new line at its end.

**Example:**

```text
try
    run(job)
catch problem
    puts(2, error_text(problem) & "\n")
end try
-- subscript value 9 is out of bounds, reading from a sequence of length 3
--     at jobs.ex:12 in price_of()
--     at jobs.ex:30 in run()
```

**See also:** [`crash`], [try statement](../language/errors.md)

[`abort`]: #abort
[`crash_file`]: #crash_file
[`crash_message`]: #crash_message
[`crash_routine`]: #crash_routine
[`crash`]: #crash
[`error_text`]: #error_text
[`printf`]: io.md#printf
[`system_exec`]: os.md#system_exec
[`warning_file`]: #warning_file
[`warning`]: #warning

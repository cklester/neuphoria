<!-- Made from include/std/pipeio.e by source/make_library.neu: change the comments there -->
# Running another program and talking to it

```euphoria
include std/pipeio.e
```

Its namespace is `pipeio`.

Starts a program, gives it input and reads what it writes, without a window and while it runs. If you
only need to run a program and know whether it worked, [`system_exec`] is easier.

```euphoria
include std/pipeio.e

object p = pipeio:exec("sort", pipeio:create())
if atom(p) then
    puts(2, "cannot start it\n")
    abort(1)
end if

pipeio:write(p[STDIN], "pear\napple\n")
pipeio:close(p[STDIN])                     -- that was all

while 1 do
    sequence text = pipeio:read(p[STDOUT], 4096)
    if length(text) = 0 then
        exit                               -- it has ended
    end if
    puts(1, text)
end while
pipeio:kill(p)
```

Write `pipeio:` before the routines, as `close` and others mean something else without it. If you
include `std/io.e` too, which has its own `STDIN`, it is `p[pipeio:STDIN]` as well.

- [What to watch for](#what-to-watch-for)
- [The parts](#the-parts)
- [Starting and ending](#starting-and-ending): [`process`](#process), [`close`](#close), [`kill`](#kill)
- [Reading and writing](#reading-and-writing): [`read_bytes`](#read_bytes), [`read`](#read), [`write`](#write), [`write_bytes`](#write_bytes), [`error_no`](#error_no), [`create`](#create), [`exec`](#exec)

## What to watch for

- **Close the input** when you have written everything. Many programs wait for that before they answer.
- **Reading waits** until there is something to read, and all your [tasks](task.md) wait with it.
- **Both can wait for each other.** The system keeps only some thousands of characters between two
  programs. If you write a lot while the other program waits for you to read, neither goes on. The same
  happens if you read only its output while it writes many errors. In the command, `2>&1` sends the
  errors to the output. On Windows that needs `cmd /c` before the command.
- **Call [`kill`] at the end**, also when the program has ended by itself. It gives back what the system
  keeps for it.
- **Lines** from a Windows program end with `"\r\n"`.

## The parts

| Name | Meaning |
| --- | --- |
| `STDIN` | its input, to write to |
| `STDOUT` | its output, to read from |
| `STDERR` | its errors, to read from |
| `PID` | its number. On Windows, a handle |

| Name | Meaning |
| --- | --- |
| `PARENT` | in what [`create`] gives: the ends for your program |
| `CHILD` | the ends for the other program. Do not use them. |

## Starting and ending

### process

```euphoria
type process(object o)
```

A program that was started, from [`exec`]: a sequence of four atoms, `{STDIN, STDOUT, STDERR, PID}`.

### close

```euphoria
function close(atom fd)
```

Closes one of the handles of a program.

**Parameters:**

- `fd`: the handle, such as `p[STDIN]`

**Returns:** 0, or -1 if that failed.

With its input closed, the program learns that nothing more comes.

**See also:** [`kill`]

### kill

```euphoria
procedure kill(process p, atom signal=15)
```

Ends a program and closes its handles.

**Parameters:**

- `p`: the program, from [`exec`]
- `signal`: on Linux and macOS, the number of the signal to send. 15 asks the program to end, 9 ends it
  at once. Windows always ends it at once.

Nothing happens if the program has ended already, so always call this when you are done with one.

**See also:** [`exec`]

## Reading and writing

### read_bytes

```euphoria
function read_bytes(atom fd, integer bytes)
```

Reads bytes, for data that is not text.

**Parameters:**

- `fd`: the handle, `p[STDOUT]` or `p[STDERR]`
- `bytes`: the most to read

**Returns:** A sequence of numbers from 0 to 255. It can have fewer than you asked for. It is empty at the end, or
if reading failed.

**See also:** [`read`]

### read

```euphoria
function read(atom fd, integer bytes)
```

Reads text.

**Parameters:**

- `fd`: the handle, `p[STDOUT]` or `p[STDERR]`
- `bytes`: the most bytes to read. A letter such as é has more than one.

**Returns:** A sequence, the text. It has what is there now, which can be a part of a line. It is empty at the end,
or if reading failed.

It waits until there is something, or the program has ended.

The text has to be UTF-8. If only a part of a character has come, you get that character with the next
`read`.

**See also:** [`read_bytes`], [`write`]

### write

```euphoria
function write(atom fd, sequence str)
```

Writes text, in UTF-8.

**Parameters:**

- `fd`: the handle, `p[STDIN]`
- `str`: the text

**Returns:** An integer, the number of bytes written, or -1 if that failed, mostly since the program has ended.

**See also:** [`write_bytes`], [`close`]

### write_bytes

```euphoria
function write_bytes(atom fd, sequence str)
```

Writes bytes, for data that is not text.

**Parameters:**

- `fd`: the handle, `p[STDIN]`
- `str`: a sequence of numbers from 0 to 255

**Returns:** An integer, the number of bytes written, or -1 if that failed.

**See also:** [`write`]

### error_no

```euphoria
function error_no()
```

Returns the system's number of the last error of these routines, or 0 if there was none.

Windows and Linux have different numbers. On Windows, the end of what a program writes counts as an
error too, with the number 109.

### create

```euphoria
function create()
```

Makes the handles for one program. Each call of [`exec`] needs new ones.

**Returns:** A sequence for [`exec`], or -1 if that failed.

**See also:** [`exec`]

### exec

```euphoria
function exec(sequence cmd, sequence pipe)
```

Starts a program.

**Parameters:**

- `cmd`: the command, with its arguments
- `pipe`: new handles, from [`create`]

**Returns:** A sequence, `{STDIN, STDOUT, STDERR, PID}`, or -1 if it could not start.

On Linux and macOS the shell runs the command. If there is no such program, you get no -1, but a message
from the shell in `STDERR`.

On Windows no shell is involved. For a command of the shell, such as `dir`, or for signs such as `>` and
`|`, write `cmd /c` before it.

Put `"` around a name with spaces.

**Example:**

```euphoria
object p = pipeio:exec("git log --oneline", pipeio:create())
```

**See also:** [`kill`], [`read`], [`system_exec`]

[`close`]: #close
[`create`]: #create
[`exec`]: #exec
[`kill`]: #kill
[`read_bytes`]: #read_bytes
[`read`]: #read
[`system_exec`]: os.md#system_exec
[`write_bytes`]: #write_bytes
[`write`]: #write

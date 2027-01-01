<!-- Made from include/std/pipeio.e by source/make_library.neu: change the comments there -->
# Running another program and talking to it

```euphoria
include std/pipeio.e
```

Its namespace is `pipeio`.

- [Notes](#notes)
- [Accessor Constants](#accessor-constants)
- [Opening and Closing](#opening-and-closing): [`process`](#process), [`close`](#close), [`kill`](#kill)
- [Read and Write Process](#read-and-write-process): [`read_bytes`](#read_bytes), [`read`](#read), [`write`](#write), [`write_bytes`](#write_bytes), [`error_no`](#error_no), [`create`](#create), [`exec`](#exec)

## Notes

Due to a bug, Neuphoria does not handle `STDERR` properly.
`STDERR` cannot captured for Neuphoria programs (other programs will work fully)
The IO functions currently work with file handles, a future version might wrap them in streams
so that they can be used directly alongside other file/socket/other-streams with a
`stream_select` function.

## Accessor Constants

| Name | Meaning |
| --- | --- |
| `STDIN` | Child processes standard input |
| `STDOUT` | Child processes standard output |
| `STDERR` | Child processes standard error |
| `PID` | Process ID |

| Name | Meaning |
| --- | --- |
| `PARENT` | Set of pipes that are for the use of the parent |
| `CHILD` | Set of pipes that are given to the child -- should not be used by the parent |

## Opening and Closing

### process

```euphoria
type process(object o)
```

Process Type

### close

```euphoria
function close(atom fd)
```

Closes handle `fd`.

**Returns:** An integer, 0 on success, -1 on failure

**Example:**

```euphoria
integer status = pipeio:close(p[STDIN])
```

### kill

```euphoria
procedure kill(process p, atom signal=15)
```

Closes pipes and kills process `p` with signal signal (default 15).

Signal is ignored on Windows.

**Example:**

```euphoria
kill(p)
```

## Read and Write Process

### read_bytes

```euphoria
function read_bytes(atom fd, integer bytes)
```

Reads up to `bytes` bytes from handle `fd`.

**Returns:** A sequence, containing data, an empty sequence on EOF or an error code.
Similar to [`get_bytes`].

For data that is not text. [`read`] is for text.

**Example:**

```euphoria
sequence data=read_bytes(p[STDOUT],256)
```

### read

```euphoria
function read(atom fd, integer bytes)
```

Reads text from handle `fd`, up to `bytes` bytes of it in UTF-8.

**Returns:** A sequence, the text, an empty sequence on EOF or an error code.

A character that has only partly arrived is not returned until the rest of it is
read. A byte that is not part of valid UTF-8 is the character with that number. For
data that is not text use [`read_bytes`].

**Example:**

```euphoria
sequence text=read(p[STDOUT],256)
```

### write

```euphoria
function write(atom fd, sequence str)
```

Writes text to handle `fd`, in UTF-8.

**Returns:** An integer, number of bytes written, or -1 on error. The bytes are as many as the
characters if all of those are ASCII.

For data that is not text use [`write_bytes`].

**Example:**

```euphoria
integer bytes_written = write(p[STDIN],"Hello World!")
```

### write_bytes

```euphoria
function write_bytes(atom fd, sequence str)
```

Writes bytes to handle `fd`.

**Parameters:**

- `fd`: a handle
- `str`: a sequence of integers from 0 to 255

**Returns:** An integer, number of bytes written, or -1 on error

For data that is not text. [`write`] is for text.

### error_no

```euphoria
function error_no()
```

Gets error no from last call to a pipe function.

Value returned will be OS-specific, and is not always set on Windows at least

**Example:**

```euphoria
integer error = error_no()
```

### create

```euphoria
function create()
```

Creates pipes for inter-process communication.

**Returns:** A **handle**, process handles { {parent side pipes},{child side pipes} }

**Example:**

```euphoria
object p = exec("dir", create())
```

### exec

```euphoria
function exec(sequence cmd, sequence pipe)
```

Opens process with command line cmd.

**Returns:** A **handle**, process handles { [`PID`], [`STDIN`], [`STDOUT`], [`STDERR`] }

**Example:**

```euphoria
object p = exec("dir", create())
```

[`PID`]: #accessor-constants
[`STDERR`]: #accessor-constants
[`STDIN`]: #accessor-constants
[`STDOUT`]: #accessor-constants
[`get_bytes`]: io.md#get_bytes
[`read_bytes`]: #read_bytes
[`read`]: #read
[`write_bytes`]: #write_bytes
[`write`]: #write

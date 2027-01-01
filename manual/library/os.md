<!-- Made from include/std/os.e by source/make_library.neu: change the comments there -->
# The operating system

```euphoria
include std/os.e
```

Its namespace is `os`.

Variables of the environment, other programs, and which system this is.

- [Names of systems](#names-of-systems)
- [This computer and this program](#this-computer-and-this-program): [`instance`](#instance), [`get_pid`](#get_pid), [`uname`](#uname), [`is_win_nt`](#is_win_nt), [`getenv`](#getenv), [`setenv`](#setenv), [`unsetenv`](#unsetenv), [`platform`](#platform), [`CMD_SWITCHES`](#cmd_switches)
- [Running other programs](#running-other-programs): [`system`](#system), [`system_exec`](#system_exec)
- [Waiting](#waiting): [`sleep`](#sleep)

## Names of systems

What [`platform`] returns:

| Name | Meaning |
| --- | --- |
| `WIN32` | Windows, also with 64 bits |
| `WINDOWS` | Windows |
| `LINUX` | Linux |
| `OSX` | macOS |
| `OPENBSD` | OpenBSD |
| `NETBSD` | NetBSD |
| `FREEBSD` | FreeBSD |

## This computer and this program

### instance

```euphoria
function instance()
```

Gives the handle of the program on Windows, and the number of its process elsewhere.

**Returns:** A number. Some routines of Windows ask for this handle, `hInstance`. For the number of the
process on all systems, use [`get_pid`].

**See also:** [`get_pid`]

### get_pid

```euphoria
function get_pid()
```

Gives the number that the system has for the running program.

**Returns:** The number of the process.

**Example:**

```euphoria
? get_pid()     -- such as 48584
```

**See also:** [`instance`]

### uname

```euphoria
function uname()
```

Gives the name and version of the system.

**Returns:** A sequence of texts and numbers, or `{}` if that failed. What is in it depends on the system:

| | Windows | Linux, macOS and BSD |
|---|---|---|
| 1 | `"WinNT"` | the name, such as `"Linux"` or `"Darwin"` |
| 2 | `"Windows11"`, `"Windows10"` or older | the name of the computer |
| 3 | the service pack, usually `""` | the version of the kernel |
| 4 | 2 | more about the kernel, such as its date |
| 5 | the build number | the processor, such as `"x86_64"` |
| 6 | the second part of the version | |
| 7 | the first part of the version: 10, for Windows 11 too | |

**Example:**

```euphoria
? uname()     -- such as {"WinNT", "Windows11", "", 2, 26300, 0, 10}
```

**See also:** [`platform`]

### is_win_nt

```euphoria
function is_win_nt()
```

Tells if the program runs on a Windows of the NT family. Every Windows since XP is one.

**Returns:** 1 on Windows, and -1 on other systems.

**See also:** [`platform`], [`uname`]

### getenv

```euphoria
function getenv(sequence var_name)
```

Gives the value of a variable of the environment.

**Parameters:**

- `var_name`: its name. On Windows, capitals and small letters are the same

**Returns:** The value, or -1 if there is no such variable.

**Example:**

```euphoria
object folder = getenv("TEMP")
if atom(folder) then
    folder = "."
end if
```

**See also:** [`setenv`], [`unsetenv`]

### setenv

```euphoria
function setenv(sequence name, sequence val, integer overwrite=1)
```

Sets a variable of the environment.

**Parameters:**

- `name`: its name
- `val`: its new value. On Windows, `""` removes the variable
- `overwrite`: 0 to leave it alone if there is one already

**Returns:** 1, or 0 if it failed. It is 1 too if there was one already and it was left alone.

The change is for this program and for the programs that it starts. It is gone when the
program ends.

**Example:**

```euphoria
setenv("COLOR", "green")
setenv("COLOR", "red", 0)
? getenv("COLOR")     -- "green"
```

**See also:** [`getenv`], [`unsetenv`]

### unsetenv

```euphoria
function unsetenv(sequence env)
```

Removes a variable of the environment, for this program and the ones that it starts.

**Parameters:**

- `env`: its name

**Returns:** 1, or 0 if it failed. It is 1 too if there was no such variable.

**Example:**

```euphoria
setenv("COLOR", "green")
unsetenv("COLOR")
? getenv("COLOR")     -- -1
```

**See also:** [`setenv`], [`getenv`]

### platform

```euphoria
function platform()
```

Tells which system the program runs on.

**Returns:** One of the [names of systems](#names-of-systems), such as `WINDOWS`.

**Example:**

```euphoria
if platform() = WINDOWS then
    puts(1, "Press Ctrl+Z and Enter to end\n")
else
    puts(1, "Press Ctrl+D to end\n")
end if
```

With `ifdef`, a program can leave out what the other system does not have, such as the
routines of a DLL: see [ifdef](../language/ifdef.md).

**See also:** [`uname`], [Platforms](../guides/platforms.md)

### CMD_SWITCHES

```euphoria
constant CMD_SWITCHES
```

The characters that an option on the command line can begin with: `"-"`, and on Windows `"-/"`

## Running other programs

Both routines wait until the other program has ended.

| | [`system`] | [`system_exec`] |
|---|---|---|
| gives the exit code | no | yes |
| knows `dir`, `copy`, `>` and `\|` on Windows | yes | no |
| knows them on Linux, macOS and BSD | yes | yes |

Put a file name with spaces between double quotes. [`build_commandline`] does that. To read what
another program writes, see `std/pipeio.e`.

### system

```euphoria
procedure system(sequence command, integer mode=0)
```

Gives a command to the shell of the system, and waits until it has ended.

**Parameters:**

- `command`: the command, as a user would type it
- `mode`: 1 to wait for a key afterwards. 0 and 2 both go on at once

A command from outside, such as a name that someone typed, can have an `&` or a `;` in it and
then do something else. Do not put such a text in a command.

**Example:**

```text
system("dir > files.txt")
system(`copy "my notes.txt" backup`)
```

**See also:** [`system_exec`], [`build_commandline`]

### system_exec

```euphoria
function system_exec(sequence command, integer mode=0)
```

Runs a program, waits until it has ended, and gives its exit code.

**Parameters:**

- `command`: the program and its arguments
- `mode`: 1 to wait for a key afterwards. 0 and 2 both go on at once

**Returns:** The exit code: 0 usually means that all went well. If there is no such program, it is -1 on Windows
and 127 elsewhere.

Platform:
On Windows the program starts without a shell, so `dir`, `copy` and `>` do not work, and nor do
batch files. Elsewhere the shell starts it.

**Example:**

```text
if system_exec("neuc -con myprog.neu") != 0 then
    puts(2, "It was not translated\n")
end if
```

**See also:** [`system`], [`abort`], [`build_commandline`]

## Waiting

### sleep

```euphoria
procedure sleep(atom t)
```

Waits. The computer can do other things in that time.

**Parameters:**

- `t`: how many seconds. It can be a fraction. If it is less than 0, nothing happens

All tasks of the program wait. To let only one wait, use [`task_delay`].

**Example:**

```euphoria
sleep(0.25)
```

**See also:** [`task_delay`], [`time`]

[`abort`]: error.md#abort
[`build_commandline`]: cmdline.md#build_commandline
[`get_pid`]: #get_pid
[`getenv`]: #getenv
[`instance`]: #instance
[`platform`]: #platform
[`setenv`]: #setenv
[`system_exec`]: #system_exec
[`system`]: #system
[`task_delay`]: task.md#task_delay
[`time`]: datetime.md#time
[`uname`]: #uname
[`unsetenv`]: #unsetenv

<!-- Made from include/std/cmdline.e by source/make_library.neu: change the comments there -->
# The command line

```euphoria
include std/cmdline.e
```

Its namespace is `cmdline`.

What the user typed after the name of the program. [`command_line`] gives the words as they are.
[`cmd_parse`] understands options in them, such as `-v` or `--output=report.txt`, checks them, and
shows help for them.

```text
-- count.neu
include std/cmdline.e
include std/map.e

constant OPTIONS = {
    {"v", "verbose", "Tell more about what happens", {}},
    {"o", "output", "Write to this file", {HAS_PARAMETER, "file"}},
    {0, 0, "The names of the files to count.", {MANDATORY}}
}

map args = cmd_parse(OPTIONS)
if map:has(args, "verbose") then
    puts(1, "Counting...\n")
end if
sequence output = map:get(args, "output", "report.txt")
for name in map:get(args, EXTRAS) do
    count(name, output)
end for
```

The user can type `neu count.neu -v -o sizes.txt a.txt b.txt`. With a mistake, or with `-h`, the
program ends and shows this:

```text
count.neu options:
   [-v], [--verbose]            Tell more about what happens
   [-o file], [--output=file]   Write to this file
   [-h], [--help]               Display the command options
   [-?]                         Display the command options

The names of the files to count.
```

- [What an option can be](#what-an-option-can-be)
- [Settings](#settings)
- [What a function for an option gets](#what-a-function-for-an-option-gets)
- [The other words](#the-other-words)
- [Routines](#routines): [`command_line`](#command_line), [`option_switches`](#option_switches), [`show_help`](#show_help), [`cmd_parse`](#cmd_parse), [`build_commandline`](#build_commandline), [`parse_commandline`](#parse_commandline)

## What an option can be

For the fourth element of an option: see [`cmd_parse`].

| Name | Meaning |
| --- | --- |
| `NO_PARAMETER` | Nothing comes after it. This is usual |
| `HAS_PARAMETER` | A value comes after it. The next element can be a name for the value, which the help shows: `{HAS_PARAMETER, "file"}` |
| `NO_CASE` | Capitals and small letters are the same. This is usual |
| `HAS_CASE` | Capitals and small letters are different |
| `MANDATORY` | It must be there |
| `OPTIONAL` | It can be left out. This is usual |
| `ONCE` | It can be there only once. This is usual |
| `MULTIPLE` | It can be there several times |
| `HELP` | It shows the help, and the program ends |
| `HEADER` | Not for the fourth element, but for the first: a line between the options in the help |
| `VERSIONING` | It shows the next element, and the program ends: `{VERSIONING, "count 1.2"}` |

## Settings

For the second parameter of [`cmd_parse`]: one of these, or a sequence of them.

| Name | Meaning |
| --- | --- |
| `HELP_RID` | The next element is shown below the help: a text, a sequence of lines, or a procedure without parameters that writes it |
| `VALIDATE_ALL` | A mistake ends the program. This is usual |
| `NO_VALIDATION` | An option that the program does not know is skipped |
| `NO_VALIDATION_AFTER_FIRST_EXTRA` | All that comes after the first other word is an other word too. `neu` uses this: in `neu -d TEST greet.neu -name Ann`, `-name` is for `greet.neu` |
| `SHOW_ONLY_OPTIONS` | Not used |
| `AT_EXPANSION` | `@name` stands for the lines of a file. This is usual |
| `NO_AT_EXPANSION` | `@name` is a word as any other |
| `PAUSE_MSG` | The next element is a text that is shown before the program ends, and then it waits for a key. Only in a window of its own, that would be gone before anyone could read it |
| `NO_HELP` | `-h`, `-?` and `--help` do not show the help, unless the program has an option with `HELP` |
| `NO_HELP_ON_ERROR` | After a mistake, only that is shown, and not the help |

## What a function for an option gets

See [A function for an option](#a-function-for-an-option).

| Name | Meaning |
| --- | --- |
| `OPT_IDX` | Which option it is: its place in the options |
| `OPT_CNT` | How often the option was there so far |
| `OPT_VAL` | The value |
| `OPT_REV` | 1 if the user took the option back |

## The other words

| Name | Meaning |
| --- | --- |
| `EXTRAS` | The key for the words that are not options, in the map from [`cmd_parse`] |
| `OPT_EXTRAS` | @nodoc@ |

## Routines

### command_line

```euphoria
function command_line()
```

Gives the words of the command that started the program.

**Returns:** A sequence of texts:

1. the interpreter, such as `C:\neuphoria\bin\neu.exe`. In a program made with `neuc`, the program
   itself
2. the program, as it was typed. In a program made with `neuc`, the program itself again
3. and from there on, what the user typed after it

So the user's words start at the third, in both cases.

What is between double quotes is one word. Options for `neu` itself, before the name of the
program, are not in it: for these, see [`option_switches`].

**Example:**

```text
-- neu myprog.neu letter.txt 12 "the end"
? command_line()
-- {"C:\\neuphoria\\bin\\neu.exe", "myprog.neu", "letter.txt", "12", "the end"}
```

**See also:** [`cmd_parse`], [`option_switches`], [`getenv`]

### option_switches

```euphoria
function option_switches()
```

Gives the options that `neu` itself got.

**Returns:** A sequence of texts, with small letters as they were typed. In a program made with `neuc` it is
empty.

It can have more than was typed, such as the folders that `neu` looks in. With these options, a
program can start another one the same way.

**Example:**

```text
-- neu -d TEST myprog.neu
? option_switches()     -- such as {"-d", "TEST"}
```

**See also:** [`command_line`], [Command line switches](../using/command-line.md)

### show_help

```euphoria
procedure show_help(sequence opts, object add_help_rid=-1, sequence cmds = command_line(), object parse_options = {})
```

Shows the options of a program, as `-h` does.

**Parameters:**

- `opts`: the options, as for [`cmd_parse`]
- `add_help_rid`: more to show below them: a text, a sequence of lines, or a procedure without
  parameters that writes it
- `cmds`: the words of the command. The second is the name that is shown
- `parse_options`: settings, as for [`cmd_parse`]. `NO_HELP` leaves out `-h`, `-?` and `--help`

The program goes on afterwards.

**Example:**

```euphoria
show_help({
    {"q", "quiet", "Show nothing on the screen", {}},
    {"n", 0, "How many lines to show", {HAS_PARAMETER, "lines"}}
}, "Shows the weather of last week.", {"neu", "weather.neu"}, NO_HELP)
-- weather.neu options:
--    [-q], [--quiet]   Show nothing on the screen
--    [-n lines]        How many lines to show
--
-- Shows the weather of last week.
--
```

**See also:** [`cmd_parse`]

### cmd_parse

```euphoria
function cmd_parse(sequence opts, object parse_options = {}, sequence cmds = command_line())
```

Finds the options and the other words in the command that started the program.

**Parameters:**

- `opts`: the options that the program knows: see below
- `parse_options`: one setting, or a sequence of them: see [Settings](#settings)
- `cmds`: the words. The first two are skipped, as in [`command_line`]

**Returns:** A map with the options that were there. The key is the long name of the option, or the short one
if it has no long name.

| Option | Value in the map |
|---|---|
| without a parameter | 1 |
| without a parameter, `MULTIPLE` | how often it was there |
| with a parameter | its text |
| with a parameter, `MULTIPLE` | a sequence of texts |

The key `EXTRAS` has the other words, such as names of files. It is always there.

If something is wrong, the program shows what, and the help, and ends with the exit code 1.
`-h`, `-?` and `--help` show the help and end it with 0, unless the program has options with these
names.

**Example:**

```euphoria
include std/map.e

constant OPTIONS = {
    {"v", "verbose", "Tell more", {MULTIPLE}},
    {"o", "output", "Write to this file", {HAS_PARAMETER, "file"}},
    {"i", 0, "Also look in this folder", {HAS_PARAMETER, "folder", MULTIPLE}}
}
map args = cmd_parse(OPTIONS, {}, {"neu", "count.neu",
    "-v", "-i", "old", "-v", "a.txt", "--output=sizes.txt", "-i", "new", "b.txt"})
? map:get(args, "verbose")     -- 2
? map:get(args, "output")      -- "sizes.txt"
? map:get(args, "i")           -- {"old", "new"}
? map:get(args, EXTRAS)        -- {"a.txt", "b.txt"}
```

### How to describe the options

Each option is a sequence:

1. its short name, for after `-`, or 0
2. its long name, for after `--`, or 0
3. what it does, for the help
4. what it can be: a sequence of the [constants above](#what-an-option-can-be), in any order. It can
   be empty
5. a function to call when the option is there, or -1. It can be left out
6. the key in the map, if it is not to be the name. It can be left out

An option without names, `{0, 0, "The files to read", {MANDATORY}}`, is for the other words: its text
is shown below the options, `MANDATORY` asks for at least one word, and its function gets them one by
one.

`{HEADER, "Output"}` is not an option, but a line between them in the help.

### What the user can type

| | |
|---|---|
| `-v` | an option by its short name. On Windows also `/v` |
| `--verbose` | an option by its long name |
| `-o name`, `-o=name`, `-o:name` | an option with a parameter. The same with `--output` |
| `-!v`, `--!verbose` | takes back the option, if it was there before |
| `--` | the words after it are not options, even if they begin with `-` |
| `-` | not an option, but one of the other words |
| `@name` | the lines of the file `name`, as if they had been typed here |
| `@@name` | the same, but it is no mistake if there is no such file |

`-vo` is not `-v -o`: a short name can have more than one letter.

A parameter of two letters that begins with `-`, such as `-5`, has to be written with `=`:
`--count=-5`.

After `=` or `:`, the words `1`, `on`, `yes`, `y`, `true`, `ok` and `+` become the number 1, and `0`,
`off`, `no`, `n`, `false` and `-` become 0. After a space they stay texts. If the program needs a text,
it has to look for both.

In a file for `@name`, each line is one word. Lines that begin with `#` are skipped. For a word that
begins with `#`, put the line between double quotes. A line between single quotes is taken apart at
the spaces, as in `'-o sizes.txt'`.

### A function for an option

The function gets one sequence, with these places:

| Place | What is there |
|---|---|
| `OPT_IDX` | which option it is: its place in `opts` |
| `OPT_CNT` | how often this option was there so far |
| `OPT_VAL` | the value: the parameter, or 1 |
| `OPT_REV` | 1 if the user took the option back, as with `-!v` |

If it returns 0, the option is not put in the map.

```euphoria
integer level = 0
function more(sequence option)
    if option[OPT_REV] then
        level = 0
    else
        level += 1
    end if
    return 1
end function

cmd_parse({{"l", 0, "Tell more", {MULTIPLE}, more}}, {}, {"neu", "count.neu", "-l", "-l"})
? level     -- 2
```

**See also:** [`command_line`], [`show_help`]

### build_commandline

```euphoria
function build_commandline(sequence cmds)
```

Makes one text of several words, for [`system`] or [`system_exec`].

**Parameters:**

- `cmds`: the words

**Returns:** The words with spaces between them. A word with a space in it gets quotes.

It does nothing about characters with a meaning for the shell, such as `*`, `&` and `>`, and an
empty word is lost.

**Example:**

```euphoria
puts(1, build_commandline({"copy", "my file.txt", "backup"}))
-- copy "my file.txt" backup
```

**See also:** [`parse_commandline`], [`system`], [`system_exec`]

### parse_commandline

```euphoria
function parse_commandline(sequence cmdline)
```

Takes a command apart into words.

**Parameters:**

- `cmdline`: the command

**Returns:** A sequence of texts. What is between quotes, single or double, is one word.

**Example:**

```euphoria
? parse_commandline("-v -f '%Y-%m-%d %H:%M'")     -- {"-v", "-f", "%Y-%m-%d %H:%M"}
```

**See also:** [`build_commandline`], [`cmd_parse`]

[`build_commandline`]: #build_commandline
[`cmd_parse`]: #cmd_parse
[`command_line`]: #command_line
[`getenv`]: os.md#getenv
[`option_switches`]: #option_switches
[`parse_commandline`]: #parse_commandline
[`show_help`]: #show_help
[`system_exec`]: os.md#system_exec
[`system`]: os.md#system

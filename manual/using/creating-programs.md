# Creating programs

A program is a text file. Write it with any editor that saves plain text, and run it with `neu`:

```
neu hello.neu
```

There is nothing to compile first. `neu` reads the file, checks it and runs it at once. When it
finds a mistake, it shows the file, the line and what is wrong.

## File names

| Ending | Use it for |
| --- | --- |
| `.neu` | a program, or a file to include, written for Neuphoria |
| `.ex` | a program that Euphoria 4 can run too |
| `.exw` | the same, for a program with windows |
| `.e` | a file that other files [include][include statement] |

These are habits, not rules: `neu` runs a file with any ending. You can leave out the first three.
`neu hello` looks for `hello.neu`, then `hello.ex`, then `hello.exw`.

## Arguments

What comes after the program's name goes to the program:

```
neu greet.neu Ann "Bo Smith"
```

[command_line] returns it as a list. The first two elements are the interpreter and the program, so
the arguments start at the third:

```euphoria
sequence words = command_line()
for name in words[3..$] do
    puts(1, $"Hello, {name}\n")
end for
```

This prints:

```
Hello, Ann
Hello, Bo Smith
```

It is the same in a program that `neuc` made: there, the first two elements are both the program. For
options such as `--size 10`, see [cmd_parse].

What comes *before* the program's name is for `neu` itself: see [Command line switches].

## Input, output and the exit code

A program can read from a file and write to one, without knowing it:

```
neu sort.neu < names.txt > sorted.txt
```

In the program, 0 is the input, 1 the output and 2 the output for errors, as in `puts(2, "No such file\n")`.

A program that ends normally has the exit code 0, and one that stops with an error has 1. `abort(3)` ends
it with 3.

After an error, `neu` can wait for *Enter*, so that a window does not close before you have read the
message. When nobody is there to press it, as in a scheduled job, use `neu -batch`.

## Windows without a terminal

On Windows, `neuw` runs a program without opening a console window. It is for programs with windows of
their own:

```
neuw game.neu
```

Double-clicking a program can run it too: see [Opening programs with a double click].

## A command of your own

**On Windows**, put a file `greet.bat` next to `greet.neu`:

```
@neu "%~dp0greet.neu" %*
```

If their folder is in your `PATH`, `greet Ann` works everywhere.

**On macOS and Linux**, make this the first line of the program:

```euphoria
#!/usr/bin/env neu
```

Neuphoria skips that line. Then allow the file to run, and start it:

```
chmod +x greet.neu
./greet.neu Ann
```

The line has to end the way Unix ends lines, with `\n` alone. If the system says that there is no such file as
`neu\r`, save the file with Unix line ends.

## A program that needs nothing else

`neuc` makes an executable file, which runs faster and works on computers without Neuphoria:

```
neuc -con greet.neu
```

See [Making programs with neuc].

[cmd_parse]: ../../include/std/cmdline.e
[Command line switches]: command-line.md
[command_line]: ../../include/std/cmdline.e
[include statement]: ../language/top-level.md#include-statement
[Making programs with neuc]: ../guides/translator.md
[Opening programs with a double click]: ../installing.md#opening-programs-with-a-double-click

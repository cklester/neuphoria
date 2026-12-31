# Creating Euphoria Programs

Euphoria programs can be written with *any* plain text editor. As a
convenience, Euphoria comes with `edx`, an editor written in Euphoria, that
is handy for editing and executing Euphoria programs. Take a look at
`\euphoria\demo` and `euphoria\tutorial` to see many example programs.

## Running a Program

To run a Euphoria program, you type the name of the interpreter (`neu`) followed by the
filename of the program you want to run. For example:

```euphoria
neu example.ex
```

What you just typed is known as the *command-line*.

Depending on the platform you are using the interpreter could be called:

| Executable | Purpose |
| --- | --- |
| `neu` | General interpreter on *Windows* and *Unix* variants |
| `neuw` | Console-less *Windows* interpreter |

The command-line may contain extra information beside the interpreter and filename.
You can add what are called `arguments` to the command-line that are then passed to your program
to customize its behavior. These arguments are read within your program
by the built-in function [command_line].

Optionally, you may also use [command line switches] that are typed between
the interpreter name and the program name. Command line switches customize how the interpreter itself behaves.

Unlike many other compilers and interpreters, there is no obligation for any
special command-line options for `neu` or `neuw`. Only the
name of you Euphoria file is expected, and if you do not supply it, Euphoria
will display all the command line options available.

Euphoria doesn't care about your choice of file extensions. By
convention, however, console-based applications have an extension of `.ex`,
GUI-based applications have an extension of `.exw` and include files have an
extension of `.e`. A program or include file that needs Neuphoria can have an
extension of `.neu` instead. Note that a GUI application is not necessarily a
*Windows* program. A GUI application can exist on Linux,
OS X, FreeBSD, and so on.

You can redirect standard input and standard output when you run a Euphoria program, for example:

```euphoria
neu filesort.ex < raw.txt > sorted.txt
```

or simply,

```euphoria
neu filesort < raw.txt > sorted.txt
```

For frequently-used programs under *Windows*, you might want to make a
small `.bat` (batch) file, perhaps called `myprog.bat`, containing two
statements like:

```euphoria
@echo off
neu myprog.ex %1 %2 %3 %4 %5 %6 %7 %8 %9
```

The first statement turns off echoing of commands to the screen. The second
runs `neu myprog.ex` with up to 9 command-line arguments. See
[command_line] for an example of how to read these arguments. Having
a .bat file will save you the minor inconvenience of typing `neu`
all the time; for example you can just type:

```euphoria
myprog
```

instead of:

```euphoria
neu myprog
```

Under modern *Unix* variants, you can use `#!/usr/bin/env neu` as the
first line of your script file. On older *Unix* variants, you may need to
use the full path to `neu`, `#!/usr/local/bin/neu`.

If your program is called `foo.ex`:

```euphoria
#!/usr/bin/env neu

procedure foo()
   ? 2+2
end procedure

foo()
```

Then if you make your file executable:

```euphoria
chmod +x foo.ex
```

You can just type:

```euphoria
foo.ex
```

to run your program. You could even shorten the name to simply "foo". Euphoria
ignores the first line when it starts with **#!**.  Be careful though that
your first line ends with the *Unix*-style `\n`, and not the
*Windows*-style `\r\n`, or the unix shell might get confused.

Using the [Euphoria To C Translator], you can also make a stand-alone
executable file, which will normally run much faster. With a stand-alone
executable, you *can* redirect standard input and output. See
[Distributing a Program].

## Running Under Windows

You can run Euphoria programs directly from the *Windows* environment, or
from a console shell that you have opened from *Windows*. By "associating"
`.ex` files with `neu.exe` and `.exw`
files with `neuw.exe`. You will then be able to double click a Euphoria source
file to run it. The installer will perform this operation for you, if you wish.

[command line switches]: command-line.md
[command_line]: ../../include/std/cmdline.e
[Distributing a Program]: distributing.md
[Euphoria To C Translator]: ../guides/translator.md

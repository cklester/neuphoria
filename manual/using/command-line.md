# Command line switches

Switches come before the name of the program. What comes after it goes to the program:

```
neu -strict -d TESTING myprogram.neu these are for the program
```

`-strict` and `-STRICT` are the same. `neu --help` and `neuc --help` list all switches.

To use some of them every time, put them in a [configuration file].

## For neu and neuc

| Switch | What it does |
| --- | --- |
| `-batch` | Never waits for *Enter*, and does not show warnings. It is for scripts and scheduled jobs. A program can also say this itself: see [with batch] |
| `-c file` | Reads this configuration file too. With a folder, it is the `eu.cfg` in it |
| `-copyright` | Shows the copyright notices |
| `-d word` | Defines a word for the [ifdef statement]. `-d TESTING` and `-d testing` are different words |
| `-eudir folder` | Says where Neuphoria's folder is, in place of the variable `EUDIR` |
| `-h`, `--help`, `-?` | Lists the switches |
| `-i folder` | Looks for included files in this folder too: see [below](#where-included-files-are-found) |
| `-l name`, `-ldb name` | Choose the language of translated messages and the file they are in: see [std/locale.e] |
| `-p ending:command` | Runs a [preprocessor] on the files with this ending |
| `-pf` | Runs the preprocessors again, even if the files have not changed |
| `-strict` | Shows all warnings, whatever the program says about them |
| `-trace-lines number` | Sets how many lines `trace(3)` keeps in the file `ctrace.out`. Without it: 500 |
| `-v`, `--version` | Shows the version |
| `-w name` | Shows only the warnings of this kind. `-w +name` adds a kind to those shown. For the names, see [with / without warning] |
| `-wf file` | Writes the warnings to this file, also with `-batch` |
| `-x name` | Shows all warnings but those of this kind. `-x +name` takes a kind away from those shown |

`-c`, `-d`, `-i`, `-p`, `-w` and `-x` can be used more than once.

## For neu only

| Switch | What it does |
| --- | --- |
| `-test` | Checks the program without running it. The exit code is 0 if it has no mistake, and 1 if it has one. Editors can use this to show mistakes while you type |
| `-coverage path` | Counts which lines of this file or folder run: see [eutest] |
| `-coverage-db file` | Keeps the counts in this file |
| `-coverage-erase` | Starts counting from nothing |
| `-coverage-exclude pattern` | Leaves out the files whose names match this regular expression |
| `--debugger file` | Uses the debugger in this library, not the one that is built in |

`neuc` accepts `-test`, but makes the program all the same.

## For neuc only

[Making programs with neuc] explains the most useful ones.

### What it makes

| Switch | What it does |
| --- | --- |
| `-con` | Makes a program for the terminal. Only Windows needs to know |
| `-dll`, `-so` | Makes a shared library: `.dll`, `.so` or `.dylib` |
| `-o file` | Sets the name of the result. Give the ending too, such as `.exe` |
| `-rc-file file` | Puts a resource file in the program, for an icon for example. Windows only |
| `-no-check` | Leaves out most checks for errors at run time |
| `-web` | Makes a page that runs the program in a browser: see [Programs in a browser] |
| `-pack path` | With `-web`: a file or folder that the program reads |

### How it makes it

| Switch | What it does |
| --- | --- |
| `-build-dir folder` | Puts the C files in this folder, not in one with a random name |
| `-keep` | Does not delete the C files |
| `-debug` | Adds what a C debugger needs, and keeps the C files |
| `-makefile` | Writes the C files and a makefile, and stops there |
| `-makefile-partial` | The same, with a makefile to include in one of your own |
| `-nobuild` | Writes only the C files |
| `-maxsize number` | Starts a new C file after about this many statements. Without it: 100,000 |
| `-silent` | Shows only errors |
| `-verbose` | Shows the commands too |

### The C compiler

| Switch | What it does |
| --- | --- |
| `-zig` | Uses Zig. This is what `neuc` does anyway |
| `-gcc` | Uses GCC, or MinGW on Windows |
| `-cc-prefix text` | Puts this in front of the names of GCC's programs, such as `x86_64-w64-mingw32-` |
| `-extra-cflags options` | Gives the C compiler these options too |
| `-extra-lflags options` | Gives the linker these options too |
| `-cflags options` | Takes the place of all options for the C compiler, also those that it cannot do without. You most likely want `-extra-cflags` |
| `-lflags options` | Takes the place of all options for the linker, also the name of Neuphoria's library. You most likely want `-extra-lflags` |
| `-lib file` | Uses this file as Neuphoria's library, not `eu.a` |
| `-lib-pic file` | The same for shared libraries on macOS and Linux, in place of `euso.a` |
| `-plat system` | Writes C for another system: `WINDOWS`, `LINUX`, `OSX`, `FREEBSD`, `NETBSD` or `OPENBSD` |
| `-arch processor` | Writes C for another processor: `X86_64`, `ARM64`, `X86` or `ARM` |

`-com`, `-stack`, `-force-build` and `-no-cygwin` are left from Euphoria 4 and are of no use now.

## Where included files are found

For `include name.e`, Neuphoria looks in these places, and takes the first file that it finds:

1. the folder of the file that has the `include`
2. the folder of the main program
3. the [packages] of the project
4. the folders from `-i`, on the command line and in configuration files
5. the folders in the variable `EUINC`
6. the folder `include` in the folder that the variable `EUDIR` names
7. the folder `include` of Neuphoria itself

[configuration file]: ../configuration.md
[eutest]: ../tools/eutest.md
[ifdef statement]: ../language/branching.md#ifdef-statement
[Making programs with neuc]: ../guides/translator.md
[packages]: packages.md
[preprocessor]: ../guides/preprocessor.md
[Programs in a browser]: ../guides/web.md
[std/locale.e]: ../../include/std/locale.e
[with batch]: ../language/top-level.md#with-batch
[with / without warning]: ../language/top-level.md#with--without-warning

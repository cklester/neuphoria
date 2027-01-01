# The Neuphoria manual

The chapters are written for Neuphoria. So are the most used pages of the library: sequences,
text, regular expressions, sorting, searching, conversion, types, maps, reading and writing, files,
the console, the command line, dates, math, statistics, random and prime numbers, the operating
system, errors, and how to show values and read them. The other pages of the library still have the
words of Euphoria 4, and some of them are out of date. What is new in each version is in the
[notes of the releases](../docs/release).

## Start here

- [Introduction](introduction.md): what Neuphoria is
- [Installation](installing.md), and a first program
- [If you already know how to program](newcomers.md)

## Using Neuphoria

- [Example programs](using/examples.md)
- [Creating programs](using/creating-programs.md)
- [Editing a program](using/editing.md)
- [Distributing a program](using/distributing.md)
- [Command line switches](using/command-line.md)
- [Packages](using/packages.md)
- [Configuration](configuration.md): the file `eu.cfg`

## The language

- [Values](language/values.md): numbers, sequences, text, names and comments
- [Expressions](language/expressions.md): operators, subscripts, slices, joining
- [Assignment](language/assignment.md): also to parts, and to several variables
- [Variables and constants](language/variables.md)
- [Types](language/types.md): also text, and types of your own
- [Records](language/records.md): values with named parts
- [Procedures and functions](language/routines.md)
- [Scope](language/scope.md): where a name is known, `public`, namespaces
- [Branching](language/branching.md): `if`, `switch`, `break`, labels, `goto`
- [Loops](language/loops.md): `for`, `while`, `loop until`, `exit`, `continue`
- [Errors](language/errors.md): `try`, `catch`, `finally`, `throw`
- [Code for some cases only](language/ifdef.md): `ifdef`
- [Programs in several files](language/include.md): `include`
- [Options in a program](language/with.md): `with`, `without`, warnings
- [Text in any language](language/text.md)
- [Keywords](language/keywords.md)
- [Built-in routines](language/builtins.md)
- [Formal syntax](language/syntax.md)

## Guides

- [Coming from Euphoria 4](guides/from-euphoria.md)
- [Debugging and profiling](guides/debugging.md)
- [Making programs with neuc](guides/translator.md)
- [Programs for the browser](guides/web.md)
- [Functions as values](guides/functions-as-values.md)
- [Multitasking](guides/multitasking.md)
- [Keeping data: stores and databases](guides/database.md)
- [The preprocessor](guides/preprocessor.md)
- [Programs for several systems](guides/platforms.md)
- [Using C libraries](guides/c-libraries.md)
- [Performance](guides/performance.md)
- [Troubleshooting](guides/troubleshooting.md)

## Tools

- [eutest](tools/eutest.md): tests your code, and shows what the tests miss
- [ned](tools/ned.md): an editor for the terminal
- [The disassembler](tools/disassembler.md): shows the steps that a program is made of

## The library

- [All files of the library](library/README.md), by what they are for
- [All names](library/names.md), from A to Z
- [Built-in routines](language/builtins.md): those that need no `include`

## About

- [How Neuphoria works inside](internals.md)
- [Licensing](licensing.md)
- [Credits](credits.md)

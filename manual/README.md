# The Neuphoria manual

This manual comes from that of Euphoria 4, and is being rewritten for Neuphoria. Some pages
still describe Euphoria 4. What is different in Neuphoria is in the
[README](../README.md) and in the [notes of each release](../docs/release).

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
- [eudist](tools/eudist.md): gathers the source files of a program

## The library

The reference pages are still to be made. Until then, each library file documents its
routines in its comments, and the links lead there.

**General Routines**

- [Command Line Handling](../include/std/cmdline.e): `std/cmdline.e`
- [Asynchronous Work](../include/std/async.e): `std/async.e`
- [Console](../include/std/console.e): `std/console.e`
- [Date and Time](../include/std/datetime.e): `std/datetime.e`
- [File System](../include/std/filesys.e): `std/filesys.e`
- [I/O](../include/std/io.e): `std/io.e`
- [Operating System Helpers](../include/std/os.e): `std/os.e`
- [Pipe Input and Output](../include/std/pipeio.e): `std/pipeio.e`
- [Pretty Printing](../include/std/pretty.e): `std/pretty.e`
- [Multi-Tasking](../include/std/task.e): `std/task.e`
- [Full-Screen Programs in the Terminal](../include/std/terminal.e): `std/terminal.e`
- [Types - Extended](../include/std/types.e): `std/types.e`
- [Utilities](../include/std/utils.e): `std/utils.e`

**Sequence Routines**

- [Data Type Conversion](../include/std/convert.e): `std/convert.e`
- [Input Routines](../include/std/get.e): `std/get.e`
- [Searching](../include/std/search.e): `std/search.e`
- [Sequence Manipulation](../include/std/sequence.e): `std/sequence.e`
- [Serialization of Euphoria Objects](../include/std/serialize.e): `std/serialize.e`
- [Saved Data](../include/std/savedata.e): `std/savedata.e`
- [Sorting](../include/std/sort.e): `std/sort.e`

**String Routines**

- [Locale Routines](../include/std/locale.e): `std/locale.e`
- [Locale Names](../include/std/localeconv.e): `std/localeconv.e`
- [Regular Expressions](../include/std/regex.e): `std/regex.e`
- [Text Manipulation](../include/std/text.e): `std/text.e`
- [Unicode](../include/std/unicode.e): `std/unicode.e`
- [Wildcard Matching](../include/std/wildcard.e): `std/wildcard.e`
- [Base 64 Encoding and Decoding](../include/std/base64.e): `std/base64.e`

**Math Routines**

- [Math](../include/std/math.e): `std/math.e`
- [Math Constants](../include/std/mathcons.e): `std/mathcons.e`
- [Random Numbers](../include/std/rand.e): `std/rand.e`
- [Passwords](../include/std/password.e): `std/password.e`
- [Statistics](../include/std/stats.e): `std/stats.e`

**Data Routines**

- [Euphoria Database (EDS)](../include/std/eds.e): `std/eds.e`
- [Prime Numbers](../include/std/primes.e): `std/primes.e`
- [Flags](../include/std/flags.e): `std/flags.e`
- [Hashing Algorithms](../include/std/hash.e): `std/hash.e`
- [Archives: zip and tar.gz](../include/std/archive.e): `std/archive.e`
- [JSON](../include/std/json.e): `std/json.e`
- [SQLite or PostgreSQL](../include/std/sql.e): `std/sql.e`
- [Values of SQL Databases](../include/std/sqlcommon.e): `std/sqlcommon.e`
- [SQLite Databases](../include/std/sqlite.e): `std/sqlite.e`
- [PostgreSQL Databases](../include/std/postgres.e): `std/postgres.e`
- [Keeping Values by Name](../include/std/store.e): `std/store.e`
- [From EDS to a Store](../include/std/store_eds.e): `std/store_eds.e`
- [Maps as Data](../include/std/data.e): `std/data.e`
- [Map (Hash Table)](../include/std/map.e): `std/map.e`
- [Stack](../include/std/stack.e): `std/stack.e`
- [Scientific Notation Parsing](../include/std/scinot.e): `std/scinot.e`

**Network Routines**

- [Core Sockets](../include/std/socket.e): `std/socket.e`
- [Common Internet Routines](../include/std/net/common.e): `std/net/common.e`
- [DNS](../include/std/net/dns.e): `std/net/dns.e`
- [Web Client: HTTPS and WebSockets](../include/std/net/webclient.e): `std/net/webclient.e`
- [Web Server](../include/std/net/server.e): `std/net/server.e`
- [URL handling](../include/std/net/url.e): `std/net/url.e`

**Windows and Buttons (Experimental)**

- [Windows and Buttons (experimental)](../include/iup/gui.e): `iup/gui.e`

**Low Level Routines**

- [Dynamic Linking to External Code](../include/std/dll.e): `std/dll.e`
- [Errors and Warnings](../include/std/error.e): `std/error.e`
- [Pseudo Memory](../include/std/eumem.e): `std/eumem.e`
- [Machine Level Access](../include/std/machine.e): `std/machine.e`
- [Memory Constants](../include/std/memconst.e): `std/memconst.e`

**Graphic Routines**

- [Graphics Constants](../include/std/graphcst.e): `std/graphcst.e`
- [Graphics - Cross Platform](../include/std/graphics.e): `std/graphics.e`
- [Graphics - Image Routines](../include/std/image.e): `std/image.e`

**Euphoria Routines**

- [Euphoria Information](../include/euphoria/info.e): `euphoria/info.e`
- [Keyword Data](../include/euphoria/keywords.e): `euphoria/keywords.e`
- [Syntax Coloring](../include/euphoria/syncolor.e): `euphoria/syncolor.e`
- [Euphoria Source Tokenizer](../include/euphoria/tokenize.e): `euphoria/tokenize.e`
- [Unit Testing Framework](../include/std/unittest.e): `std/unittest.e`
- [Debugging tools](../include/euphoria/debug/debug.e): `euphoria/debug/debug.e`

**Windows Routines**

- [Windows Message Box](../include/std/win32/msgbox.e): `std/win32/msgbox.e`
- [Windows Sound](../include/std/win32/sounds.e): `std/win32/sounds.e`

## About

- [How Neuphoria works inside](internals.md)
- [Licensing](licensing.md)
- [Credits](credits.md)

# Next release

## Packages

`neupkg` is a new program that gets packages for a project from GitHub, GitLab and Codeberg:

```
neupkg new my-game
cd my-game
neupkg add ann/csv
```

It writes the exact versions and a checksum of each to `neu.lock`, and never runs anything from a package. `docs/packages.txt` is the manual, and tells how to make a package.

`include` finds the files of packages in the folder `neu_packages` of a project, which is a folder with a file `neu.json` in it. That works from any folder, in `neu` and `neuc`. `open_dll()` finds their C libraries, and those next to a program that `neuc` made, on every system.

A package can also bring a C library, which `neuc` copies next to the program that it makes.

A program can have 5000 source files instead of 256.

## Errors that are gone

- `neu`: a small function with a `switch` over names of an `enum` worked for only one of the calls to it. Others stopped with "duplicate values in a switch", or gave a wrong answer.
- `neu`: the first assignment after an `include` could change a value of the included file instead, if that file called a function before its place, with a default argument that has to be worked out.
- On Linux, macOS and BSD, `move_file()` to a file that is not there yet stopped the program now and then, with "a pointer from C does not fit an integer". `http_download()` uses it too.

## Archives and SHA-256

`std/archive.e` unpacks `.zip`, `.tar.gz` and `.tar` files. It refuses names and links that lead out of the folder:

```
include std/archive.e
object done = unpack_archive("letters.zip", "letters")
if archive_is_error(done) then
	puts(1, done[2] & "\n")
end if
```

`std/hash.e` has `sha256()` and `sha256_file()`, to check that a download is what it should be. `hash(x, SHA256)` works now; it always gave 0 before.

**What may need a change:** `MD5` is gone from `std/hash.e`. It never worked, and always gave 0. On Linux and macOS, `open_dll("libx.so")` now takes a library next to the program before one of the system.

## PostgreSQL, and one way to use both databases

`std/postgres.e` works with PostgreSQL databases, as `std/sqlite.e` does with SQLite files. While the server works on a query, other tasks run. `std/sql.e` has the same functions for both, and only the name says which it is:

```
include std/sql.e
object db = sql_must(sql_open("shop.db"))     -- or "postgres://ann@localhost/shop"
for row in sql_must(sql_query(db, "select name, age from friend where age > ?", {30})) do
	puts(1, $"{row[1]} is {row[2]}\n")
end for
```

PostgreSQL needs its own library, libpq, on the computer. The manual tells where to get it. `demo/notes.neu` works with either database.

## Loops through a list

```
for name in names do
	puts(1, name & "\n")
end for
for i, name in names do     -- with its place
	puts(1, $"{i}. {name}\n")
end for
```

The list is worked out once, and the loop goes through it as it was at the start. In the interpreter these are faster than counting and reading `names[i]`: a loop that adds up whole numbers takes about a third less time. `in` can still be a name.

## Values inside text

`$"{name} owes {amount %.2f}"` puts values in a text. Any expression can be between the braces, and a code of `printf()` can follow it. `printf()` and `sprintf()` have a new code too, `%v`, for a value of any kind.

## Faster sums in translated programs

`neuc` works on plain numbers in more places: `sum += x` with an `atom sum` and an `object x` that holds a decimal is about 8 times as fast.

## x[i][j] = f() in translated programs

In a translated program, `x[1][2] = f()` could store the value in another list, or lose it. It happened when `f()` was a small function that also stores to a list in a list, such as `y[1][3] = 9`.

## Quotes and backslashes in arguments on Windows

A program got an argument such as `say "hi"` or `C:\a folder\` broken in pieces. `command_line()` now has it as other Windows programs do. `build_commandline()` writes such arguments correctly, on every system, and `system_exec()` passes them on unchanged.

## call_stack() in eu.ex

`call_stack()` in `eu.ex`, the interpreter written in Euphoria, gives the calls of the program that it runs. It gave those of the interpreter itself.

## Variables changed through a routine that comes later

A translated program could go on with the old value of a variable, without an error, after a call to a routine that changes it. It happened when the change was made by a routine or variable that comes later in the program, or in some cases is in another file:

```
integer count = 0
procedure add()
	set(1)
end procedure
procedure set(integer n)
	count = n
end procedure
add()
? count   -- a translated program showed 0
```

In `x[1][f()] = 9`, the 9 was lost when a later `f()` changed `x`. That happened in the interpreter too.

## Windows, menus and buttons: an experiment

`iup/gui.e` is new, for programs with windows, menus, buttons, tables and dialogs. They are the system's own on Windows, Linux and macOS, and jobs of `std/async.e` go on while they are up. `demo/iup/notepad.neu` is a small text editor made with it.

It is experimental: its routines may change, or it may be replaced. Try it and say what is missing, but do not build on it yet. It needs IUP, which does not come with Neuphoria; `demo/iup/README.md` says how to get it. `iup/iup.e` has all of IUP as it is in C.

## neubind and macros with arguments

`bin/neubind.neu` binds a constant that is made with a macro that has arguments, such as `#define K_CTRL_S CTRL(K_S)`, and a character written as `'\b'`. It left them out.

## Many tasks

A program with many tasks switches between them much faster. A switch took longer the more tasks there were: with 1,000 of them, 1.8 millionths of a second in the interpreter. It now takes 0.04, about the same as with 10. The tasks run in the same order as before.

## Maps

`std/map.e` is faster in the interpreter: `get()` and `has()` take about a third less time, `put()` and `remove()` about a quarter. The errors for something that isn't a map are the same.

## Demos

`spell.neu` corrects your spelling with the words of a book. `lisp.neu` is a small Lisp interpreter. `billion.neu` is the One Billion Row Challenge, with as many rows as you like. `bench/COMPARISON.md` sets programs like these beside Python, LuaJIT and C. `raylib/chip8.neu` is an emulator of the CHIP-8, a small computer of 1977, with two games.

## Zig is included

`neuc` makes programs with nothing else installed. Every download has Zig 0.17.1 in the folder `zig`, and `neuc` uses that one, even if another is on your `PATH`. The downloads are larger for it. The first program takes longer to make, while Zig prepares its libraries. `neubind.neu` uses the included Zig too.

## Licences of what is built in

The packages now have the licences of libffi, PCRE, SQLite, yyjson and the Unicode tables, which are built into `neu`, in the folder `licenses`. The earlier packages lacked them. If you give someone a program made by `neuc`, include those of the parts it uses.

## Modern controls in Windows programs made by neuc

A program made by `neuc` now gets Windows' modern buttons, tables and other controls, as it does under `neu`. Before, it got the old ones, and in dark mode some of their text could not be read. If you give a program its own manifest with `-rc-file`, that one is used instead, as before.

## neuc -rc-file works without windres

`neuc -rc-file` now uses Zig's resource compiler. It needed `windres`, which does not come with Zig, so it failed on a computer that had only Zig. A resource file is now read as UTF-8; if yours is in another code page, save it as UTF-8 or begin it with, for example, `#pragma code_page(1252)`.

## Sharp windows on scaled screens

On a Windows screen set to 150% or 200%, say, Windows stretched the windows of `neu` and of programs made by `neuc`, so they were blurry. They now draw at the screen's own resolution. GUI libraries such as IUP then make text and controls larger themselves. A program that calls Windows directly with sizes in pixels gets a smaller, sharp window there; the manual says how to scale it, or how to have it stretched as before. raylib programs do not change: raylib already did this.

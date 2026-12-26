# Next release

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

## Physics with Box2D

`include box2d/helpers.e` binds [Box2D](https://box2d.org) 3.2, a library of physics in two dimensions: things fall, stack, roll and hang from joints. The Windows download has it, and `demo/raylib/README.md` says how to get it elsewhere. `demo/raylib/topple.neu` swings a wrecking ball into a castle.

## Physics in three dimensions with Box3D (experimental)

`include box3d/helpers.e` binds [Box3D](https://github.com/erincatto/box3d), by the same author. It is new and still changes, so a later version of Neuphoria may break a program that uses it. `demo/raylib/tumble.neu` is the 3D castle, and `demo/raylib/README.md` says how to get the library where the download lacks it.

## Bindings made by neubind

- Where C takes a `const` pointer to a struct, a binding now takes the struct itself, a list of them, or an address as before.
- `-members` also binds the place of each member of a struct, so `def[b2BodyDef_position] = {0, 4}` sets one by name.
- Constant structs in a header (`static const`) are bound.
- `-address NAME` is for a struct with more data after it in memory: functions that read one take an address only.

A binding that you made before works as it did. Run neubind again to get these.

raylib's binding has them: `DrawLineStrip({{0, 0}, {50, 80}, {100, 20}}, 3, RED)` draws a line through three points, where you had to put them in memory first, and `image[Image_width]` is an image's width. Programs that pass an address still work.

## The largest 64-bit number goes to C as it was

A C `uint64_t` with all its bits set, often a mask that means "everything", is read as 2 to the power 64, because a Neuphoria number cannot hold it exactly. Given back to C it lost all bits but one. It now arrives with all of them set.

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

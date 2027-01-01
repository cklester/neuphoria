Neuphoria for Windows (64-bit), Windows 10 version 1903 or later
==============================

There is nothing to install. Keep this folder anywhere you like, then run a
program with bin\neu.exe:

    bin\neu.exe demo\sanity.ex
    bin\neu.exe demo\raylib\bounce.neu

Add the bin folder to your PATH to write just "neu" from any folder.

Opening programs with a double-click
------------------------------------

Run file-types.cmd once, and Windows opens .neu programs with this folder's
Neuphoria when you double-click them. It does the same for .ex and .exw
programs, unless another program (such as Euphoria) already opens them:
"file-types /force" takes those too.

A .neu or .ex program runs in a console window, which waits for a key before
it closes. A .exw program runs with neuw, without a console window.

file-types changes settings only for you and needs no administrator.
"file-types /remove" undoes it. Run it again if you move this folder.

What is in it
-------------

bin\        neu (the interpreter), neuw (the same, without a console window),
            neuc (the translator), neupkg (which gets packages), ned (an
            editor for the terminal), tools, and the libraries below
include\    the standard library
demo\       example programs
tutorial\   short programs that teach the language
manual\     the manual: begin with README.md
licenses\   the licences of the libraries below, and of those built into neu
zig\        Zig, the C compiler that neuc uses, with its own licences

Libraries
---------

libcurl-x64.dll   HTTPS and WebSockets, for std/net/webclient.e
raylib.dll        windows, 2D and 3D graphics, sound, for raylib/raylib.e
raygui.dll        buttons, lists and text boxes, for raylib/raygui.e
box2d.dll         physics in two dimensions, for box2d/box2d.e
box3d.dll         physics in three dimensions (experimental), for box3d/box3d.e

Programs run by neu find these on their own. A program that neuc made needs
the ones it uses next to its own .exe, so copy them along when you give the
program to someone.

libffi, miniz, Monocypher, PCRE, SQLite, yyjson and tables from Unicode are built into neu, and
a program that neuc made contains those it needs. When you give such a program to
someone, add their licences from the licenses folder.

Making .exe files
-----------------

    bin\neuc.exe -con myprogram.ex     a program that prints in the terminal
    bin\neuc.exe myprogram.ex          a program with a window of its own

Without -con, no console window opens behind your program's window. If such a
program prints something, a console window opens for that, and closes when the
program ends.

It uses Zig, which comes with Neuphoria in the folder zig, so there is nothing
else to install. The first program takes longer to make, while Zig prepares its
libraries.

If you also have Euphoria
-------------------------

This folder does not touch it. bin\eu.cfg makes neu and neuc use this folder's
files, even when EUDIR names another one. file-types leaves .ex and .exw
files to Euphoria, unless you use /force.

More: https://github.com/cklester/neuphoria

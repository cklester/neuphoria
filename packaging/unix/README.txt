Neuphoria for Linux and macOS (64-bit)
======================================

There is nothing to install. Keep this folder anywhere you like, then run a
program with bin/neu:

    bin/neu demo/sanity.ex

Add the bin folder to your PATH to write just "neu" from any folder:

    export PATH="/the/path/to/this/folder/bin:$PATH"

It runs on Linux with glibc 2.28 or later (Debian 10, Ubuntu 20.04, RHEL 8 and
newer; not Alpine), and on macOS 13 or later.

On a Mac
--------

The programs are not signed by Apple, so macOS may refuse to open them when the
download came through a Web browser. This allows them, for this folder only:

    xattr -dr com.apple.quarantine /the/path/to/this/folder

What is in it
-------------

bin/        neu (the interpreter), neuc (the translator), neupkg (which gets
            packages), ned (an editor for the terminal), and tools
include/    the standard library
demo/       example programs
tutorial/   short programs that teach the language
manual/     the manual: begin with README.md
licenses/   the licences of the libraries built into neu
zig/        Zig, the C compiler that neuc uses, with its own licences

Making programs that run on their own
-------------------------------------

    bin/neuc myprogram.ex

It uses Zig, which comes with Neuphoria in the folder zig, so there is nothing
else to install. The first program takes longer to make, while Zig prepares its
libraries.

On Linux, neuc needs glibc 2.31 or later (Debian 11, Ubuntu 20.04, RHEL 9). A
program it makes runs on systems as new as the one it was made on, or newer.

Libraries
---------

HTTPS and WebSockets (std/net/webclient.e) use the system's libcurl, which macOS
and nearly every Linux have. The demos in demo/raylib need raylib, and some need
raygui, Box2D or Box3D: demo/raylib/README.md says how to get them.

libffi, miniz, Monocypher, PCRE, SQLite, yyjson and tables from Unicode are built into neu, and
a program that neuc made contains those it needs. When you give such a program to
someone, add their licences from the licenses folder.

If you also have Euphoria
-------------------------

This folder does not touch it. bin/eu.cfg makes neu and neuc use this folder's
files, even when EUDIR names another one.

More: https://github.com/cklester/neuphoria

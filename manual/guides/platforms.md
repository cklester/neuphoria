# Programs for several systems

The same program runs on Windows, macOS and Linux, mostly without any change. This page tells what is not the same everywhere. To call Windows or a C library yourself, see [Using C libraries].

## What works the same

The library takes care of most differences. These are the same on every system:

- files, folders, the date, texts in any language, and the numbers of the keys
- web pages, web servers and databases
- windows, graphics and sound with [raylib], and, as an experiment, buttons and menus with [IUP][iup]

So if the library has a routine for what you need, use that, and not a command of the system: [create_directory], [delete_file], [move_file] and [copy_file] work everywhere, and `system("del notes.txt")` on Windows only.

## What to watch

**Names of files.** Write folders with `/`. That works on Windows too, and needs no doubled `\`. On Linux, capitals count: `Notes.txt` and `notes.txt` are two files. So write a name the same way each time, also after `include`.

**Where files belong.** Do not put `C:/Users/Ann` into a program. Ask for the folder:

```euphoria
include std/filesys.e

ifdef WINDOWS then
    constant HOME = getenv("USERPROFILE")
elsedef
    constant HOME = getenv("HOME")
end ifdef
constant NOTES = HOME & SLASH & "notes.txt"
```

**The end of a line.** In a file, Windows has two characters there and the others have one. You only see `\n`, if you open the file as text, with `"r"` or `"w"`. With `"rb"` and `"wb"` you get what is there.

**The terminal.** On macOS and Linux, a terminal keeps some keys for itself, and may not tell whether Ctrl, Shift or Alt was held down. See "Names of Keys" in [std/console.e].

**Programs without a terminal.** Only Windows makes a difference between programs with a terminal and without: `neu` and `neuw`, and `neuc` with or without `-con`. See [neuc].

## Code for one system

`ifdef` leaves out what is not for this system:

```euphoria
ifdef WINDOWS then
    system("start help.html")
elsifdef OSX then
    system("open help.html")
elsedef
    system("xdg-open help.html")
end ifdef
```

The words are `WINDOWS`, `OSX` for macOS, `LINUX`, and `UNIX` for all but Windows. See [all of them][words]. Neuphoria does not look at lines that are left out, so try the program on each system.

To ask while the program runs, there is `platform()`, with the constants of `std/os.e`:

```euphoria
include std/os.e

if platform() = WINDOWS then
```

For a name to show, use `platform_name()` of `euphoria/info.e`.

## Making programs for other systems

`neuc` makes a program for the system on which it runs. So for the others, run it there, or let a service such as GitHub Actions do that. [C for another system][other systems] shows another way, in two steps.

On any system it can make a page for the [browser][web].

## Where Neuphoria runs

[Installation] lists the systems that there are downloads for. All of them are 64-bit.

The source code still has parts for FreeBSD, OpenBSD, NetBSD and 32-bit systems, but nobody tests Neuphoria there.

[copy_file]: ../library/filesys.md#copy_file
[create_directory]: ../library/filesys.md#create_directory
[delete_file]: ../library/filesys.md#delete_file
[Installation]: ../installing.md
[iup]: ../../demo/iup/README.md
[move_file]: ../library/filesys.md#move_file
[neuc]: translator.md
[other systems]: translator.md#c-for-another-system
[raylib]: ../../demo/raylib/README.md
[std/console.e]: ../library/console.md
[Using C libraries]: c-libraries.md
[web]: web.md
[words]: ../language/ifdef.md#system

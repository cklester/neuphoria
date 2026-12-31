# Making programs with neuc

`neuc` makes an executable file from your program. It translates the program to C, and a C compiler makes
machine code of that. The result

- runs on computers that do not have Neuphoria,
- is one file, from about 1 megabyte,
- is faster: 1.6 to 7.5 times as fast as `neu` in the [seven programs we compare][comparison].

In the download, the C compiler is included. It is [Zig](https://ziglang.org/), which can compile C too.

## Making a program

```
neuc -con hello.neu
```

This makes `hello.exe` on Windows, and `hello` on macOS and Linux, in the current folder. The first program takes longer,
because Zig prepares its libraries then.

To choose the name, use `-o`. On Windows, give the ending too:

```
neuc -con -o greet.exe hello.neu
```

On Windows you also get `hello.pdb`. It is for C debuggers: the program does not need it, so you can delete it.

All switches are in [Command line switches].

### With or without a console

On Windows, a program is either for the terminal or for windows of its own, and `neuc` has to know which:

| Command | For | What happens |
| --- | --- | --- |
| `neuc -con hello.neu` | a program that prints in the terminal | Started with a double click, it gets a console window |
| `neuc game.neu` | a program with windows of its own | It has no console window. If it prints something, one opens for that, and closes when the program ends |

In the program, `ifdef CONSOLE` is true in the first case and `ifdef GUI` in the second.

On macOS and Linux it makes no difference.

## Giving it to others

The executable file is enough, unless the program uses a C library, such as raylib. Then put that library's
file next to it: the `.dll`, `.so` or `.dylib`. Files that the program reads, such as pictures, have to go along too.

`neuc` makes programs for the kind of computer that it runs on. For Windows, macOS and Linux, run it on
each of them. It can also make a page that [runs in a browser][Programs in a browser].

You may sell or give away what you make, and owe nothing for it. Some libraries that are built in ask
that you include their licences: see [Licensing].

## What is different from neu

Both read programs with the same code, so what is a mistake for one is a mistake for the other. When the program runs,
there are a few differences:

- **Your own types are not checked.** If `small` is a type for numbers below 10, `neu` stops when a variable of that type
  gets 50, and a program from `neuc` goes on. The built-in types, such as `integer`, are checked. So is a type of your own
  that also does something else, such as changing a variable of the file.
- **Calls can be less deep.** A routine that calls itself without end stops with an error in both. But `neu` allows as many
  calls inside each other as there is memory for. On Windows, a program from `neuc` stops after about 200,000 calls of a small
  routine. This gives it more room, in bytes:

  ```
  neuc -con -extra-lflags -Wl,--stack,200000000 deep.neu
  ```

- **An error tells less.** It says where the program was, but not what the variables held.

So try your program with `neu` first. If something goes wrong only in the program from `neuc`, `trace(3)` writes the last lines that ran to
the file `ctrace.out`: see [Trace File].

## Errors in a translated program

When a program from `neuc` has a run-time error, it shows where that is: the file, the line and
the routine, then the message, and then the calls that led there, the last one first. The same text
goes into the file `ex.err`. For example:

```
Fatal run-time error:
place.ex:2 in function third()
subscript value 3 is out of bounds, reading from a sequence of length 2
... called from place.ex:5 in procedure show()
... called from place.ex:7
```

This costs no time while the program runs. `neuc` puts a table at the end of the program's file that
tells which line each part of the machine code is from, and the program only reads it
when there is an error. The table also has the names of your source files, without their
folders, and of your routines. With the code that reads it, it makes a
program of 1.2 megabytes about 20 kilobytes larger.

Some things to know:

- Sometimes the C compiler makes one piece of machine code from two statements, or a call at the end of a routine into a
  jump. Then a line in the list of calls can have no number, or, rarely, a call can be missing.
- The same call many times in a row, by a routine that calls itself, is shown once: `(25 times)`.
- Endless recursion, a routine that calls itself without end, stops with the message `too many calls are inside each other`.
- A program does not know its places, and shows only the message, if it is for the web (`-web`), if it
  was made with `-makefile` or with another compiler than zig cc, or if something removed the table from its
  file, such as the command `strip`.
- To find the place, a program must be able to read its own file.

## Programs without checks

A program from `neuc` looks for the errors that `neu` finds, such as a subscript that
is out of range or a variable without a value, and stops with a message. With `-no-check` it
does not look for most of them:

```
neuc -con -no-check hello.neu
```

Then the program can crash, or go on with wrong values, when there is such an error. In return it is
about 5% faster on average, and up to 20% if it does little else than call small routines or take
elements from sequences.

A program that has a [try statement] always looks for errors, because those that are not found
cannot be caught. It is about 10% slower than one with neither, and up to 50% in the worst case that we
measured.

## An icon and a version

On Windows, a program can have an icon and say what version it is. Describe them in a resource file, `greet.rc`:

```
greet ICON "greet.ico"
```

Then name it with `-rc-file`:

```
neuc -con -rc-file greet.rc greet.neu
```

`neuc` looks for `greet.ico` beside the resource file, and in the current folder. Save the resource
file as UTF-8 if it has characters beyond ASCII. With Zig, nothing else has to be installed; `-gcc` uses `windres`.

This one has a version too, which Windows shows in the file's properties:

```
1 VERSIONINFO

FILEVERSION 1,0,0,0
PRODUCTVERSION 1,0,0,0

FILEFLAGSMASK 0x3fL
FILEFLAGS 0x0L
FILEOS 0x4L
FILETYPE 0x1L
FILESUBTYPE 0x0L

BEGIN
  BLOCK "StringFileInfo"
    BEGIN
      BLOCK "040904B0"
        BEGIN
          VALUE "CompanyName",      "Ann Smith\0"
          VALUE "FileDescription",  "Says hello\0"
          VALUE "FileVersion",      "1.0.0\0"
          VALUE "InternalName",     "greet.exe\0"
          VALUE "LegalCopyright",   "Copyright (c) 2026 Ann Smith\0"
          VALUE "OriginalFilename", "greet.exe\0"
          VALUE "ProductName",      "Greeter\0"
          VALUE "ProductVersion",   "1.0.0\0"
        END
    END
  BLOCK "VarFileInfo"
    BEGIN
      VALUE "Translation", 0x409, 1200
    END
END

greet ICON "greet.ico"
```

Microsoft describes [everything that a resource file can have](https://learn.microsoft.com/en-us/windows/win32/menurc/about-resource-files).

### A manifest of your own

A program from `neuc` already has a manifest. It asks Windows for its modern controls,
which follow the user's theme, and for UTF-8 in file names, arguments and environment
variables. It also says that the program draws at the screen's own resolution: see
[Windows on a scaled screen]. You need one of your own only to ask for something more. It takes the place of
the one from `neuc`, so it must have these settings too. Add this line to the resource file:

```
1 24 "greet.manifest"
```

This is `greet.manifest`:

```xml
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
<assemblyIdentity
    version="1.0.0.0"
    name="greet"
    type="win32"
/>
<dependency>
    <dependentAssembly>
        <assemblyIdentity
            type="win32"
            name="Microsoft.Windows.Common-Controls"
            version="6.0.0.0"
            processorArchitecture="*"
            publicKeyToken="6595b64144ccf1df"
            language="*"
        />
    </dependentAssembly>
</dependency>
<application>
    <windowsSettings>
        <activeCodePage xmlns="http://schemas.microsoft.com/SMI/2019/WindowsSettings">UTF-8</activeCodePage>
        <dpiAwareness xmlns="http://schemas.microsoft.com/SMI/2016/WindowsSettings">PerMonitorV2, PerMonitor</dpiAwareness>
    </windowsSettings>
</application>
</assembly>
```

## Windows on a scaled screen

Many screens show everything larger, at 150% or 200% for example. In a program from `neuc`,
and in `neu`, the size of a window is in the screen's own pixels, and Windows does not stretch
it, so text is sharp. GUI libraries such as IUP make text and controls larger themselves, but not
sizes that you give in pixels. If you call
Windows directly, multiply your sizes by `GetDpiForWindow(hwnd) / 96`, and when the message
`WM_DPICHANGED` (`0x02E0`) comes, move the window to the rectangle that `lParam` points to.

To have Windows stretch the windows instead, blurry but at the usual size, call this before you
make the first one:

```
include std/dll.e
constant user32 = open_dll("user32.dll")
c_func(define_c_func(user32, "SetThreadDpiAwarenessContext", {C_POINTER}, C_POINTER), {-1})
```

## Shared libraries

With `-dll`, or `-so`, which means the same, `neuc` makes a library that other programs can load:

```
neuc -dll mylib.neu
```

The routines that are `export`, `public` or `global` can be called from outside, by their own names. Programs run by `neu`,
programs from `neuc` and programs in other languages can all use them.

Only whole numbers go to and from the library: use `C_LONGLONG` for an `integer`. Fractions and sequences cannot be passed. Declare what
a function returns as an `integer`: an `atom` may hold a whole number in the form of a fraction. An
address is a whole number too, so text and lists can go through memory. A program can pass
text as a `C_STRING`, and the library gets its address:

```euphoria
-- the library, mylib.neu
include std/machine.e
include std/sequence.e

export function count_words(atom text)
    integer n = length(split(peek_string(text)))
    return n
end function
```

```euphoria
-- a program that uses it
include std/dll.e

atom lib = open_dll("mylib.dll")
constant COUNT = define_c_func(lib, "count_words", {C_STRING}, C_LONGLONG)
? c_func(COUNT, {"one two three"})  -- 3
```

Some things to know:

- [open_dll] runs the statements of the library that are outside its routines, so it can prepare itself.
- The library and the program each have their own open files and their own [routine_id] numbers. Pass the name of a file,
  not its number.
- A library cannot use [tasks][Multitasking].
- From C, each function takes and returns 64-bit whole numbers, which must be in the range of an `integer`.

## The C code

`neuc` deletes the C files when it is done. `-keep` keeps them, in a folder with a name such as `build-350759`, and
`-build-dir work` puts them in the folder `work`.

To change the C code or how it is compiled, let `neuc` write a makefile:

```
neuc -con -makefile hello.neu
make -f hello.mak
```

`make` does not come with Neuphoria. The makefile is for GNU make, which is `gmake` on BSD. A space in the program's name, or another
character that is special to `make`, becomes an underscore: `my prog.neu` gives `my_prog.mak`, which still makes `my prog.exe`.

`-extra-cflags` and `-extra-lflags` give the compiler and the linker more options. This makes a program that uses all that the processor of
this computer can do, and that may not run on another one:

```
neuc -con -extra-cflags -mcpu=native hello.neu
```

### Another C compiler

The Zig of a download is in its folder `zig`. To use another version, replace that folder. Without the folder, `neuc` uses the `zig` in
your `PATH`.

`-gcc` uses GCC, or MinGW on Windows, which you have to install yourself:

```
neuc -con -gcc hello.neu
```

### C for another system

`-plat LINUX` writes C for Linux on any system. `neuc` cannot finish the program there, because that needs the libraries of the other system.
So write the C files only, take them along, and compile them on the other one:

```
neuc -plat LINUX -makefile hello.neu
```

`-arch ARM64` does the same for another processor.

## Making it faster

- Give a variable the narrowest type that fits, above all `integer`. Then `neuc` can use the processor's own whole numbers.
- See [Performance] for what helps in `neu` and `neuc` alike.

[Command line switches]: ../using/command-line.md
[comparison]: ../../bench/COMPARISON.md
[Licensing]: ../licensing.md
[Multitasking]: multitasking.md
[open_dll]: ../../include/std/dll.e
[Performance]: performance.md
[Programs in a browser]: web.md
[routine_id]: ../../include/std/machine.e
[Trace File]: debugging.md#trace-file
[try statement]: ../language/flow-control.md#try-statement
[Windows on a scaled screen]: #windows-on-a-scaled-screen

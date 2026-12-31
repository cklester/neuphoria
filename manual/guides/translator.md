# Euphoria To C Translator

## Introduction

The **Euphoria to C Translator** (translator) will translate any Euphoria
program into equivalent C source code.

There are versions of the translator for *Windows* and *Unix*
operating Systems. After translating a Euphoria program to C, you
can compile and link using one of the supported C compilers. This will give
you an executable file that will typically run much faster than if you used
the Euphoria interpreter.

The translator can translate and then compile *itself* into an executable file
for each platform. The translator is also used in translating/compiling the
front-end portion of the interpreter. The source code for the translator is in
`euphoria\source`. It is written 100% in Euphoria.

## Supported Compilers

The **Translator** currently works with GNU C on *Unix* OSes,
GNU C on *Windows* from  [MinGW](http://www.mingw.org)
or [Cygwin](http://en.wikipedia.org/wiki/Cygwin) using the `-gcc` option
and with [Watcom C](http://www.openwatcom.org) (the default) on *Windows*.
These are all **free** compilers.

GNU C will exist already on your *Unix* system. The others can be
downloaded from their respective Web sites.

### Notes:

- Warnings are turned off when compiling directly or with makefiles. If you turn them
  on, you may see some harmless messages about variables declared but not used, labels defined
  but not used, function prototypes not declared etc.
- For the `-gcc` option on *Windows* you will need a `eu.a` compiled
  with *MinGW* or *Cygwin*. The official distribution may only contain
  `eu.lib` compiled with *Watcom*. Also, the `-stack` and `-con` options
  may not produce the expected result with *GCC C*.
- Currently, only 32-bit compilers are supported on 64-bit platforms.

## Run the Translator

Running the **Translator** is similar to running the **Interpreter**:

```
neuc -con allsorts.ex
```

Note: that on *Unix* the demos might be installed to `/usr/share/euphoria/demo`

Instead of running the `allsorts.ex` program, the **Translator** will
create several C source files in a temporary build directory, compile them
and result in a native executable file. For this to work, you have to have a
supporting compiler installed (mentioned above). The optional parameter used in this
example, `-con`, will be explained in full detail below.

When the C compiling and linking is finished, you will have a file called `allsorts.exe`
or simply `allsorts` on \*nix systems. The C source files will have been removed to avoid
clutter.

When you run the `allsorts` executable, it should run the same as if you had typed:

```
neu allsorts
```

to run it with the **Interpreter**, except that it should run faster, showing
reduced times for the various sorting algorithms in
`euphoria\demo\allsorts.ex`.

After creating your executable file, the translator removes all the C files that were
created. If you want to look at these files, you'll need to run the translator again,
using either the `-keep` or `-makefile` options.

## Command-Line Options

### -arch - Set architecture

The translator generally produces cross platform code.  However, the euphoria
source code may have different code for different architectures.  The default
is to use the architecture of the translator binary that is being used.  To
target a different architecture, you can use one of three supported architectures:

- X86
- X86_64
- ARM

### -build-dir dir

Use the specified directory to write translated C files and compiled objects. The final
executable is still output by default to the current directory (or however the `-o` flag
specifies). When not specified, euphoria will create a temporary, randomly named build
directory.

The specified directory cannot contain any wildcards ('\*', '?') or be an existing file.

```
$ neuc -build-dir temp_dir myapp.ex
```

### -cc-prefix - Compiler prefix

Some compilers, especially MinGW (the Windows version of gcc) may prefix their
normal names with platform prefixes.  The -cc-prefix switch allows the developer
to specify this special prefix.  This can also be useful for having a system
with both the 32bit and 64bit versions installed.  Cross compilers generally require this.

For example, on Windows, to build with MinGW installed as i6856-w64-mingw32:

```
neuc -gcc -cc-prefix i686-w64-mingw32- pretend.exw
```

### -cflags FLAGS - Compiler Flags

Specifies the flags to pass to the compiler.

### -com DIR - Compiler directory

Tells the translator where to find include/euphoria.h, which is the header file required
when translating code.

### -con - Console based program

To make a *Windows* console program instead of a *Windows* GUI program,
add `-con` to the command line. e.g.

```
neuc -con myprog.exw
```

When creating a Windows GUI program, if the `-con` option is used, when running
your Windows program, you will have a blank console window appear and remain the duration
of your application. By default, a GUI program is assumed.

### -debug - Debug mode

To compile your program with debugging information, usable with a debugger
compatible with your compiler, use the `-debug` option:

```
neuc -debug myapp.ex
```

### -dll / -so - Shared Library

To make a shared dynamically loading library, just
add `-dll` to the command line. e.g.

```
neuc -dll mylib.ew
```

Note: On \*nix systems, you can also use `-so`. Both will produce a \*nix
shared library.

Please see [Dynamic Link Libraries]

### -extra-cflags - Extra Compiler Flags

Supply extra compiler flags to suplement the flags used automatically by the translator or
supplied via the -cflags option.

### -extra-lflags - Extra Linker Flags

Supply extra linker flags to suplement the flags used automatically by the translator or
supplied via the -lflags option.

### -gcc

The translator compiles with [Zig](https://ziglang.org/). A release has it in the
folder `zig`, next to `bin`, and uses that one. Without that folder, the
translator uses the `zig` on your `PATH`. To use another version of Zig with a
release, replace the folder.

To compile with GCC (or MinGW on Windows) instead:

```
neuc -gcc pretend.exw
```

### -keep

Normally, after building your `.exe` file, the translator will delete
all C files and object files produced by the Translator. If you want it
to keep these files, add the `-keep` option to the Translator command-line.
e.g.

```
neuc -keep sanity.ex
```

### -lflags FLAGS - Linker Flags

Specifies the flags to pass to the linker.

### -lib - User defined library

It is sometimes useful to link your translated code to a Euphoria runtime
library other than the default supplied library. This ability is probably
mostly useful for testing and debugging the runtime library itself, or to give
additional debugging information when debugging translated Euphoria code. Note
that only the default library is supplied. Use the `-lib {library}` option:

```
neuc -lib decu.a myapp.ex
```

### -lib-pic - User defined library for PIC mode

Some platforms and architectures (e.g., x86-64) require that shared libraries be built in
Position Independent Code mode, which requires that the euphoria run time
library also be built with PIC. This option is similar to the [-lib - User defined library]
option, except that it specifies the library to use for PIC code:

```
neuc -lib-pic euso.a myapp.ex
```

### -no-check - Do not find run-time errors

A translated program looks for the errors that the interpreter finds, such as a subscript that
is out of range or a variable without a value, and stops with a message. With `-no-check` it
does not look for most of them:

```
neuc -no-check myapp.ex
```

Then the program can crash, or go on with wrong values, when there is such an error. In return it is
about 5% faster on average, and up to 20% if it does little else than call small routines or take
elements from sequences.

A program that has a [try statement] always looks for errors, because those that are not found
cannot be caught. It is about 10% slower than one with neither, and up to 50% in the worst case that we
measured.

Values are not checked against the types that the program defines, with or without this option.

### -makefile / -makefile-partial - Using makefiles

You can optionally have the translator create a makefile that you can use
to build your program instead of building directly.  Using a makefile like
this can be convenient if you want or need to alter the translated C code,
or change compiling or linking options before building your program.  To
do so:

```
$ neuc -makefile myapp.ex
Translating code, pass: 1 2 3 4  generating

3.c files were created.
To build your project, type make -f myapp.mak
```

Then, as the message indicates, simply type:

```
$ make -f myapp.mak
```

On Windows, when using Watcom, the message will refer to wmake, the Watcom
version of make.  On BSD platforms, you may need to use `gmake`, as the
generated makefiles are in GNU format, not BSD.

You can also get a partial makefile using the `-makefile-partial` switch.
This generates a makefile that you can use to include into another makefile
for a larger project.  This is useful for including the file dependencies
for your code into the larger project.

A space in the source file's name, or another character that is special to make
or a shell, becomes an underscore in the names of the C files and the makefile,
and in the makefile's variables. The program itself keeps the source file's name:
`my prog.ex` gives `my_prog.mak`, which builds `my prog.exe`.

### -maxsize NUMBER

Specifies the maximum number of C statements to go into a single file before
the translated file is split into multiple C files.

### -plat - Set platform

The translator has the capability of translating Euphoria code to C code for a platform
other than the host platform. This can be done with the `-plat` option. It takes
one parameter, the platform code:

- FREEBSD
- LINUX
- OSX
- WINDOWS
- NETBSD
- OPENBSD

Use one of these options to translate code into C for the specified platform.
The default will always be the host platform of the translator that is executed,
so `neuc.exe` will default to *Windows*, and `neuc` will default to the platform
upon which it was built.

The resulting output can be compiled by the appropriate compiler on the
specified platform, or, possibly a cross platform compiler, if you have
one configured.

### -rc-file - Resource File

On Windows, `neuc` can automatically compile and link in an application specific resource
file. This resource file can contain product and version information, an application icon
or any other valid resource data.

```
neuc -rc-file myapp.rc myapp.ex
```

The resulting executable will contain all the resources from `myapp.rc` compiled into
the executable. Please see [Using Resource Files].

With `zig cc`, Zig's own resource compiler is used, so nothing else has to be installed. With
`-gcc`, it is `windres`.

### -silent

Do not display status messages.

### -stack - Stack size

To increase or decrease the total amount of stack space reserved for your
program, add `-stack nnnn` to the command line. e.g.

```
neuc -stack 100000 myprog.ex
```

The total stack space (in bytes) that you specify will be divided up among all
the tasks that you have running (assuming you have more than one). Each task
has it's own private stack space. If it exceeds its allotment, you'll get a
run-time error message identifying the task and giving the size of its stack
space. Most non-recursive tasks can run with call stacks as small as 2000
bytes, but to be safe, you should allow more than this. A deeply-recursive
task could use a great deal of space. It all depends on the maximum levels of
calls that a task might need. At run-time, as your program creates more
simultaneously-active tasks, the stack space allotted to each task will tend
to decrease.

## Dynamic Link Libraries

Simply by adding `-dll` (or `-so`) to the command line, the **Translator** will build a
shared dynamically loading library instead of an executable program.

You can translate and compile a set of useful Euphoria routines, and share
them with other people, without giving them your source. Furthermore, your
routines will likely run much faster when translated and compiled. Both
translated/compiled and interpreted programs will be able to use your library.

Only the global Euphoria procedures and functions, i.e. those declared with
the "`global`", "`public`" or "`export`" keyword, will be exported from
the shared dynamically loaded library.

Any Euphoria program, whether translated or compiled or interpreted, can link
with a Euphoria shared dynamically loading library using the same mechanism that
lets you link with a shared dynamically loading library written in C. The
program first calls [open_dll] to open the
file, then it calls [define_c_func] or [define_c_proc] for
any routines that it wants to call. It calls these routines using [c_func]
and [c_proc].

The routine names exported from a Euphoria shared dynamically loading library
will vary depending on which C compiler you use.

GNU C on *Unix* exports the names exactly as they appear in the C
code produced by the **Translator**, e.g. a Euphoria routine

```
global procedure foo(integer x, integer y)
```

would be exported as "`_0foo`" or maybe "`_1foo`" etc. The underscore and
digit are added to prevent naming conflicts. The digit refers to the Euphoria
file where the identifier is defined. The main file is numbered as 0. The
include files are numbered in the order they are encountered by the compiler.
You should check the C source to be sure.

For Watcom, the **Translator** also creates an EXPORT command, added to
`objfiles.lnk` for each exported identifier, so `foo` would be exported as
"`foo`".

With Watcom, if you specify the `-makefile` option, you can edit the
`objfiles.lnk` file to rename the exported identifiers, or remove ones that you
do not want to export.  Then build with the generated makefile.

Having nice exported names is not critical, since the name need only appear
once in each Euphoria program that uses the shared dynamically loading library,
i.e. in a single [define_c_func] or [define_c_proc] statement. The
author of a shared dynamically loading library
should probably provide his users with a Euphoria include file containing the
necessary [define_c_func] and [define_c_proc] statements, and he might
even provide a set of Euphoria "wrapper" routines to call the routines in the
shared dynamically loading library.

When you call [open_dll], any top-level Euphoria statements in the shared
dynamically loading library will be executed automatically, just like a normal
program. This gives the
library a chance to initialize its data structures prior to the first call to
a library routine. For many libraries no initialization is required.

Whole numbers go to and from the library: use `C_LONGLONG` for an `integer` in
`define_c_proc` and `define_c_func`. Fractions and sequences cannot be passed, so
declare what a function returns as an `integer`: an `atom` may hold a whole number in
the form of a fraction. An
address is a whole number too, so text and lists can go through memory. A program can pass
text as a `C_STRING`, and the library gets its address:

```euphoria
-- the library, mylib.ex
include std/machine.e
include std/sequence.e
export function count_words(atom text)
    integer n = length(split(peek_string(text)))
    return n
end function

-- a program that uses it
constant COUNT = define_c_func(lib, "count_words", {C_STRING}, C_LONGLONG)
? c_func(COUNT, {"one two three"})
```

Euphoria 4 could also pass its own atoms and sequences to such a library, with the types
`E_INTEGER`, `E_ATOM`, `E_SEQUENCE` and `E_OBJECT`. Neuphoria does not have these:
they tied every library to the way sequences are laid out in memory.

Currently, file numbers returned by [open], and the numbers of
[routine_id], can be passed and returned, but the library and the main
program each have their own separate ideas of what these numbers mean. Instead
of passing the file number of an open file, you could instead pass the file
name and let the shared dynamically loading library open it. Unfortunately there
is no simple solution for passing functions. This might be fixed in the
future.

A Euphoria shared dynamically loading library currently may not execute any
multitasking operations. The Translator will give you an error message about
this.

Other languages, such as C, can use the library in the same way: each of its functions takes
and returns 64-bit whole numbers, which must be in the range of an `integer`.

## Using Resource Files

When creating an executable file to deliver to your users on Windows, its best to link
in a resource file that at minimum sets your application icon but better if it sets
product and version information.

When the resource compiler is launched by `neuc`, a single macro is defined named
`SRCDIR`. This can be used in your resource files to reference your application source
path for including other resource files, icon files, etc...

A simple resource file to attach an icon to your executable file is as simple as:

```
myapp ICON SRCDIR\myapp.ico
```

Remember that SRCDIR will be expanded to your application source path. You can also
leave it out: `myapp ICON "myapp.ico"` finds a file beside the resource file.

Save the resource file as UTF-8 if it has characters beyond ASCII.

A more complex resource file containing an icon and product/version information may look
like:

```
1 VERSIONINFO

FILEVERSION 4,0,0,9
PRODUCTVERSION 4,0,0,9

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
          VALUE "Comments",         "http://myapplication.com\0"
          VALUE "CompanyName",      "John Doe Computing\0"
          VALUE "FileDescription",  "Cool App\0"
          VALUE "FileVersion",      "4.0.0\0"
          VALUE "InternalName",     "coolapp.exe\0"
          VALUE "LegalCopyright",   "Copyright (c) 2022 by John Doe Computing\0"
          VALUE "LegalTrademarks1", "Trademark Pending\0"
          VALUE "LegalTrademarks2", "\0"
          VALUE "OriginalFilename", "coolapp.exe\0"
          VALUE "ProductName",      "Cool Application\0"
          VALUE "ProductVersion",   "4.0.0\0"
        END
    END
  BLOCK "VarFileInfo"
    BEGIN
      VALUE "Translation", 0x409, 1200
    END
END

coolapp ICON SRCDIR\coolapp.ico
```

A program from `neuc` already has a manifest. It asks Windows for its modern controls,
which follow the user's theme, and for UTF-8 in file names, arguments and environment
variables. It also says that the program draws at the screen's own resolution: see
[Windows on a scaled screen]. You need one of your own only to ask for something more. It takes the place of
the one from `neuc`, so it must have these settings too. Append:

```
1 24 "coolapp.manifest"
```

to the end of your resource file. The `coolapp.manifest` file is:

```
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
<assemblyIdentity
    version="1.0.0.0"
    name="coolapp"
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

Version, Product and Manfiest information may change with new releases of Microsoft
Windows. You should consult MSDN for up to date information about using resource files
with your application. [MSDN About Resource Files](http://msdn.microsoft.com/en-us/library/aa380599(VS.85).aspx).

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

## Executable Size and Compression

The translator does not compress your executable file.
If you want to do this we suggest you try the free
[UPX](http://upx.sourceforge.net) compressor.

Large Win32Lib-based .exe's produced by the Translator can be compressed by
UPX to about 15% of their original size, and you won't notice any difference
in start-up time.

The **Translator** deletes routines that are not used, including those from
the standard Euphoria include files. After deleting unused routines, it checks
again for more routines that have now become unused, and so on. This can make
a big difference, especially with Win32Lib-based programs where a large file
is included, but many of the included routines are not used in a given
program.

Nevertheless, your compiled executable file will likely be larger than the
same Euphoria program bound with the interpreter **back-end**. This is partly
due to the **back-end** being a compressed executable. Also, Euphoria
statements are extremely compact when stored in a bound file. They need more
space after being translated to C, and compiled into machine code. Future
versions of the **Translator** will produce faster and smaller executables.

## Interpreter versus Translator

All Euphoria programs can be translated to C, and with just a few exceptions
noted below, will run the same as with the **Interpreter** (but hopefully
faster).

The **Interpreter** and **Translator** share the same parser, so you will get
the same syntax errors, variable not declared errors etc. with either one.

The **Interpreter** automatically expands the call stack (until memory is
exhausted), so you can have a huge number of levels of nested calls. Most C
compilers, on most systems, have a pre-set limit on the size of the stack.
Consult your compiler or linker manual if you want to increase the limit, for
example if you have a recursive routine that might need thousands of levels of
recursion. Modify the link command in your makefile, or use the `-lflags`
option when calling the translator. For Watcom C, use `OPTION STACK=nnnn`, where nnnn is the number of bytes of stack space.

### Note:

A translated program finds most of the run-time errors that the **Interpreter** finds, unless you use
the `-no-check` option. It does not check values against the types that the program defines.

See [Errors in a translated program] for what such an error looks like.

You should **debug** your program with the **Interpreter**, which tells more about an error: also
the values of the variables. In most cases, the first thing you should do is run your
program with the **Interpreter**, using the same inputs, and preferably with
`type_check` turned on. If the error only shows up in translated code, you
can use `with trace` and `trace(3)` to get a `ctrace.out` file showing a
circular buffer of the last 500 Euphoria statements executed.
`with trace` will slow your program down, and the slowdown can be
extreme when `trace(3)` is also in effect.

## Errors in a translated program

When a translated program has a run-time error, it shows where that is: the file, the line and
the routine, then the message, and then the calls that led there, the last one first. The same text
goes into the file `ex.err`. For example:

```
Fatal run-time error:
place.ex:2 in function third()
subscript value 3 is out of bounds, reading from a sequence of length 2
... called from place.ex:5 in procedure show()
... called from place.ex:7
```

This costs no time while the program runs. **Neuc** puts a table at the end of the program's file that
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

## Legal Restrictions

As far as RDS is concerned, any executable programs or shared dynamically
loading libraries that you create
with this **Translator** without modifying an RDS translator library file, may
be distributed royalty-free. You are free to incorporate any Euphoria files
provided by RDS into your application.

In general, if you wish to use Euphoria code written by 3rd parties, please
honor any restrictions that apply. If in doubt, you should ask for permission.

On *Linux*, *FreeBSD*, the GNU Library licence
will normally not affect programs created with this **Translator**. Simply
compiling with GNU C does not give the Free Software Foundation any
jurisdiction over your program. If you statically link their libraries you
will be subject to their Library licence, but the standard compile/link
procedure does not statically link any FSF libraries, so there
should be no problem.

## Disclaimer:

This is what we believe to be the case. We are not lawyers. If it's important
to you, you should read **all** licences and the legal comments in them,
to form your own judgment. You may need to get professional legal opinion as
well.

## Frequently Asked Questions

### How much of a speed-up should I expect?

It all depends on what your program spends its time doing. Programs that use
mainly integer calculations, don't call run-time routines very often, and
don't do much I/O will see the greatest improvement, currently up to about 5x
faster. Other programs may see only a few percent improvement.

The various C compilers are not equal in optimization ability.

### What if I want to change the compile or link options in my generated makefile?

Feel free to do so, that's one reason for producing a makefile.

### How can I make my program run even faster?

It's important to declare variables as integer where possible. In general, it
helps if you choose the most restrictive type possible when declaring a
variable.

Typical user-defined types will not slow you down. Since your program is
supposed to be free of type_check errors, types are ignored by the Translator,
unless you call them directly with normal function calls. The one exception is
when a user-defined type routine has side-effects (i.e. it sets a global
variable, performs pokes into memory, I/O etc.). In that case, if
`with type_check` is in effect, the Translator will issue code to call the
type routine and report any type_check failure that results.

On *Windows* we have left out the `/ol` loop optimization for
Watcom's `wcc386`. We found in a couple of rare cases that this option led
to incorrect machine code being emitted by the Watcom C compiler. If you add
it back in to your own makefile you might get a slight
improvement in speed, with a slight risk of buggy code.

On *Linux* or *FreeBSD* you could try the `-O3` option of gcc instead of
`-O2`. It will "in-line" small routines, improving speed slightly, but
creating a larger executable. You could also try the
[Intel C++ Compiler for Linux](http://www.intel.com/cd/software/products/asmo-na/eng/compilers/clin/index.htm).
It's compatible with GNU C, but some adjustments to your makefile might be required.

## Common Problems

Many large programs have been successfully translated and compiled using each
of the supported C compilers, and the Translator is now quite stable.

### Note:

On *Windows*, if you call a C routine that uses the cdecl calling convention
(instead of stdcall), you must specify a '`+`' character at the start of the
routine's name in [define_c_proc] and [define_c_func]. If you don't,
the call may not work when running the `neu` Interpreter.

In some cases a huge Euphoria routine is translated to C, and it proves to be
too large for the C compiler to process. If you run into this problem, make
your Euphoria routine smaller and simpler. You can also try turning off C
optimization in your makefile for just the `.c` file that fails. Breaking up
a single constant declaration of many variables into separate constant
declarations of a single variable each, may also help. Euphoria has no limits
on the size of a routine, or the size of a file, but most C compilers do. The
Translator will automatically produce multiple small .c files from a large
Euphoria file to avoid stressing the C compiler. It won't however, break a
large routine into smaller routines.

[-lib - User defined library]: #-lib---user-defined-library
[c_func]: ../../include/std/dll.e
[c_proc]: ../../include/std/dll.e
[define_c_func]: ../../include/std/dll.e
[define_c_proc]: ../../include/std/dll.e
[Dynamic Link Libraries]: #dynamic-link-libraries
[Errors in a translated program]: #errors-in-a-translated-program
[open]: ../../include/std/io.e
[open_dll]: ../../include/std/dll.e
[routine_id]: ../../include/std/machine.e
[try statement]: ../language/flow-control.md#try-statement
[Using Resource Files]: #using-resource-files
[Windows on a scaled screen]: #windows-on-a-scaled-screen

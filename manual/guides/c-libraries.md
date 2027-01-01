# Using C libraries

A program can use the routines of a C library: those of the system itself, and thousands of others, for pictures, sound, games or databases. They are in files that end in `.dll` on Windows, `.so` on Linux and `.dylib` on macOS.

First look whether somebody did the work already. For [raylib] (games and graphics), [Box2D][raylib] (physics), SQLite, PostgreSQL and curl, Neuphoria has files that you only need to `include`.

There are two ways to use another library:

- **neubind** reads the header of the library, and makes such a file for you. Take this for a whole library.
- **By hand**, for a few routines.

## With neubind

A C library comes with a header, a file that ends in `.h` and says what is in it. Suppose that `shapes.h` has:

```c
#define MAX_BOXES 100
typedef struct { float x, y; } Point;
typedef struct { Point corner; float width, height; } Box;
int count_letters(const char *text);
Point middle(Box b);
```

Then this makes the file `shapes.e`:

```
neu bin/neubind.neu -lib shapes shapes.h
```

Now the library is used like any other include file:

```euphoria
include shapes.e

? MAX_BOXES                            -- 100
? count_letters("Hello")               -- 5
? middle({{10, 20}, 100, 50})          -- {60,45}
```

`-lib` is the name of the library. The program opens `shapes.dll`, `libshapes.so` or `libshapes.dylib`, depending on the system. `neubind` has more options: they are at the top of the file `bin/neubind.neu`.

## By hand

There are three steps: open the library, say what the routine looks like, and call it.

```euphoria
include std/dll.e

atom lib = open_dll({"shapes.dll", "libshapes.so", "libshapes.dylib"})
if lib = 0 then
    puts(2, "The library shapes is missing.\n")
    abort(1)
end if

-- int count_letters(const char *text);
constant count_letters = define_c_func(lib, "count_letters", {C_STRING}, C_INT)

? c_func(count_letters, {"Hello"})     -- 5
```

- [open_dll] returns 0 if it cannot open the library. With a list of names, it tries one after the other. It looks in the folder of the program first, and then where the system keeps its libraries.
- [define_c_func] takes the name of the routine, the types of its arguments, and the type of what it returns. It returns -1 if the library has no such routine.
- [c_func] calls it. The arguments are always in a list, also if there is only one or none.

For a routine that returns nothing, `void` in C, use [define_c_proc] and [c_proc].

**Take care with the types.** C does not check them. If one is wrong, the program gets wrong results, or ends without a message.

### Types

| In C | In Neuphoria |
| --- | --- |
| `int`, `unsigned int` | `C_INT`, `C_UINT` |
| `char`, `unsigned char` | `C_CHAR`, `C_UCHAR` |
| `short`, `unsigned short` | `C_SHORT`, `C_USHORT` |
| `long`, `unsigned long` | `C_LONG`, `C_ULONG`. On Windows they have 32 bits, and elsewhere 64 |
| `long long`, `unsigned long long` | `C_LONGLONG`, `C_ULONGLONG` |
| `int8_t` to `int64_t`, `uint8_t` to `uint64_t` | `C_INT8` to `C_INT64`, `C_UINT8` to `C_UINT64` |
| `size_t` | `C_SIZE_T` |
| `float`, `double` | `C_FLOAT`, `C_DOUBLE` |
| `bool` | `C_BOOL8` |
| `BOOL`, `DWORD` of Windows | `C_BOOL`, `C_DWORD` |
| `const char *`, a text | `C_STRING` |
| any other pointer, and handles such as `HWND` | `C_POINTER` |

### Texts

With `C_STRING` you pass a text, and get one back. The library gets a copy, as UTF-8, which exists only during the call.

If a routine returns a text that you have to free, use `C_POINTER`, read it with [peek_string], and then call the routine that frees it.

### Lists

Put the type in braces for a list. C does not know how long a list is, so most routines also ask for that:

```euphoria
-- double average(const double *numbers, int count);
constant average = define_c_func(lib, "average", {{C_DOUBLE}, C_INT}, C_DOUBLE)
sequence prices = {1.5, 2, 4}
? c_func(average, {prices, length(prices)})      -- 2.5
```

### Structs

Describe a struct with its members in order. Its value is a list of their values:

```euphoria
constant Point = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}})
constant Box = define_c_struct({{"corner", Point}, {"width", C_FLOAT}, {"height", C_FLOAT}})

-- Point middle(Box b);
constant middle = define_c_func(lib, "middle", {Box}, Point)
? c_func(middle, {{{10, 20}, 100, 50}})          -- {60,45}
```

For an array in a struct, such as `char name[16]`, add the number: `{"name", C_CHAR, 16}`.

### When C writes into memory

Some routines do not return their result, but write it to an address that you give them. Get memory for it, pass its address, and read it afterwards:

```euphoria
include std/machine.e

-- void squares(double *result, int count);
constant squares = define_c_proc(lib, "squares", {C_POINTER, C_INT})
atom mem = allocate(5 * sizeof(C_DOUBLE), 1)
c_proc(squares, {mem, 5})
? peek_c(mem, {C_DOUBLE, 5})                     -- {1,4,9,16,25}
```

The 1 in [allocate] means that the memory is freed when nothing uses `mem` any more. Without it, call `free(mem)` yourself.

It is the same for a struct that C changes:

```euphoria
-- void move_box(Box *b, float dx, float dy);
constant move_box = define_c_proc(lib, "move_box", {C_POINTER, C_FLOAT, C_FLOAT})
atom b = allocate(sizeof(Box), 1)
poke_c(b, Box, {{10, 20}, 100, 50})
c_proc(move_box, {b, 5, 5})
? c_struct_get(b, Box, "corner")                 -- {15,25}
```

| To | Use |
| --- | --- |
| read a value, a list or a struct | [peek_c] |
| write it | [poke_c] |
| read or write one member of a struct | [c_struct_get], [c_struct_set] |
| know how many bytes a type takes | `sizeof(Box)` |

To use a variable of the library, get its address with [define_c_var].

### When C calls you

Some routines want a function that they can call, for example for each element, or when something happens. Write it in Neuphoria, and pass what [call_back] returns:

```euphoria
function show(integer number, atom value)
    printf(1, "%d: %g\n", {number, value})
    return number
end function

-- typedef int (*visitor)(int number, double value);
-- int visit(visitor f, int times);
constant visit = define_c_func(lib, "visit", {C_POINTER, C_INT}, C_INT)
? c_func(visit, {call_back(show, {C_INT, C_DOUBLE}, C_INT), 3})
```

After the name of your function come the types of its arguments, and of what it returns. If that is 0, for `void`, it can be a procedure.

C may only call it from the thread in which your program runs. A call from another thread stops the program with a message.

### Any number of arguments

For a routine like `printf`, with `...` at the end, put `C_VARARGS` where the three dots are. After it come the types for this call. See [define_c_func].

## Pointers and handles

Keep them in an `atom`. They can be negative, so compare them with 0 in this way only:

```euphoria
if handle = 0 then                     -- right
if handle <= 0 then                    -- wrong: a good one can be negative
```

`INVALID_HANDLE_VALUE` of Windows is `-1`. Write it like that, not as `#FFFFFFFFFFFFFFFF`, which is an error.

## The routines of Windows

They are in libraries too, such as `user32.dll` and `kernel32.dll`, and [Microsoft describes them all][Windows API]. At the end of each description is the name of the library.

Many exist twice. The one that ends in `W` takes UTF-16, and the one that ends in `A` takes the old character set of the computer. Take the `W`, and pass the text with [allocate_wstring]:

```euphoria
include std/dll.e
include std/machine.e

atom user32 = open_dll("user32.dll")
constant MessageBox = define_c_func(user32, "MessageBoxW",
    {C_POINTER, C_POINTER, C_POINTER, C_UINT}, C_INT)

atom text = allocate_wstring("Save the changes?", 1)
atom title = allocate_wstring("Notes", 1)
if c_func(MessageBox, {NULL, text, title, 4}) = 6 then     -- 4: Yes and No. 6: Yes
    puts(1, "Saved.\n")
end if
```

`demo/win32/window.exw` makes a whole window this way.

## If it does not work

- **The library does not open.** It is not where the system looks, or it needs another library that is missing. Put it next to the program. It must be for the same kind of processor as Neuphoria: 64-bit.
- **`bad routine number (-1)`.** The library has no routine with that name. Compare it with the header. Libraries in C++ change the names of their routines, unless they are made for use from C.
- **`A machine-level exception occurred`, or the program just ends.** Mostly a type is wrong, a list is too short, or memory was used after it was freed. [Tracing into a file][trace] shows the last line that ran.

## Libraries made with Neuphoria

`neuc` can make a library of your own routines, which other languages can use. See [Shared libraries].

[allocate]: ../library/machine.md#allocate
[allocate_wstring]: ../library/machine.md#allocate_wstring
[c_func]: ../library/dll.md#c_func
[c_proc]: ../library/dll.md#c_proc
[c_struct_get]: ../library/dll.md#c_struct_get
[c_struct_set]: ../library/dll.md#c_struct_set
[call_back]: ../library/dll.md#call_back
[define_c_func]: ../library/dll.md#define_c_func
[define_c_proc]: ../library/dll.md#define_c_proc
[define_c_var]: ../library/dll.md#define_c_var
[open_dll]: ../library/dll.md#open_dll
[peek_c]: ../library/dll.md#peek_c
[peek_string]: ../library/machine.md#peek_string
[poke_c]: ../library/dll.md#poke_c
[raylib]: ../../demo/raylib/README.md
[Shared libraries]: translator.md#shared-libraries
[trace]: debugging.md#trace-file
[Windows API]: https://learn.microsoft.com/windows/win32/api/

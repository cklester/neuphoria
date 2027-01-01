<!-- Made from include/std/dll.e by source/make_library.neu: change the comments there -->
# C libraries

```euphoria
include std/dll.e
```

Its namespace is `dll`.

- [C Type Constants](#c-type-constants): [`sizeof`](#sizeof)
- [Constants](#constants): [`NULL`](#null)
- [Routines](#routines): [`open_dll`](#open_dll), [`define_c_var`](#define_c_var), [`define_c_proc`](#define_c_proc), [`define_c_func`](#define_c_func), [`c_func`](#c_func), [`c_proc`](#c_proc), [`call_back`](#call_back)
- [C Structs and Typed Memory](#c-structs-and-typed-memory): [`define_c_struct`](#define_c_struct), [`c_type_info`](#c_type_info), [`peek_c`](#peek_c), [`poke_c`](#poke_c), [`c_struct_offset`](#c_struct_offset), [`c_struct_get`](#c_struct_get), [`c_struct_set`](#c_struct_set)

## C Type Constants

These C type constants are used when defining external C functions in a shared
library file.

**Example:** See [`define_c_proc`]

**See also:** [`define_c_proc`], [`define_c_func`], [`define_c_var`]

| Name | Meaning |
| --- | --- |
| `C_CHAR` | `char`, 8 bits |
| `C_BYTE` | `byte`, 8 bits |
| `C_UCHAR` | `unsigned char`, 8 bits |
| `C_UBYTE` | `ubyte`, 8 bits |
| `C_SHORT` | `short`, 16 bits |
| `C_WORD` | `word`, 16 bits |
| `C_USHORT` | `unsigned short`, 16 bits |
| `C_INT` | `int`, 32 bits |
| `C_BOOL` | `bool`, 32 bits |
| `C_UINT` | `unsigned int`, 32 bits |
| `C_LONG` | `long`, 32 bits except on 64-bit Unix, where it is 64-bits |
| `C_ULONG` | `unsigned long`, 32 bits except on 64-bit Unix, where it is 64-bits |
| `C_POINTER` | A pointer, an address or a handle. On a 64-bit system it is a signed number, so a handle that is all ones, such as INVALID_HANDLE_VALUE of Windows, is -1. It always is an integer, never rounded. |
| `C_LONGLONG` | `long long`, 64 bits |
| `C_ULONGLONG` | `unsigned long long`, 64 bits |
| `C_VARARGS` | Not a type: marks where a variadic C function's variable arguments start, in the argument list given to [`define_c_func`] or [`define_c_proc`] |

| Name | Meaning |
| --- | --- |
| `C_LONG_PTR` | Signed integer sizeof pointer |
| `C_SIZE_T` | size_t: the size of a pointer |
| `C_SSIZE_T` | ptrdiff_t, ssize_t, intptr_t: a signed integer the size of a pointer |
| `C_UINTPTR` | uintptr_t: an unsigned integer the size of a pointer |

| Name | Meaning |
| --- | --- |
| `C_INTPTR` | intptr_t: a signed integer the size of a pointer |
| `C_INT8` | int8_t |
| `C_UINT8` | uint8_t |
| `C_INT16` | int16_t |
| `C_UINT16` | uint16_t |
| `C_INT32` | int32_t |
| `C_UINT32` | uint32_t |
| `C_INT64` | int64_t |
| `C_UINT64` | uint64_t |
| `C_BOOL8` | C99 `bool` (`_Bool`), one byte. (`C_BOOL` is the 32-bit Windows `BOOL`.) Needs Neuphoria's libffi FFI (64-bit targets). |
| `C_STRING` | `char *` for text. An argument may be a sequence, which is passed as a temporary null-terminated copy for the length of the call, or an address. A result is returned as a sequence (or 0 for `NULL`); use `C_POINTER` instead when the caller must free the string. Needs Neuphoria's libffi FFI (64-bit targets). |

| Name | Meaning |
| --- | --- |
| `C_DWORD` | `dword`, 32 bits |
| `C_FLOAT` | `float`, 32 bits |
| `C_DOUBLE` | `double`, 64 bits |
| `C_DWORDLONG` | `dwordlong`, 64 bits |

### sizeof

```euphoria
function sizeof( atom data_type )
```

**Parameters:**

- `data_type` A C data type constant

Returns the size, in bytes of the specified data type.

## Constants

### NULL

```euphoria
constant NULL
```

C's NULL pointer

## Routines

### open_dll

```euphoria
function open_dll(sequence file_name)
```

Opens a Windows dynamic link library (`.dll`) file, or a Unix shared library
(`.so`) file.

**Parameters:**

- `file_name`: a sequence, the name of the shared library to open or a sequence of filename's
  to try to open.

**Returns:** An atom, actually a 32-bit address. 0 is returned if the `.dll` can not be found.

**Errors:** The length of `file_name` (or any filename contained therein) should not exceed
1_024 characters.

`file_name` can be a relative or an absolute file name. A name without a folder is
looked for in these places, in this order:

1. the C libraries of the project's packages, in `neu_packages/.libraries`, if the
   interpreter runs a program that belongs to a project (see [include statement](../language/include.md))
2. the folder of the program file: the one that the translator made, or the interpreter
3. where the system looks for libraries

`file_name` can be a list of file names to try. On different Linux platforms especially,
the filename will not always be the same. For instance, you may wish to try opening
`libmylib.so, libmylib.so.1, libmylib.so.1.0, libmylib.so.1.0.0.` If given a sequence of
file names to try, the first successful library loaded will be returned. If no library
could be loaded then zero will be returned after exhausting the entire list of file names.

The value returned by `open_dll` can be passed to `define_c_proc`, `define_c_func`,
or `define_c_var`.

You can open the same `.dll` or `.so` file multiple times. No extra memory is used and you will
get the same number returned each time.

Neuphoria will close the `.dll` or `.so` for you automatically at the end of execution.

**Example 1:**

```euphoria
atom user32
user32 = open_dll("user32.dll")
if user32 = 0 then
   puts(1, "Couldn't open user32.dll!\n")
end if
```

**Example 2:**

```euphoria
atom mysql_lib
mysql_lib = open_dll({"libmysqlclient.so", "libmysqlclient.so.15",
                     "libmysqlclient.so.15.0"})
if mysql_lib = 0 then
  puts(1, "Couldn't find the mysql client library\n")
end if
```

**See also:** [`define_c_func`], [`define_c_proc`], [`define_c_var`], [`c_func`], [`c_proc`]

### define_c_var

```euphoria
function define_c_var(atom lib, sequence variable_name)
```

Gets the address of a symbol in a shared library or in RAM.

**Parameters:**

- `lib`: an atom, the address of a Unix `.so` or Windows `.dll`, as returned by `open_dll`.
- `variable_name`: a sequence, the name of a public C variable defined within the library.

**Returns:** An atom, the memory address of `variable_name`.

Once you have the address of a C variable, and you know its type, you can use `peek`
and `poke` to read or write the value of the variable. You can in the same way obtain
the address of a C function and pass it to any external routine that requires a callback address.

**Example:** see `.../euphoria/demo/linux/mylib.ex`

**See also:** [`c_proc`], [`define_c_func`], [`c_func`], [`open_dll`]

### define_c_proc

```euphoria
function define_c_proc(object lib, object routine_name, sequence arg_types)
```

Defines the characteristics of either a C function, or a machine-code routine that you
wish to call as a procedure from your Neuphoria program.

**Parameters:**

- `lib`: an object, either an entry point returned as an atom by [`open_dll`], or `""` to denote a routine the RAM address is known.
- `routine_name`: an object, either the name of a procedure in a shared object or the machine address of the procedure.
- `argtypes`: a sequence of type constants.

**Returns:** A small integer, known as a routine id, will be returned.

**Errors:** The length of `name` should not exceed 1_024 characters.

Use the returned routine id as the first argument to [`c_proc`] when
you wish to call the routine from Euphoria.

A returned value of `-1` indicates that the procedure could not be found or linked to.

On Windows you can add
a `'+'` character as a prefix to the procedure name. This tells Neuphoria that the function
uses the cdecl calling convention. By default, Neuphoria assumes that C routines accept
the stdcall convention.

When defining a machine code routine, `lib` must be the empty sequence, `""` or `{}`, and `routine_name`
indicates the address of the machine code routine. You can poke the bytes of machine code
into a block of memory reserved using `allocate`. On Windows the machine code routine is
normally expected to follow the stdcall calling convention, but if you wish to use the
cdecl convention instead you can code `{'+', address}` instead of address.

`argtypes` is made of type constants, which describe the C types of arguments to the procedure. They may be used to define machine code parameters as well.

The C function that you define could be one created by the Neuphoria To C Translator, in
which case you can pass Neuphoria data to it, and receive Neuphoria data back. A list of
Neuphoria types is shown above.

You can pass any C integer type or pointer type. You can also pass a Neuphoria atom as
a C double or float.

Parameter types which use 4 bytes or less are all passed the same way, so it is not
necessary to be exact.

Currently, there is no way to pass a C structure by value. You can only pass a pointer
to a structure. However, you can pass a 64 bit integer by pretending to pass two C_LONG instead.
When calling the routine, pass low doubleword first, then high doubleword.

The C function can return a value but it will be ignored. If you want to use the value
returned by the C function, you must instead define it with [`define_c_func`] and call it
with [`c_func`].

**Example:**

```euphoria
atom user32
integer ShowWindow

-- open user32.dll - it contains the ShowWindow C function
user32 = open_dll("user32.dll")

-- It has 2 parameters that are both C int.
ShowWindow = define_c_proc(user32, "ShowWindow", {C_INT, C_INT})
-- If ShowWindow used the cdecl convention,
-- we would have coded "+ShowWindow" here

if ShowWindow = -1 then
    puts(1, "ShowWindow not found!\n")
end if
```

**See also:** [`c_proc`], [`define_c_func`], [`c_func`], [`open_dll`]

### define_c_func

```euphoria
function define_c_func(object lib, object routine_name, sequence arg_types, atom return_type)
```

Defines the characteristics of either a C function, or a machine-code routine that returns
a value.

**Parameters:**

- `lib`: an object, either an entry point returned as an atom by [`open_dll`], or `""` to denote a routine the RAM address is known.
- `routine_name`: an object, either the name of a procedure in a shared object or the machine address of the procedure.
- `argtypes`: a sequence of type constants.
- `return_type`: an atom, indicating what type the function will return.

**Returns:** A small integer, known as a routine id, will be returned.

**Errors:** The length of `name` should not exceed 1_024 characters.

Use the returned routine id as the first argument to [`c_proc`] when
you wish to call the routine from Euphoria.

A returned value of `-1` indicates that the procedure could not be found or linked to.

On Windows you can add a
`'+'` character as a prefix to the function name. This indicates to Neuphoria that the
function uses the cdecl calling convention. By default, Neuphoria assumes that C routines
accept the stdcall convention.

When defining a machine code routine, `x1` must be the empty sequence ( `""` or `{}`), and `x2`
indicates the address of the machine code routine. You can poke the bytes of machine code
into a block of memory reserved using `allocate`. On Windows the machine code routine is
normally expected to follow the stdcall calling convention, but if you wish to use the
cdecl convention instead, you can code `{'+', address}` instead of address for `x2`.

You can pass or return any C integer type or pointer type. You can also pass a Neuphoria
atom as a C double or float, and get a C double or float returned to you as a Neuphoria atom.

Parameter types which use 4 bytes or less are all passed the same way, so it is not
necessary to be exact when choosing a 4-byte parameter type. However the distinction
between signed and unsigned may be important when you specify the return type of a function.

Currently, there is no way to pass a C structure by value or get a C structure as a return
result. You can only pass a pointer to a structure and get a pointer to a structure as a
result. However, you can pass a 64 bit integer as two `C_LONG` instead. On calling the routine, pass low doubleword first, then high doubleword.

If the C function is variadic (it is declared with `...`, like `printf`), put
`C_VARARGS` in `argtypes` where the variable arguments start, followed by the
types of the arguments you will pass there. `C_VARARGS` is a marker, not an
argument, so `c_func` takes one argument fewer than `argtypes` has entries.
Some calling conventions pass variable arguments differently from fixed ones
(64-bit ARM on macOS passes them all on the stack), and a `C_FLOAT` passed
there is promoted to a double, as C does.

```euphoria
-- int snprintf(char *s, size_t n, const char *format, ...)
snprintf = define_c_func(libc, "snprintf",
                         {C_POINTER, C_SIZE_T, C_POINTER, C_VARARGS, C_DOUBLE}, C_INT)
```

If the C function takes an array, put its element type in braces: `{C_DOUBLE}` is a
list of `double`, for a `const double *` parameter. The argument is then a sequence,
or the address of an array in memory (`0` for `NULL`). The elements can be numbers of
any type, or structs (see [`define_c_struct`]). C does not get the length of the list, so
most such functions have a parameter for it. (Needs a 64-bit target.)

```euphoria
-- double average(const double *numbers, int count)
average = define_c_func(lib, "average", {{C_DOUBLE}, C_INT}, C_DOUBLE)
? c_func(average, {prices, length(prices)})
```

C gets a copy, which exists only until the function returns. If C is to change the list,
or to keep it, allocate memory, pass its address, and use [`poke_c`] and [`peek_c`].

If you are not interested in using the value returned by the C function, you should
instead define it with [`define_c_proc`] and call it with [`c_proc`].

If you use euiw to call a cdecl C routine that returns a floating-point value, it might not
work. This is because the Watcom C compiler (used to build `euiw`) has a non-standard way of
handling cdecl floating-point return values.

Passing floating-point values to a machine code routine will be faster if you use
`c_func` rather than `call` to call the routine, since you will not have to use
`atom_to_float64` and `poke` to get the floating-point values into memory.

**Example:**

```euphoria
atom user32
integer LoadIcon

-- open user32.dll - it contains the LoadIconA C function
user32 = open_dll("user32.dll")

-- It takes a C pointer and a C int as parameters.
-- It returns a C int as a result.
LoadIcon = define_c_func(user32, "LoadIconA",
                         {C_POINTER, C_INT}, C_INT)
-- We use "LoadIconA" here because we know that LoadIconA
-- needs the stdcall convention, as do
-- all standard .dll routines in the WINDOWS API.
-- To specify the cdecl convention, we would have used "+LoadIconA".

if LoadIcon = -1 then
    puts(1, "LoadIconA could not be found!\n")
end if
```

**See also:** `demo\callmach.ex`, [`c_func`], [`define_c_proc`], [`c_proc`], [`open_dll`]

### c_func

```euphoria
function c_func(integer rid, sequence args={})
```

Calls a C function, machine code function, translated Neuphoria function, or compiled Neuphoria function by routine id.

**Parameters:**

- `rid`: an integer, the routine_id of the external function being called.
- `args`: a sequence, the list of parameters to pass to the function

**Returns:** An object, whose type and meaning was defined on calling [`define_c_func`].

**Errors:** If `rid` is not a valid routine id, or the arguments do not match the prototype of
the routine being called, an error occurs.

`rid` must have been returned by [`define_c_func`], **not** by [`routine_id`]. The
type checks are different, and you would get a machine level exception in the best case.

If the function does not take any arguments then `args` should be `{}`.

If you pass an argument value which contains a fractional part, where the C function expects
a C integer type, the argument will be rounded towards zero. For example: `5.9` will be passed as `5` and `-5.9` will be passed as `-5`.

The function could be part of a `.dll` or `.so` created by the Neuphoria To C Translator. In this case,
a Neuphoria atom or sequence could be returned. C and machine code functions can only return
integers, or more generally, atoms (IEEE floating-point numbers).

**Example:**

```euphoria
 atom user32, hwnd, ps, hdc
integer BeginPaint

-- open user32.dll - it contains the BeginPaint C function
user32 = open_dll("user32.dll")

-- the C function BeginPaint takes a C int argument and
-- a C pointer, and returns a C int as a result:
BeginPaint = define_c_func(user32, "BeginPaint",
                           {C_INT, C_POINTER}, C_INT)

-- call BeginPaint, passing hwnd and ps as the arguments,
-- hdc is assigned the result:
hdc = c_func(BeginPaint, {hwnd, ps})
```

**See also:** [`c_proc`], [`define_c_proc`], [`open_dll`], [Platform-Specific Issues](../guides/platforms.md)

### c_proc

```euphoria
procedure c_proc(integer rid, sequence args={})
```

Calls a C void function, machine code function, translated Neuphoria procedure, or compiled Neuphoria procedure by routine id.

**Parameters:**

- `rid`: an integer, the routine_id of the external function being called.
- `args`: a sequence, the list of parameters to pass to the function

**Errors:** If `rid` is not a valid routine id, or the arguments do not match the prototype of
the routine being called, an error occurs.

`rid` must have been returned by [`define_c_proc`], **not** by [`routine_id`]. The
type checks are different, and you would get a machine level exception in the best case.

If the procedure does not take any arguments then `args` should be `{}`.

If you pass an argument value which contains a fractional part, where the C void function expects
a C integer type, the argument will be rounded towards zero. For example: `5.9` will be passed as `5` and `-5.9` will be passed as `-5`.

**Example:**

```euphoria
atom user32, hwnd, rect
integer GetClientRect

-- open user32.dll - it contains the GetClientRect C function
user32 = open_dll("user32.dll")

-- GetClientRect is a VOID C function that takes a C int
-- and a C pointer as its arguments:
GetClientRect = define_c_proc(user32, "GetClientRect",
                              {C_INT, C_POINTER})

-- pass hwnd and rect as the arguments
c_proc(GetClientRect, {hwnd, rect})
```

**See also:** [`c_func`], [`define_c_func`], [`open_dll`], [Platform-Specific Issues](../guides/platforms.md)

### call_back

```euphoria
function call_back(object id, object arg_types = 0, atom return_type = C_POINTER)
```

Gets a machine address for a Neuphoria procedure.

**Parameters:**

- `id`: an object, either the function or procedure (its name, or the id that [`routine_id`] returned), or a pair `{'+', id}`.
- `arg_types`: optional, a sequence of the C types of the routine's
  arguments, one per parameter. Without it, every argument is a
  pointer-size integer (the classic call-back).
- `return_type`: optional, the C type the routine returns, used with
  `arg_types`. The default is `C_POINTER`; `0` means the C side
  expects `void`, and then `id` may be a procedure.

**Returns:** An atom, the address of the machine code of the routine. It can be
used by Windows, an external C routine in a Windows `.dll`,  or Unix
shared library (`.so`), as a "call-back" address for calling your
Neuphoria routine.

**Errors:** The length of `name` should not exceed 1_024 characters.

**Typed call-backs** (Neuphoria's libffi FFI, on 64-bit targets): with
`arg_types`, the C caller may pass any C type, `C_FLOAT`,
`C_DOUBLE` and structs made by [`define_c_struct`] included, and any
number of arguments. Each argument reaches your routine as an atom, or a
sequence for a struct. The same routine and types always give the same
address. A call-back must be called on the thread that runs your
program; a call from another thread stops the program with a message.

```euphoria
-- void (*cursor_pos)(GLFWwindow *window, double x, double y)
procedure on_cursor(atom window, atom x, atom y)
    printf(1, "%g, %g\n", {x, y})
end procedure
atom cb = call_back(on_cursor, {C_POINTER, C_DOUBLE, C_DOUBLE}, 0)
```

With the libffi FFI, the classic form also takes any number of
arguments, and the convention (`{'+', id}`) makes no difference.

By default, your routine will work with the stdcall convention. On
Windows you can specify its id as `{'+', id}`, in which case it will
work with the cdecl calling convention instead. On Unix
platforms, you should only use simple IDs, as there is just one standard
cdecl calling convention.

You can set up as many call-back functions as you like, but they must all be Neuphoria
functions (or types) with `0` to `9` arguments. If your routine has nothing to return
(it should really be a procedure), just return `0` (say), and the calling C routine can
ignore the result.

When your routine is called, the argument values will all be 32-bit unsigned (positive)
values. You should declare each parameter of your routine as atom, unless you want to
impose tighter checking. Your routine must return a 32-bit integer value.

You can also use a call-back address to specify a Neuphoria routine as an exception
handler in the Linux or FreeBSD `signal` function. For example, you might want to catch
the SIGTERM signal, and do a graceful shutdown. Some Web hosts send a SIGTERM to a CGI
process that has used too much CPU time.

A call-back routine that uses the cdecl convention and returns a floating-point result,
might not work with euiw. This is because the Watcom C compiler (used to build `euiw`) has
a non-standard way of handling cdecl floating-point return values.

**Example 1:** See: `.../euphoria/demo/win32/window.exw`

**Example 2:** See: `.../euphoria/demo/linux/qsort.ex`

**See also:** [Functions as values](../guides/functions-as-values.md), [`routine_id`]

## C Structs and Typed Memory

Neuphoria's libffi FFI (on 64-bit targets) passes C structs by value. A
struct type made by [`define_c_struct`] can be an argument or return type
of [`define_c_func`], [`define_c_proc`] and [`call_back`], a member of
another struct, and the type given to [`sizeof`], [`peek_c`] and
[`poke_c`]. A struct value is a sequence of its members' values; an
array member's value is a sequence too.

**Example:**

```euphoria
-- typedef struct { float x, y; } Vector2;
-- typedef struct { unsigned char r, g, b, a; } Color;
-- void DrawCircleV(Vector2 center, float radius, Color color);
constant Vector2 = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}})
constant Color = define_c_struct({C_UCHAR, C_UCHAR, C_UCHAR, C_UCHAR})
constant DrawCircleV = define_c_proc(raylib, "DrawCircleV",
                                     {Vector2, C_FLOAT, Color})
c_proc(DrawCircleV, {{400, 300}, 50, {255, 0, 0, 255}})
```

### define_c_struct

```euphoria
function define_c_struct(sequence members)
```

Defines a C struct type.

**Parameters:**

- `members`: a sequence with one entry per member, in order. An
  entry is a type (a C type constant or another struct type),
  `{type, count}` for an array of `count` elements, or either form
  with a name in front: `{"name", type}` or `{"name", type, count}`.

**Returns:** An atom, the new struct type, laid out as a C compiler lays it out
on this platform.

Names are optional; they let [`c_struct_get`], [`c_struct_set`] and
[`c_struct_offset`] find a member by name as well as by number.
`C_STRING` cannot be a struct member; use
`C_POINTER` for a `char *` member.

**Example:**

```euphoria
-- typedef struct { float m[16]; } Matrix;
constant Matrix = define_c_struct({{"m", C_FLOAT, 16}})
-- typedef struct { Vector3 position, target, up; float fovy; int projection; } Camera3D;
constant Camera3D = define_c_struct({{"position", Vector3}, {"target", Vector3},
                    {"up", Vector3}, {"fovy", C_FLOAT}, {"projection", C_INT}})
```

**See also:** [`c_type_info`], [`peek_c`], [`poke_c`], [`c_struct_get`]

### c_type_info

```euphoria
function c_type_info(atom c_type)
```

Describes a C type's layout.

**Parameters:**

- `c_type`: a C type constant or a struct type

**Returns:** A sequence, `{size, alignment, offsets}`: the size and alignment
in bytes, and for a struct type the byte offset of each member (an
empty sequence for any other type).

**See also:** [`define_c_struct`], [`sizeof`]

### peek_c

```euphoria
function peek_c(atom addr, object c_type)
```

Reads a value of a C type from memory.

**Parameters:**

- `addr`: the address to read
- `c_type`: a C type constant or a struct type, or `{type, count}`
  for a list

**Returns:** An object: an atom, or for a struct type a sequence of its members.
`C_STRING` reads a `char *` at `addr` and returns the text it
points to. For `{type, count}`, a sequence of the `count` values
that are one after the other from `addr` on. This is much faster than
reading them one at a time.

**Example:**

```euphoria
-- void squares(double *result, int count);
atom mem = allocate(1000 * sizeof(C_DOUBLE), 1)
c_proc(squares, {mem, 1000})
sequence s = peek_c(mem, {C_DOUBLE, 1000})
```

**See also:** [`poke_c`], [`define_c_struct`]

### poke_c

```euphoria
procedure poke_c(atom addr, object c_type, object value)
```

Writes a value of a C type to memory.

**Parameters:**

- `addr`: the address to write
- `c_type`: a C type constant or a struct type, or `{type}` for a list
- `value`: an atom, or for a struct type a sequence of its members. For
  `{type}`, a sequence of any number of such values, which are written
  one after the other from `addr` on.

A struct is written whole, padding included (as zeros). A `C_STRING`
member or value must be an address here (see [`allocate_string`]).

With `{type, most}` it is an error if the list has more than `most`
elements, so `most` can be the number there is room for.

**See also:** [`peek_c`], [`define_c_struct`]

### c_struct_offset

```euphoria
function c_struct_offset(atom struct_type, object member)
```

Gives the byte offset of a struct member.

**Parameters:**

- `struct_type`: a type made by [`define_c_struct`]
- `member`: the member's number, or its name

**See also:** [`c_struct_get`], [`c_struct_set`], [`c_type_info`]

### c_struct_get

```euphoria
function c_struct_get(atom addr, atom struct_type, object member)
```

Reads one member of a struct in memory.

**Parameters:**

- `addr`: the struct's address
- `struct_type`: a type made by [`define_c_struct`]
- `member`: the member's number, or its name

**Returns:** An object: the member's value (a sequence for an array or struct member).

**Example:**

```euphoria
atom cam = allocate(sizeof(Camera3D))
poke_c(cam, Camera3D, {{0, 10, 10}, {0, 0, 0}, {0, 1, 0}, 45, 0})
c_proc(UpdateCamera, {cam, CAMERA_ORBITAL})
sequence position = c_struct_get(cam, Camera3D, "position")
```

**See also:** [`c_struct_set`], [`peek_c`]

### c_struct_set

```euphoria
procedure c_struct_set(atom addr, atom struct_type, object member, object value)
```

Writes one member of a struct in memory.

**Parameters:**

- `addr`: the struct's address
- `struct_type`: a type made by [`define_c_struct`]
- `member`: the member's number, or its name
- `value`: the member's new value (a sequence for an array or struct
  member; an array's elements past the end of a shorter sequence are
  left as they are)

**See also:** [`c_struct_get`], [`poke_c`]

[`allocate_string`]: machine.md#allocate_string
[`c_func`]: #c_func
[`c_proc`]: #c_proc
[`c_struct_get`]: #c_struct_get
[`c_struct_offset`]: #c_struct_offset
[`c_struct_set`]: #c_struct_set
[`c_type_info`]: #c_type_info
[`call_back`]: #call_back
[`define_c_func`]: #define_c_func
[`define_c_proc`]: #define_c_proc
[`define_c_struct`]: #define_c_struct
[`define_c_var`]: #define_c_var
[`open_dll`]: #open_dll
[`peek_c`]: #peek_c
[`poke_c`]: #poke_c
[`routine_id`]: machine.md#routine_id
[`sizeof`]: #sizeof

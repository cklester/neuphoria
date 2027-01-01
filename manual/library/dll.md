<!-- Made from include/std/dll.e by source/make_library.neu: change the comments there -->
# C libraries

```euphoria
include std/dll.e
```

Its namespace is `dll`.

Calls routines in a C library: a `.dll` file on Windows, `.so` on Linux, `.dylib` on macOS.

Open the library, say what the routine looks like, and call it:

```euphoria
include std/dll.e

atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})
constant strlen = define_c_func(c, "strlen", {C_STRING}, C_SIZE_T)
? c_func(strlen, {"Hello"})     -- 5
```

[Using C libraries](../guides/c-libraries.md) explains all this, with texts, lists, structs,
memory and functions that C calls. It also shows the program `neubind`, which does this work for
a whole library.

**Take care with the types.** C does not check them. If one is wrong, the program gets wrong
results, or ends without a message.

- [Types](#types): [`sizeof`](#sizeof)
- [NULL](#null): [`NULL`](#null-1)
- [Opening and calling](#opening-and-calling): [`open_dll`](#open_dll), [`define_c_var`](#define_c_var), [`define_c_proc`](#define_c_proc), [`define_c_func`](#define_c_func), [`c_func`](#c_func), [`c_proc`](#c_proc), [`call_back`](#call_back)
- [Structs and memory](#structs-and-memory): [`define_c_struct`](#define_c_struct), [`c_type_info`](#c_type_info), [`peek_c`](#peek_c), [`poke_c`](#poke_c), [`c_struct_offset`](#c_struct_offset), [`c_struct_get`](#c_struct_get), [`c_struct_set`](#c_struct_set)

## Types

For the arguments and the results of a routine, and for [`peek_c`] and [`poke_c`]. To describe a
struct, see [Structs and memory](#structs-and-memory).

| Name | Meaning |
| --- | --- |
| `C_CHAR` | `char`, `signed char`: 1 byte |
| `C_BYTE` | The same as `C_CHAR`. The `BYTE` of Windows is `C_UCHAR` |
| `C_UCHAR` | `unsigned char`, `BYTE`: 1 byte, never negative |
| `C_UBYTE` | The same as `C_UCHAR` |
| `C_SHORT` | `short`: 2 bytes |
| `C_WORD` | The same as `C_SHORT`. The `WORD` of Windows is `C_USHORT` |
| `C_USHORT` | `unsigned short`, `WORD`: 2 bytes, never negative |
| `C_INT` | `int`: 4 bytes |
| `C_BOOL` | `BOOL` of Windows: 4 bytes. The `bool` of C is `C_BOOL8` |
| `C_UINT` | `unsigned int`: 4 bytes, never negative |
| `C_LONG` | `long`: 4 bytes on Windows, 8 on other systems |
| `C_ULONG` | `unsigned long`: as `C_LONG`, never negative |
| `C_FLOAT` | `float`: 4 bytes |
| `C_DOUBLE` | `double`: 8 bytes |
| `C_BOOL8` | `bool`: 1 byte |
| `C_STRING` | `const char *`, a text. You pass a text, or an address, and get a text, or 0 for `NULL`. C gets a copy in UTF-8, which exists only during the call. If you have to free what a routine returns, use `C_POINTER` |
| `C_POINTER` | Any pointer, and a handle such as `HWND`: 8 bytes. It can be negative, see [Pointers and handles](../guides/c-libraries.md#pointers-and-handles) |
| `C_LONGLONG` | `long long`: 8 bytes |
| `C_ULONGLONG` | `unsigned long long`: 8 bytes, never negative |
| `C_DWORD` | `DWORD` of Windows: 4 bytes, never negative |
| `C_DWORDLONG` | The same as `C_LONGLONG` |
| `C_VARARGS` | Not a type. It stands where the three dots are in `printf(const char *, ...)`. See [`define_c_func`] |

| Name | Meaning |
| --- | --- |
| `C_LONG_PTR` | `LONG_PTR`, `LPARAM`: 8 bytes |
| `C_SIZE_T` | `size_t`: 8 bytes, never negative |
| `C_SSIZE_T` | `ssize_t`, `ptrdiff_t`: 8 bytes |
| `C_UINTPTR` | `uintptr_t`, `WPARAM`: 8 bytes, never negative |

| Name | Meaning |
| --- | --- |
| `C_INTPTR` | `intptr_t`: 8 bytes |
| `C_INT8` | `int8_t` |
| `C_UINT8` | `uint8_t` |
| `C_INT16` | `int16_t` |
| `C_UINT16` | `uint16_t` |
| `C_INT32` | `int32_t` |
| `C_UINT32` | `uint32_t` |
| `C_INT64` | `int64_t` |
| `C_UINT64` | `uint64_t` |

### sizeof

```euphoria
function sizeof( atom data_type )
```

Tells how many bytes a C type takes in memory.

**Parameters:**

- `data_type`: one of these types, or a struct from [`define_c_struct`]

**Returns:** An **integer**. It is 0 for a number that is not a type.

**Example:**

```euphoria
? sizeof(C_INT)         -- 4
? sizeof(C_DOUBLE)      -- 8
? sizeof(C_POINTER)     -- 8
```

## NULL

### NULL

```euphoria
constant NULL
```

The address 0, for an argument that may be left out.

## Opening and calling

### open_dll

```euphoria
function open_dll(sequence file_name)
```

Opens a library.

**Parameters:**

- `file_name`: the name of the file, or a sequence of names to try one after the other

**Returns:** An **atom**, which stands for the library in the other routines, or 0 if it cannot be opened.

It looks for a name without a folder in these places, in this order:

1. the C libraries of the project's packages, in `neu_packages/.libraries`, if the
   interpreter runs a program that belongs to a project (see
   [include statement](../language/include.md))
2. the folder of the program file: the one that the translator made, or the interpreter
3. where the system looks for libraries

A library can be opened more than once. It is closed when the program ends.

**Example:**

```euphoria
atom lib = open_dll({"sqlite3.dll", "libsqlite3.so.0", "libsqlite3.dylib"})
if lib = 0 then
    puts(2, "The library sqlite3 is missing.\n")
end if
```

**See also:** [`define_c_func`], [`define_c_proc`], [`define_c_var`]

### define_c_var

```euphoria
function define_c_var(atom lib, sequence variable_name)
```

Finds a variable of a library.

**Parameters:**

- `lib`: the library, from [`open_dll`]
- `variable_name`: the name of the variable

**Returns:** An **atom**, the address of the variable, or -1 if the library has no such name.

Use [`peek_c`] and [`poke_c`] to read and change it. This also finds the address of a routine,
for a C routine that wants one.

### define_c_proc

```euphoria
function define_c_proc(object lib, object routine_name, sequence arg_types)
```

Says what a C routine without a result (`void`) looks like, so that [`c_proc`] can call it.

**Parameters:**

- `lib`: the library, from [`open_dll`]
- `routine_name`: the name of the routine in the library
- `arg_types`: the [types](#types) of its arguments, in order, or `{}`

**Returns:** An **integer**, a number for [`c_proc`], or -1 if the library has no such routine.

Everything else is as for [`define_c_func`]. You can also use this for a routine with a result
that you do not need.

**Example:**

```euphoria
-- void Sleep(DWORD milliseconds);
atom kernel32 = open_dll("kernel32.dll")
constant Sleep = define_c_proc(kernel32, "Sleep", {C_DWORD})
c_proc(Sleep, {100})
```

### define_c_func

```euphoria
function define_c_func(object lib, object routine_name, sequence arg_types, atom return_type)
```

Says what a C routine with a result looks like, so that [`c_func`] can call it.

**Parameters:**

- `lib`: the library, from [`open_dll`]
- `routine_name`: the name of the routine in the library
- `arg_types`: the [types](#types) of its arguments, in order, or `{}`
- `return_type`: the type of its result

**Returns:** An **integer**, a number for [`c_func`], or -1 if the library has no such routine.

- For a list, put the type of its elements in braces: `{C_DOUBLE}` is for
  `const double *numbers`. The argument is then a sequence, or an address. C gets a copy, which
  exists only during the call. If C has to change the list or keep it, use memory from
  [`allocate`].
- For a routine with any number of arguments, such as `printf`, put `C_VARARGS` where the three
  dots are. After it come the types of the arguments for this call. `C_VARARGS` itself is no
  argument.
- For machine code, or for an address that a library gave you, `lib` is `""` and `routine_name`
  is the address.
- A `+` before the name, or `{'+', address}`, is allowed for old programs. It does nothing.

**Example:**

```euphoria
atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})

-- int abs(int number);
constant abs_c = define_c_func(c, "abs", {C_INT}, C_INT)
? c_func(abs_c, {-5})                            -- 5
? define_c_func(c, "no_such_routine", {}, C_INT)     -- -1
```

```euphoria
include std/machine.e
atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})

-- int sprintf(char *result, const char *format, ...);
constant sprintf_c = define_c_func(c, "sprintf", {C_POINTER, C_STRING, C_VARARGS, C_DOUBLE}, C_INT)
atom a = allocate(100, 1)
? c_func(sprintf_c, {a, "%.3f", 2.5})     -- 5
? peek_string(a)                          -- "2.500"
```

**See also:** [`define_c_proc`], [`define_c_struct`]

### c_func

```euphoria
function c_func(integer rid, sequence args={})
```

Calls a C routine, and returns its result.

**Parameters:**

- `rid`: the routine, a number from [`define_c_func`]
- `args`: the arguments, in a sequence. The default is none.

**Returns:** An **object**: a number, a text for `C_STRING`, or a sequence for a struct.

**Errors:** It is an error if `rid` is -1, if there are too few or too many arguments, or if one has the
wrong kind, such as a text for `C_INT`.

For a type without a point, such as `C_INT`, what comes after the point is lost: 5.9 becomes 5.

**See also:** [`c_proc`], [`define_c_func`]

### c_proc

```euphoria
procedure c_proc(integer rid, sequence args={})
```

Calls a C routine, without a result.

**Parameters:**

- `rid`: the routine, a number from [`define_c_proc`]
- `args`: the arguments, in a sequence. The default is none.

See [`c_func`] for the errors.

### call_back

```euphoria
function call_back(object id, object arg_types = 0, atom return_type = C_POINTER)
```

Makes an address that C can call, for a function or procedure of yours.

**Parameters:**

- `id`: the function or procedure: its name, or a number from [`routine_id`]
- `arg_types`: the [types](#types) of the arguments that C gives it, in order
- `return_type`: the type of the result that C expects. With 0, for `void`, `id` can be a
  procedure. The default is `C_POINTER`.

**Returns:** An **atom**, the address. Pass it to C as a `C_POINTER`.

- Without `arg_types`, all arguments and the result are whole numbers of 8 bytes, and `id`
  must be a function. That is enough for handles and integers, but not for a `float`, a `double`
  or a struct.
- C may call it only from the thread in which your program runs. A call from another thread stops
  the program with a message.
- The same function with the same types always gives the same address.
- `{'+', id}` is allowed for old programs, and is the same as `id`.

**Example:**

```euphoria
include std/machine.e
atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})

-- void qsort(void *list, size_t count, size_t size,
--            int (*compare)(const void *, const void *));
constant qsort = define_c_proc(c, "qsort", {C_POINTER, C_SIZE_T, C_SIZE_T, C_POINTER})

function by_size(atom a, atom b)     -- two addresses of elements
    return peek4s(a) - peek4s(b)
end function

atom list = allocate(3 * 4, 1)
poke4(list, {30, 10, 20})
c_proc(qsort, {list, 3, 4, call_back(by_size, {C_POINTER, C_POINTER}, C_INT)})
? peek4s({list, 3})                  -- {10,20,30}
```

**See also:** [When C calls you](../guides/c-libraries.md#when-c-calls-you)

## Structs and memory

A struct is made with [`define_c_struct`]. Then it is a type like the others: for arguments,
results, [`sizeof`], [`peek_c`], [`poke_c`], and for a member of another struct. Its value is a
sequence of the values of its members. An array in it is a sequence too.

```euphoria
atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})

-- typedef struct { int quot, rem; } div_t;
-- div_t div(int number, int divisor);
constant div_t = define_c_struct({{"quot", C_INT}, {"rem", C_INT}})
constant div = define_c_func(c, "div", {C_INT, C_INT}, div_t)
? c_func(div, {17, 5})     -- {3,2}
```

### define_c_struct

```euphoria
function define_c_struct(sequence members)
```

Describes a struct of C.

**Parameters:**

- `members`: its members, in order. Each is one of these:
  - a type
  - `{"name", type}`
  - `{type, count}` for an array
  - `{"name", type, count}` for an array with a name

**Returns:** An **atom**, the new type.

- The members are placed in memory as C does it on this system.
- With names, [`c_struct_get`], [`c_struct_set`] and [`c_struct_offset`] can find a member by its
  name.
- A member cannot be a `C_STRING`. Use `C_POINTER` for a `char *`.

**Example:**

```euphoria
-- typedef struct { float x, y; } Point;
-- typedef struct { Point corner; char name[8]; int count; } Shape;
constant Point = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}})
constant Shape = define_c_struct({{"corner", Point}, {"name", C_CHAR, 8}, {"count", C_INT}})
? sizeof(Shape)     -- 20
```

**See also:** [`peek_c`], [`poke_c`]

### c_type_info

```euphoria
function c_type_info(atom c_type)
```

Tells how a type is placed in memory.

**Parameters:**

- `c_type`: a [type](#types), or a struct from [`define_c_struct`]

**Returns:** A **sequence**, `{size, alignment, offsets}`, all in bytes. The address of such a value must be a
multiple of the alignment. `offsets` tells where each member of a struct begins. It is `{}` for
any other type.

**Example:**

```euphoria
constant Item = define_c_struct({C_CHAR, C_DOUBLE, {C_INT, 3}})
? c_type_info(Item)         -- {32,8,{0,8,16}}
? c_type_info(C_DOUBLE)     -- {8,8,{}}
```

### peek_c

```euphoria
function peek_c(atom addr, object c_type)
```

Reads a value from memory.

**Parameters:**

- `addr`: the address
- `c_type`: its [type](#types), a struct from [`define_c_struct`], or `{type, count}` for a list

**Returns:** An **object**: a number, or a sequence for a struct or a list. For `C_STRING`, there is an address
in the memory, and you get the text at that address.

**Example:**

```euphoria
include std/machine.e

atom a = allocate(3 * sizeof(C_DOUBLE), 1)
poke_c(a, {C_DOUBLE}, {1.5, 2, 4})
? peek_c(a, C_DOUBLE)          -- 1.5
? peek_c(a, {C_DOUBLE, 3})     -- {1.5,2,4}
```

**See also:** [`poke_c`], [`c_struct_get`]

### poke_c

```euphoria
procedure poke_c(atom addr, object c_type, object value)
```

Writes a value to memory.

**Parameters:**

- `addr`: the address
- `c_type`: its [type](#types), a struct from [`define_c_struct`], or `{type}` for a list
- `value`: a number, or a sequence for a struct or a list

- For `C_STRING`, give an address, such as one from [`allocate_string`].
- With `{type, most}`, it is an error if the list has more than `most` elements. Use this if the
  list comes from somewhere else, and there is room for only so many.

**Example:**

```euphoria
include std/machine.e

constant Point = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}})
atom a = allocate(sizeof(Point), 1)
poke_c(a, Point, {1.5, -2})
? peek_c(a, Point)     -- {1.5,-2}
```

**See also:** [`peek_c`], [`c_struct_set`]

### c_struct_offset

```euphoria
function c_struct_offset(atom struct_type, object member)
```

Tells where a member of a struct begins.

**Parameters:**

- `struct_type`: a struct from [`define_c_struct`]
- `member`: the name of the member, or its number

**Returns:** An **integer**, how many bytes after the beginning of the struct.

**Example:**

```euphoria
constant Item = define_c_struct({{"kind", C_CHAR}, {"price", C_DOUBLE}})
? c_struct_offset(Item, "price")     -- 8
```

### c_struct_get

```euphoria
function c_struct_get(atom addr, atom struct_type, object member)
```

Reads one member of a struct in memory.

**Parameters:**

- `addr`: the address of the struct
- `struct_type`: a struct from [`define_c_struct`]
- `member`: the name of the member, or its number

**Returns:** An **object**, its value: a number, or a sequence if it is an array or a struct.

**Example:**

```euphoria
include std/machine.e

constant Item = define_c_struct({{"kind", C_CHAR}, {"price", C_DOUBLE}})
atom a = allocate(sizeof(Item), 1)
poke_c(a, Item, {7, 9.95})
c_struct_set(a, Item, "price", 12.5)
? c_struct_get(a, Item, "price")     -- 12.5
? peek_c(a, Item)                    -- {7,12.5}
```

**See also:** [`c_struct_set`], [`peek_c`]

### c_struct_set

```euphoria
procedure c_struct_set(atom addr, atom struct_type, object member, object value)
```

Changes one member of a struct in memory. See [`c_struct_get`].

**Parameters:**

- `addr`: the address of the struct
- `struct_type`: a struct from [`define_c_struct`]
- `member`: the name of the member, or its number
- `value`: the new value: a number, or a sequence if it is an array or a struct. With a sequence
  that is shorter than the array, the rest of the array stays as it is.

[`allocate_string`]: machine.md#allocate_string
[`allocate`]: machine.md#allocate
[`c_func`]: #c_func
[`c_proc`]: #c_proc
[`c_struct_get`]: #c_struct_get
[`c_struct_offset`]: #c_struct_offset
[`c_struct_set`]: #c_struct_set
[`define_c_func`]: #define_c_func
[`define_c_proc`]: #define_c_proc
[`define_c_struct`]: #define_c_struct
[`define_c_var`]: #define_c_var
[`open_dll`]: #open_dll
[`peek_c`]: #peek_c
[`poke_c`]: #poke_c
[`routine_id`]: machine.md#routine_id
[`sizeof`]: #sizeof

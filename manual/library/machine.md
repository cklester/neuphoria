<!-- Made from include/std/machine.e by source/make_library.neu: change the comments there -->
# Memory and machine code

```euphoria
include std/machine.e
```

Its namespace is `machine`.

With it you also have [`std/memconst.e`].

Neuphoria takes care of the memory for your variables. You need this file only to exchange
data with a C library, or to run machine code. [Using C libraries](../guides/c-libraries.md)
shows how that goes.

Get memory, write to it, read it, and free it:

```euphoria
include std/machine.e

atom a = allocate(8)      -- the address of 8 bytes
poke4(a, {10, -1})        -- two numbers of 4 bytes
? peek4s({a, 2})          -- {10,-1}
? peek({a, 8})            -- {10,0,0,0,255,255,255,255}
free(a)
```

There is a pair of routines for each size of number:

| Bytes | In C | Read | Read, never negative | Write |
| --- | --- | --- | --- | --- |
| 1 | `char` | [`peeks`] | [`peek`] | [`poke`] |
| 2 | `short` | [`peek2s`] | [`peek2u`] | [`poke2`] |
| 4 | `int` | [`peek4s`] | [`peek4u`] | [`poke4`] |
| 8 | `long long` | [`peek8s`] | [`peek8u`] | [`poke8`] |
| 4 on Windows, otherwise 8 | `long` | [`peek_longs`] | [`peek_longu`] | [`poke_long`] |
| 8 | any pointer | [`peek_pointer`] | | [`poke_pointer`] |
| any | a text, in UTF-8 | [`peek_string`] | | [`poke_string`], [`allocate_string`] |
| any | a text, in UTF-16 | [`peek_wstring`] | | [`poke_wstring`], [`allocate_wstring`] |

For a `float`, a `double`, a struct or a list of them, use [`peek_c`] and [`poke_c`].

**Take care.** If you use an address that is wrong, or memory that is too small or was freed,
the program stops with `A machine-level exception occurred`, just ends, or goes on with wrong
data. [Safe mode](#safe-mode) helps to find such mistakes.

Keep an address in an `atom`.

- [Safe mode](#safe-mode): [`register_block`](#register_block), [`unregister_block`](#unregister_block)
- [Memory that may be executed](#memory-that-may-be-executed)
- [Getting memory](#getting-memory): [`allocate`](#allocate), [`allocate_data`](#allocate_data), [`allocate_pointer_array`](#allocate_pointer_array), [`free_pointer_array`](#free_pointer_array), [`allocate_string_pointer_array`](#allocate_string_pointer_array), [`allocate_string`](#allocate_string), [`allocate_wstring`](#allocate_wstring)
- [Reading](#reading): [`peek`](#peek), [`peeks`](#peeks), [`peek2s`](#peek2s), [`peek2u`](#peek2u), [`peek4s`](#peek4s), [`peek8s`](#peek8s), [`peek_longs`](#peek_longs), [`peek4u`](#peek4u), [`peek8u`](#peek8u), [`peek_longu`](#peek_longu), [`peek_string`](#peek_string), [`peek_pointer`](#peek_pointer), [`peek_wstring`](#peek_wstring)
- [Writing](#writing): [`poke`](#poke), [`poke2`](#poke2), [`poke4`](#poke4), [`poke8`](#poke8), [`poke_long`](#poke_long), [`poke_pointer`](#poke_pointer), [`poke_string`](#poke_string), [`poke_wstring`](#poke_wstring)
- [Copying and filling](#copying-and-filling): [`mem_copy`](#mem_copy), [`mem_set`](#mem_set)
- [Machine code](#machine-code): [`call`](#call), [`allocate_code`](#allocate_code), [`allocate_protect`](#allocate_protect)
- [Freeing memory](#freeing-memory): [`free`](#free), [`free_code`](#free_code)
- [Cleaning up automatically](#cleaning-up-automatically): [`delete_routine`](#delete_routine), [`delete`](#delete)
- [Types and constants](#types-and-constants): [`std_library_address`](#std_library_address), [`valid_memory_protection_constant`](#valid_memory_protection_constant), [`machine_addr`](#machine_addr), [`safe_address`](#safe_address)
- [Calling a routine by its name](#calling-a-routine-by-its-name): [`routine_id`](#routine_id), [`call_func`](#call_func), [`call_proc`](#call_proc)
- [Inside Neuphoria](#inside-neuphoria): [`machine_func`](#machine_func), [`machine_proc`](#machine_proc)

## Safe mode

With the word `SAFE` defined, the routines of this file check every address before they use it.
The program is slower then, so use it only to find a mistake. Start the program with
`neu -D SAFE program.ex`, or put this at the top of its main file:

```euphoria
with define SAFE
include std/machine.e
```

The program stops with a message that says what is wrong, and where, if it:

- reads or writes just before or after the memory that it got
- writes to memory that is only for reading, or calls code in memory that is not for that
- frees memory twice, or frees an address that it did not get from [`allocate`] and the like
- has written outside its memory in another way, such as by a C routine. This is found after
  the next call of a C routine, and when the memory is freed.

On Windows, other addresses are not checked, such as those in memory that was freed. Set
[`edges_only`](#edges_only) to 0 for that.

### check_calls

```text
public integer check_calls
```

With 1, the normal value, all memory is checked after each [`c_func`], [`c_proc`] and [`call`]
in safe mode. Set it to 0 if that takes too long.

### edges_only

```text
public integer edges_only
```

What safe mode does with an address that is not in memory that it knows:

- 1: nothing, unless it is within 40 bytes of such memory. This is the normal value on Windows,
  where many programs use memory that belongs to the system.
- 0: it is an error. This is the normal value on other systems. Tell safe mode about memory that
  you got from a C library with [`register_block`].

### check_all_blocks

```text
public procedure check_all_blocks()
```

In safe mode, checks whether something was written just before or after any of the memory that
the program got. If so, it shows the bytes there and stops the program. Otherwise, and without
safe mode, it does nothing.

#### register_block

```euphoria
procedure register_block(machine_addr block_addr, positive_int block_len, valid_memory_protection_constant memory_protection = PAGE_READ_WRITE)
```

Tells safe mode about memory that did not come from this file.

**Parameters:**

- `block_addr`: its address
- `block_len`: how many bytes it has
- `memory_protection`: what may be done with it, one of the
  [names for the protection of memory](memconst.md#names-for-every-system)

Without safe mode this does nothing. With it, and with [`edges_only`](#edges_only) 0, the program
may use only memory from [`allocate`] and the like, and what you register.

**Example:**

```euphoria
include std/dll.e
atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})
constant malloc = define_c_func(c, "malloc", {C_SIZE_T}, C_POINTER)

atom a = c_func(malloc, {16})     -- memory from C
register_block(a, 16)
poke4(a, {1, 2, 3, 4})
? peek4s({a, 4})                  -- {1,2,3,4}
unregister_block(a)
```

**See also:** [`unregister_block`]

#### unregister_block

```euphoria
procedure unregister_block(machine_addr block_addr)
```

Tells safe mode that the program may no longer use this memory.

**Parameters:**

- `block_addr`: the address that was given to [`register_block`]

Without safe mode this does nothing.

## Memory that may be executed

The system does not run machine code that is in ordinary memory, because that is how many
attacks work. The program stops. So put machine code in memory from [`allocate_code`] or
[`allocate_protect`].

For an old program that puts machine code in memory from [`allocate`], define the word
`DATA_EXECUTE`: `neu -D DATA_EXECUTE program.ex`. Then all memory from [`allocate`] may be
executed. This also makes an attack easier, so it is better to change the program.

## Getting memory

### allocate

```euphoria
function allocate(memory:positive_int n, types:boolean cleanup = 0)
```

Gets memory.

**Parameters:**

- `n`: how many bytes, at least 1
- `cleanup`: 1 to free the memory when nothing uses the address any more. With 0, the default,
  call [`free`] yourself.

**Returns:** An **atom**, the address of the first byte. What is in the memory is not known.

**Errors:** The program stops if there is not enough memory.

- With `cleanup`, keep the address itself in a variable as long as the memory is used. It must
  be an `atom` or an `object`: with an `integer` the memory is never freed. An address that you
  computed from it, such as `a + 4`, does not count.
- All memory is given back to the system when the program ends.
- For a struct or a type of C, [`sizeof`] gives the number of bytes.

**Example:**

```euphoria
include std/dll.e

atom a = allocate(100)
mem_set(a, 0, 100)
? peek({a, 3})     -- {0,0,0}
free(a)

atom b = allocate(4 * sizeof(C_DOUBLE), 1)     -- freed automatically
```

**See also:** [`free`], [`allocate_string`], [`allocate_code`]

### allocate_data

```euphoria
function allocate_data(memory:positive_int n, types:boolean cleanup = 0)
```

The same as [`allocate`], but the memory can never be executed, also with the word
`DATA_EXECUTE`.

### allocate_pointer_array

```euphoria
function allocate_pointer_array(sequence pointers, types:boolean cleanup = 0)
```

Writes a list of addresses to new memory, with a 0 after the last one. Many C routines want this.

**Parameters:**

- `pointers`: the addresses
- `cleanup`: 1 to free the list, and the memory at each address in it, when nothing uses the
  address of the list any more. With 0, the default, call [`free_pointer_array`].

**Returns:** An **atom**, the address of the list.

**Example:**

```euphoria
atom list = allocate_pointer_array({allocate_string("one"), allocate_string("two")})
? peek_string(peek_pointer(list + ADDRESS_LENGTH))     -- "two"
free_pointer_array(list)
```

**See also:** [`allocate_string_pointer_array`]

### free_pointer_array

```euphoria
procedure free_pointer_array(atom pointers_array)
```

Frees a list of addresses, and the memory at each address in it.

**Parameters:**

- `pointers_array`: the address of the list. It ends at the first 0.

Use it for a list from [`allocate_pointer_array`] or [`allocate_string_pointer_array`], without
`cleanup`. With it, use [`delete`].

### allocate_string_pointer_array

```euphoria
function allocate_string_pointer_array(object string_list, types:boolean cleanup = 0)
```

Writes a list of texts to new memory, as C wants it for `char *list[]`: a list of addresses
with a 0 after the last one.

**Parameters:**

- `string_list`: the texts
- `cleanup`: 1 to free everything when nothing uses the address of the list any more. With 0,
  the default, call [`free_pointer_array`].

**Returns:** An **atom**, the address of the list.

**Example:**

```euphoria
atom list = allocate_string_pointer_array({"One", "Two", "Three"})
? peek_string(peek_pointer(list))     -- "One"
free_pointer_array(list)
```

### allocate_string

```euphoria
function allocate_string(sequence s, types:boolean cleanup = 0)
```

Writes a text to new memory, as C wants it: in UTF-8, with a 0 after the last byte.

**Parameters:**

- `s`: the text
- `cleanup`: 1 to free the memory when nothing uses the address any more. With 0, the default,
  call [`free`].

**Returns:** An **atom**, the address of the text.

- For a C routine that only reads the text, this is not needed: give its argument the type
  `C_STRING`, and pass the text itself. See [`define_c_func`].
- For bytes that are not a text, use [`allocate`] and [`poke`].

**Example:**

```euphoria
atom title = allocate_string("Café")
? peek_string(title)     -- "Café"
? peek({title, 6})       -- {67,97,102,195,169,0}
free(title)
```

**See also:** [`peek_string`], [`allocate_wstring`]

### allocate_wstring

```euphoria
function allocate_wstring(sequence s, types:boolean cleanup = 0)
```

Writes a text to new memory in UTF-16, with a 0 after it, as the routines of Windows that end
in `W` want it.

**Parameters:**

- `s`: the text
- `cleanup`: 1 to free the memory when nothing uses the address any more. With 0, the default,
  call [`free`].

**Returns:** An **atom**, the address of the text.

**Example:**

```euphoria
atom title = allocate_wstring("Café")
? peek_wstring(title)     -- "Café"
? peek2u({title, 5})      -- {67,97,102,233,0}
free(title)
```

**See also:** [`peek_wstring`], [`allocate_string`]

## Reading

All routines whose names start with `peek` work the same way, except those for a text. Give an
address for one number, or `{address, how many}` for a list:

```euphoria
atom a = allocate(4, 1)
poke(a, {1, 2, 3, 4})
? peek(a)          -- 1
? peek(a + 1)      -- 2
? peek({a, 4})     -- {1,2,3,4}
```

One call for a list is much faster than a loop with a call for each number.

### peek

```euphoria
function peek(object addr_n_length)
```

Reads bytes, as numbers from 0 to 255.

**Parameters:**

- `addr_n_length`: an address, or `{address, how many}`

**Returns:** An **integer**, or a **sequence** if you gave a number of bytes.

**Example:**

```euphoria
atom a = allocate(3, 1)
poke(a, {10, 20, -1})
? peek(a)          -- 10
? peek({a, 3})     -- {10,20,255}
```

**See also:** [`peeks`], [`poke`]

### peeks

```euphoria
function peeks(object addr_n_length)
```

Reads bytes, as numbers from -128 to 127. See [`peek`].

**Example:**

```euphoria
atom a = allocate(3, 1)
poke(a, {10, 20, -1})
? peeks({a, 3})     -- {10,20,-1}
```

### peek2s

```euphoria
function peek2s(object addr_n_length)
```

Reads numbers of 2 bytes, as numbers from -32768 to 32767.

**Parameters:**

- `addr_n_length`: an address, or `{address, how many}`. How many numbers, not bytes.

**Returns:** An **integer**, or a **sequence**.

**Example:**

```euphoria
atom a = allocate(4, 1)
poke2(a, {300, -1})
? peek2s(a)          -- 300
? peek2s(a + 2)      -- -1
? peek2s({a, 2})     -- {300,-1}
```

**See also:** [`peek2u`], [`poke2`]

### peek2u

```euphoria
function peek2u(object addr_n_length)
```

Reads numbers of 2 bytes, as numbers from 0 to 65535. See [`peek2s`].

**Example:**

```euphoria
atom a = allocate(4, 1)
poke2(a, {300, -1})
? peek2u({a, 2})     -- {300,65535}
```

### peek4s

```euphoria
function peek4s(object addr_n_length)
```

Reads numbers of 4 bytes, as numbers from -2147483648 to 2147483647.

**Parameters:**

- `addr_n_length`: an address, or `{address, how many}`. How many numbers, not bytes.

**Returns:** An **integer**, or a **sequence**.

**Example:**

```euphoria
atom a = allocate(8, 1)
poke4(a, {1_000_000, -1})
? peek4s(a)          -- 1000000
? peek4s(a + 4)      -- -1
? peek4s({a, 2})     -- {1000000,-1}
```

**See also:** [`peek4u`], [`poke4`]

### peek8s

```euphoria
function peek8s(object addr_n_length)
```

Reads numbers of 8 bytes, which can be negative.

**Parameters:**

- `addr_n_length`: an address, or `{address, how many}`. How many numbers, not bytes.

**Returns:** An **atom**, or a **sequence**. A number that is too large for an
[integer](../language/values.md) is rounded to about 15 digits.

**Example:**

```euphoria
atom a = allocate(16, 1)
poke8(a, {5_000_000_000, -1})
? peek8s({a, 2})     -- {5000000000,-1}
```

**See also:** [`peek8u`], [`poke8`]

### peek_longs

```euphoria
function peek_longs(object addr_n_length)
```

Reads numbers of the C type `long`, which can be negative. They have 4 bytes on Windows, and 8
on other systems.

**Parameters:**

- `addr_n_length`: an address, or `{address, how many}`. How many numbers, not bytes.

**Returns:** An **atom**, or a **sequence**.

**Example:**

```euphoria
include std/dll.e

atom a = allocate(2 * sizeof(C_LONG), 1)
poke_long(a, {100, -1})
? peek_longs({a, 2})     -- {100,-1}
```

**See also:** [`peek_longu`], [`poke_long`]

### peek4u

```euphoria
function peek4u(object addr_n_length)
```

Reads numbers of 4 bytes, as numbers from 0 to 4294967295. See [`peek4s`].

**Example:**

```euphoria
atom a = allocate(8, 1)
poke4(a, {1_000_000, -1})
? peek4u({a, 2})     -- {1000000,4294967295}
```

### peek8u

```euphoria
function peek8u(object addr_n_length)
```

Reads numbers of 8 bytes, which are never negative. See [`peek8s`].

### peek_longu

```euphoria
function peek_longu(object addr_n_length)
```

Reads numbers of the C type `unsigned long`, which are never negative. See [`peek_longs`].

### peek_string

```euphoria
function peek_string(atom addr)
```

Reads a text in UTF-8, up to the first 0.

**Parameters:**

- `addr`: the address of the text

**Returns:** A **sequence**, the text.

**Example:**

```euphoria
atom a = allocate_string("Café", 1)
? peek_string(a)     -- "Café"
```

**See also:** [`allocate_string`], [`peek_wstring`]

### peek_pointer

```euphoria
function peek_pointer(object addr_n_length)
```

Reads addresses, or handles.

**Parameters:**

- `addr_n_length`: an address, or `{address, how many}`

**Returns:** An **integer**, or a **sequence**. A handle can be negative, see
[Pointers and handles](../guides/c-libraries.md#pointers-and-handles).

**Errors:** It is an error if what is in the memory does not fit in an integer, because then it is not an
address. Use [`peek8s`] for other numbers.

**Example:**

```euphoria
atom list = allocate_string_pointer_array({"One", "Two"}, 1)
sequence addresses = peek_pointer({list, 2})
? peek_string(addresses[2])     -- "Two"
```

**See also:** [`poke_pointer`], [`ADDRESS_LENGTH`](#address_length)

### peek_wstring

```euphoria
function peek_wstring(atom addr)
```

Reads a text in UTF-16, up to the first 0.

**Parameters:**

- `addr`: the address of the text

**Returns:** A **sequence**, the text.

**See also:** [`allocate_wstring`], [`peek_string`]

## Writing

All routines whose names start with `poke` work the same way, except those for a text. Give an
address, and a number or a list of numbers:

```euphoria
atom a = allocate(8, 1)
poke2(a, 500)               -- one number, in 2 bytes
poke2(a + 2, {1, 2, 3})     -- three numbers, in 6 bytes
```

- One call with a list is much faster than a loop.
- A number that is too large loses its high part, so `poke(a, 300)` writes 44. What comes after
  the point is lost too.
- Negative numbers are fine. Whether they are negative again when you read them depends on the
  routine: [`peeks`] gives -1 where [`peek`] gives 255.

### poke

```euphoria
procedure poke(atom addr, object x)
```

Writes bytes.

**Parameters:**

- `addr`: the address
- `x`: a number, or a sequence of numbers

**Example:**

```euphoria
atom a = allocate(4, 1)
poke(a, 97)
poke(a + 1, {98, 99, -1})
? peek({a, 4})     -- {97,98,99,255}
```

**See also:** [`peek`], [`poke_string`], [`mem_set`], [`mem_copy`]

### poke2

```euphoria
procedure poke2(atom addr, object x)
```

Writes numbers of 2 bytes.

**Parameters:**

- `addr`: the address
- `x`: a number, or a sequence of numbers

**Example:**

```euphoria
atom a = allocate(6, 1)
poke2(a, {12345, 0xFF00, -1})
? peek2u({a, 3})     -- {12345,65280,65535}
```

**See also:** [`peek2s`], [`peek2u`]

### poke4

```euphoria
procedure poke4(atom addr, object x)
```

Writes numbers of 4 bytes.

**Parameters:**

- `addr`: the address
- `x`: a number, or a sequence of numbers

**Example:**

```euphoria
atom a = allocate(12, 1)
poke4(a, {9_712_345, 0xFF00FF00, -1})
? peek4s({a, 3})     -- {9712345,-16711936,-1}
```

**See also:** [`peek4s`], [`peek4u`]

### poke8

```euphoria
procedure poke8(atom addr, object x)
```

Writes numbers of 8 bytes.

**Parameters:**

- `addr`: the address
- `x`: a number, or a sequence of numbers

**See also:** [`peek8s`], [`peek8u`]

### poke_long

```euphoria
procedure poke_long(atom addr, object x)
```

Writes numbers of the C type `long` or `unsigned long`. They have 4 bytes on Windows, and 8 on
other systems.

**Parameters:**

- `addr`: the address
- `x`: a number, or a sequence of numbers

**See also:** [`peek_longs`], [`peek_longu`]

### poke_pointer

```euphoria
procedure poke_pointer(atom addr, object x)
```

Writes addresses, or handles.

**Parameters:**

- `addr`: the address to write to
- `x`: an address, or a sequence of addresses

**Errors:** It is an error if a number does not fit in an integer, because then it has been rounded and is
not the address any more.

**Example:**

```euphoria
atom text = allocate_string("Hello", 1)
atom a = allocate(ADDRESS_LENGTH, 1)
poke_pointer(a, text)
? peek_string(peek_pointer(a))     -- "Hello"
```

**See also:** [`peek_pointer`], [`allocate_pointer_array`]

### poke_string

```euphoria
function poke_string(atom buffaddr, integer buffsize, sequence s)
```

Writes a text to memory that you have already, in UTF-8, with a 0 after it.

**Parameters:**

- `buffaddr`: the address
- `buffsize`: how many bytes there are at that address. This includes the one for the 0.
- `s`: the text

**Returns:** An **atom**, the address of the 0 after the text. It is 0 if nothing was written, because the
text does not fit or is not a text.

**Example:**

```euphoria
atom a = allocate(20, 1)
? poke_string(a, 20, "Café") - a                        -- 5
? poke_string(a, 20, "This text is much too long")      -- 0
? peek_string(a)                                        -- "Café"
```

**See also:** [`allocate_string`], [`poke_wstring`]

### poke_wstring

```euphoria
function poke_wstring(atom buffaddr, integer buffsize, sequence s)
```

Writes a text to memory that you have already, in UTF-16, with a 0 after it.

**Parameters:**

- `buffaddr`: the address
- `buffsize`: how many bytes, not characters, there are at that address. This includes the two
  for the 0.
- `s`: the text

**Returns:** An **atom**, the address of the 0 after the text. It is 0 if nothing was written, because the
text does not fit.

**Example:**

```euphoria
atom a = allocate(20, 1)
? poke_wstring(a, 20, "Café") - a     -- 8
? peek_wstring(a)                     -- "Café"
```

**See also:** [`allocate_wstring`], [`poke_string`]

## Copying and filling

### mem_copy

```euphoria
procedure mem_copy(atom destination, atom origin, integer len)
```

Copies bytes from one place in memory to another. The two may overlap.

**Parameters:**

- `destination`: the address to copy to
- `origin`: the address to copy from
- `len`: how many bytes

**Example:**

```euphoria
atom a = allocate_string("Hello", 1)
atom b = allocate(6, 1)
mem_copy(b, a, 6)
? peek_string(b)     -- "Hello"
```

### mem_set

```euphoria
procedure mem_set(atom destination, integer byte_value, integer how_many))
```

Writes the same byte many times.

**Parameters:**

- `destination`: the address of the first one
- `byte_value`: the byte
- `how_many`: how many bytes

**Example:**

```euphoria
atom a = allocate(5, 1)
mem_set(a, '*', 5)
? peek({a, 5})     -- {42,42,42,42,42}
```

## Machine code

Machine code is for one kind of processor only. `demo/callmach.ex` has examples with arguments
and results, for Windows and for Linux.

### call

```euphoria
procedure call(atom addr)
```

Runs machine code that is in memory.

**Parameters:**

- `addr`: the address of the code

- The code must be in memory from [`allocate_code`] or [`allocate_protect`].
- It must end with the instruction that returns, and leave the registers that a C routine may
  not change as they were.
- For code with arguments or a result, use [`define_c_func`] and [`c_func`]. Any C library is
  easier than machine code.

**Example:**

```euphoria
ifdef X86_64 then
    atom code = allocate_code({#C3})     -- ret: it only returns
    call(code)
    free_code(code, 1)
end ifdef
```

### allocate_code

```euphoria
function allocate_code(object data, memconst:valid_wordsize wordsize = 1)
```

Puts machine code in new memory that may be executed.

**Parameters:**

- `data`: the code, a sequence of numbers
- `wordsize`: how many bytes each number has: 1, the default, 2, 4 or 8

**Returns:** An **atom**, the address of the code, or 0 if it failed.

It may not be possible to read or write this memory. Free it with [`free_code`], not with
[`free`].

**See also:** [`call`], [`define_c_func`], [`allocate_protect`]

### allocate_protect

```euphoria
function allocate_protect(object data, memconst:valid_wordsize wordsize = 1, valid_memory_protection_constant protection)
```

Gets memory, and sets what may be done with it.

**Parameters:**

- `data`: a sequence of numbers to put in it, or only how many numbers there must be room for
- `wordsize`: how many bytes each number has: 1, the default, 2, 4 or 8
- `protection`: one of the [names for the protection of memory](memconst.md#names-for-every-system)

**Returns:** An **atom**, the address, or 0 if it failed.

- The system can protect only whole pages, of [`PAGE_SIZE`](#page_size) bytes. Each call takes at
  least one, so for data use [`allocate`].
- Free it with [`free_code`], not with [`free`].

**Example:**

```euphoria
atom a = allocate_protect({1, 2, 3}, 1, PAGE_READ)
? peek({a, 3})      -- {1,2,3}
free_code(a, 3)
```

**See also:** [`allocate_code`]

## Freeing memory

### free

```euphoria
procedure free(object addr)
```

Frees memory from [`allocate`], [`allocate_data`], [`allocate_string`] or [`allocate_wstring`].

**Parameters:**

- `addr`: the address, or a sequence of addresses. A 0 does nothing.

- Do not use the memory afterwards, and do not free it twice. [Safe mode](#safe-mode) finds both.
- Do not free memory that you got with `cleanup`. To free that early, use [`delete`].
- For memory from [`allocate_code`] and [`allocate_protect`], use [`free_code`]. For memory from
  a C library, use the routine that the library has for it.

### free_code

```euphoria
procedure free_code(atom addr, integer size, valid_wordsize wordsize = 1)
```

Frees memory from [`allocate_code`] or [`allocate_protect`].

**Parameters:**

- `addr`: the address
- `size`: how many numbers are in it: the length of the sequence
- `wordsize`: how many bytes each number has, the same as when you got the memory

## Cleaning up automatically

A value can have a procedure that runs when nothing uses the value any more, such as when the
variables with it get another value, or the routine ends. Use it to free or close what the value
stands for.

To run code at the end of a block instead, see
[`finally`](../language/errors.md).

### delete_routine

```euphoria
function delete_routine( object x, integer rid )
```

Gives a value a procedure that cleans up after it.

**Parameters:**

- `x`: the value
- `rid`: the procedure: its name, or a number from [`routine_id`]. It gets the value as its only
  argument.

**Returns:** An **object**, the same value, with the procedure.

- Use what it returns, not `x` itself.
- The procedure runs when nothing uses the value any more, when you call [`delete`], and at the
  latest when the program ends.
- Keep a number in an `atom` or an `object`. An `integer` variable loses the procedure, which
  then never runs.
- It belongs to this value. What you compute from it, such as `x + 1`, does not have it.
- A value can have more than one. The last one that was added runs first.

**Example:**

```euphoria
procedure gone(object x)
    printf(1, "%v is gone\n", {x})
end procedure

atom a = delete_routine(7, gone)
atom b = a
a = 0     -- nothing happens: b has the value too
b = 0     -- now it says: 7 is gone
```

**See also:** [`delete`], [`allocate`]

### delete

```euphoria
procedure delete( object x )
```

Runs the procedures that [`delete_routine`] gave to a value, now.

**Parameters:**

- `x`: the value. If it has no such procedure, nothing happens.

The value itself does not change, and it has no procedure any more. After this for an address
from [`allocate`] with `cleanup`, the memory is freed, so do not use it.

## Types and constants

### std_library_address

```euphoria
type std_library_address(object addr)
```

An address from this file, or 0.

Without [safe mode](#safe-mode) any atom is one. With it, only an address that one of the
routines here returned, and that is not freed yet.

### valid_memory_protection_constant

```euphoria
type valid_memory_protection_constant(object a)
```

One of the [names for the protection of memory](memconst.md).

### machine_addr

```euphoria
type machine_addr(object a)
```

An address: a whole number larger than 0, and not larger than an address can be.

### safe_address

```euphoria
function safe_address(machine_addr start, natural len, positive_int action)
```

Tells whether a part of the memory may be used. This is for [safe mode](#safe-mode) only.

**Parameters:**

- `start`: the address of the first byte
- `len`: how many bytes
- `action`: what you want to do: `A_READ`, `A_WRITE` or `A_EXECUTE`

**Returns:** An **integer**, 1 if it may be used, or 0. Without safe mode it is always 1.

### ADDRESS_LENGTH

```text
public constant ADDRESS_LENGTH
```

How many bytes an address takes in memory: 8.

### PAGE_SIZE

```text
public constant PAGE_SIZE
```

How many bytes a page of memory has, which is the smallest part that the system can protect:
4096 on most computers, and 16384 on a Mac with Apple's own processor.

## Calling a routine by its name

Mostly you do not need these. A function is a value: put its name without parentheses in a
variable, and call the variable. See [Functions as values](../guides/functions-as-values.md).

### routine_id

```euphoria
function routine_id(sequence routine_name)
```

Finds a function or procedure by a name that the program has as text.

**Parameters:**

- `routine_name`: the name

**Returns:** An **integer**, a number that [`call_func`], [`call_proc`] and others take, or -1 if there is no
such routine.

- The routine must be one that could be called at that place, and it must come earlier in the
  file. Built-in routines cannot be found.
- Use this for a name from a file, or one that somebody typed. Otherwise write the name of the
  function itself: then a wrong name is found before the program starts.

**Example:**

```euphoria
function do_north()
    return "You go north"
end function

function do_look()
    return "It is dark"
end function

sequence command = "look"     -- what the player typed
integer id = routine_id("do_" & command)
if id = -1 then
    puts(1, "I do not know how to do that\n")
else
    puts(1, call_func(id) & "\n")
end if
```

### call_func

```euphoria
function call_func(routine id, sequence args={})
```

Calls a function, with its arguments in a sequence.

**Parameters:**

- `id`: the function: its name, a variable with a function in it, or a number from [`routine_id`]
- `args`: the arguments. The default is none.

**Returns:** An **object**, what the function returns.

- If you know how many arguments there are, `f(a, b)` is shorter and faster, with the function in
  the variable `f`.
- Give all arguments. Default values are not used.

**Example:**

```euphoria
function volume(atom width, atom height, atom depth)
    return width * height * depth
end function

sequence box = {5, 4, 2}
? call_func(volume, box)     -- 40
```

**See also:** [`call_proc`], [`routine_id`]

### call_proc

```euphoria
procedure call_proc(routine id, sequence args={})
```

Calls a procedure, with its arguments in a sequence. See [`call_func`].

**Parameters:**

- `id`: the procedure: its name, a variable with a procedure in it, or a number from
  [`routine_id`]
- `args`: the arguments. The default is none.

**Example:**

```euphoria
procedure show(sequence name, integer age)
    printf(1, "%s is %d\n", {name, age})
end procedure

call_proc(show, {"Ann", 31})     -- it prints: Ann is 31
```

## Inside Neuphoria

The library uses these two to ask the interpreter for something. Your program does not need
them: use the routines of the library. A wrong call can end the program.

### machine_func

```euphoria
function machine_func(integer machine_id, object args={})
```

Asks the interpreter for something that has a result.

**Parameters:**

- `machine_id`: the number of the request
- `args`: what the request needs

**Returns:** An **object**, the result.

### machine_proc

```euphoria
procedure machine_proc(integer machine_id, object args={})
```

Asks the interpreter for something that has no result. See [`machine_func`].

[`allocate_code`]: #allocate_code
[`allocate_data`]: #allocate_data
[`allocate_pointer_array`]: #allocate_pointer_array
[`allocate_protect`]: #allocate_protect
[`allocate_string_pointer_array`]: #allocate_string_pointer_array
[`allocate_string`]: #allocate_string
[`allocate_wstring`]: #allocate_wstring
[`allocate`]: #allocate
[`c_func`]: dll.md#c_func
[`c_proc`]: dll.md#c_proc
[`call_func`]: #call_func
[`call_proc`]: #call_proc
[`call`]: #call
[`define_c_func`]: dll.md#define_c_func
[`delete_routine`]: #delete_routine
[`delete`]: #delete
[`free_code`]: #free_code
[`free_pointer_array`]: #free_pointer_array
[`free`]: #free
[`machine_func`]: #machine_func
[`mem_copy`]: #mem_copy
[`mem_set`]: #mem_set
[`peek2s`]: #peek2s
[`peek2u`]: #peek2u
[`peek4s`]: #peek4s
[`peek4u`]: #peek4u
[`peek8s`]: #peek8s
[`peek8u`]: #peek8u
[`peek_c`]: dll.md#peek_c
[`peek_longs`]: #peek_longs
[`peek_longu`]: #peek_longu
[`peek_pointer`]: #peek_pointer
[`peek_string`]: #peek_string
[`peek_wstring`]: #peek_wstring
[`peek`]: #peek
[`peeks`]: #peeks
[`poke2`]: #poke2
[`poke4`]: #poke4
[`poke8`]: #poke8
[`poke_c`]: dll.md#poke_c
[`poke_long`]: #poke_long
[`poke_pointer`]: #poke_pointer
[`poke_string`]: #poke_string
[`poke_wstring`]: #poke_wstring
[`poke`]: #poke
[`register_block`]: #register_block
[`routine_id`]: #routine_id
[`sizeof`]: dll.md#sizeof
[`std/memconst.e`]: memconst.md
[`unregister_block`]: #unregister_block

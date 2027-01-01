--****
-- # C libraries
--
-- Calls routines in a C library: a `.dll` file on Windows, `.so` on Linux, `.dylib` on macOS.
--
-- Open the library, say what the routine looks like, and call it:
--
-- ```
-- include std/dll.e
--
-- atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})
-- constant strlen = define_c_func(c, "strlen", {C_STRING}, C_SIZE_T)
-- ? c_func(strlen, {"Hello"})     -- 5
-- ```
--
-- [Using C libraries](../guides/c-libraries.md) explains all this, with texts, lists, structs,
-- memory and functions that C calls. It also shows the program `neubind`, which does this work for
-- a whole library.
--
-- **Take care with the types.** C does not check them. If one is wrong, the program gets wrong
-- results, or ends without a message.
namespace dll

include std/error.e
include std/machine.e
include std/types.e

--****
-- ## Types
--
-- For the arguments and the results of a routine, and for [`peek_c`] and [`poke_c`]. To describe a
-- struct, see [Structs and memory](#structs-and-memory).

with define NO_CHANDLE

public constant
	--** `char`, `signed char`: 1 byte
	C_CHAR    = #01000001,
	--** The same as `C_CHAR`. The `BYTE` of Windows is `C_UCHAR`
	C_BYTE    = #01000001,
	--** `unsigned char`, `BYTE`: 1 byte, never negative
	C_UCHAR   = #02000001,
	--** The same as `C_UCHAR`
	C_UBYTE   = #02000001,
	--** `short`: 2 bytes
	C_SHORT   = #01000002,
	--** The same as `C_SHORT`. The `WORD` of Windows is `C_USHORT`
	C_WORD   = #01000002,
	--** `unsigned short`, `WORD`: 2 bytes, never negative
	C_USHORT  = #02000002,
	--** `int`: 4 bytes
	C_INT     = #01000004,
	--** `BOOL` of Windows: 4 bytes. The `bool` of C is `C_BOOL8`
	C_BOOL    = C_INT,
	--** `unsigned int`: 4 bytes, never negative
	C_UINT    = #02000004,
	--** `long`: 4 bytes on Windows, 8 on other systems
	C_LONG    = #01000008,
	--** `unsigned long`: as `C_LONG`, never negative
	C_ULONG   = #02000008,
	--** `float`: 4 bytes
	C_FLOAT   = #03000004,
	--** `double`: 8 bytes
	C_DOUBLE  = #03000008,
	--** `bool`: 1 byte
	C_BOOL8  = #05000001,
	--** `const char *`, a text. You pass a text, or an address, and get a text, or 0 for
	-- `NULL`. C gets a copy in UTF-8, which exists only during the call. If you have to free
	-- what a routine returns, use `C_POINTER`
	C_STRING = #05000002,
	--** Any pointer, and a handle such as `HWND`: 8 bytes. It can be negative, see
	-- [Pointers and handles](../guides/c-libraries.md#pointers-and-handles)
	C_POINTER = #03000001,
	--** `long long`: 8 bytes
	C_LONGLONG  = #03000002,
	--** `unsigned long long`: 8 bytes, never negative
	C_ULONGLONG  = #03000010,
	--** `DWORD` of Windows: 4 bytes, never negative
	C_DWORD   = C_UINT,
	--** The same as `C_LONGLONG`
	C_DWORDLONG  = C_LONGLONG,
	--** Not a type. It stands where the three dots are in `printf(const char *, ...)`.
	-- See [`define_c_func`]
	C_VARARGS = #04000000,
	$
ifdef BITS32 then
public constant
	--** `LONG_PTR`, `LPARAM`: 8 bytes
	C_LONG_PTR = C_LONG,
	--** `size_t`: 8 bytes, never negative
	C_SIZE_T  = C_ULONG,
	--** `ssize_t`, `ptrdiff_t`: 8 bytes
	C_SSIZE_T = C_LONG,
	--** `uintptr_t`, `WPARAM`: 8 bytes, never negative
	C_UINTPTR = C_ULONG
elsedef
public constant
	C_LONG_PTR = C_LONGLONG,
	C_SSIZE_T = C_LONGLONG
ifdef EU4_1 then
-- Euphoria 4.1 builds Neuphoria with this file. It has no C_ULONGLONG, but its
-- C_POINTER is unsigned.
public constant
	C_SIZE_T  = C_POINTER,
	C_UINTPTR = C_POINTER
elsedef
public constant
	C_SIZE_T  = C_ULONGLONG,
	C_UINTPTR = C_ULONGLONG
end ifdef
end ifdef
public constant
	--** `intptr_t`: 8 bytes
	C_INTPTR = C_SSIZE_T,
	--** `int8_t`
	C_INT8   = C_CHAR,
	--** `uint8_t`
	C_UINT8  = C_UCHAR,
	--** `int16_t`
	C_INT16  = C_SHORT,
	--** `uint16_t`
	C_UINT16 = C_USHORT,
	--** `int32_t`
	C_INT32  = C_INT,
	--** `uint32_t`
	C_UINT32 = C_UINT,
	--** `int64_t`
	C_INT64  = C_LONGLONG,
	--** `uint64_t`
	C_UINT64 = C_ULONGLONG,
	$
	
--****
-- Built-in: function sizeof( atom data_type )
-- Tells how many bytes a C type takes in memory.
--
-- Parameters:
-- - `data_type`: one of these types, or a struct from [`define_c_struct`]
--
-- Returns:
-- An **integer**. It is 0 for a number that is not a type.
--
-- Example:
-- ```
-- ? sizeof(C_INT)         -- 4
-- ? sizeof(C_DOUBLE)      -- 8
-- ? sizeof(C_POINTER)     -- 8
-- ```

--****
-- ## NULL

--**
-- The address 0, for an argument that may be left out.

public constant NULL = 0

constant M_OPEN_DLL  = 50,
		 M_DEFINE_C  = 51,
		 M_DEFINE_VAR = 56

--****
-- ## Opening and calling

--**
-- Opens a library.
--
-- Parameters:
-- - `file_name`: the name of the file, or a sequence of names to try one after the other
--
-- Returns:
-- An **atom**, which stands for the library in the other routines, or 0 if it cannot be opened.
--
-- Comments:
-- It looks for a name without a folder in these places, in this order:
--
-- 1. the C libraries of the project's packages, in `neu_packages/.libraries`, if the
--    interpreter runs a program that belongs to a project (see
--    [include statement](../language/include.md))
-- 2. the folder of the program file: the one that the translator made, or the interpreter
-- 3. where the system looks for libraries
--
-- A library can be opened more than once. It is closed when the program ends.
--
-- Example:
-- ```
-- atom lib = open_dll({"sqlite3.dll", "libsqlite3.so.0", "libsqlite3.dylib"})
-- if lib = 0 then
--     puts(2, "The library sqlite3 is missing.\n")
-- end if
-- ```
--
-- See Also:
-- [`define_c_func`], [`define_c_proc`], [`define_c_var`]

public function open_dll(sequence file_name)
	if length(file_name) > 0 and types:all_characters(file_name) then
		return machine_func(M_OPEN_DLL, file_name)
	end if

	-- We have a list of filenames to try, try each one, when one succeeds
	-- abort the search and return it's value
	for idx = 1 to length(file_name) do
		atom fh = machine_func(M_OPEN_DLL, file_name[idx])
		if not fh = 0 then
			return fh
		end if
	end for

	return 0
end function

--**
-- Finds a variable of a library.
--
-- Parameters:
-- - `lib`: the library, from [`open_dll`]
-- - `variable_name`: the name of the variable
--
-- Returns:
-- An **atom**, the address of the variable, or -1 if the library has no such name.
--
-- Comments:
-- Use [`peek_c`] and [`poke_c`] to read and change it. This also finds the address of a routine,
-- for a C routine that wants one.

public function define_c_var(atom lib, sequence variable_name)
	return machine_func(M_DEFINE_VAR, {lib, variable_name})
end function

--**
-- Says what a C routine without a result (`void`) looks like, so that [`c_proc`] can call it.
--
-- Parameters:
-- - `lib`: the library, from [`open_dll`]
-- - `routine_name`: the name of the routine in the library
-- - `arg_types`: the [types](#types) of its arguments, in order, or `{}`
--
-- Returns:
-- An **integer**, a number for [`c_proc`], or -1 if the library has no such routine.
--
-- Comments:
-- Everything else is as for [`define_c_func`]. You can also use this for a routine with a result
-- that you do not need.
--
-- Example:
-- ```
-- -- void Sleep(DWORD milliseconds);
-- atom kernel32 = open_dll("kernel32.dll")
-- constant Sleep = define_c_proc(kernel32, "Sleep", {C_DWORD})
-- c_proc(Sleep, {100})
-- ```

-- The argument for M_DEFINE_C. C_VARARGS is taken out of the type list and
-- the number of fixed arguments before it is passed as a fifth element, which
-- an older interpreter (such as the one that bootstraps the build) ignores.
function c_definition(object lib, object routine_name, sequence arg_types,
					  atom return_type)
	integer marker = find(C_VARARGS, arg_types)
	if marker = 0 then
		return {lib, routine_name, arg_types, return_type}
	end if
	arg_types = arg_types[1 .. marker - 1] & arg_types[marker + 1 .. $]
	if find(C_VARARGS, arg_types) then
		error:crash("C_VARARGS may appear only once in an argument list")
	end if
	return {lib, routine_name, arg_types, return_type, marker - 1}
end function

public function define_c_proc(object lib, object routine_name, 
							  sequence arg_types)
	if atom(routine_name) and not machine:safe_address(routine_name, 1, machine:A_EXECUTE) then
        error:crash("A C function is being defined from Non-executable memory.")
	end if			
	return machine_func(M_DEFINE_C, c_definition(lib, routine_name, arg_types, 0))
end function

--**
-- Says what a C routine with a result looks like, so that [`c_func`] can call it.
--
-- Parameters:
-- - `lib`: the library, from [`open_dll`]
-- - `routine_name`: the name of the routine in the library
-- - `arg_types`: the [types](#types) of its arguments, in order, or `{}`
-- - `return_type`: the type of its result
--
-- Returns:
-- An **integer**, a number for [`c_func`], or -1 if the library has no such routine.
--
-- Comments:
-- - For a list, put the type of its elements in braces: `{C_DOUBLE}` is for
--   `const double *numbers`. The argument is then a sequence, or an address. C gets a copy, which
--   exists only during the call. If C has to change the list or keep it, use memory from
--   [`allocate`].
-- - For a routine with any number of arguments, such as `printf`, put `C_VARARGS` where the three
--   dots are. After it come the types of the arguments for this call. `C_VARARGS` itself is no
--   argument.
-- - For machine code, or for an address that a library gave you, `lib` is `""` and `routine_name`
--   is the address.
-- - A `+` before the name, or `{'+', address}`, is allowed for old programs. It does nothing.
--
-- Example:
-- ```
-- atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})
--
-- -- int abs(int number);
-- constant abs_c = define_c_func(c, "abs", {C_INT}, C_INT)
-- ? c_func(abs_c, {-5})                            -- 5
-- ? define_c_func(c, "no_such_routine", {}, C_INT)     -- -1
-- ```
--
-- ```
-- include std/machine.e
-- atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})
--
-- -- int sprintf(char *result, const char *format, ...);
-- constant sprintf_c = define_c_func(c, "sprintf", {C_POINTER, C_STRING, C_VARARGS, C_DOUBLE}, C_INT)
-- atom a = allocate(100, 1)
-- ? c_func(sprintf_c, {a, "%.3f", 2.5})     -- 5
-- ? peek_string(a)                          -- "2.500"
-- ```
--
-- See Also:
-- [`define_c_proc`], [`define_c_struct`]

public function define_c_func(object lib, object routine_name,
							  sequence arg_types, atom return_type)
	  if atom(routine_name) and not machine:safe_address(routine_name, 1, machine:A_EXECUTE) then
	      error:crash("A C function is being defined from Non-executable memory.")
	  end if			
	  return machine_func(M_DEFINE_C, c_definition(lib, routine_name, arg_types, return_type))
end function

--****
-- Built-in: function c_func(integer rid, sequence args={})
-- Calls a C routine, and returns its result.
--
-- Parameters:
-- - `rid`: the routine, a number from [`define_c_func`]
-- - `args`: the arguments, in a sequence. The default is none.
--
-- Returns:
-- An **object**: a number, a text for `C_STRING`, or a sequence for a struct.
--
-- Errors:
-- It is an error if `rid` is -1, if there are too few or too many arguments, or if one has the
-- wrong kind, such as a text for `C_INT`.
--
-- Comments:
-- For a type without a point, such as `C_INT`, what comes after the point is lost: 5.9 becomes 5.
--
-- See Also:
-- [`c_proc`], [`define_c_func`]

--****
-- Built-in: procedure c_proc(integer rid, sequence args={})
-- Calls a C routine, without a result.
--
-- Parameters:
-- - `rid`: the routine, a number from [`define_c_proc`]
-- - `args`: the arguments, in a sequence. The default is none.
--
-- See [`c_func`] for the errors.

constant M_CALL_BACK = 52

--**
-- Makes an address that C can call, for a function or procedure of yours.
--
-- Parameters:
-- - `id`: the function or procedure: its name, or a number from [`routine_id`]
-- - `arg_types`: the [types](#types) of the arguments that C gives it, in order
-- - `return_type`: the type of the result that C expects. With 0, for `void`, `id` can be a
--   procedure. The default is `C_POINTER`.
--
-- Returns:
-- An **atom**, the address. Pass it to C as a `C_POINTER`.
--
-- Comments:
-- - Without `arg_types`, all arguments and the result are whole numbers of 8 bytes, and `id`
--   must be a function. That is enough for handles and integers, but not for a `float`, a `double`
--   or a struct.
-- - C may call it only from the thread in which your program runs. A call from another thread stops
--   the program with a message.
-- - The same function with the same types always gives the same address.
-- - `{'+', id}` is allowed for old programs, and is the same as `id`.
--
-- Example:
-- ```
-- include std/machine.e
-- atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})
--
-- -- void qsort(void *list, size_t count, size_t size,
-- --            int (*compare)(const void *, const void *));
-- constant qsort = define_c_proc(c, "qsort", {C_POINTER, C_SIZE_T, C_SIZE_T, C_POINTER})
--
-- function by_size(atom a, atom b)     -- two addresses of elements
--     return peek4s(a) - peek4s(b)
-- end function
--
-- atom list = allocate(3 * 4, 1)
-- poke4(list, {30, 10, 20})
-- c_proc(qsort, {list, 3, 4, call_back(by_size, {C_POINTER, C_POINTER}, C_INT)})
-- ? peek4s({list, 3})                  -- {10,20,30}
-- ```
--
-- See Also:
-- [When C calls you](../guides/c-libraries.md#when-c-calls-you)

public function call_back(object id, object arg_types = 0, atom return_type = C_POINTER)
	if sequence(arg_types) then
		return machine_func(M_CALL_BACK_TYPED, {id, arg_types, return_type})
	end if
	return machine_func(M_CALL_BACK, id)
end function

--****
-- ## Structs and memory
--
-- A struct is made with [`define_c_struct`]. Then it is a type like the others: for arguments,
-- results, [`sizeof`], [`peek_c`], [`poke_c`], and for a member of another struct. Its value is a
-- sequence of the values of its members. An array in it is a sequence too.
--
-- ```
-- atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})
--
-- -- typedef struct { int quot, rem; } div_t;
-- -- div_t div(int number, int divisor);
-- constant div_t = define_c_struct({{"quot", C_INT}, {"rem", C_INT}})
-- constant div = define_c_func(c, "div", {C_INT, C_INT}, div_t)
-- ? c_func(div, {17, 5})     -- {3,2}
-- ```

constant M_CALL_BACK_TYPED = 107,
		 M_DEFINE_C_STRUCT = 108,
		 M_C_TYPE_INFO     = 109,
		 M_PEEK_C          = 110,
		 M_POKE_C          = 111,
		 C_STRUCT_BASE     = #0A000000

-- member names and types of each struct type, by struct index
sequence struct_member_names = {}
sequence struct_member_types = {}
sequence struct_member_counts = {}

ifdef SAFE then
	procedure check_c_memory(atom addr, atom c_type, integer count, integer action)
		if not machine:safe_address(addr, count * eu:sizeof(c_type), action) then
			error:crash("BAD PEEK_C OR POKE_C ADDRESS!!!! %d (#%x)", {addr, addr})
		end if
	end procedure
end ifdef

--**
-- Describes a struct of C.
--
-- Parameters:
-- - `members`: its members, in order. Each is one of these:
--   - a type
--   - `{"name", type}`
--   - `{type, count}` for an array
--   - `{"name", type, count}` for an array with a name
--
-- Returns:
-- An **atom**, the new type.
--
-- Comments:
-- - The members are placed in memory as C does it on this system.
-- - With names, [`c_struct_get`], [`c_struct_set`] and [`c_struct_offset`] can find a member by its
--   name.
-- - A member cannot be a `C_STRING`. Use `C_POINTER` for a `char *`.
--
-- Example:
-- ```
-- -- typedef struct { float x, y; } Point;
-- -- typedef struct { Point corner; char name[8]; int count; } Shape;
-- constant Point = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}})
-- constant Shape = define_c_struct({{"corner", Point}, {"name", C_CHAR, 8}, {"count", C_INT}})
-- ? sizeof(Shape)     -- 20
-- ```
--
-- See Also:
-- [`peek_c`], [`poke_c`]

public function define_c_struct(sequence members)
	sequence names = repeat(0, length(members))
	sequence types = repeat(0, length(members))
	sequence counts = repeat(0, length(members))
	sequence spec = repeat(0, length(members))
	atom t
	for i = 1 to length(members) do
		object m = members[i]
		if atom(m) then
			types[i] = m
			spec[i] = m
		else
			if length(m) and sequence(m[1]) then
				names[i] = m[1]
				m = m[2 .. $]
			end if
			if length(m) = 1 then
				types[i] = m[1]
				spec[i] = m[1]
			elsif length(m) = 2 then
				types[i] = m[1]
				counts[i] = m[2]
				spec[i] = m
			else
				error:crash("define_c_struct: member %d should be a type, {type, count}, " &
					"{\"name\", type} or {\"name\", type, count}", i)
			end if
		end if
	end for
	t = machine_func(M_DEFINE_C_STRUCT, spec)
	struct_member_names = append(struct_member_names, names)
	struct_member_types = append(struct_member_types, types)
	struct_member_counts = append(struct_member_counts, counts)
	return t
end function

--**
-- Tells how a type is placed in memory.
--
-- Parameters:
-- - `c_type`: a [type](#types), or a struct from [`define_c_struct`]
--
-- Returns:
-- A **sequence**, `{size, alignment, offsets}`, all in bytes. The address of such a value must be a
-- multiple of the alignment. `offsets` tells where each member of a struct begins. It is `{}` for
-- any other type.
--
-- Example:
-- ```
-- constant Item = define_c_struct({C_CHAR, C_DOUBLE, {C_INT, 3}})
-- ? c_type_info(Item)         -- {32,8,{0,8,16}}
-- ? c_type_info(C_DOUBLE)     -- {8,8,{}}
-- ```

public function c_type_info(atom c_type)
	return machine_func(M_C_TYPE_INFO, c_type)
end function

--**
-- Reads a value from memory.
--
-- Parameters:
-- - `addr`: the address
-- - `c_type`: its [type](#types), a struct from [`define_c_struct`], or `{type, count}` for a list
--
-- Returns:
-- An **object**: a number, or a sequence for a struct or a list. For `C_STRING`, there is an address
-- in the memory, and you get the text at that address.
--
-- Example:
-- ```
-- include std/machine.e
--
-- atom a = allocate(3 * sizeof(C_DOUBLE), 1)
-- poke_c(a, {C_DOUBLE}, {1.5, 2, 4})
-- ? peek_c(a, C_DOUBLE)          -- 1.5
-- ? peek_c(a, {C_DOUBLE, 3})     -- {1.5,2,4}
-- ```
--
-- See Also:
-- [`poke_c`], [`c_struct_get`]

public function peek_c(atom addr, object c_type)
	ifdef SAFE then
		if atom(c_type) then
			check_c_memory(addr, c_type, 1, machine:A_READ)
		elsif length(c_type) = 2 then
			check_c_memory(addr, c_type[1], c_type[2], machine:A_READ)
		end if
	end ifdef
	return machine_func(M_PEEK_C, {addr, c_type})
end function

--**
-- Writes a value to memory.
--
-- Parameters:
-- - `addr`: the address
-- - `c_type`: its [type](#types), a struct from [`define_c_struct`], or `{type}` for a list
-- - `value`: a number, or a sequence for a struct or a list
--
-- Comments:
-- - For `C_STRING`, give an address, such as one from [`allocate_string`].
-- - With `{type, most}`, it is an error if the list has more than `most` elements. Use this if the
--   list comes from somewhere else, and there is room for only so many.
--
-- Example:
-- ```
-- include std/machine.e
--
-- constant Point = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}})
-- atom a = allocate(sizeof(Point), 1)
-- poke_c(a, Point, {1.5, -2})
-- ? peek_c(a, Point)     -- {1.5,-2}
-- ```
--
-- See Also:
-- [`peek_c`], [`c_struct_set`]

public procedure poke_c(atom addr, object c_type, object value)
	ifdef SAFE then
		if atom(c_type) then
			check_c_memory(addr, c_type, 1, machine:A_WRITE)
		elsif length(c_type) and sequence(value) then
			check_c_memory(addr, c_type[1], length(value), machine:A_WRITE)
		end if
	end ifdef
	machine_proc(M_POKE_C, {addr, c_type, value})
end procedure

function struct_index(atom struct_type)
	integer i = struct_type - C_STRUCT_BASE + 1
	if i < 1 or i > length(struct_member_types) then
		error:crash("not a struct type made by define_c_struct()")
	end if
	return i
end function

function member_number(integer si, object member)
	if sequence(member) then
		integer m = find(member, struct_member_names[si])
		if m = 0 then
			error:crash("the struct has no member named \"%s\"", {member})
		end if
		return m
	end if
	if member < 1 or member > length(struct_member_types[si]) then
		error:crash("the struct has no member %d", member)
	end if
	return member
end function

--**
-- Tells where a member of a struct begins.
--
-- Parameters:
-- - `struct_type`: a struct from [`define_c_struct`]
-- - `member`: the name of the member, or its number
--
-- Returns:
-- An **integer**, how many bytes after the beginning of the struct.
--
-- Example:
-- ```
-- constant Item = define_c_struct({{"kind", C_CHAR}, {"price", C_DOUBLE}})
-- ? c_struct_offset(Item, "price")     -- 8
-- ```

public function c_struct_offset(atom struct_type, object member)
	integer si = struct_index(struct_type)
	sequence info = c_type_info(struct_type)
	return info[3][member_number(si, member)]
end function

--**
-- Reads one member of a struct in memory.
--
-- Parameters:
-- - `addr`: the address of the struct
-- - `struct_type`: a struct from [`define_c_struct`]
-- - `member`: the name of the member, or its number
--
-- Returns:
-- An **object**, its value: a number, or a sequence if it is an array or a struct.
--
-- Example:
-- ```
-- include std/machine.e
--
-- constant Item = define_c_struct({{"kind", C_CHAR}, {"price", C_DOUBLE}})
-- atom a = allocate(sizeof(Item), 1)
-- poke_c(a, Item, {7, 9.95})
-- c_struct_set(a, Item, "price", 12.5)
-- ? c_struct_get(a, Item, "price")     -- 12.5
-- ? peek_c(a, Item)                    -- {7,12.5}
-- ```
--
-- See Also:
-- [`c_struct_set`], [`peek_c`]

public function c_struct_get(atom addr, atom struct_type, object member)
	integer si = struct_index(struct_type)
	integer m = member_number(si, member)
	atom t = struct_member_types[si][m]
	integer count = struct_member_counts[si][m]
	sequence info = c_type_info(struct_type)
	atom at = addr + info[3][m]
	if count = 0 then
		return peek_c(at, t)
	end if
	return peek_c(at, {t, count})
end function

--**
-- Changes one member of a struct in memory. See [`c_struct_get`].
--
-- Parameters:
-- - `addr`: the address of the struct
-- - `struct_type`: a struct from [`define_c_struct`]
-- - `member`: the name of the member, or its number
-- - `value`: the new value: a number, or a sequence if it is an array or a struct. With a sequence
--   that is shorter than the array, the rest of the array stays as it is.

public procedure c_struct_set(atom addr, atom struct_type, object member, object value)
	integer si = struct_index(struct_type)
	integer m = member_number(si, member)
	atom t = struct_member_types[si][m]
	integer count = struct_member_counts[si][m]
	sequence info = c_type_info(struct_type)
	atom at = addr + info[3][m]
	if count = 0 then
		poke_c(at, t, value)
		return
	end if
	if atom(value) or length(value) > count then
		error:crash("this array member holds %d elements", count)
	end if
	poke_c(at, {t, count}, value)
end procedure

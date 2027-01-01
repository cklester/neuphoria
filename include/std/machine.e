--****
-- # Memory and machine code
--
-- Neuphoria takes care of the memory for your variables. You need this file only to exchange
-- data with a C library, or to run machine code. [Using C libraries](../guides/c-libraries.md)
-- shows how that goes.
--
-- Get memory, write to it, read it, and free it:
--
-- ```
-- include std/machine.e
--
-- atom a = allocate(8)      -- the address of 8 bytes
-- poke4(a, {10, -1})        -- two numbers of 4 bytes
-- ? peek4s({a, 2})          -- {10,-1}
-- ? peek({a, 8})            -- {10,0,0,0,255,255,255,255}
-- free(a)
-- ```
--
-- There is a pair of routines for each size of number:
--
-- | Bytes | In C | Read | Read, never negative | Write |
-- | --- | --- | --- | --- | --- |
-- | 1 | `char` | [`peeks`] | [`peek`] | [`poke`] |
-- | 2 | `short` | [`peek2s`] | [`peek2u`] | [`poke2`] |
-- | 4 | `int` | [`peek4s`] | [`peek4u`] | [`poke4`] |
-- | 8 | `long long` | [`peek8s`] | [`peek8u`] | [`poke8`] |
-- | 4 on Windows, otherwise 8 | `long` | [`peek_longs`] | [`peek_longu`] | [`poke_long`] |
-- | 8 | any pointer | [`peek_pointer`] | | [`poke_pointer`] |
-- | any | a text, in UTF-8 | [`peek_string`] | | [`poke_string`], [`allocate_string`] |
-- | any | a text, in UTF-16 | [`peek_wstring`] | | [`poke_wstring`], [`allocate_wstring`] |
--
-- For a `float`, a `double`, a struct or a list of them, use [`peek_c`] and [`poke_c`].
--
-- **Take care.** If you use an address that is wrong, or memory that is too small or was freed,
-- the program stops with `A machine-level exception occurred`, just ends, or goes on with wrong
-- data. [Safe mode](#safe-mode) helps to find such mistakes.
--
-- Keep an address in an `atom`.

namespace machine

public include std/memconst.e

ifdef SAFE then
	--**
	-- @nodoc@
	public include std/safe.e as memory
elsedef
	--**
	-- @nodoc@
	public include std/memory.e as memory
end ifdef

include std/dll.e
include std/error.e
include std/types.e
include std/seqops.e

integer FREE_ARRAY_RID

-- the text as the numbers of UTF-16: a character above #FFFF is two of them
function to_utf16(sequence s)
	for i = length(s) to 1 by -1 do
		if s[i] > #FFFF then
			integer c = s[i] - #10000
			s = replace(s, {#D800 + floor(c / #400), #DC00 + and_bits(c, #3FF)}, i)
		end if
	end for
	return s
end function

--**
-- @nodoc@
public constant ADDRESS_LENGTH = sizeof( dll:C_POINTER )

ifdef not WINDOWS then

ifdef FREEBSD then
	constant MMAP_OFFSET_SIZE = dll:C_LONGLONG
elsedef
	constant MMAP_OFFSET_SIZE = dll:C_LONG
end ifdef

include std/dll.e
--**
-- @nodoc@
export constant
	--**
	-- @nodoc@
	STDLIB   = dll:open_dll({ "libc.so.7", "libc.so", "libc.dylib", "" }),
	--**
	-- @nodoc@
	MMAP     = dll:define_c_func( STDLIB, "mmap", 
				{dll:C_POINTER, dll:C_LONG, dll:C_INT, dll:C_INT, dll:C_INT, MMAP_OFFSET_SIZE}, 
				dll:C_POINTER ),
	--**
	-- @nodoc@
	MUNMAP   = dll:define_c_func( STDLIB, "munmap", {dll:C_POINTER, dll:C_LONG}, dll:C_INT ),
	--**
	-- @nodoc@
	MPROTECT = dll:define_c_func( STDLIB, "mprotect", {dll:C_POINTER, dll:C_LONG, dll:C_INT}, dll:C_INT),
	--**
	-- @nodoc@
	MAP_PRIVATE   = 2,
	$

    ifdef OSX or BSD then
        --**
        -- @nodoc@
        export constant MAP_ANONYMOUS = 0x1000
    elsedef
        export constant MAP_ANONYMOUS = 32
    end ifdef
    
    ifdef LINUX or FREEBSD or OSX then
		-- (void *)-1: a 64-bit pointer is signed
		ifdef BITS64 then
			export constant MAP_FAILED = -1
		elsedef
			export constant MAP_FAILED = power(2, 32) - 1
		end ifdef
    end ifdef

    ifdef OSX and ARM64 then
		-- Apple Silicon maps memory writable and executable at once only with
		-- MAP_JIT; the C side switches each thread between the two.
		constant MAP_JIT = #800
    end ifdef
end ifdef

--****
-- ## Safe mode
--
-- With the word `SAFE` defined, the routines of this file check every address before they use it.
-- The program is slower then, so use it only to find a mistake. Start the program with
-- `neu -D SAFE program.ex`, or put this at the top of its main file:
--
-- ```
-- with define SAFE
-- include std/machine.e
-- ```
--
-- The program stops with a message that says what is wrong, and where, if it:
--
-- - reads or writes just before or after the memory that it got
-- - writes to memory that is only for reading, or calls code in memory that is not for that
-- - frees memory twice, or frees an address that it did not get from [`allocate`] and the like
-- - has written outside its memory in another way, such as by a C routine. This is found after
--   the next call of a C routine, and when the memory is freed.
--
-- On Windows, other addresses are not checked, such as those in memory that was freed. Set
-- [`edges_only`](#edges_only) to 0 for that.

--****
-- ### check_calls
--
-- ```text
-- public integer check_calls
-- ```
--
-- With 1, the normal value, all memory is checked after each [`c_func`], [`c_proc`] and [`call`]
-- in safe mode. Set it to 0 if that takes too long.

--****
-- ### edges_only
--
-- ```text
-- public integer edges_only
-- ```
--
-- What safe mode does with an address that is not in memory that it knows:
--
-- - 1: nothing, unless it is within 40 bytes of such memory. This is the normal value on Windows,
--   where many programs use memory that belongs to the system.
-- - 0: it is an error. This is the normal value on other systems. Tell safe mode about memory that
--   you got from a C library with [`register_block`].

--****
-- ### check_all_blocks
--
-- ```text
-- public procedure check_all_blocks()
-- ```
--
-- In safe mode, checks whether something was written just before or after any of the memory that
-- the program got. If so, it shows the bytes there and stops the program. Otherwise, and without
-- safe mode, it does nothing.

--****
-- Elsewhere: procedure register_block(machine_addr block_addr, positive_int block_len, valid_memory_protection_constant memory_protection = PAGE_READ_WRITE)
-- Tells safe mode about memory that did not come from this file.
--
-- Parameters:
-- - `block_addr`: its address
-- - `block_len`: how many bytes it has
-- - `memory_protection`: what may be done with it, one of the
--   [names for the protection of memory](memconst.md#names-for-every-system)
--
-- Without safe mode this does nothing. With it, and with [`edges_only`](#edges_only) 0, the program
-- may use only memory from [`allocate`] and the like, and what you register.
--
-- Example:
-- ```
-- include std/dll.e
-- atom c = open_dll({"msvcrt.dll", "libc.so.6", "libSystem.dylib"})
-- constant malloc = define_c_func(c, "malloc", {C_SIZE_T}, C_POINTER)
--
-- atom a = c_func(malloc, {16})     -- memory from C
-- register_block(a, 16)
-- poke4(a, {1, 2, 3, 4})
-- ? peek4s({a, 4})                  -- {1,2,3,4}
-- unregister_block(a)
-- ```
--
-- See Also:
-- [`unregister_block`]

--****
-- Elsewhere: procedure unregister_block(machine_addr block_addr)
-- Tells safe mode that the program may no longer use this memory.
--
-- Parameters:
-- - `block_addr`: the address that was given to [`register_block`]
--
-- Without safe mode this does nothing.

--****
-- ## Memory that may be executed
--
-- The system does not run machine code that is in ordinary memory, because that is how many
-- attacks work. The program stops. So put machine code in memory from [`allocate_code`] or
-- [`allocate_protect`].
--
-- For an old program that puts machine code in memory from [`allocate`], define the word
-- `DATA_EXECUTE`: `neu -D DATA_EXECUTE program.ex`. Then all memory from [`allocate`] may be
-- executed. This also makes an attack easier, so it is better to change the program.

--****
-- ## Getting memory

--**
-- Gets memory.
--
-- Parameters:
-- - `n`: how many bytes, at least 1
-- - `cleanup`: 1 to free the memory when nothing uses the address any more. With 0, the default,
--   call [`free`] yourself.
--
-- Returns:
-- An **atom**, the address of the first byte. What is in the memory is not known.
--
-- Errors:
-- The program stops if there is not enough memory.
--
-- Comments:
-- - With `cleanup`, keep the address itself in a variable as long as the memory is used. It must
--   be an `atom` or an `object`: with an `integer` the memory is never freed. An address that you
--   computed from it, such as `a + 4`, does not count.
-- - All memory is given back to the system when the program ends.
-- - For a struct or a type of C, [`sizeof`] gives the number of bytes.
--
-- Example:
-- ```
-- include std/dll.e
--
-- atom a = allocate(100)
-- mem_set(a, 0, 100)
-- ? peek({a, 3})     -- {0,0,0}
-- free(a)
--
-- atom b = allocate(4 * sizeof(C_DOUBLE), 1)     -- freed automatically
-- ```
--
-- See Also:
-- [`free`], [`allocate_string`], [`allocate_code`]
public function allocate( memory:positive_int n, types:boolean cleanup = 0)
-- allocate memory block and add it to safe list
	atom iaddr --machine_addr iaddr
	atom eaddr	
	ifdef DATA_EXECUTE then
		-- high level call:  No need to add BORDER_SPACE*2 here.
		eaddr = machine:allocate_protect( n, 1, PAGE_READ_WRITE_EXECUTE )
	elsedef	
		iaddr = eu:machine_func( memconst:M_ALLOC, n + memory:BORDER_SPACE * 2)
		eaddr = memory:prepare_block( iaddr, n, PAGE_READ_WRITE )
	end ifdef
	if cleanup then
		eaddr = delete_routine( eaddr, memconst:FREE_RID )
	end if
	return eaddr
end function


--**
-- The same as [`allocate`], but the memory can never be executed, also with the word
-- `DATA_EXECUTE`.

public function allocate_data( memory:positive_int n, types:boolean cleanup = 0)
-- allocate memory block and add it to safe list
	memory:machine_addr a
	bordered_address sla
	a = eu:machine_func( memconst:M_ALLOC, n+BORDER_SPACE*2)
	sla = memory:prepare_block(a, n, PAGE_READ_WRITE )
	if cleanup then
		return delete_routine( sla, memconst:FREE_RID )
	else
		return sla
	end if
end function


--**
-- Writes a list of addresses to new memory, with a 0 after the last one. Many C routines want this.
--
-- Parameters:
-- - `pointers`: the addresses
-- - `cleanup`: 1 to free the list, and the memory at each address in it, when nothing uses the
--   address of the list any more. With 0, the default, call [`free_pointer_array`].
--
-- Returns:
-- An **atom**, the address of the list.
--
-- Example:
-- ```
-- atom list = allocate_pointer_array({allocate_string("one"), allocate_string("two")})
-- ? peek_string(peek_pointer(list + ADDRESS_LENGTH))     -- "two"
-- free_pointer_array(list)
-- ```
--
-- See Also:
-- [`allocate_string_pointer_array`]

public function allocate_pointer_array(sequence pointers, types:boolean cleanup = 0)

    atom pList
	integer len = length(pointers) * ADDRESS_LENGTH
	
    pList = allocate( (len + ADDRESS_LENGTH ) )
    poke_pointer(pList, pointers)
    poke_pointer(pList + len, 0)
	if cleanup then
		return delete_routine( pList, FREE_ARRAY_RID )
	end if
    return pList
end function

--**
-- Frees a list of addresses, and the memory at each address in it.
--
-- Parameters:
-- - `pointers_array`: the address of the list. It ends at the first 0.
--
-- Comments:
-- Use it for a list from [`allocate_pointer_array`] or [`allocate_string_pointer_array`], without
-- `cleanup`. With it, use [`delete`].

public procedure free_pointer_array(atom pointers_array)
	atom saved = pointers_array
	atom ptr

	while ptr with entry do
		memory:deallocate( ptr )
		pointers_array += ADDRESS_LENGTH
		
	entry
		ptr = peek_pointer(pointers_array)
	end while

	free(saved)
end procedure
FREE_ARRAY_RID = routine_id("free_pointer_array")

--**
-- Writes a list of texts to new memory, as C wants it for `char *list[]`: a list of addresses
-- with a 0 after the last one.
--
-- Parameters:
-- - `string_list`: the texts
-- - `cleanup`: 1 to free everything when nothing uses the address of the list any more. With 0,
--   the default, call [`free_pointer_array`].
--
-- Returns:
-- An **atom**, the address of the list.
--
-- Example:
-- ```
-- atom list = allocate_string_pointer_array({"One", "Two", "Three"})
-- ? peek_string(peek_pointer(list))     -- "One"
-- free_pointer_array(list)
-- ```

public function allocate_string_pointer_array(object string_list, types:boolean cleanup = 0)
	for i = 1 to length(string_list) do
		string_list[i] = allocate_string(string_list[i])
	end for

	if cleanup then
		return delete_routine( allocate_pointer_array(string_list), FREE_ARRAY_RID )
	else
		return allocate_pointer_array(string_list)
	end if
end function

--**
-- Writes a text to new memory, as C wants it: in UTF-8, with a 0 after the last byte.
--
-- Parameters:
-- - `s`: the text
-- - `cleanup`: 1 to free the memory when nothing uses the address any more. With 0, the default,
--   call [`free`].
--
-- Returns:
-- An **atom**, the address of the text.
--
-- Comments:
-- - For a C routine that only reads the text, this is not needed: give its argument the type
--   `C_STRING`, and pass the text itself. See [`define_c_func`].
-- - For bytes that are not a text, use [`allocate`] and [`poke`].
--
-- Example:
-- ```
-- atom title = allocate_string("Café")
-- ? peek_string(title)     -- "Café"
-- ? peek({title, 6})       -- {67,97,102,195,169,0}
-- free(title)
-- ```
--
-- See Also:
-- [`peek_string`], [`allocate_wstring`]

public function allocate_string(sequence s, types:boolean cleanup = 0 )
	atom mem
	
	s = seqops:text_to_bytes(s)
	mem = allocate( length(s) + 1) -- Thanks to Igor
	
	if mem then
		poke(mem, s)
		poke(mem+length(s), 0)  -- Thanks to Aku
		if cleanup then
			mem = delete_routine( mem, memconst:FREE_RID )
		end if
    end if

	return mem
end function

--**
-- Writes a text to new memory in UTF-16, with a 0 after it, as the routines of Windows that end
-- in `W` want it.
--
-- Parameters:
-- - `s`: the text
-- - `cleanup`: 1 to free the memory when nothing uses the address any more. With 0, the default,
--   call [`free`].
--
-- Returns:
-- An **atom**, the address of the text.
--
-- Example:
-- ```
-- atom title = allocate_wstring("Café")
-- ? peek_wstring(title)     -- "Café"
-- ? peek2u({title, 5})      -- {67,97,102,233,0}
-- free(title)
-- ```
--
-- See Also:
-- [`peek_wstring`], [`allocate_string`]
public function allocate_wstring(sequence s, types:boolean cleanup = 0 )
	atom mem

	s = to_utf16(s)
	mem = allocate( 2 * (length(s) + 1) )
	if mem then
		poke2(mem, s)
		poke2(mem + length(s)*2, 0)
		if cleanup then
			mem = delete_routine( mem, memconst:FREE_RID )
		end if
	end if
	
	return mem
end function


--****
-- ## Reading
--
-- All routines whose names start with `peek` work the same way, except those for a text. Give an
-- address for one number, or `{address, how many}` for a list:
--
-- ```
-- atom a = allocate(4, 1)
-- poke(a, {1, 2, 3, 4})
-- ? peek(a)          -- 1
-- ? peek(a + 1)      -- 2
-- ? peek({a, 4})     -- {1,2,3,4}
-- ```
--
-- One call for a list is much faster than a loop with a call for each number.


--****
-- Built-in: function peek(object addr_n_length)
-- Reads bytes, as numbers from 0 to 255.
--
-- Parameters:
-- - `addr_n_length`: an address, or `{address, how many}`
--
-- Returns:
-- An **integer**, or a **sequence** if you gave a number of bytes.
--
-- Example:
-- ```
-- atom a = allocate(3, 1)
-- poke(a, {10, 20, -1})
-- ? peek(a)          -- 10
-- ? peek({a, 3})     -- {10,20,255}
-- ```
--
-- See Also:
-- [`peeks`], [`poke`]

--****
-- Built-in: function peeks(object addr_n_length)
-- Reads bytes, as numbers from -128 to 127. See [`peek`].
--
-- Example:
-- ```
-- atom a = allocate(3, 1)
-- poke(a, {10, 20, -1})
-- ? peeks({a, 3})     -- {10,20,-1}
-- ```

--****
-- Built-in: function peek2s(object addr_n_length)
-- Reads numbers of 2 bytes, as numbers from -32768 to 32767.
--
-- Parameters:
-- - `addr_n_length`: an address, or `{address, how many}`. How many numbers, not bytes.
--
-- Returns:
-- An **integer**, or a **sequence**.
--
-- Example:
-- ```
-- atom a = allocate(4, 1)
-- poke2(a, {300, -1})
-- ? peek2s(a)          -- 300
-- ? peek2s(a + 2)      -- -1
-- ? peek2s({a, 2})     -- {300,-1}
-- ```
--
-- See Also:
-- [`peek2u`], [`poke2`]

--****
-- Built-in: function peek2u(object addr_n_length)
-- Reads numbers of 2 bytes, as numbers from 0 to 65535. See [`peek2s`].
--
-- Example:
-- ```
-- atom a = allocate(4, 1)
-- poke2(a, {300, -1})
-- ? peek2u({a, 2})     -- {300,65535}
-- ```

--****
-- Built-in: function peek4s(object addr_n_length)
-- Reads numbers of 4 bytes, as numbers from -2147483648 to 2147483647.
--
-- Parameters:
-- - `addr_n_length`: an address, or `{address, how many}`. How many numbers, not bytes.
--
-- Returns:
-- An **integer**, or a **sequence**.
--
-- Example:
-- ```
-- atom a = allocate(8, 1)
-- poke4(a, {1_000_000, -1})
-- ? peek4s(a)          -- 1000000
-- ? peek4s(a + 4)      -- -1
-- ? peek4s({a, 2})     -- {1000000,-1}
-- ```
--
-- See Also:
-- [`peek4u`], [`poke4`]

--****
-- Built-in: function peek8s(object addr_n_length)
-- Reads numbers of 8 bytes, which can be negative.
--
-- Parameters:
-- - `addr_n_length`: an address, or `{address, how many}`. How many numbers, not bytes.
--
-- Returns:
-- An **atom**, or a **sequence**. A number that is too large for an
-- [integer](../language/values.md) is rounded to about 15 digits.
--
-- Example:
-- ```
-- atom a = allocate(16, 1)
-- poke8(a, {5_000_000_000, -1})
-- ? peek8s({a, 2})     -- {5000000000,-1}
-- ```
--
-- See Also:
-- [`peek8u`], [`poke8`]

--****
-- Built-in: function peek_longs(object addr_n_length)
-- Reads numbers of the C type `long`, which can be negative. They have 4 bytes on Windows, and 8
-- on other systems.
--
-- Parameters:
-- - `addr_n_length`: an address, or `{address, how many}`. How many numbers, not bytes.
--
-- Returns:
-- An **atom**, or a **sequence**.
--
-- Example:
-- ```
-- include std/dll.e
--
-- atom a = allocate(2 * sizeof(C_LONG), 1)
-- poke_long(a, {100, -1})
-- ? peek_longs({a, 2})     -- {100,-1}
-- ```
--
-- See Also:
-- [`peek_longu`], [`poke_long`]

--****
-- Built-in: function peek4u(object addr_n_length)
-- Reads numbers of 4 bytes, as numbers from 0 to 4294967295. See [`peek4s`].
--
-- Example:
-- ```
-- atom a = allocate(8, 1)
-- poke4(a, {1_000_000, -1})
-- ? peek4u({a, 2})     -- {1000000,4294967295}
-- ```

--****
-- Built-in: function peek8u(object addr_n_length)
-- Reads numbers of 8 bytes, which are never negative. See [`peek8s`].

--****
-- Built-in: function peek_longu(object addr_n_length)
-- Reads numbers of the C type `unsigned long`, which are never negative. See [`peek_longs`].

--****
-- Built-in: function peek_string(atom addr)
-- Reads a text in UTF-8, up to the first 0.
--
-- Parameters:
-- - `addr`: the address of the text
--
-- Returns:
-- A **sequence**, the text.
--
-- Example:
-- ```
-- atom a = allocate_string("Café", 1)
-- ? peek_string(a)     -- "Café"
-- ```
--
-- See Also:
-- [`allocate_string`], [`peek_wstring`]

--****
-- Built-in: function peek_pointer(object addr_n_length)
-- Reads addresses, or handles.
--
-- Parameters:
-- - `addr_n_length`: an address, or `{address, how many}`
--
-- Returns:
-- An **integer**, or a **sequence**. A handle can be negative, see
-- [Pointers and handles](../guides/c-libraries.md#pointers-and-handles).
--
-- Errors:
-- It is an error if what is in the memory does not fit in an integer, because then it is not an
-- address. Use [`peek8s`] for other numbers.
--
-- Example:
-- ```
-- atom list = allocate_string_pointer_array({"One", "Two"}, 1)
-- sequence addresses = peek_pointer({list, 2})
-- ? peek_string(addresses[2])     -- "Two"
-- ```
--
-- See Also:
-- [`poke_pointer`], [`ADDRESS_LENGTH`](#address_length)


--**
-- Reads a text in UTF-16, up to the first 0.
--
-- Parameters:
-- - `addr`: the address of the text
--
-- Returns:
-- A **sequence**, the text.
--
-- See Also:
-- [`allocate_wstring`], [`peek_string`]

public function peek_wstring(atom addr)
	atom ptr = addr
	
	while peek2u(ptr) do
		ptr += 2
	end while
	
	sequence s = peek2u({addr, (ptr - addr) / 2})
	-- two numbers for a character above #FFFF become one
	for i = length(s) - 1 to 1 by -1 do
		if s[i] >= #D800 and s[i] <= #DBFF and s[i + 1] >= #DC00 and s[i + 1] <= #DFFF then
			s = replace(s, #10000 + (s[i] - #D800) * #400 + s[i + 1] - #DC00, i, i + 1)
		end if
	end for
	return s
end function

--****
-- ## Writing
--
-- All routines whose names start with `poke` work the same way, except those for a text. Give an
-- address, and a number or a list of numbers:
--
-- ```
-- atom a = allocate(8, 1)
-- poke2(a, 500)               -- one number, in 2 bytes
-- poke2(a + 2, {1, 2, 3})     -- three numbers, in 6 bytes
-- ```
--
-- - One call with a list is much faster than a loop.
-- - A number that is too large loses its high part, so `poke(a, 300)` writes 44. What comes after
--   the point is lost too.
-- - Negative numbers are fine. Whether they are negative again when you read them depends on the
--   routine: [`peeks`] gives -1 where [`peek`] gives 255.


--****
-- Built-in: procedure poke(atom addr, object x)
-- Writes bytes.
--
-- Parameters:
-- - `addr`: the address
-- - `x`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- atom a = allocate(4, 1)
-- poke(a, 97)
-- poke(a + 1, {98, 99, -1})
-- ? peek({a, 4})     -- {97,98,99,255}
-- ```
--
-- See Also:
-- [`peek`], [`poke_string`], [`mem_set`], [`mem_copy`]

--****
-- Built-in: procedure poke2(atom addr, object x)
-- Writes numbers of 2 bytes.
--
-- Parameters:
-- - `addr`: the address
-- - `x`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- atom a = allocate(6, 1)
-- poke2(a, {12345, 0xFF00, -1})
-- ? peek2u({a, 3})     -- {12345,65280,65535}
-- ```
--
-- See Also:
-- [`peek2s`], [`peek2u`]

--****
-- Built-in: procedure poke4(atom addr, object x)
-- Writes numbers of 4 bytes.
--
-- Parameters:
-- - `addr`: the address
-- - `x`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- atom a = allocate(12, 1)
-- poke4(a, {9_712_345, 0xFF00FF00, -1})
-- ? peek4s({a, 3})     -- {9712345,-16711936,-1}
-- ```
--
-- See Also:
-- [`peek4s`], [`peek4u`]

--****
-- Built-in: procedure poke8(atom addr, object x)
-- Writes numbers of 8 bytes.
--
-- Parameters:
-- - `addr`: the address
-- - `x`: a number, or a sequence of numbers
--
-- See Also:
-- [`peek8s`], [`peek8u`]

--****
-- Built-in: procedure poke_long(atom addr, object x)
-- Writes numbers of the C type `long` or `unsigned long`. They have 4 bytes on Windows, and 8 on
-- other systems.
--
-- Parameters:
-- - `addr`: the address
-- - `x`: a number, or a sequence of numbers
--
-- See Also:
-- [`peek_longs`], [`peek_longu`]

--****
-- Built-in: procedure poke_pointer(atom addr, object x)
-- Writes addresses, or handles.
--
-- Parameters:
-- - `addr`: the address to write to
-- - `x`: an address, or a sequence of addresses
--
-- Errors:
-- It is an error if a number does not fit in an integer, because then it has been rounded and is
-- not the address any more.
--
-- Example:
-- ```
-- atom text = allocate_string("Hello", 1)
-- atom a = allocate(ADDRESS_LENGTH, 1)
-- poke_pointer(a, text)
-- ? peek_string(peek_pointer(a))     -- "Hello"
-- ```
--
-- See Also:
-- [`peek_pointer`], [`allocate_pointer_array`]

--**
-- Writes a text to memory that you have already, in UTF-8, with a 0 after it.
--
-- Parameters:
-- - `buffaddr`: the address
-- - `buffsize`: how many bytes there are at that address. This includes the one for the 0.
-- - `s`: the text
--
-- Returns:
-- An **atom**, the address of the 0 after the text. It is 0 if nothing was written, because the
-- text does not fit or is not a text.
--
-- Example:
-- ```
-- atom a = allocate(20, 1)
-- ? poke_string(a, 20, "Café") - a                        -- 5
-- ? poke_string(a, 20, "This text is much too long")      -- 0
-- ? peek_string(a)                                        -- "Café"
-- ```
--
-- See Also:
-- [`allocate_string`], [`poke_wstring`]

public function poke_string(atom buffaddr, integer buffsize, sequence s)
	
	if buffaddr <= 0 then
		return 0
	end if
	
	if not types:all_characters(s) then
		return 0
	end if
	
	s = seqops:text_to_bytes(s)
	if buffsize <= length(s) then
		return 0
	end if

	poke(buffaddr, s)
	buffaddr += length(s)
	poke(buffaddr, 0)

	return buffaddr
end function

--**
-- Writes a text to memory that you have already, in UTF-16, with a 0 after it.
--
-- Parameters:
-- - `buffaddr`: the address
-- - `buffsize`: how many bytes, not characters, there are at that address. This includes the two
--   for the 0.
-- - `s`: the text
--
-- Returns:
-- An **atom**, the address of the 0 after the text. It is 0 if nothing was written, because the
-- text does not fit.
--
-- Example:
-- ```
-- atom a = allocate(20, 1)
-- ? poke_wstring(a, 20, "Café") - a     -- 8
-- ? peek_wstring(a)                     -- "Café"
-- ```
--
-- See Also:
-- [`allocate_wstring`], [`poke_string`]

public function poke_wstring(atom buffaddr, integer buffsize, sequence s)
	
	if buffaddr <= 0 then
		return 0
	end if
	
	s = to_utf16(s)
	if buffsize < 2 * length(s) + 2 then
		return 0
	end if

	poke2(buffaddr, s)
	buffaddr += 2 * length(s)
	poke2(buffaddr, 0)

	return buffaddr
end function

--****
-- ## Copying and filling

--****
-- Built-in: procedure mem_copy(atom destination, atom origin, integer len)
-- Copies bytes from one place in memory to another. The two may overlap.
--
-- Parameters:
-- - `destination`: the address to copy to
-- - `origin`: the address to copy from
-- - `len`: how many bytes
--
-- Example:
-- ```
-- atom a = allocate_string("Hello", 1)
-- atom b = allocate(6, 1)
-- mem_copy(b, a, 6)
-- ? peek_string(b)     -- "Hello"
-- ```

--****
-- Built-in: procedure mem_set(atom destination, integer byte_value, integer how_many))
-- Writes the same byte many times.
--
-- Parameters:
-- - `destination`: the address of the first one
-- - `byte_value`: the byte
-- - `how_many`: how many bytes
--
-- Example:
-- ```
-- atom a = allocate(5, 1)
-- mem_set(a, '*', 5)
-- ? peek({a, 5})     -- {42,42,42,42,42}
-- ```

--****
-- ## Machine code
--
-- Machine code is for one kind of processor only. `demo/callmach.ex` has examples with arguments
-- and results, for Windows and for Linux.

--****
-- Built-in: procedure call(atom addr)
-- Runs machine code that is in memory.
--
-- Parameters:
-- - `addr`: the address of the code
--
-- Comments:
-- - The code must be in memory from [`allocate_code`] or [`allocate_protect`].
-- - It must end with the instruction that returns, and leave the registers that a C routine may
--   not change as they were.
-- - For code with arguments or a result, use [`define_c_func`] and [`c_func`]. Any C library is
--   easier than machine code.
--
-- Example:
-- ```
-- ifdef X86_64 then
--     atom code = allocate_code({#C3})     -- ret: it only returns
--     call(code)
--     free_code(code, 1)
-- end ifdef
-- ```

integer page_size = 0
ifdef WINDOWS then

	atom oldprotptr = machine_func(M_ALLOC, ADDRESS_LENGTH)
	atom kernel_dll, VirtualAlloc_rid, VirtualProtect_rid, GetSystemInfo_rid

	kernel_dll = dll:open_dll( "kernel32.dll" )
	VirtualAlloc_rid = dll:define_c_func( kernel_dll, "VirtualAlloc", { dll:C_POINTER, dll:C_SIZE_T, dll:C_DWORD, dll:C_DWORD }, dll:C_POINTER )
	VirtualProtect_rid = dll:define_c_func( kernel_dll, "VirtualProtect", { dll:C_POINTER, dll:C_SIZE_T, dll:C_DWORD, dll:C_POINTER }, dll:C_BOOL )
	-- set exported
	memory:VirtualFree_rid = dll:define_c_func( kernel_dll, "VirtualFree", { dll:C_POINTER, dll:C_SIZE_T, dll:C_DWORD }, dll:C_BOOL )
	GetSystemInfo_rid = dll:define_c_proc( kernel_dll, "GetSystemInfo", { dll:C_POINTER } )
	if GetSystemInfo_rid != -1 then
		bordered_address system_info_ptr = allocate( 9 * ADDRESS_LENGTH )
		if system_info_ptr != 0 then
			c_proc( GetSystemInfo_rid, { system_info_ptr } )
			-- it comes after one DWORD
			page_size = peek4u( system_info_ptr + 4 )
			free( system_info_ptr )
		end if
	end if

elsifdef NETBSD then

	constant libc_h = open_dll("libc.so")
	constant getpagesize_rid = dll:define_c_func(libc_h, "sysconf", { dll:C_INT }, dll:C_LONG )
	if getpagesize_rid > -1 then
		page_size = c_func(getpagesize_rid, { 28 })
	end if

elsifdef UNIX then

	constant getpagesize_rid = dll:define_c_func( -1, "getpagesize", { }, dll:C_UINT )	 
	page_size = c_func( getpagesize_rid, {} )

end ifdef

--**
-- @nodoc@
public constant PAGE_SIZE = page_size


-- who added these?  Please document them.
-- there is no need to expose this to the user.
--**
-- @nodoc@
public type page_aligned_address( object a )
	if not atom(a) then
		return 0
	end if
	return remainder( a, PAGE_SIZE ) = 0
end type

--**
-- Puts machine code in new memory that may be executed.
--
-- Parameters:
-- - `data`: the code, a sequence of numbers
-- - `wordsize`: how many bytes each number has: 1, the default, 2, 4 or 8
--
-- Returns:
-- An **atom**, the address of the code, or 0 if it failed.
--
-- Comments:
-- It may not be possible to read or write this memory. Free it with [`free_code`], not with
-- [`free`].
--
-- See Also:
-- [`call`], [`define_c_func`], [`allocate_protect`]
public function allocate_code( object data, memconst:valid_wordsize wordsize = 1 )
	ifdef FREEBSD and BITS32 then
		return allocate_protect( data, wordsize, or_bits( PAGE_EXECUTE, PAGE_READONLY ) )
	elsedef
		return allocate_protect( data, wordsize, PAGE_EXECUTE )
	end ifdef

end function


procedure local_free_protected_memory( atom p, integer s)
	ifdef WINDOWS then
		c_func(VirtualFree_rid, { p, 0, MEM_RELEASE })
	elsifdef UNIX then
		c_func( MUNMAP, { p, s } )
	end ifdef
end procedure

--**
-- Gets memory, and sets what may be done with it.
--
-- Parameters:
-- - `data`: a sequence of numbers to put in it, or only how many numbers there must be room for
-- - `wordsize`: how many bytes each number has: 1, the default, 2, 4 or 8
-- - `protection`: one of the [names for the protection of memory](memconst.md#names-for-every-system)
--
-- Returns:
-- An **atom**, the address, or 0 if it failed.
--
-- Comments:
-- - The system can protect only whole pages, of [`PAGE_SIZE`](#page_size) bytes. Each call takes at
--   least one, so for data use [`allocate`].
-- - Free it with [`free_code`], not with [`free`].
--
-- Example:
-- ```
-- atom a = allocate_protect({1, 2, 3}, 1, PAGE_READ)
-- ? peek({a, 3})      -- {1,2,3}
-- free_code(a, 3)
-- ```
--
-- See Also:
-- [`allocate_code`]
public function allocate_protect( object data, memconst:valid_wordsize wordsize = 1, valid_memory_protection_constant protection )
	-- set the actual protection for the OS to /true_protection/ in all cases
	-- /protection/ is put into the checking system if it is there using SAFE
	
	atom iaddr = 0
	std_library_address eaddr	
	integer size
	valid_memory_protection_constant first_protection
	
	valid_memory_protection_constant true_protection = protection
		
	-- when SAFE is defined /true_protection/ always allows READ so that block edges can be 
	-- checked and WRITE so that we can add leader and trailer markers in this routine.
	-- when SAFE is not defined /true_protection/ is set to what is passed in without
	-- modification.
	ifdef SAFE then	
		if ( (not test_write(protection)) or (not test_read(protection) ) ) then
			if test_exec(protection) then
				true_protection = PAGE_READ_WRITE_EXECUTE
			else
				true_protection = PAGE_READ_WRITE
			end if
		end if
	end ifdef

	if atom(data) then
		size = data * wordsize
		first_protection = true_protection
	else
		size = length(data) * wordsize
		first_protection = PAGE_READ_WRITE
	end if
	ifdef OSX and ARM64 then
		-- MAP_JIT memory is mapped writable and executable from the start
		if true_protection = PAGE_READ_WRITE_EXECUTE then
			first_protection = true_protection
		end if
	end ifdef

	iaddr = local_allocate_protected_memory( size + memory:BORDER_SPACE * 2, first_protection )
	if iaddr = 0 then
		return 0
	end if
	
	-- eaddr is set here
	eaddr = memory:prepare_block( iaddr, size, protection )

	if eaddr = 0 then
		return eaddr
	end if
	
	if sequence( data ) then
		switch wordsize do
			case 1 then
				eu:poke( eaddr, data )
				
			case 2 then
				eu:poke2( eaddr, data )
				
			case 4 then
				eu:poke4( eaddr, data )
			
			case 8 then
				poke8( eaddr, data )
			
			case else
				error:crash("Parameter error: Wrong word size %d in allocate_protect().", wordsize)
				
		end switch
	end if
	ifdef SAFE then
		-- here we can take away write access
		-- from true_protection if protection doesn't have it.
		-- true_protection must have read access though.
		switch protection do
			case PAGE_EXECUTE then
				true_protection = PAGE_EXECUTE_READ
				
			case PAGE_EXECUTE_WRITECOPY  then
				true_protection = PAGE_EXECUTE_READWRITE
				
			case PAGE_WRITECOPY, PAGE_NOACCESS then				
				true_protection = PAGE_READONLY
				
			case else
				true_protection = protection					
		end switch
	end ifdef
	
	if local_change_protection_on_protected_memory( iaddr, size + memory:BORDER_SPACE * 2, true_protection ) = -1 then
		local_free_protected_memory( iaddr, size + memory:BORDER_SPACE * 2 )
		eaddr = 0
	end if
	
	return eaddr
end function


function local_allocate_protected_memory( integer s, integer first_protection )
	ifdef WINDOWS then     
		return eu:c_func(VirtualAlloc_rid, 
			{ 0, s, or_bits( MEM_RESERVE, MEM_COMMIT ), first_protection })
	elsifdef UNIX then
		atom flags = or_bits( MAP_ANONYMOUS, MAP_PRIVATE )
		ifdef OSX and ARM64 then
			if first_protection = PAGE_READ_WRITE_EXECUTE then
				flags = or_bits( flags, MAP_JIT )
			end if
		end ifdef
		atom ptr = c_func( MMAP, { 0, s, first_protection, flags, -1, 0 })
		-- please check the value for MAP_FAILED for other OSes above and here:
		ifdef LINUX or FREEBSD or OSX then
			if ptr = MAP_FAILED then
				return 0
			end if
		elsedef
			-- fail silently on other OSes...
		end ifdef
		integer fail = local_change_protection_on_protected_memory( ptr, s, first_protection )
		return ptr
	end ifdef
end function

-- return -1 for failure. 0 success  
function local_change_protection_on_protected_memory( atom p, integer s, integer new_protection )
	ifdef WINDOWS then
		if eu:c_func( VirtualProtect_rid, { p, s, new_protection , oldprotptr } ) = 0 then
			-- 0 indicates failure here
			return -1
		end if
		return 0
	elsifdef UNIX then
		integer fail = c_func( MPROTECT, { p, s, new_protection } )
		if fail then
				error:crash( "Could not change memory protection at 0x%x (%d bytes) to %d", { p, s, new_protection } )
		end if
		return fail
	end ifdef
end function

--****
-- ## Freeing memory


--**
-- Frees memory from [`allocate`], [`allocate_data`], [`allocate_string`] or [`allocate_wstring`].
--
-- Parameters:
-- - `addr`: the address, or a sequence of addresses. A 0 does nothing.
--
-- Comments:
-- - Do not use the memory afterwards, and do not free it twice. [Safe mode](#safe-mode) finds both.
-- - Do not free memory that you got with `cleanup`. To free that early, use [`delete`].
-- - For memory from [`allocate_code`] and [`allocate_protect`], use [`free_code`]. For memory from
--   a C library, use the routine that the library has for it.

public procedure free(object addr)
	if types:number_array (addr) then
		if types:ascii_string(addr) then
			error:crash("free(\"%s\") is not a valid address", {addr})
		end if
		
		for i = 1 to length(addr) do
			memory:deallocate( addr[i] )
		end for
		return
	elsif sequence(addr) then
		error:crash("free() called with nested sequence")
	end if
	
	if addr = 0 then
		-- Special case, a zero address is assumed to be an uninitialized pointer,
		-- so it is ignored.
		return
	end if

	memory:deallocate( addr )
end procedure
memconst:FREE_RID = routine_id("free")


--****
-- Elsewhere: procedure free_code(atom addr, integer size, valid_wordsize wordsize = 1)
-- Frees memory from [`allocate_code`] or [`allocate_protect`].
--
-- Parameters:
-- - `addr`: the address
-- - `size`: how many numbers are in it: the length of the sequence
-- - `wordsize`: how many bytes each number has, the same as when you got the memory


--****
-- ## Cleaning up automatically
--
-- A value can have a procedure that runs when nothing uses the value any more, such as when the
-- variables with it get another value, or the routine ends. Use it to free or close what the value
-- stands for.
--
-- To run code at the end of a block instead, see
-- [`finally`](../language/errors.md).

--****
-- Built-in: function delete_routine( object x, integer rid )
-- Gives a value a procedure that cleans up after it.
--
-- Parameters:
-- - `x`: the value
-- - `rid`: the procedure: its name, or a number from [`routine_id`]. It gets the value as its only
--   argument.
--
-- Returns:
-- An **object**, the same value, with the procedure.
--
-- Comments:
-- - Use what it returns, not `x` itself.
-- - The procedure runs when nothing uses the value any more, when you call [`delete`], and at the
--   latest when the program ends.
-- - Keep a number in an `atom` or an `object`. An `integer` variable loses the procedure, which
--   then never runs.
-- - It belongs to this value. What you compute from it, such as `x + 1`, does not have it.
-- - A value can have more than one. The last one that was added runs first.
--
-- Example:
-- ```
-- procedure gone(object x)
--     printf(1, "%v is gone\n", {x})
-- end procedure
--
-- atom a = delete_routine(7, gone)
-- atom b = a
-- a = 0     -- nothing happens: b has the value too
-- b = 0     -- now it says: 7 is gone
-- ```
--
-- See Also:
-- [`delete`], [`allocate`]

--****
-- Built-in: procedure delete( object x )
-- Runs the procedures that [`delete_routine`] gave to a value, now.
--
-- Parameters:
-- - `x`: the value. If it has no such procedure, nothing happens.
--
-- Comments:
-- The value itself does not change, and it has no procedure any more. After this for an address
-- from [`allocate`] with `cleanup`, the memory is freed, so do not use it.

--****
-- ## Types and constants

--**
-- An address from this file, or 0.
--
-- Without [safe mode](#safe-mode) any atom is one. With it, only an address that one of the
-- routines here returned, and that is not freed yet.
public type std_library_address( object addr ) 
	ifdef not SAFE then
		return atom(addr)
	elsedef
		if not atom(addr) then
			return 0
		end if
		return (addr = 0) or bordered_address(addr)
	end ifdef
end type

--****
-- Elsewhere: type valid_memory_protection_constant(object a)
-- One of the [names for the protection of memory](memconst.md).


                                  
--****
-- Elsewhere: type machine_addr(object a)
-- An address: a whole number larger than 0, and not larger than an address can be.


--****
-- Elsewhere: function safe_address(machine_addr start, natural len, positive_int action)
-- Tells whether a part of the memory may be used. This is for [safe mode](#safe-mode) only.
--
-- Parameters:
-- - `start`: the address of the first byte
-- - `len`: how many bytes
-- - `action`: what you want to do: `A_READ`, `A_WRITE` or `A_EXECUTE`
--
-- Returns:
-- An **integer**, 1 if it may be used, or 0. Without safe mode it is always 1.

--****
-- ### ADDRESS_LENGTH
--
-- ```text
-- public constant ADDRESS_LENGTH
-- ```
--
-- How many bytes an address takes in memory: 8.


--****
-- ### PAGE_SIZE
--
-- ```text
-- public constant PAGE_SIZE
-- ```
--
-- How many bytes a page of memory has, which is the smallest part that the system can protect:
-- 4096 on most computers, and 16384 on a Mac with Apple's own processor.


--****
-- ## Calling a routine by its name
--
-- Mostly you do not need these. A function is a value: put its name without parentheses in a
-- variable, and call the variable. See [Functions as values](../guides/functions-as-values.md).

--****
-- Built-in: function routine_id(sequence routine_name)
-- Finds a function or procedure by a name that the program has as text.
--
-- Parameters:
-- - `routine_name`: the name
--
-- Returns:
-- An **integer**, a number that [`call_func`], [`call_proc`] and others take, or -1 if there is no
-- such routine.
--
-- Comments:
-- - The routine must be one that could be called at that place, and it must come earlier in the
--   file. Built-in routines cannot be found.
-- - Use this for a name from a file, or one that somebody typed. Otherwise write the name of the
--   function itself: then a wrong name is found before the program starts.
--
-- Example:
-- ```
-- function do_north()
--     return "You go north"
-- end function
--
-- function do_look()
--     return "It is dark"
-- end function
--
-- sequence command = "look"     -- what the player typed
-- integer id = routine_id("do_" & command)
-- if id = -1 then
--     puts(1, "I do not know how to do that\n")
-- else
--     puts(1, call_func(id) & "\n")
-- end if
-- ```

--****
-- Built-in: function call_func(routine id, sequence args={})
-- Calls a function, with its arguments in a sequence.
--
-- Parameters:
-- - `id`: the function: its name, a variable with a function in it, or a number from [`routine_id`]
-- - `args`: the arguments. The default is none.
--
-- Returns:
-- An **object**, what the function returns.
--
-- Comments:
-- - If you know how many arguments there are, `f(a, b)` is shorter and faster, with the function in
--   the variable `f`.
-- - Give all arguments. Default values are not used.
--
-- Example:
-- ```
-- function volume(atom width, atom height, atom depth)
--     return width * height * depth
-- end function
--
-- sequence box = {5, 4, 2}
-- ? call_func(volume, box)     -- 40
-- ```
--
-- See Also:
-- [`call_proc`], [`routine_id`]

--****
-- Built-in: procedure call_proc(routine id, sequence args={})
-- Calls a procedure, with its arguments in a sequence. See [`call_func`].
--
-- Parameters:
-- - `id`: the procedure: its name, a variable with a procedure in it, or a number from
--   [`routine_id`]
-- - `args`: the arguments. The default is none.
--
-- Example:
-- ```
-- procedure show(sequence name, integer age)
--     printf(1, "%s is %d\n", {name, age})
-- end procedure
--
-- call_proc(show, {"Ann", 31})     -- it prints: Ann is 31
-- ```

--****
-- ## Inside Neuphoria
--
-- The library uses these two to ask the interpreter for something. Your program does not need
-- them: use the routines of the library. A wrong call can end the program.

--****
-- Built-in: function machine_func(integer machine_id, object args={})
-- Asks the interpreter for something that has a result.
--
-- Parameters:
-- - `machine_id`: the number of the request
-- - `args`: what the request needs
--
-- Returns:
-- An **object**, the result.

--****
-- Built-in: procedure machine_proc(integer machine_id, object args={})
-- Asks the interpreter for something that has no result. See [`machine_func`].


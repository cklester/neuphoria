--****
-- # Names for the protection of memory
--
-- These say what may be done with memory from [`allocate_protect`]. `std/machine.e` includes this
-- file, so your program does not need to.
namespace memconst

--****
-- ## The names of Windows
--
-- These are the names that Microsoft uses. They exist on all systems, and do the same there, but
-- their numbers are different. The names in [the next part](#names-for-every-system) say more
-- clearly what they are for.

ifdef WINDOWS then
public constant
	--** Nothing may be done with it
	PAGE_NOACCESS = #01,
	--** Read
	PAGE_READONLY = #02,
	--** Read and write
	PAGE_READWRITE = #04,
	--** Read, and write to a copy
	PAGE_WRITECOPY = #08,
	--** Execute
	PAGE_EXECUTE = #10,
	--** Read and execute
	PAGE_EXECUTE_READ = #20,
	--** Read, write and execute
	PAGE_EXECUTE_READWRITE = #40,
	--** Read, execute, and write to a copy
	PAGE_EXECUTE_WRITECOPY = #80,
	$

elsedef
                                                                                 
	constant
		PROT_EXEC = 4,
		PROT_READ = 1,
		PROT_WRITE = 2,
		PROT_NONE = 0

	public constant PAGE_EXECUTE = PROT_EXEC,
		PAGE_EXECUTE_READ = or_bits( PROT_READ, PROT_EXEC ),
		PAGE_EXECUTE_READWRITE = or_bits( PROT_READ, or_bits( PROT_EXEC, PROT_WRITE ) ),
		PAGE_EXECUTE_WRITECOPY = or_bits( PROT_READ, or_bits( PROT_EXEC, PROT_WRITE ) ),
		PAGE_WRITECOPY = or_bits( PROT_READ, PROT_WRITE ),
		PAGE_READWRITE = or_bits( PROT_READ, PROT_WRITE ),
		PAGE_READONLY = PROT_READ,
		PAGE_NOACCESS = PROT_NONE

end ifdef

--****
-- ## Names for every system
--
-- "Write to a copy" is for memory that more than one program uses: when your program writes to it,
-- it gets its own copy. On Windows, [`allocate_protect`] cannot do this, and returns 0. On other
-- systems it is the same as to write.

public constant
	--** Nothing may be done with it
	PAGE_NONE = PAGE_NOACCESS,
	--** Read
	PAGE_READ = PAGE_READONLY,
	--** Read and write
	PAGE_READ_WRITE = PAGE_READWRITE,
	--** Read, and write to a copy
	PAGE_WRITE_COPY = PAGE_WRITECOPY,
	--** Read and execute
	PAGE_READ_EXECUTE = PAGE_EXECUTE_READ,
	--** Read, write and execute
	PAGE_READ_WRITE_EXECUTE = PAGE_EXECUTE_READWRITE,
	--** Read, execute, and write to a copy
	PAGE_WRITE_EXECUTE_COPY = PAGE_EXECUTE_WRITECOPY,
	$

--**
-- @nodoc@
export constant MEMORY_PROTECTION = {
	PAGE_EXECUTE,
	PAGE_EXECUTE_READ,
	PAGE_EXECUTE_READWRITE,
	PAGE_EXECUTE_WRITECOPY,
	PAGE_WRITECOPY,
	PAGE_READWRITE,
	PAGE_READONLY,
	PAGE_NOACCESS
}

--**
-- @nodoc@
public type valid_memory_protection_constant( object x )
	return find( x, MEMORY_PROTECTION )
end type

--**
-- @nodoc@
export function test_read( valid_memory_protection_constant protection )
	-- does this protection allow for reading?
	ifdef UNIX then
		-- take advantage of the use of bit fields in UNIX for protections
		return and_bits(PROT_READ,protection) != 0
	elsedef
		return find( protection, { PAGE_EXECUTE_READ, PAGE_EXECUTE_READWRITE,  
				PAGE_READWRITE,	PAGE_READONLY } )
	end ifdef			
end function

--**
-- @nodoc@
export function test_write( valid_memory_protection_constant protection )
	-- does this protection allow for writing?
	ifdef UNIX then
		-- take advantage of the use of bit fields in UNIX for protections
		return and_bits(PROT_WRITE,protection) != 0
	elsedef
		return find( protection, { PAGE_EXECUTE_READWRITE,
				PAGE_EXECUTE_WRITECOPY,
			PAGE_WRITECOPY,
		PAGE_READWRITE})
	end ifdef
end function

--**
-- @nodoc@
export function test_exec( valid_memory_protection_constant protection )
	-- does this protection allow for executing?
	ifdef UNIX then
		-- take advantage of the use of bit fields in UNIX for protections
		return and_bits(PROT_EXEC,protection) != 0
	elsedef
		return find(protection,{PAGE_EXECUTE,
			PAGE_EXECUTE_READ,
			PAGE_EXECUTE_READWRITE,
			PAGE_EXECUTE_WRITECOPY})
	end ifdef
end function

--**
-- @nodoc@
export type valid_wordsize( object i )
	return find(i, {1,2,4,8})
end type

--**
-- @nodoc@
-- Windows constants
export constant MEM_COMMIT = #1000,
		MEM_RESERVE = #2000,
		MEM_RESET = #80000,
		MEM_RELEASE = #8000

--**
-- @nodoc@
export integer FREE_RID		

--**
-- @nodoc@
public enum A_READ = 1, A_WRITE = 2, A_EXECUTE = 3

--**
-- @nodoc@
export constant
        M_ALLOC = 16,
        M_FREE = 17

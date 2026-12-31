--****
-- == Dynamic Linking to External Code
--
-- <<LEVELTOC level=2 depth=4>>
--

namespace dll

include std/error.e
include std/machine.e
include std/types.e

--****
-- === C Type Constants
-- These C type constants are used when defining external C functions in a shared
-- library file.
--
-- Example 1:
--   See [[:define_c_proc]]
--
-- See Also:
--   [[:define_c_proc]], [[:define_c_func]], [[:define_c_var]]

with define NO_CHANDLE

public constant
	--** char  8-bits
	C_CHAR    = #01000001,
	--** byte  8-bits
	C_BYTE    = #01000001,
	--** unsigned char 8-bits
	C_UCHAR   = #02000001,
	--** ubyte 8-bits
	C_UBYTE   = #02000001,
	--** short 16-bits
	C_SHORT   = #01000002,
	--** word 16-bits
	C_WORD   = #01000002,
	--** unsigned short 16-bits
	C_USHORT  = #02000002,
	--** int 32-bits
	C_INT     = #01000004,
	--** bool 32-bits
	C_BOOL    = C_INT,
	--** unsigned int 32-bits
	C_UINT    = #02000004,
	--** long 32-bits except on 64-bit //Unix//, where it is 64-bits
	C_LONG    = #01000008,
	--** unsigned long 32-bits except on 64-bit //Unix//, where it is 64-bits
	C_ULONG   = #02000008,
	--** a pointer, an address or a handle. On a 64-bit system it is a signed
	-- number, so a handle that is all ones, such as INVALID_HANDLE_VALUE of
	-- //Windows//, is -1. It always is an integer, never rounded.
	C_POINTER = #03000001,
	--** longlong 64-bits
	C_LONGLONG  = #03000002,
	--** unsigned longlong 64-bits
	C_ULONGLONG  = #03000010,
	--** not a type: marks where a variadic C function's variable arguments
	-- start, in the argument list given to [[:define_c_func]] or [[:define_c_proc]]
	C_VARARGS = #04000000,
	$
ifdef BITS32 then
public constant
	--** signed integer sizeof pointer
	C_LONG_PTR = C_LONG,
	--** size_t: the size of a pointer
	C_SIZE_T  = C_ULONG,
	--** ptrdiff_t, ssize_t, intptr_t: a signed integer the size of a pointer
	C_SSIZE_T = C_LONG,
	--** uintptr_t: an unsigned integer the size of a pointer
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
	--** intptr_t: a signed integer the size of a pointer
	C_INTPTR = C_SSIZE_T,
	--** int8_t
	C_INT8   = C_CHAR,
	--** uint8_t
	C_UINT8  = C_UCHAR,
	--** int16_t
	C_INT16  = C_SHORT,
	--** uint16_t
	C_UINT16 = C_USHORT,
	--** int32_t
	C_INT32  = C_INT,
	--** uint32_t
	C_UINT32 = C_UINT,
	--** int64_t
	C_INT64  = C_LONGLONG,
	--** uint64_t
	C_UINT64 = C_ULONGLONG,
	--** C99 ##bool## (##_Bool##), one byte. (##C_BOOL## is the 32-bit
	-- //Windows// ##BOOL##.) Needs Neuphoria's libffi FFI (64-bit targets).
	C_BOOL8  = #05000001,
	--** ##char *## for text. An argument may be a sequence, which is passed
	-- as a temporary null-terminated copy for the length of the call, or an
	-- address. A result is returned as a sequence (or 0 for ##NULL##); use
	-- ##C_POINTER## instead when the caller must free the string. Needs
	-- Neuphoria's libffi FFI (64-bit targets).
	C_STRING = #05000002,
	$
public constant
	--** dword 32-bits
	C_DWORD   = C_UINT,
	--** float 32-bits
	C_FLOAT   = #03000004,
	--** double 64-bits
	C_DOUBLE  = #03000008,
	--** dwordlong 64-bits
	C_DWORDLONG  = C_LONGLONG,
	$
	
--****
-- Signature:
-- <built-in> function sizeof( atom data_type )
--
-- Parameters:
--# ##data_type## A C data type constant
--
-- Description:
-- Returns the size, in bytes of the specified data type.

--****
-- === Constants

--**
-- C's NULL pointer

public constant NULL = 0

constant M_OPEN_DLL  = 50,
		 M_DEFINE_C  = 51,
		 M_DEFINE_VAR = 56

--****
-- === Routines
--

--**
-- opens a //Windows// dynamic link library (##.dll##) file, or a //Unix// shared library
-- (##.so##) file. 
--
-- Parameters:
--   # ##file_name## : a sequence, the name of the shared library to open or a sequence of filename's
--     to try to open.
--
-- Returns:
--   An **atom**, actually a 32-bit address. 0 is returned if the ##.dll## can not be found.
--
-- Errors:
--   The length of ##file_name## (or any filename contained therein) should not exceed
--   1_024 characters.
--
-- Comments:
--   ##file_name## can be a relative or an absolute file name. A name without a folder is
--   looked for in these places, in this order:
--   # the C libraries of the project's packages, in ##neu_packages/.libraries##, if the
--     interpreter runs a program that belongs to a project (see [[:include statement]])
--   # the folder of the program file: the one that the translator made, or the interpreter
--   # where the system looks for libraries
--
--   ##file_name## can be a list of file names to try. On different Linux platforms especially,
--   the filename will not always be the same. For instance, you may wish to try opening
--   ##libmylib.so, libmylib.so.1, libmylib.so.1.0, libmylib.so.1.0.0.## If given a sequence of
--   file names to try, the first successful library loaded will be returned. If no library
--   could be loaded then zero will be returned after exhausting the entire list of file names.
--
--   The value returned by ##open_dll## can be passed to ##define_c_proc##, ##define_c_func##,
--   or ##define_c_var##.
-- 
--   You can open the same ##.dll## or ##.so## file multiple times. No extra memory is used and you will
--   get the same number returned each time.
-- 
--   Euphoria will close the ##.dll## or ##.so## for you automatically at the end of execution.
--
-- Example 1:
-- <eucode>
-- atom user32
-- user32 = open_dll("user32.dll")
-- if user32 = 0 then
--    puts(1, "Couldn't open user32.dll!\n")
-- end if
-- </eucode>
--
-- Example 2:
-- <eucode>
-- atom mysql_lib
-- mysql_lib = open_dll({"libmysqlclient.so", "libmysqlclient.so.15", 
--                      "libmysqlclient.so.15.0"})
-- if mysql_lib = 0 then
--   puts(1, "Couldn't find the mysql client library\n")
-- end if
-- </eucode>
--
-- See Also:
--     [[:define_c_func]], [[:define_c_proc]], [[:define_c_var]], [[:c_func]], [[:c_proc]]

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
-- gets the address of a symbol in a shared library or in RAM.
--
-- Parameters:
--   # ##lib## : an atom, the address of a //Unix// ##.so## or //Windows// ##.dll##, as returned by ##open_dll##.
--   # ##variable_name## : a sequence, the name of a public C variable defined within the library.
--
-- Returns:
--   An **atom**, the memory address of ##variable_name##.
--
-- Comments:
--   Once you have the address of a C variable, and you know its type, you can use ##peek##
--   and ##poke## to read or write the value of the variable. You can in the same way obtain 
--   the address of a C function and pass it to any external routine that requires a callback address.
--
-- Example 1:
-- see ##.../euphoria/demo/linux/mylib.ex##
--
-- See Also:
--     [[:c_proc]], [[:define_c_func]], [[:c_func]], [[:open_dll]]

public function define_c_var(atom lib, sequence variable_name)
	return machine_func(M_DEFINE_VAR, {lib, variable_name})
end function

--**
-- defines the characteristics of either a C function, or a machine-code routine that you
-- wish to call as a procedure from your Euphoria program. 
--
-- Parameters:
-- 		# ##lib## : an object, either an entry point returned as an atom by [[:open_dll]], or ##""## to denote a routine the RAM address is known.
-- 		# ##routine_name## : an object, either the name of a procedure in a shared object or the machine address of the procedure.
-- 		# ##argtypes## : a sequence of type constants.
--
-- Returns:
-- 		A small **integer**, known as a routine id, will be returned.
--
-- Errors:
-- The length of ##name## should not exceed 1_024 characters.
--
-- Comments:
-- 		Use the returned routine id as the first argument to [[:c_proc]] when
-- you wish to call the routine from Euphoria.
--
-- 	A returned value of ##-1## indicates that the procedure could not be found or linked to.
--
-- On //Windows// you can add
-- a ##'+'## character as a prefix to the procedure name. This tells Euphoria that the function
-- uses the cdecl calling convention. By default, Euphoria assumes that C routines accept 
-- the stdcall convention.
--
-- When defining a machine code routine, ##lib## must be the empty sequence, ##""## or ##{}##, and ##routine_name##
-- indicates the address of the machine code routine. You can poke the bytes of machine code
-- into a block of memory reserved using ##allocate##. On //Windows// the machine code routine is
-- normally expected to follow the stdcall calling convention, but if you wish to use the
-- cdecl convention instead you can code ##{'+', address}## instead of address.
--
-- ##argtypes## is made of type constants, which describe the C types of arguments to the procedure. They may be used to define machine code parameters as well.
--
-- The C function that you define could be one created by the Euphoria To C Translator, in
-- which case you can pass Euphoria data to it, and receive Euphoria data back. A list of 
-- Euphoria types is shown above.
--
--     You can pass any C integer type or pointer type. You can also pass a Euphoria atom as
--     a C double or float.
--
--     Parameter types which use 4 bytes or less are all passed the same way, so it is not 
--     necessary to be exact.
--
--     Currently, there is no way to pass a C structure by value. You can only pass a pointer
-- to a structure. However, you can pass a 64 bit integer by pretending to pass two C_LONG instead. 
-- When calling the routine, pass low doubleword first, then high doubleword.
--
--     The C function can return a value but it will be ignored. If you want to use the value
--     returned by the C function, you must instead define it with [[:define_c_func]] and call it
--     with [[:c_func]].
--
-- Example 1:
-- <eucode>
-- atom user32
-- integer ShowWindow
-- 
-- -- open user32.dll - it contains the ShowWindow C function
-- user32 = open_dll("user32.dll")
-- 
-- -- It has 2 parameters that are both C int.
-- ShowWindow = define_c_proc(user32, "ShowWindow", {C_INT, C_INT})
-- -- If ShowWindow used the cdecl convention, 
-- -- we would have coded "+ShowWindow" here
-- 
-- if ShowWindow = -1 then
--     puts(1, "ShowWindow not found!\n")
-- end if
-- </eucode>
--
-- See Also:
--     [[:c_proc]], [[:define_c_func]], [[:c_func]], [[:open_dll]]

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
-- defines the characteristics of either a C function, or a machine-code routine that returns 
-- a value. 
--
-- Parameters:
-- 		# ##lib## : an object, either an entry point returned as an atom by [[:open_dll]], or ##""## to denote a routine the RAM address is known.
-- 		# ##routine_name## : an object, either the name of a procedure in a shared object or the machine address of the procedure.
-- 		# ##argtypes## : a sequence of type constants.
-- 		# ##return_type## : an atom, indicating what type the function will return.
--
-- Returns:
-- 		A small **integer**, known as a routine id, will be returned.
--
-- Errors:
-- The length of ##name## should not exceed 1_024 characters.
--
-- Comments:
-- 		Use the returned routine id as the first argument to [[:c_proc]] when
-- you wish to call the routine from Euphoria.
--
-- 	A returned value of ##-1## indicates that the procedure could not be found or linked to.
--
-- On //Windows// you can add a
-- ##'+'## character as a prefix to the function name. This indicates to Euphoria that the 
-- function uses the cdecl calling convention. By default, Euphoria assumes that C routines
-- accept the stdcall convention.
-- 
-- When defining a machine code routine, ##x1## must be the empty sequence ( ##""## or ##{}##), and ##x2##
-- indicates the address of the machine code routine. You can poke the bytes of machine code
-- into a block of memory reserved using ##allocate##. On //Windows// the machine code routine is
-- normally expected to follow the stdcall calling convention, but if you wish to use the
-- cdecl convention instead, you can code ##{'+', address}## instead of address for ##x2##.
--
-- You can pass or return any C integer type or pointer type. You can also pass a Euphoria 
-- atom as a C double or float, and get a C double or float returned to you as a Euphoria atom.
--
-- Parameter types which use 4 bytes or less are all passed the same way, so it is not 
-- necessary to be exact when choosing a 4-byte parameter type. However the distinction 
-- between signed and unsigned may be important when you specify the return type of a function.
-- 
-- Currently, there is no way to pass a C structure by value or get a C structure as a return
-- result. You can only pass a pointer to a structure and get a pointer to a structure as a 
-- result. However, you can pass a 64 bit integer as two ##C_LONG## instead. On calling the routine, pass low doubleword first, then high doubleword.
--
-- If the C function is variadic (it is declared with ##...##, like ##printf##), put
-- ##C_VARARGS## in ##argtypes## where the variable arguments start, followed by the
-- types of the arguments you will pass there. ##C_VARARGS## is a marker, not an
-- argument, so ##c_func## takes one argument fewer than ##argtypes## has entries.
-- Some calling conventions pass variable arguments differently from fixed ones
-- (64-bit ARM on //macOS// passes them all on the stack), and a ##C_FLOAT## passed
-- there is promoted to a double, as C does.
-- <eucode>
-- -- int snprintf(char *s, size_t n, const char *format, ...)
-- snprintf = define_c_func(libc, "snprintf",
--                          {C_POINTER, C_SIZE_T, C_POINTER, C_VARARGS, C_DOUBLE}, C_INT)
-- </eucode>
--
-- If the C function takes an array, put its element type in braces: ##{C_DOUBLE}## is a
-- list of ##double##, for a ##const double *## parameter. The argument is then a sequence,
-- or the address of an array in memory (##0## for ##NULL##). The elements can be numbers of
-- any type, or structs (see [[:define_c_struct]]). C does not get the length of the list, so
-- most such functions have a parameter for it. (Needs a 64-bit target.)
-- <eucode>
-- -- double average(const double *numbers, int count)
-- average = define_c_func(lib, "average", {{C_DOUBLE}, C_INT}, C_DOUBLE)
-- ? c_func(average, {prices, length(prices)})
-- </eucode>
-- C gets a copy, which exists only until the function returns. If C is to change the list,
-- or to keep it, allocate memory, pass its address, and use [[:poke_c]] and [[:peek_c]].
--
-- If you are not interested in using the value returned by the C function, you should
-- instead define it with [[:define_c_proc]] and call it with [[:c_proc]].
-- 
-- If you use euiw to call a cdecl C routine that returns a floating-point value, it might not 
-- work. This is because the Watcom C compiler (used to build ##euiw##) has a non-standard way of 
-- handling cdecl floating-point return values.
--
-- Passing floating-point values to a machine code routine will be faster if you use 
-- ##c_func## rather than ##call## to call the routine, since you will not have to use 
-- ##atom_to_float64## and ##poke## to get the floating-point values into memory.
-- 
-- Example 1:
-- <eucode>
-- atom user32
-- integer LoadIcon
-- 
-- -- open user32.dll - it contains the LoadIconA C function
-- user32 = open_dll("user32.dll")
-- 
-- -- It takes a C pointer and a C int as parameters.
-- -- It returns a C int as a result.
-- LoadIcon = define_c_func(user32, "LoadIconA",
--                          {C_POINTER, C_INT}, C_INT)
-- -- We use "LoadIconA" here because we know that LoadIconA
-- -- needs the stdcall convention, as do
-- -- all standard .dll routines in the WINDOWS API. 
-- -- To specify the cdecl convention, we would have used "+LoadIconA".
--
-- if LoadIcon = -1 then
--     puts(1, "LoadIconA could not be found!\n")
-- end if
-- </eucode>
--
-- See Also:
--     ##demo\callmach.ex##, [[:c_func]], [[:define_c_proc]], [[:c_proc]], [[:open_dll]]

public function define_c_func(object lib, object routine_name,
							  sequence arg_types, atom return_type)
	  if atom(routine_name) and not machine:safe_address(routine_name, 1, machine:A_EXECUTE) then
	      error:crash("A C function is being defined from Non-executable memory.")
	  end if			
	  return machine_func(M_DEFINE_C, c_definition(lib, routine_name, arg_types, return_type))
end function

--****
-- Signature:
-- <built-in> function c_func(integer rid, sequence args={})
--
-- Description:
-- calls a C function, machine code function, translated Euphoria function, or compiled Euphoria function by routine id. 
--
-- Parameters:
--		# ##rid## : an integer, the routine_id of the external function being called.
--		# ##args## : a sequence, the list of parameters to pass to the function
--
-- Returns:
--	An **object**, whose type and meaning was defined on calling [[:define_c_func]].
--
-- Errors:
-- If ##rid## is not a valid routine id, or the arguments do not match the prototype of
-- the routine being called, an error occurs.
--
-- Comments:
-- ##rid## must have been returned by [[:define_c_func]], **not** by [[:routine_id]]. The
-- type checks are different, and you would get a machine level exception in the best case.
--
-- If the function does not take any arguments then ##args## should be ##{}##.
--
-- If you pass an argument value which contains a fractional part, where the C function expects
-- a C integer type, the argument will be rounded towards zero. For example: ##5.9## will be passed as ##5## and ##-5.9## will be passed as ##-5##.
-- 
-- The function could be part of a ##.dll## or ##.so## created by the Euphoria To C Translator. In this case, 
-- a Euphoria atom or sequence could be returned. C and machine code functions can only return 
-- integers, or more generally, atoms (IEEE floating-point numbers).
--  
-- Example 1:
-- <eucode>
--  atom user32, hwnd, ps, hdc
-- integer BeginPaint
--
-- -- open user32.dll - it contains the BeginPaint C function
-- user32 = open_dll("user32.dll")
-- 
-- -- the C function BeginPaint takes a C int argument and
-- -- a C pointer, and returns a C int as a result:
-- BeginPaint = define_c_func(user32, "BeginPaint",
--                            {C_INT, C_POINTER}, C_INT)
-- 
-- -- call BeginPaint, passing hwnd and ps as the arguments,
-- -- hdc is assigned the result:
-- hdc = c_func(BeginPaint, {hwnd, ps})
-- </eucode>
--
-- See Also: 
--
-- [[:c_proc]], [[:define_c_proc]], [[:open_dll]], [[:Platform-Specific Issues]]
--        

--****
-- Signature:
-- <built-in> procedure c_proc(integer rid, sequence args={})
--
-- Description:
-- calls a C void function, machine code function, translated Euphoria procedure, or compiled Euphoria procedure by routine id.
--
-- Parameters:
--		# ##rid## : an integer, the routine_id of the external function being called.
--		# ##args## : a sequence, the list of parameters to pass to the function
--
-- Errors:
-- If ##rid## is not a valid routine id, or the arguments do not match the prototype of
-- the routine being called, an error occurs.
--
-- Comments:
-- ##rid## must have been returned by [[:define_c_proc]], **not** by [[:routine_id]]. The
-- type checks are different, and you would get a machine level exception in the best case.
--
-- If the procedure does not take any arguments then ##args## should be ##{}##.
--
-- If you pass an argument value which contains a fractional part, where the C void function expects
-- a C integer type, the argument will be rounded towards zero. For example: ##5.9## will be passed as ##5## and ##-5.9## will be passed as ##-5##.
--
-- Example 1:
-- <eucode>
-- atom user32, hwnd, rect
-- integer GetClientRect
-- 
-- -- open user32.dll - it contains the GetClientRect C function
-- user32 = open_dll("user32.dll")
-- 
-- -- GetClientRect is a VOID C function that takes a C int
-- -- and a C pointer as its arguments:
-- GetClientRect = define_c_proc(user32, "GetClientRect",
--                               {C_INT, C_POINTER})
-- 
-- -- pass hwnd and rect as the arguments
-- c_proc(GetClientRect, {hwnd, rect})
-- </eucode>
--
-- See Also:
-- [[:c_func]], [[:define_c_func]], [[:open_dll]], [[:Platform-Specific Issues]]
-- 

constant M_CALL_BACK = 52

--**
-- gets a machine address for an Euphoria procedure.
--
-- Parameters:
--   # ##id## : an object, either the function or procedure (its name, or the id that [[:routine_id]] returned), or a pair ##{'+', id}##.
--   # ##arg_types## : optional, a sequence of the C types of the routine's
--     arguments, one per parameter. Without it, every argument is a
--     pointer-size integer (the classic call-back).
--   # ##return_type## : optional, the C type the routine returns, used with
--     ##arg_types##. The default is ##C_POINTER##; ##0## means the C side
--     expects ##void##, and then ##id## may be a procedure.
--
-- Returns:
--   An **atom**, the address of the machine code of the routine. It can be
--   used by //Windows//, an external C routine in a //Windows// ##.dll##,  or //Unix//
--   shared library (##.so##), as a "call-back" address for calling your
--   Euphoria routine.
--
-- Errors:
--   The length of ##name## should not exceed 1_024 characters.
--
-- Comments:
--   **Typed call-backs** (Neuphoria's libffi FFI, on 64-bit targets): with
--   ##arg_types##, the C caller may pass any C type, ##C_FLOAT##,
--   ##C_DOUBLE## and structs made by [[:define_c_struct]] included, and any
--   number of arguments. Each argument reaches your routine as an atom, or a
--   sequence for a struct. The same routine and types always give the same
--   address. A call-back must be called on the thread that runs your
--   program; a call from another thread stops the program with a message.
--
-- <eucode>
-- -- void (*cursor_pos)(GLFWwindow *window, double x, double y)
-- procedure on_cursor(atom window, atom x, atom y)
--     printf(1, "%g, %g\n", {x, y})
-- end procedure
-- atom cb = call_back(on_cursor, {C_POINTER, C_DOUBLE, C_DOUBLE}, 0)
-- </eucode>
--
--   With the libffi FFI, the classic form also takes any number of
--   arguments, and the convention (##{'+', id}##) makes no difference.
--
--   By default, your routine will work with the stdcall convention. On
--   //Windows// you can specify its id as ##{'+', id}##, in which case it will
--   work with the cdecl calling convention instead. On //Unix//
--   platforms, you should only use simple IDs, as there is just one standard
--   cdecl calling convention.
--
--   You can set up as many call-back functions as you like, but they must all be Euphoria
--   functions (or types) with ##0## to ##9## arguments. If your routine has nothing to return
--   (it should really be a procedure), just return ##0## (say), and the calling C routine can
--   ignore the result.
--
--   When your routine is called, the argument values will all be 32-bit unsigned (positive)
--   values. You should declare each parameter of your routine as atom, unless you want to
--   impose tighter checking. Your routine must return a 32-bit integer value.
--
--   You can also use a call-back address to specify a Euphoria routine as an exception
--   handler in the Linux or FreeBSD ##signal## function. For example, you might want to catch
--   the SIGTERM signal, and do a graceful shutdown. Some Web hosts send a SIGTERM to a CGI
--   process that has used too much CPU time.
--
--   A call-back routine that uses the cdecl convention and returns a floating-point result,
--   might not work with euiw. This is because the Watcom C compiler (used to build ##euiw##) has
--   a non-standard way of handling cdecl floating-point return values.
--
-- Example 1: 
--   See~: ##.../euphoria/demo/win32/window.exw##
--
-- Example 2:
--  See~: ##.../euphoria/demo/linux/qsort.ex##
--
-- See Also:
--     [[:Functions as values]], [[:routine_id]]

public function call_back(object id, object arg_types = 0, atom return_type = C_POINTER)
	if sequence(arg_types) then
		return machine_func(M_CALL_BACK_TYPED, {id, arg_types, return_type})
	end if
	return machine_func(M_CALL_BACK, id)
end function

--****
-- === C Structs and Typed Memory
--
-- Neuphoria's libffi FFI (on 64-bit targets) passes C structs by value. A
-- struct type made by [[:define_c_struct]] can be an argument or return type
-- of [[:define_c_func]], [[:define_c_proc]] and [[:call_back]], a member of
-- another struct, and the type given to [[:sizeof]], [[:peek_c]] and
-- [[:poke_c]]. A struct value is a sequence of its members' values; an
-- array member's value is a sequence too.
--
-- Example 1:
-- <eucode>
-- -- typedef struct { float x, y; } Vector2;
-- -- typedef struct { unsigned char r, g, b, a; } Color;
-- -- void DrawCircleV(Vector2 center, float radius, Color color);
-- constant Vector2 = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}})
-- constant Color = define_c_struct({C_UCHAR, C_UCHAR, C_UCHAR, C_UCHAR})
-- constant DrawCircleV = define_c_proc(raylib, "DrawCircleV",
--                                      {Vector2, C_FLOAT, Color})
-- c_proc(DrawCircleV, {{400, 300}, 50, {255, 0, 0, 255}})
-- </eucode>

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

--**
-- defines a C struct type.
--
-- Parameters:
--   # ##members## : a sequence with one entry per member, in order. An
--     entry is a type (a C type constant or another struct type),
--     ##{type, count}## for an array of ##count## elements, or either form
--     with a name in front: ##{"name", type}## or ##{"name", type, count}##.
--
-- Returns:
--   An **atom**, the new struct type, laid out as a C compiler lays it out
--   on this platform.
--
-- Comments:
--   Names are optional; they let [[:c_struct_get]], [[:c_struct_set]] and
--   [[:c_struct_offset]] find a member by name as well as by number.
--   ##C_STRING## cannot be a struct member; use
--   ##C_POINTER## for a ##char *## member.
--
-- Example 1:
-- <eucode>
-- -- typedef struct { float m[16]; } Matrix;
-- constant Matrix = define_c_struct({{"m", C_FLOAT, 16}})
-- -- typedef struct { Vector3 position, target, up; float fovy; int projection; } Camera3D;
-- constant Camera3D = define_c_struct({{"position", Vector3}, {"target", Vector3},
--                     {"up", Vector3}, {"fovy", C_FLOAT}, {"projection", C_INT}})
-- </eucode>
--
-- See Also:
--   [[:c_type_info]], [[:peek_c]], [[:poke_c]], [[:c_struct_get]]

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
-- describes a C type's layout.
--
-- Parameters:
--   # ##c_type## : a C type constant or a struct type
--
-- Returns:
--   A **sequence**, ##{size, alignment, offsets}##: the size and alignment
--   in bytes, and for a struct type the byte offset of each member (an
--   empty sequence for any other type).
--
-- See Also:
--   [[:define_c_struct]], [[:sizeof]]

public function c_type_info(atom c_type)
	return machine_func(M_C_TYPE_INFO, c_type)
end function

--**
-- reads a value of a C type from memory.
--
-- Parameters:
--   # ##addr## : the address to read
--   # ##c_type## : a C type constant or a struct type, or ##{type, count}##
--     for a list
--
-- Returns:
--   An **object**: an atom, or for a struct type a sequence of its members.
--   ##C_STRING## reads a ##char *## at ##addr## and returns the text it
--   points to. For ##{type, count}##, a **sequence** of the ##count## values
--   that are one after the other from ##addr## on. This is much faster than
--   reading them one at a time.
--
-- Example 1:
-- <eucode>
-- -- void squares(double *result, int count);
-- atom mem = allocate(1000 * sizeof(C_DOUBLE), 1)
-- c_proc(squares, {mem, 1000})
-- sequence s = peek_c(mem, {C_DOUBLE, 1000})
-- </eucode>
--
-- See Also:
--   [[:poke_c]], [[:define_c_struct]]

public function peek_c(atom addr, object c_type)
	return machine_func(M_PEEK_C, {addr, c_type})
end function

--**
-- writes a value of a C type to memory.
--
-- Parameters:
--   # ##addr## : the address to write
--   # ##c_type## : a C type constant or a struct type, or ##{type}## for a list
--   # ##value## : an atom, or for a struct type a sequence of its members. For
--     ##{type}##, a sequence of any number of such values, which are written
--     one after the other from ##addr## on.
--
-- Comments:
--   A struct is written whole, padding included (as zeros). A ##C_STRING##
--   member or value must be an address here (see [[:allocate_string]]).
--
--   With ##{type, most}## it is an error if the list has more than ##most##
--   elements, so ##most## can be the number there is room for.
--
-- See Also:
--   [[:peek_c]], [[:define_c_struct]]

public procedure poke_c(atom addr, object c_type, object value)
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
-- gives the byte offset of a struct member.
--
-- Parameters:
--   # ##struct_type## : a type made by [[:define_c_struct]]
--   # ##member## : the member's number, or its name
--
-- See Also:
--   [[:c_struct_get]], [[:c_struct_set]], [[:c_type_info]]

public function c_struct_offset(atom struct_type, object member)
	integer si = struct_index(struct_type)
	sequence info = c_type_info(struct_type)
	return info[3][member_number(si, member)]
end function

--**
-- reads one member of a struct in memory.
--
-- Parameters:
--   # ##addr## : the struct's address
--   # ##struct_type## : a type made by [[:define_c_struct]]
--   # ##member## : the member's number, or its name
--
-- Returns:
--   An **object**: the member's value (a sequence for an array or struct member).
--
-- Example 1:
-- <eucode>
-- atom cam = allocate(sizeof(Camera3D))
-- poke_c(cam, Camera3D, {{0, 10, 10}, {0, 0, 0}, {0, 1, 0}, 45, 0})
-- c_proc(UpdateCamera, {cam, CAMERA_ORBITAL})
-- sequence position = c_struct_get(cam, Camera3D, "position")
-- </eucode>
--
-- See Also:
--   [[:c_struct_set]], [[:peek_c]]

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
-- writes one member of a struct in memory.
--
-- Parameters:
--   # ##addr## : the struct's address
--   # ##struct_type## : a type made by [[:define_c_struct]]
--   # ##member## : the member's number, or its name
--   # ##value## : the member's new value (a sequence for an array or struct
--     member; an array's elements past the end of a shorter sequence are
--     left as they are)
--
-- See Also:
--   [[:c_struct_get]], [[:poke_c]]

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

ifdef EU4_0 then
	--**
	-- @nodoc@
	public function sizeof(integer x)
		switch x with fallthru do
			case C_CHAR, C_BYTE, C_UCHAR, C_UBYTE then
				return 1
			case C_SHORT, C_WORD, C_USHORT then
				return 2
			-- In 4.0 everything is x86-32
			case C_INT, C_LONG, C_ULONG then
			case C_SIZE_T, C_POINTER, C_FLOAT then
				return 4
			case C_DOUBLE, C_DWORDLONG, C_LONGLONG then
				return 8
		end switch
	end function
end ifdef

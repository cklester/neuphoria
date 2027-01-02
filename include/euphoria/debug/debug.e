


--****
-- # Debugging tools
--
-- [`call_stack`] tells a program where it is. The rest is for writing a debugger that takes the place of the one
-- in Neuphoria. To look for a mistake in a program, see [Debugging](../guides/debugging.md).

namespace debug

include std/dll.e
include std/machine.e
include euphoria/symstruct.e

without trace


constant M_CALL_STACK = 103


--****
-- ## What a level has
--
-- The values for each routine that [`call_stack`] gives:

public enum


	--** the name of the routine
	CS_ROUTINE_NAME,
	--** the path of the file
	CS_FILE_NAME,
	--** the line in the file. It is -1 for C
	CS_LINE_NO,
	--** the symbol of the routine. Only from [`debugger_call_stack`], like the next two
	CS_ROUTINE_SYM,
	--** the place in the program, as an address
	CS_PC,
	--** the line in the list of all lines
	CS_GLINE,
	$


--****
-- ## Where the program is

--**
-- Gives the routines that are running: this one, then the one that called it, and so on.
--
-- Returns:
-- A sequence with `{routine, file, line}` for each. The first is `call_stack` itself, and the last is
-- `"<TopLevel>"`, the code outside of routines. In a program made with `neuc` it is empty.
--
-- Example:
-- ```
-- include euphoria/debug/debug.e
--
-- procedure where()
--     for level in call_stack() do
--         printf(1, "%s, line %d\n", {level[CS_ROUTINE_NAME], level[CS_LINE_NO]})
--     end for
-- end procedure
-- where()
-- ```
public function call_stack()
	return machine_func( M_CALL_STACK, {} )
end function


--****
-- ## Writing a debugger
--
-- A debugger is a file with routines of yours, which Neuphoria calls while it traces a program. `demo/simple_debug.e`
-- is a small one. To use it, include it in a program that has `with trace` and `trace(1)`. Or make a library of it
-- with `neuc -dll`, and name that with `neu --debugger`.
--
-- It does these things:
--
-- 1. It gives its routines to [`set_debug_rid`].
-- 2. It calls [`initialize_debugger`].
-- 3. It has `without trace` at its start, so that it does not trace itself.
-- 4. When Neuphoria calls its `DEBUG_SCREEN` routine, it waits for the user. When that routine returns,
--    the program goes on to the next line.
--
-- In the routines below, a symbol is the address of what Neuphoria knows about a name, and a line is the number of a
-- line in the list of all lines of the program, in all its files.

--**
-- The routines that a debugger can have. They are all procedures.
public enum type DEBUG_ROUTINE
	--** gets a line: show it, the program is there now
	SHOW_DEBUG,
	--** gets a symbol, and 1 if the user asked for it: show the variable
	DISPLAY_VAR,
	--** gets nothing: show again the variables that are not private
	UPDATE_GLOBALS,
	--** gets nothing: wait for the user
	DEBUG_SCREEN,
	--** gets the symbol of a routine that has ended: take its variables off the screen
	ERASE_PRIVATES,
	--** gets a symbol: take it off the screen
	ERASE_SYMBOL
end type

atom
	symbol_table    = 0,
	slist           = 0,
	op_table        = 0,
	data_buffer     = 0,
	file_name_ptr   = 0,
	$

-- C routines for interfacing with the interpreter
integer
	trace_off_cid     = -1,
	disable_trace_cid = -1,
	step_over_cid     = -1,
	abort_program_cid = -1,
	RTLookup_cid      = -1,
	get_pc_cid        = -1,
	is_novalue_cid    = -1,
	back_trace_cid    = -1,
	call_stack_cid    = -1,
	break_routine_cid = -1,
	$

object
	show_debug_rid     = -1,
	display_var_rid    = -1,
	update_globals_rid = -1,
	debug_screen_rid   = -1,
	erase_privates_rid = -1,
	erase_symbol_rid   = -1,
	$

atom showing_line = -1

function show_debug()
	if not equal(show_debug_rid, -1) then
		showing_line = peek_pointer( data_buffer )
		call_proc( show_debug_rid, { showing_line } )
	end if
	return 0
end function

function display_var()
	if not equal(display_var_rid, -1) then
		call_proc( display_var_rid, peek_pointer( data_buffer & 2 ) )
	end if
	return 0
end function


function update_globals()
	if not equal(update_globals_rid, -1) then
		call_proc( update_globals_rid, {} )
	end if
	return 0
end function

function debug_screen()
	if not equal(debug_screen_rid, -1) then
		call_proc( debug_screen_rid, {} )
	end if
	return 0
end function

function erase_privates( atom proc_sym )
	if not equal(erase_privates_rid, -1) then
		call_proc( erase_privates_rid, { proc_sym } )
	end if
	return 0
end function

function erase_symbol( atom sym )
	if not equal(erase_symbol_rid, -1) then
		call_proc( erase_symbol_rid, { sym } )
	end if
	return 0
end function

--**
-- What to give to [`machine_func`] for [`initialize_debugger`].
public constant M_INIT_DEBUGGER  = 104
constant M_OBJECT_AT = 117

enum type INIT_ACCESSORS 
	IA_SYMTAB,
	IA_SLIST,
	IA_OPS,
	IA_FILE_NAME,
	IA_TRACE_OFF,
	IA_DISABLE_TRACE,
	IA_STEP_OVER,
	IA_ABORT_PROGRAM,
	IA_RTLOOKUP,
	IA_GET_PC,
	IA_IS_NOVALUE,
	IA_CALL_STACK,
	IA_BREAK_ROUTINE,
	$
end type

enum type INIT_PARAMS
	IP_BUFFER,
	IP_SHOW_DEBUG,
	IP_DISPLAY_VAR,
	IP_UPDATE_GLOBALS,
	IP_DEBUG_SCREEN,
	IP_ERASE_PRIVATE_NAMES,
	IP_ERASE_SYMBOL,
	IP_SIZE,
	$
end type

--**
-- Starts the debugger.
--
-- Parameters:
-- - `init_ptr`: what `machine_func(M_INIT_DEBUGGER, {})` gives.
--
-- Comments:
-- In a library, give this procedure to Neuphoria instead of calling it: Neuphoria calls it with the right
-- address.
public procedure initialize_debugger( atom init_ptr )
	-- let the interpreter know that we're using an external debugger
	data_buffer = allocate( 2 * sizeof( C_POINTER ) )
	
	sequence init_params = repeat( 0, IP_SIZE - 1 )
	init_params[IP_BUFFER] = data_buffer
	init_params[IP_SHOW_DEBUG]          = call_back( '+' & routine_id("show_debug") )
	init_params[IP_DISPLAY_VAR]         = call_back( '+' & routine_id("display_var") )
	init_params[IP_UPDATE_GLOBALS]      = call_back( '+' & routine_id("update_globals") )
	init_params[IP_DEBUG_SCREEN]        = call_back( '+' & routine_id("debug_screen") )
	init_params[IP_ERASE_PRIVATE_NAMES] = call_back( '+' & routine_id("erase_privates") )
	init_params[IP_ERASE_SYMBOL]        = call_back( '+' & routine_id("erase_symbol") )
	
	
	atom params_ptr = allocate( sizeof( C_POINTER ) * length( init_params ), 1 )
	poke_pointer( params_ptr, init_params )
	atom data_ptr = allocate( sizeof( C_POINTER ) * IA_BREAK_ROUTINE, 1 )
	c_proc( define_c_proc( "", { '+', init_ptr }, { C_POINTER, C_POINTER } ), { params_ptr, data_ptr } )
	sequence init_data = peek_pointer( { data_ptr, IA_BREAK_ROUTINE } )
	symbol_table       = init_data[IA_SYMTAB]
	slist              = init_data[IA_SLIST]
	op_table           = init_data[IA_OPS]
	file_name_ptr      = init_data[IA_FILE_NAME]
	trace_off_cid      = define_c_proc( "", { '+', init_data[IA_TRACE_OFF] }, {} )
	disable_trace_cid  = define_c_proc( "", { '+', init_data[IA_DISABLE_TRACE] }, {} )
	step_over_cid      = define_c_proc( "", { '+', init_data[IA_STEP_OVER] }, {} )
	abort_program_cid  = define_c_proc( "", { '+', init_data[IA_ABORT_PROGRAM] }, {} )
	RTLookup_cid       = define_c_func( "", { '+', init_data[IA_RTLOOKUP] }, 
			{ C_POINTER, C_INT, C_POINTER, C_POINTER, C_INT, C_ULONG}, C_POINTER )
	get_pc_cid         = define_c_func( "", { '+', init_data[IA_GET_PC] }, {}, C_POINTER )
	is_novalue_cid     = define_c_func( "", { '+', init_data[IA_IS_NOVALUE] }, { C_POINTER }, C_INT )
	call_stack_cid     = define_c_func( "", { '+', init_data[IA_CALL_STACK] }, { C_INT }, C_POINTER )
	break_routine_cid  = define_c_func( "", { '+', init_data[IA_BREAK_ROUTINE] }, { C_POINTER, C_INT }, C_INT )
	
end procedure


--**
-- Gives Neuphoria a routine of the debugger.
--
-- Parameters:
-- - `rtn`: which one, from the list above.
-- - `rid`: the routine, or its [`routine_id`].
public procedure set_debug_rid( DEBUG_ROUTINE rtn, object rid )
	switch rtn do
		case SHOW_DEBUG then
			show_debug_rid = rid
		case DISPLAY_VAR then
			display_var_rid = rid
		case UPDATE_GLOBALS then
			update_globals_rid = rid
		case DEBUG_SCREEN then
			debug_screen_rid = rid
		case ERASE_PRIVATES then
			erase_privates_rid = rid
		case ERASE_SYMBOL then
			erase_symbol_rid = rid
	end switch
end procedure


--****
-- ## Going on

--**
-- Lets the program run until the next `trace(1)` or the next routine with a break point.
public procedure trace_off()
	c_proc( trace_off_cid, {} )
end procedure

--**
-- Lets the program run, and ignores each later `trace(1)`.
public procedure disable_trace()
	c_proc( disable_trace_cid, {} )
end procedure

--**
-- Lets the program run until it comes to the next line of this routine, and not into the routines that it
-- calls.
public procedure step_over()
	c_proc( step_over_cid, {} )
end procedure

--**
-- Stops the program.
public procedure abort_program()
	c_proc( abort_program_cid, {} )
end procedure

--**
-- Puts a break point in a routine, or takes it away. The program stops there when the routine is called.
--
-- Parameters:
-- - `routine_sym`: the symbol of the routine.
-- - `enable`: 1 to put it, 0 to take it away.
public function break_routine( atom routine_sym, integer enable )
	return c_func( break_routine_cid, { routine_sym, enable } )
end function


--****
-- ## Lines

--**
-- Gives the line that the program is at.
public function get_current_line()
	return showing_line
end function

--**
-- Gives the text of a line.
public function get_source( integer line )
	return peek_string( peek_pointer( slist + SL_SIZE * line + SL_SRC ) )
end function

--**
-- Gives the number of a line in its own file.
public function get_file_line( integer line )
	return peek4u( slist + line * SL_SIZE + SL_LINE )
end function

--**
-- Gives the number of the file that a line is in.
public function get_file_no( integer line )
	return peek2u( slist + line * SL_SIZE + SL_FILE_NO )
end function

--**
-- Gives the name of a file from its number.
public function get_file_name( integer file_no )
	return peek_string( peek_pointer( file_name_ptr + sizeof( C_POINTER ) * file_no ) )
end function

--**
-- Gives the same as [`call_stack`], with all six values for each level, and without the routines of the debugger.
public function debugger_call_stack()
	sequence stack = read_object( c_func( call_stack_cid, { 1 } ) )
	ifdef EUI then
		-- if using an interpreted debugger, strip off debugger junk
		-- from the top of the stack:
		for i = 1 to length( stack ) do
			if length( stack[i][2] ) = 0 then
				stack = remove( stack, 1, i )
				exit
			end if
		end for
	end ifdef
	return stack
end function

--**
-- Gives the place in the program, as an address. [`symbol_lookup`] needs it.
public function get_pc()
	return c_func( get_pc_cid, {} )
end function


--****
-- ## Names and values

--**
-- Looks for a name, as the program sees it at some place.
--
-- Parameters:
-- - `name`: the name.
-- - `line`: the line. The default is where the program is.
-- - `pc`: the address of the place. The default is where the program is.
--
-- Returns:
-- The symbol, or 0 if there is none.
public function symbol_lookup( sequence name, integer line = get_current_line(), atom pc = get_pc() )
	atom name_ptr = allocate_string( name, 1 )
	
-- 	symtab_ptr RTLookup(char *name, int file, intptr_t *pc, symtab_ptr routine, int stlen, unsigned long current_line )
	return c_func( RTLookup_cid, { name_ptr, get_file_no( line ), pc, 0, peek_pointer( symbol_table) , line } )
end function

--**
-- Gives the value of a variable from its symbol.
--
-- See Also:
-- [`is_novalue`]
public function read_object( atom sym )
	return machine_func( M_OBJECT_AT, sym )
end function

--**
-- Tells if a variable has no value yet: 1 or 0. Check this before [`read_object`].
public function is_novalue( atom sym_ptr )
	return c_func( is_novalue_cid, { sym_ptr } )
end function

--**
-- Tells if a symbol is that of a variable: 1 or 0.
public function is_variable( atom sym_ptr )
	if sym_ptr = 0 then
		return 0
	end if
	
	return -100 = peek4s( sym_ptr + ST_TOKEN )
end function

--**
-- Gives the name of a symbol.
public function get_name( atom sym )
	return peek_string( peek_pointer( sym + ST_NAME ) )
end function

--**
-- Gives the symbols of the parameters of a routine.
public function get_parameter_syms( atom rtn_sym )
	integer param_count = peek4u( rtn_sym + ST_NUM_ARGS )
	sequence syms = repeat( 0, param_count )
	atom next_sym = peek_pointer( rtn_sym + ST_NEXT )
	for i = 1 to param_count do
		while peek( next_sym + ST_SCOPE ) != 3 do -- SC_PRIVATE = 3
			next_sym = peek_pointer( next_sym + ST_NEXT )
		end while
		syms[i] = next_sym
	end for
	return syms
end function

--**
-- Gives the symbol after this one in the list of all symbols, or 0 at the end.
public function get_next( atom sym )
	return peek_pointer( sym + ST_NEXT )
end function

--**
-- Gives the address of the list of all symbols.
public function get_symbol_table()
	return symbol_table
end function

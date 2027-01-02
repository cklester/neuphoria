-- (c) Copyright - See License.txt
--
-- Parser

ifdef ETYPE_CHECK then
	with type_check
elsedef
	without type_check
end ifdef

include euphoria/info.e

include std/convert.e
include std/filesys.e
include std/map.e
include std/search.e
include std/sequence.e
include std/sort.e
include std/text.e


include global.e
include platform.e
include emit.e
include symtab.e
include scanner.e
include fwdref.e
include common.e
include inline.e
include reswords.e
include error.e
include c_out.e
include block.e
include keylist.e
include coverage.e
include msgtext.e

constant UNDEFINED = -999
constant DEFAULT_SAMPLE_SIZE = 25000  -- for time profile
constant ASSIGN_OPS = {EQUALS, PLUS_EQUALS, MINUS_EQUALS, MULTIPLY_EQUALS,
						DIVIDE_EQUALS, REMAINDER_EQUALS, CONCAT_EQUALS}
export constant SCOPE_TYPES = {SC_LOCAL, SC_GLOBAL, SC_PUBLIC, SC_EXPORT, SC_UNDEFINED}

--*****************
-- Local variables
--*****************
sequence branch_list = {}
sequence branch_stack = {}

integer short_circuit = 0  -- are we doing short-circuit code?
						   -- > 0 means yes - if/elsif/while but not
						   -- in args, subscripts, slices, {,,}.

integer may_skip = 0      -- how many "and" and "or" there are whose right side this is in

integer SC1_patch          -- place to patch jump address for SC1 ops
integer SC1_type           -- OR or AND
integer start_index        -- start of current top level command

sequence backed_up_tok       -- place to back up a token
integer FuncReturn         -- TRUE if a function return appeared
export integer param_num          -- number of parameters and private variables
					       -- in current procedure
--sequence goto_list        -- back-patch list for end if label
--sequence goto_delay        -- delay list for end if label
sequence goto_line        -- back-patch list for end if label
sequence goto_labels    -- sequence of if block labels, 0 for unlabelled blocks
sequence goto_addr
sequence goto_stack
sequence goto_ref
sequence label_block
map goto_init

-- flow control management
sequence break_list        -- back-patch list for end if label
sequence break_delay       -- delay list for end if label
sequence exit_list         -- stack of exits to back-patch
sequence exit_delay        -- delay list for end for/while/until
sequence continue_list     -- stack of exits to back-patch
sequence continue_delay    -- stack of exits to back-patch
sequence entry_addr, continue_addr, retry_addr -- lists of Code indexes for the entry, continue and retry keywords

sequence entry_stack       -- stack for keeping track of uninitialized vars in case of entry

-- block headers
sequence loop_labels       -- sequence of loop labels, 0 for unlabelled loops
sequence if_labels         -- sequence of if block labels, 0 for unlabelled blocks

-- general structure control
sequence block_list        -- list of opcodes for currently active blocks. This list never shrinks
integer block_index        -- index of currently active block

integer stmt_nest          -- nesting level of statement lists

sequence init_stack        -- var init stack

sequence loop_stack
sequence if_stack

sequence gListItem = {} 	-- [$] = 1 if just processed an expression in a list otherwise 0.

-- Expression statistics:
symtab_pointer left_sym = 0   -- var used on LHS of assignment
sequence lhs_operands = {}    -- that var, and its subscripts so far

integer subs_depth = 0       -- nesting level of slice expression.
sequence_of_tokens canned_tokens = {}   -- recording stack when parser is in recording mode
					          -- this sequence will be saved and the tape played back whenever needed

integer canned_index = 0      -- previous playback position

procedure EndLineTable()
-- put marker at end of current line number table
	LineTable = append(LineTable, -2)
end procedure

procedure CreateTopLevel()
-- sets symbol table fields for the top level procedure
	SymTab[TopLevelSub][S_NUM_ARGS] = 0
	SymTab[TopLevelSub][S_TEMPS] = 0
	SymTab[TopLevelSub][S_CODE] = {}
	SymTab[TopLevelSub][S_LINETAB] = {}
	SymTab[TopLevelSub][S_FIRSTLINE] = 1
	SymTab[TopLevelSub][S_NREFS] = 1
	SymTab[TopLevelSub][S_RESIDENT_TASK] = 1
	SymTab[TopLevelSub][S_SAVED_PRIVATES] = {}

	Start_block( PROC, TopLevelSub )
end procedure

procedure CheckForUndefinedGotoLabels()
	for i = 1 to length(goto_delay) do
		if not equal(goto_delay[i],"") then
			line_number = goto_line[i][1] -- tell compiler the correct line number
			gline_number = goto_line[i][1] -- tell compiler the correct line number
			ThisLine = goto_line[i][2] -- tell compiler the correct line number
			bp = length(ThisLine)
				CompileErr(UNKNOWN_LABEL_1, {goto_delay[i]})
		end if
	end for
end procedure

procedure PushGoto()
	goto_stack = append(goto_stack, {goto_addr, goto_list, goto_labels, goto_delay, goto_line, goto_ref, label_block, goto_init })
	goto_addr = {}
	goto_list = {}
	goto_labels = {}
	goto_delay = {}
	goto_line = {}
	goto_ref = {}
	label_block = {}
	goto_init = map:new()
end procedure

procedure PopGoto()
	CheckForUndefinedGotoLabels()
	goto_addr   = goto_stack[$][1]
	goto_list   = goto_stack[$][2]
	goto_labels = goto_stack[$][3]
	goto_delay  = goto_stack[$][4]
	goto_line   = goto_stack[$][5]
	goto_ref    = goto_stack[$][6]
	label_block = goto_stack[$][7]
	goto_init   = goto_stack[$][8]
	
	goto_stack = eu:remove( goto_stack, length( goto_stack ) )
	
end procedure

procedure EnterTopLevel( integer end_line_table = 1 )
-- prepare to put code into the top level procedure
	if CurrentSub then
		if end_line_table then
			EndLineTable()
			SymTab[CurrentSub][S_LINETAB] = LineTable
			SymTab[CurrentSub][S_CODE] = Code
		end if
	end if
	if length(goto_stack) then
		PopGoto()
	end if
	LineTable = SymTab[TopLevelSub][S_LINETAB]
	Code = SymTab[TopLevelSub][S_CODE]
	SymTab[TopLevelSub][S_LINETAB] = 0
	SymTab[TopLevelSub][S_CODE] = 0
	previous_op = -1
	CurrentSub = TopLevelSub
	clear_last()
	if length( branch_stack ) then
		branch_list = branch_stack[$]
		branch_stack = tail( branch_stack )
	end if
end procedure

procedure LeaveTopLevel()
-- prepare to resume compiling normal subprograms
	branch_stack = append( branch_stack, branch_list )
	branch_list = {}
	PushGoto()
	LastLineNumber = -1
	SymTab[TopLevelSub][S_LINETAB] = LineTable
	SymTab[TopLevelSub][S_CODE] = Code
	LineTable = {}
	Code = {}
	previous_op = -1
	clear_last()
end procedure

export procedure InitParser()
	goto_stack = {}
	--goto_list = {}
	--goto_delay = {}
	goto_labels = {}
	label_block = {}
	goto_ref = {}
	goto_addr = {}
	goto_line = {}
	break_list = {}
	break_delay = {}
	exit_list = {}
	exit_delay = {}
	continue_list = {}
	continue_delay = {}
	init_stack = {}
	CurrentSub = 0
	CreateTopLevel()
	EnterTopLevel()
	backed_up_tok = {}
	loop_stack = {}
	stmt_nest = 0
	loop_labels = {}
	if_labels = {}
	if_stack = {}
	continue_addr = {}
	retry_addr = {}
	entry_addr = {}
	block_list = {}
	block_index = 0
	param_num = -1
	entry_stack = {}
	goto_init = map:new()
end procedure

sequence switch_stack = {}

enum
	SWITCH_CASES,
	SWITCH_JUMP_TABLE,
	SWITCH_ELSE,
	SWITCH_PC,
	SWITCH_FALLTHRU,
	SWITCH_VALUE,
	SWITCH_CASE_MAP,
	SWITCH_CASE_VALUES,
	SWITCH_JUMP_OFFSET,
	SWITCH_THISLINE,
	SWITCH_BP,
	SWITCH_LINE_NUMBER,
	SWITCH_CURRENT_FILE_NO,
	$

function is_word( token tok, sequence word )
-- Is this one of the words of a try statement? They are not reserved: programs
-- may use them as names. It is a name if what follows makes it one.
	if not find( tok[T_ID], ADDR_TOKS ) or not equal( SymTab[tok[T_SYM]][S_NAME], word ) then
		return 0
	end if
	token after = next_token()
	putback( after )
	return not find( after[T_ID], { EQUALS, PLUS_EQUALS, MINUS_EQUALS, MULTIPLY_EQUALS,
		DIVIDE_EQUALS, REMAINDER_EQUALS, CONCAT_EQUALS, LEFT_SQUARE, LEFT_ROUND, COMMA, FIELD } )
end function

function what_it_is( token tok )
-- for an error message, when there should have been a name
	sequence category = find_category( tok[T_ID] )
	if equal( category, "reserved word" ) then
		return sprintf( "the reserved word '%s'", {find_token_text( tok[T_ID] )} )
	end if
	return category
end function

function starts_record( token tok )
-- Is this the word record, before the name of one? It is not reserved either.
	if tok[T_ID] != VARIABLE or not equal( SymTab[tok[T_SYM]][S_NAME], "record" ) then
		return FALSE
	end if
	token after = next_token()
	putback( after )
	if equal( find_category( after[T_ID] ), "reserved word" ) and SymTab[tok[T_SYM]][S_SCOPE] = SC_UNDEFINED then
		CompileErr( FOUND__1__BUT_WAS_EXPECTING_AN_IDENTIFIER_NAME, {what_it_is( after )} )
	end if
	return find( after[T_ID], ADDR_TOKS ) != 0
end function

function Sequence_of( token tok )
-- After the word sequence of a declaration there may be: of person. That is the type of a
-- sequence of these records. The word of is not reserved: sequence of declares a variable.
	if tok[T_SYM] != sequence_type or tok[T_ID] != TYPE then
		return tok
	end if
	token of_tok = next_token()
	if not find( of_tok[T_ID], ADDR_TOKS ) or not equal( SymTab[of_tok[T_SYM]][S_NAME], "of" ) then
		putback( of_tok )
		return tok
	end if
	-- does a name follow on the same line? (If it was read here, and is the variable that
	-- this declares, it would be read too early.)
	integer at = bp
	while sequence( ThisLine ) and at <= length( ThisLine ) and find( ThisLine[at], " \t" ) do
		at += 1
	end while
	if atom( ThisLine ) or at > length( ThisLine )
	or not (ThisLine[at] = '_' or (ThisLine[at] >= 'a' and ThisLine[at] <= 'z') or (ThisLine[at] >= 'A' and ThisLine[at] <= 'Z')) then
		putback( of_tok )
		return tok
	end if
	token record_tok = next_token()
	if not find( record_tok[T_ID], ADDR_TOKS & {QUALIFIED_VARIABLE, QUALIFIED_TYPE} ) then
		CompileErr( "after \"sequence of\" comes the name of a record" )
	end if
	symtab_index record_sym = record_tok[T_SYM]
	symtab_pointer list_type = record_list( record_sym )
	if list_type then
		return {TYPE, list_type}
	elsif SymTab[record_sym][S_SCOPE] != SC_UNDEFINED then
		CompileErr( "after \"sequence of\" comes the name of a record, and [1] is not one", {SymTab[record_sym][S_NAME]} )
	end if
	return keyfind( list_name( SymTab[record_sym][S_NAME] ), -1 ) -- it comes later
end function

function ends_part( token tok )
-- Does the catch or the finally of the try that we are in start here?
	if at_try() then
		return is_word( tok, "catch" ) or is_word( tok, "finally" )
	end if
	return at_catch() and is_word( tok, "finally" )
end function

procedure NotReached(integer tok, sequence keyword)
-- Issue warning about code that can't be executed
	if not find(tok, {END, ELSE, ELSIF, END_OF_FILE, CASE, IFDEF, ELSIFDEF, ELSEDEF}) then
		if equal(keyword, "goto") and find(tok, {LOOP, LABEL, WHILE}) then
			return
		end if
		if equal(keyword, "abort()") and tok = LABEL then
			-- If a label follows abort() then assume the label could be the target
			-- of a goto some where.
			return
		end if
		token next = next_token()
		putback(next)
		if ends_part(next) then
			return
		end if
		Warning(218, not_reached_warning_flag,
					{name_ext(known_files[current_file_no]),
					 line_number,
					 keyword})
	end if
end procedure


procedure Forward_InitCheck( token tok, integer ref )
	if ref then
		integer sym = tok[T_SYM]
		if tok[T_ID] = QUALIFIED_VARIABLE then
			set_qualified_fwd( SymTab[sym][S_FILE_NO] )
		end if
		ref = new_forward_reference( GLOBAL_INIT_CHECK, tok[T_SYM], GLOBAL_INIT_CHECK )

		emit_op( GLOBAL_INIT_CHECK )
		emit_addr( sym )
	end if
end procedure


procedure InitCheck(symtab_index sym, integer ref)
-- emit INIT_CHECK opcode if we aren't sure if a var has been
-- initialized yet. ref is TRUE if this is a read of this var

	if sym < 0 or (SymTab[sym][S_MODE] = M_NORMAL and
	    SymTab[sym][S_SCOPE] != SC_LOOP_VAR and
	    SymTab[sym][S_SCOPE] != SC_GLOOP_VAR) then
		if sym < 0 or ((SymTab[sym][S_SCOPE] != SC_PRIVATE and
		   equal(SymTab[sym][S_OBJ], NOVALUE)) or
		   (SymTab[sym][S_SCOPE] = SC_PRIVATE and
		   SymTab[sym][S_VARNUM] >= SymTab[CurrentSub][S_NUM_ARGS])) then
			if sym < 0 or (SymTab[sym][S_INITLEVEL] = -1)
			or (SymTab[sym][S_SCOPE] != SC_PRIVATE)
			then
				if ref then
					if sym > 0 and (SymTab[sym][S_SCOPE] = SC_UNDEFINED) then
						emit_op(PRIVATE_INIT_CHECK)
					elsif sym < 0 or find(SymTab[sym][S_SCOPE], SCOPE_TYPES) then
						emit_op(GLOBAL_INIT_CHECK) -- will become NOP2
					else
						emit_op(PRIVATE_INIT_CHECK)
					end if
					emit_addr(sym)
				end if
				if sym > 0 
				and may_skip = 0
				and not (SymTab[sym][S_SCOPE] != SC_PRIVATE) then
					
					if CurrentSub != TopLevelSub 
					or current_file_no = length( known_files ) then
						-- if we're in top level code, and we've already included other files,
						-- we can't mark this as initialized, since one of those files could
						-- use the symbol before we initialize
						init_stack = append(init_stack, sym)
						SymTab[sym][S_INITLEVEL] = stmt_nest
					end if
				end if
			end if
			-- else we know that it must be initialized at this point
		end if
		-- else ignore parameters, already initialized global/locals
	elsif ref and sym > 0 and sym_mode( sym ) = M_CONSTANT and equal( NOVALUE, sym_obj( sym ) ) then
		emit_op( GLOBAL_INIT_CHECK )
		emit_addr(sym)
	
	end if
	-- else .. ignore loop vars, constants
end procedure

procedure InitDelete()
-- remove vars whose nesting level is
-- now too high from the init stack
	while length(init_stack) and
		  SymTab[init_stack[$]][S_INITLEVEL] > stmt_nest do
		SymTab[init_stack[$]][S_INITLEVEL] = -1
		init_stack = init_stack[1..$-1]
	end while
end procedure

procedure emit_forward_addr()
-- emit blank forward address and add this branch point to the list
-- for later straightening
	emit_addr(0)
	branch_list = append(branch_list, length(Code))
end procedure

procedure StraightenBranches()
-- Straighten branches within the current subprogram (or top-level)
	integer br
	integer target

	if TRANSLATE then
		return -- do it in back-end
	end if
	for i = length(branch_list) to 1 by -1 do
		if branch_list[i] > length(Code) then
			CompileErr("wtf")
		end if
		target = Code[branch_list[i]]
		if target <= length(Code) and target > 0 then
			br = Code[target]
			if br = ELSE or br = ENDWHILE or br = EXIT then
				backpatch(branch_list[i], Code[target+1])
			end if
		end if
	end for
	branch_list = {}
end procedure

procedure AppendEList(integer addr)
-- add address to list requiring back-patch at end of if statement
	break_list = append(break_list, addr)
end procedure

procedure AppendXList(integer addr)
-- add exit location to list requiring back-patch at end of loop
	exit_list = append(exit_list, addr)
end procedure

procedure AppendNList(integer addr)
-- add exit location to list requiring back-patch at end of loop
	continue_list = append(continue_list, addr)
end procedure

procedure PatchEList(integer base)
-- back-patch jump offsets for jumps to end of if block
	integer break_top,n

	if not length(break_list) then
		return
	end if

	break_top = 0
	for i=length(break_list) to base+1 by -1 do
		n=break_delay[i]
		break_delay[i] -= (n>0)
		if n>1 then
			if break_top = 0 then
				break_top = i
			end if
		elsif n=1 then
			backpatch(break_list[i],length(Code)+1)
		end if
	end for

	if break_top=0 then
	    break_top=base
	end if

	break_delay = break_delay[1..break_top]
	break_list = break_list[1..break_top]
end procedure

procedure PatchNList(integer base)
-- back-patch jump offsets for jumps to end of iteration in loops
	integer next_top,n

	if not length(continue_list) then
		return
	end if

	next_top = 0

	for i=length(continue_list) to base+1 by -1 do
		n=continue_delay[i]
		continue_delay[i] -= (n>0)
		if n>1 then
			if next_top = 0 then
				next_top = i
			end if
		elsif n=1 then
			backpatch(continue_list[i],length(Code)+1)
		end if
	end for

	if next_top=0 then
	    next_top=base
	end if

	continue_delay =continue_delay[1..next_top]
	continue_list = continue_list[1..next_top]
end procedure

procedure PatchXList(integer base)
-- back-patch jump offsets for jumps to end of loop
	integer exit_top,n

	if not length(exit_list) then
		return
	end if

	exit_top = 0

	for i=length(exit_list) to base+1 by -1 do
		n=exit_delay[i]
		exit_delay[i] -= (n>0)
		if n>1 then
			if exit_top = 0 then
				exit_top = i
			end if
		elsif n=1 then
			backpatch(exit_list[i],length(Code)+1)
		end if
	end for

	if exit_top=0 then
	    exit_top=base
	end if

	exit_delay = exit_delay [1..exit_top]
	exit_list = exit_list [1..exit_top]
end procedure

procedure putback(token t)
-- push a scanner token back onto the input stream
	backed_up_tok = append(backed_up_tok, t)
	
	if t[T_SYM] then
		putback_ForwardLine     = ForwardLine
		putback_forward_bp      = forward_bp
		putback_fwd_line_number = fwd_line_number
		
		-- An unknown name has noted its own place (see keyfind), so go back to that of
		-- the one before. Other tokens have noted nothing. One below 0 is a name that
		-- is looked up later.
		if last_fwd_line_number and t[T_SYM] > 0 and SymTab[t[T_SYM]][S_SCOPE] = SC_UNDEFINED then
			ForwardLine     = last_ForwardLine
			forward_bp      = last_forward_bp
			fwd_line_number = last_fwd_line_number
		end if
	end if
end procedure

sequence
	can_stack = {},
	idx_stack = {},
	tok_stack = {}

procedure start_recording()
	psm_stack &= Parser_mode
	can_stack = append(can_stack,canned_tokens)
	idx_stack &= canned_index
	tok_stack = append(tok_stack,backed_up_tok)
	canned_tokens = {}
	Parser_mode = PAM_RECORD
	clear_last()
end procedure

function restore_parser()
	integer n
	object tok
	sequence x

	n=Parser_mode
	x = canned_tokens
	canned_tokens = can_stack[$]
	can_stack     = can_stack[1..$-1]
	canned_index  = idx_stack[$]
	idx_stack     = idx_stack[1..$-1]
	Parser_mode   = psm_stack[$]
	psm_stack     = psm_stack[1..$-1]
	tok 		  = tok_stack[$]
	tok_stack 	  = tok_stack[1..$-1]
	clear_last()
	if n=PAM_PLAYBACK then
		return {}

	elsif n = PAM_NORMAL then
		use_private_list = 0
	end if
	if length(backed_up_tok) > 0 then
		return x[1..$-1]
	else
		return x
	end if
end function

procedure start_playback(sequence s)
	psm_stack &= Parser_mode
	can_stack = append(can_stack,canned_tokens)
	idx_stack &= canned_index
	tok_stack = append(tok_stack,backed_up_tok)
	canned_index = 1
	-- the end is a token, so that an expression stops there, also inside another playback
	canned_tokens = append( s, {PLAYBACK_ENDS, 0} )
	backed_up_tok = {}
	Parser_mode = PAM_PLAYBACK
end procedure

sequence parseargs_states={}
enum -- struct parseargs_states record
	PS_POSITION,
	PS_SCAN_LOCK,
	PS_USE_LIST,
	PS_ON_ARG,
	PS_VISIBLE

sequence private_list = {} -- the names of the arguments so far, of all calls that are being parsed
-- The parts of private_list, {first, last}, that the default value being read may use: the
-- arguments before it in its own call. If that call is itself in a default value, then what
-- that one may use comes next. The arguments of a call that is just around it do not count:
-- in f(1, g(2)), a default value of g has nothing to do with the arguments of f.
sequence visible = {}
export integer lock_scanner = 0
integer on_arg = 0
export sequence nested_calls = {}

procedure restore_parseargs_states()
	sequence s
	integer n

	s = parseargs_states[$]
	parseargs_states = parseargs_states[1..$-1]
	n=s[PS_POSITION]
	private_list = private_list[1..n]
	private_sym = private_sym[1..n]
	lock_scanner = s[PS_SCAN_LOCK]
	use_private_list = s[PS_USE_LIST]
	on_arg = s[PS_ON_ARG]
	visible = s[PS_VISIBLE]
	nested_calls = nested_calls[1..$-1]
end procedure

procedure save_parseargs_states()
	parseargs_states = append(parseargs_states,
				{length(private_list),lock_scanner,use_private_list,on_arg,visible})
end procedure

procedure default_may_use(integer from)
-- the default value of an argument is read next. Its call has its first argument at from
	visible = prepend(parseargs_states[$][PS_VISIBLE], {from, length(private_list)})
end procedure

procedure default_was_read()
	visible = parseargs_states[$][PS_VISIBLE]
end procedure

function read_recorded_token(integer n)
	token t
	integer p, prev_Nne
	if atom(Ns_recorded[n]) label "top if" then
		if use_private_list then
			p = 0
			for i = 1 to length( visible ) do
				p = find( Recorded[n], private_list[visible[i][1]..visible[i][2]] )
				if p then
					p += visible[i][1] - 1
					exit
				end if
			end for
			if p > 0 then -- the value of this parameter is known, use it
				if TRANSLATE
				and (private_sym[p] < 0
				or SymTab[private_sym[p]][S_MODE] = M_TEMP)
				then
					-- we're reusing a temp in a default parameter
					-- This will ensure we get an extra reference and that
					-- the source temp isn't recycled by the translator
					symtab_index ts = NewTempSym()
					Code &= { ASSIGN, private_sym[p], ts }
					return {VARIABLE, ts}
				else
					return {VARIABLE, private_sym[p]}
				end if

			end if
		end if

		prev_Nne = No_new_entry
		No_new_entry = 1
		
		if Recorded_sym[n] > 0 and  sym_scope( Recorded_sym[n] ) != SC_UNDEFINED then
			t = { sym_token( Recorded_sym[n] ), Recorded_sym[n] }
			break "top if"
		end if
		
		t = keyfind(Recorded[n],-1)
		if t[T_ID] = IGNORED then
	        p = Recorded_sym[n]
	        if p = 0 then
				-- a forward reference
				No_new_entry = 0
				t = keyfind( Recorded[n], -1 )
				No_new_entry = 1
				if t[T_ID] = IGNORED then
					CompileErr(VARIABLE_1_HAS_NOT_BEEN_DECLARED,{Recorded[n]})
				end if
			else
				t = {SymTab[p][S_TOKEN], p}
			end if
		end if
	else
		prev_Nne = No_new_entry
		No_new_entry = 1
		t = keyfind(Ns_recorded[n],-1, , 1)
		if t[T_ID] != NAMESPACE then
			p = Ns_recorded_sym[n]
			if p = 0 or sym_token( p ) != NAMESPACE then
				CompileErr(UNKNOWN_NAMESPACE_1_IN_DEFAULT_ARGUMENT, {Ns_recorded[n]})
			end if
			t = {NAMESPACE, p}
		end if

		t = keyfind(Recorded[n],SymTab[t[T_SYM]][S_OBJ])
		if t[T_ID] = IGNORED then
	        p = Recorded_sym[n]
	        if p = 0 then
	        	CompileErr(VARIABLE_1_HAS_NOT_BEEN_DECLARED,{Recorded[n]})
	        end if
		    t = {SymTab[p][S_TOKEN], p}
		end if
		n = t[T_ID]
		if n = VARIABLE then
			n = QUALIFIED_VARIABLE
		elsif n = FUNC then
			n = QUALIFIED_FUNC
		elsif n = PROC then
			n = QUALIFIED_PROC
		elsif n = TYPE then
			n = QUALIFIED_TYPE
		end if
		t[T_ID] = n
	end if
	No_new_entry = prev_Nne
  	return t
end function

function next_token()
-- read next scanner token
	token t
	sequence s

	if length(backed_up_tok) > 0 then
		t = backed_up_tok[$]
		backed_up_tok = eu:remove( backed_up_tok, length( backed_up_tok ) )
		if putback_fwd_line_number then
			
			ForwardLine     = putback_ForwardLine
			forward_bp      = putback_forward_bp
			fwd_line_number = putback_fwd_line_number
			
			putback_fwd_line_number = 0
			
		end if
	elsif Parser_mode = PAM_PLAYBACK then
		if canned_index <= length(canned_tokens) then
			t = canned_tokens[canned_index]
			if canned_index < length(canned_tokens) then
				canned_index += 1
	        else -- tape ended
	            s = restore_parser()
	        end if
	    else
	    	InternalErr(266)
		end if
		if t[T_ID] = RECORDED then
			-- with its name, as the symbol may be that of the argument: see arg_name()
			t = append( read_recorded_token(t[T_SYM]), Recorded[t[T_SYM]] )
		elsif t[T_ID] = DEF_PARAM then
        	for i=length(nested_calls) to 1 by -1 do
        	    if nested_calls[i] = t[T_SYM][2] then
					return {VARIABLE, private_sym[parseargs_states[i][PS_POSITION]+t[T_SYM][1]]}
				end if
			end for
			CompileErr(INTERNAL_NESTED_CALL_PARSING_ERROR)
		end if
	elsif lock_scanner then
		return {PLAYBACK_ENDS,0}
	else
	    t = Scanner()
	    if Parser_mode = PAM_RECORD then
	        canned_tokens = append(canned_tokens,t)
	    end if
	end if
	putback_fwd_line_number = 0
	return t
end function

integer forward_expr, lhs_length_rid

integer is_map_literal -- what the last Expr_list() found

function List_item()
-- parse an item of a list; return 0 if it is the $ that can end one
	integer found

	gListItem &= 1
	Expr()
	found = gListItem[$]
	gListItem = gListItem[1 .. $-1]
	return found
end function

-- What is known, without running the program, of the value on top of the stack when Code
-- was this long: that it is a record or a sequence of records. Each statement starts anew.
constant ANY_RECORDS = -1000000000 -- the type of {}: a sequence of whichever records
enum AS_IT_IS = 0, NEW_LAST, NEW_FIRST -- or only one element is not known yet
integer noted_sym = 0, noted_type = 0, noted_part = AS_IT_IS, noted_at = 0
integer known_part = AS_IT_IS
sequence arg_types = {}     -- for each call that is being parsed: of its arguments, as far as known
integer literal_type = 0

procedure note_type( integer value_type, integer part = AS_IT_IS )
	noted_sym = Top()
	noted_type = value_type
	noted_part = part
	noted_at = length( Code )
end procedure

function settled( integer value_type )
-- A record can be used in its own declaration, before its type is there.
	if value_type < 0 and value_type != ANY_RECORDS then
		symtab_pointer found = forward_type( -value_type )
		if found then
			return found
		end if
	end if
	return value_type
end function

function type_of( symtab_pointer sym )
-- the declared type of a variable, or 0
	if sym > 0 and SymTab[sym][S_MODE] = M_NORMAL and length( SymTab[sym] ) >= S_VTYPE then
		return settled( SymTab[sym][S_VTYPE] )
	end if
	return 0
end function

function known_type_of_top()
-- the type of the value on the stack: a record, a sequence of records, ANY_RECORDS, or 0
	symtab_pointer value = Top()
	known_part = AS_IT_IS
	if value = noted_sym and length( Code ) = noted_at then
		known_part = noted_part
		return noted_type
	end if
	integer value_type = type_of( value )
	if is_record_type( value_type ) then
		return value_type
	end if
	return 0
end function

function type_of_arg()
-- the type of the value on the stack, if all of it is known
	integer arg_type = known_type_of_top()
	if known_part != AS_IT_IS then
		return 0
	end if
	return arg_type
end function

function is_record_type( integer value_type )
	return value_type > 0 and (element_type( value_type ) or record_maker( value_type ))
end function

export function args_known( symtab_index sub, sequence types )
-- Does the routine have parameters that are records or sequences of them, and are the
-- arguments for all of these known to be right? Then it need not look at them again.
	integer found = FALSE
	if TRANSLATE then
		return FALSE
	end if
	symtab_pointer param = SymTab[sub][S_NEXT]
	for i = 1 to SymTab[sub][S_NUM_ARGS] do
		while SymTab[param][S_SCOPE] != SC_PRIVATE do
			param = SymTab[param][S_NEXT]
		end while
		integer param_type = type_of( param )
		if is_record_type( param_type ) then
			if i > length( types ) then
				return FALSE
			end if
			integer arg_type = settled( types[i] )
			if arg_type != param_type and (arg_type != ANY_RECORDS or not element_type( param_type )) then
				return FALSE
			end if
			found = TRUE
		end if
		param = SymTab[param][S_NEXT]
	end for
	return found
end function

function joined_type( integer a, integer b )
-- the type of a & b, if both are such sequences, or one is and the other an element for it
	if a = 0 or b = 0 then
		return 0
	elsif element_type( a ) then
		if b = a or b = ANY_RECORDS or b = element_type( a ) then
			return a
		end if
	elsif element_type( b ) then
		if a = ANY_RECORDS or a = element_type( b ) then
			return b
		end if
	elsif a = ANY_RECORDS and b != ANY_RECORDS then
		return record_list( b )
	elsif b = ANY_RECORDS then
		return record_list( a )
	end if
	return 0
end function

function Expr_list()
-- parse a (possibly empty) list of expressions, or of key => value pairs;
-- => alone is an empty list of pairs
	token tok
	integer n, item, is_map
	integer list_type = ANY_RECORDS -- of which all elements so far are

	is_map = FALSE
	literal_type = 0
	tok = next_token()
	if tok[T_ID] = MAP_ARROW then
		is_map_literal = TRUE
		return 0
	end if
	putback(tok)
	if tok[T_ID] = RIGHT_BRACE then
		is_map_literal = FALSE
		literal_type = ANY_RECORDS
		return 0
	else
		n = 0
		short_circuit -= 1
		while TRUE do
			item = List_item()
			n += item
			if item and list_type then
				integer one = known_type_of_top()
				if known_part = AS_IT_IS and record_list( one )
				and (list_type = ANY_RECORDS or list_type = record_list( one )) then
					list_type = record_list( one )
				else
					list_type = 0
				end if
			end if
			tok = next_token()
			if n = 1 and item and tok[T_ID] = MAP_ARROW then
				is_map = TRUE
			end if
			if is_map and item then
				putback(tok)
				tok_match(MAP_ARROW)
				if not List_item() then
					CompileErr(MSG__MUST_ONLY_APPEAR_BETWEEN__AND__OR_AS_THE_LAST_ITEM_IN_A_SEQUENCE_LITERAL)
				end if
				n += 1
				tok = next_token()
			end if
			if tok[T_ID] != COMMA then
				exit
			end if
		end while
		short_circuit += 1
	end if
	putback(tok)
	is_map_literal = is_map
	if is_map then
		list_type = 0
	end if
	literal_type = list_type
	return n
end function

procedure tok_match(integer tok, integer prevtok = 0)
-- match token or else syntax error
	token t
	sequence expected, actual, prevname

	t = next_token()
	if t[T_ID] != tok then
		expected = LexName(tok)
		actual = LexName(t[T_ID])
		if prevtok = 0 then
			CompileErr(SYNTAX_ERROR__EXPECTED_TO_SEE_POSSIBLY_1_NOT_2, {expected, actual})
		else
			prevname = LexName(prevtok)
			CompileErr(SYNTAX_ERROR__EXPECTED_TO_SEE_1_AFTER_2_NOT_3, {expected, prevname, actual})
		end if
	end if
end procedure

procedure tok_optional(integer tok)
-- match token or else put it back
	token t

	t = next_token()
	if t[T_ID] != tok then
		putback(t)
	end if
end procedure

procedure UndefinedVar(symtab_index s)
-- report a possibly undefined or multiply-defined symbol
	symtab_index dup
	sequence errmsg
	sequence rname
	sequence fname

	if SymTab[s][S_SCOPE] = SC_UNDEFINED then
		CompileErr(MSG_1_HAS_NOT_BEEN_DECLARED, {SymTab[s][S_NAME]})

	elsif SymTab[s][S_SCOPE] = SC_MULTIPLY_DEFINED then
		rname = SymTab[s][S_NAME]
		errmsg = ""
		-- extended error message
		for i = 1 to length(dup_globals) do
			dup = dup_globals[i]
			fname = known_files[SymTab[dup][S_FILE_NO]]
			errmsg &= "    " & fname & "\n"

		end for

		CompileErr(A_NAMESPACE_QUALIFIER_IS_NEEDED_TO_RESOLVE_1BECAUSE_2_IS_DECLARED_AS_A_GLOBALPUBLIC_SYMBOL_IN3, {rname, rname, errmsg})

	end if
end procedure

procedure WrongNumberArgs(symtab_index subsym, sequence only)
-- issue message for wrong number of arguments
	integer msgno

	if SymTab[subsym][S_NUM_ARGS] = 1 then
		if length(only) = 0 then
			msgno = 20
		else
			msgno = 237
		end if
	else
		if length(only) = 0 then
			msgno = 236
		else
			msgno = 238
		end if

	end if
	sequence hint = ""
	if SymTab[subsym][S_SCOPE] = SC_PREDEF and find(SymTab[subsym][S_NAME], {"print", "puts", "printf"}) then
		hint = "\nThe first one says where to: 1 is the screen, as in puts(1, \"Hello\\n\")."
	end if
	symtab_pointer maker = record_maker(subsym)
	if maker then
		hint = sprintf("\nTo make a %s, name the fields: %s(%s => ...).",
			{SymTab[subsym][S_NAME], SymTab[subsym][S_NAME], join(record_field_names(maker), " => ..., ")})
	end if
	CompileErr(GetMsgText(msgno) & hint, {SymTab[subsym][S_NAME], SymTab[subsym][S_NUM_ARGS]})
end procedure

procedure MissingArgs(symtab_index subsym)
	sequence eentry = SymTab[subsym]

	CompileErr(MSG_1_NEEDS_AT_LEAST_2_PARAMETERS_BUT_SOME_NONDEFAULTABLE_ARGUMENTS_ARE_MISSING, {eentry[S_NAME], eentry[S_DEF_ARGS][2]})
end procedure

export procedure Parse_default_arg( symtab_index subsym, integer arg, sequence fwd_private_list, sequence fwd_private_sym )
	symtab_index param = subsym
	on_arg = arg
	save_parseargs_states()
	nested_calls &= subsym

	for i = 1 to arg do
		param = SymTab[param][S_NEXT]
	end for

	private_list = fwd_private_list
	private_sym  = fwd_private_sym

	if atom(SymTab[param][S_CODE]) then  -- but no default set
		CompileErr(ARGUMENT_1_OF_2_3_WAS_OMITTED_BUT_THERE_IS_NO_DEFAULT_VALUE_DEFINED, {arg, SymTab[subsym][S_NAME], SymTab[param][S_NAME]})
	end if

	use_private_list = 1
	default_may_use(1)
	lock_scanner = 1
	start_playback(SymTab[param][S_CODE] )
	call_proc(forward_expr, {})

	add_private_symbol( Top(), SymTab[param][S_NAME] )
	lock_scanner = 0
	restore_parseargs_states()
end procedure

procedure Default_arg( symtab_index subsym, integer arg, symtab_index param )
-- Use the default value of an argument. Its value goes on the stack.
	object var_code
	if SymTab[subsym][S_OPCODE] then
		var_code = SymTab[subsym][S_CODE]
		if sequence( var_code ) then
			var_code = var_code[arg]
		end if
	else
		var_code = SymTab[param][S_CODE]
	end if
	if atom( var_code ) then
		CompileErr( ARGUMENT_1_WAS_OMITTED_BUT_THERE_IS_NO_DEFAULT_VALUE_DEFINED, arg )
	end if
	use_private_list = 1
	default_may_use( parseargs_states[$][PS_POSITION] + 1 )
	start_playback( var_code )
	lock_scanner = 1
	call_proc( forward_expr, {} )
	lock_scanner = 0
	default_was_read()
	backed_up_tok = {}
end procedure

procedure Named_args( symtab_index subsym, symtab_index param, integer first, sequence name )
-- Parse the arguments from number first on, which have names, and the ) after them. The
-- parser is after the first name and its =>. They are worked out in the order in which
-- they are written, and default values after that.
	integer n = SymTab[subsym][S_NUM_ARGS]
	sequence names = {}, values
	symtab_index s
	token tok
	object next_name = name
	if SymTab[subsym][S_OPCODE] then
		CompileErr( "[1] is built in, so its arguments have no names", {SymTab[subsym][S_NAME]} )
	end if
	s = SymTab[subsym][S_NEXT]
	for i = 1 to n do
		names = append( names, SymTab[s][S_NAME] )
		s = SymTab[s][S_NEXT]
	end for
	values = repeat( 0, n )
	sequence value_types = values
	while TRUE do
		if atom( next_name ) then
			CompileErr( "an argument after one with a name needs a name too, such as [1] => ...", {names[$]} )
		end if
		integer place = find( next_name, names )
		if place = 0 then
			CompileErr( no_such_name( subsym ),
				{maker_or_name( subsym ), next_name, join( names, ", " )} )
		elsif place < first or values[place] != 0 then
			CompileErr( "[1] gets its argument [2] twice", {call_name( subsym ), next_name} )
		end if
		use_private_list = Parser_mode != PAM_NORMAL
		call_proc( forward_expr, {} )
		value_types[place] = type_of_arg()
		values[place] = Pop()
		TempKeep( values[place] )
		tok = next_token()
		if tok[T_ID] != COMMA then
			putback( tok )
			tok_match( RIGHT_ROUND )
			exit
		end if
		next_name = arg_name( is_maker( subsym ) )
	end while
	s = param
	for i = first to n do
		s = SymTab[s][S_NEXT]
		if values[i] then
			Push( values[i] )
		else
			Default_arg( subsym, i, s )
			value_types[i] = type_of_arg()
		end if
		arg_types[$] &= value_types[i]
		on_arg += 1
		private_list = append( private_list, names[i] )
		private_sym &= Top()
	end for
end procedure

procedure ParseArgs(symtab_index subsym)
-- parse arguments for a function, type or procedure call
	integer n, fda, lnda
	token tok
	symtab_index s
	object var_code
	sequence name

	n = SymTab[subsym][S_NUM_ARGS]
	if sequence(SymTab[subsym][S_DEF_ARGS]) then
		fda = SymTab[subsym][S_DEF_ARGS][1]
		lnda = SymTab[subsym][S_DEF_ARGS][2]
	else
		fda = 0
		lnda = 0
	end if
	s = subsym

	save_parseargs_states()
	nested_calls &= subsym
	lock_scanner = 0
	on_arg = 0

	short_circuit -= 1
	for i = 1 to n do
		object arg = arg_name( is_maker( subsym ) )
		if sequence( arg ) then
			Named_args( subsym, s, i, arg )
			short_circuit += 1
			restore_parseargs_states()
			return
		end if

	  	tok = next_token()

		if tok[T_ID] = QUESTION_MARK or tok[T_ID] = COMMA then
			-- defaulted arg
			
			if tok[T_ID] = QUESTION_MARK then
				tok = next_token()
				if tok[T_ID] != RIGHT_ROUND and tok[T_ID] != COMMA then
					CompileErr( BADLYFORMED_LIST_OF_PARAMETERS__EXPECTED__OR)
				elsif tok[T_ID] = RIGHT_ROUND then
					putback( tok )
				end if
			else
				-- TODO: warning here?
			end if
			if SymTab[subsym][S_OPCODE] then
				if atom(SymTab[subsym][S_CODE]) then
					var_code = 0
				else
					var_code = SymTab[subsym][S_CODE][i]
				end if
				name = ""
			else
				s = SymTab[s][S_NEXT]
				var_code = SymTab[s][S_CODE]
				name = SymTab[s][S_NAME]
			end if

			if atom(var_code) then  -- but no default set
				CompileErr(ARGUMENT_1_WAS_OMITTED_BUT_THERE_IS_NO_DEFAULT_VALUE_DEFINED,i)
			end if

			use_private_list = 1
			default_may_use( parseargs_states[$][PS_POSITION] + 1 )
			start_playback(var_code)
			lock_scanner=1

			-- read the default tokens
			Expr()
			lock_scanner=0
			default_was_read()
			arg_types[$] &= type_of_arg()
			on_arg += 1
			private_list = append(private_list,name)
			private_sym &= Top()
			backed_up_tok = {tok} -- ????
			

		elsif tok[T_ID] != RIGHT_ROUND then
			-- It's a real arg
			if SymTab[subsym][S_OPCODE] then
				name = ""
			else
				s = SymTab[s][S_NEXT]
				name = SymTab[s][S_NAME]
			end if
			-- If we're reading default, we don't want to drop out before we're actually done
			use_private_list = Parser_mode != PAM_NORMAL
			putback(tok)
			Expr()
			arg_types[$] &= type_of_arg()
			on_arg += 1
			private_list = append(private_list,name)
			private_sym &= Top()
		end if

		if on_arg != n then
			if tok[T_ID] = RIGHT_ROUND then
				putback( tok )
			end if
			tok = next_token()
			if tok[T_ID] != COMMA and tok[T_ID] != QUESTION_MARK then
				--
		  		if tok[T_ID] = RIGHT_ROUND then
		  			-- not as many actual args as formal args
					if fda=0 then
						WrongNumberArgs(subsym, "")
					elsif i<lnda then
						MissingArgs(subsym)
					end if
					lock_scanner = 1
					use_private_list = 1

					-- read as many as are left
					while on_arg < n do
						on_arg += 1
						if SymTab[subsym][S_OPCODE] then
							if atom(SymTab[subsym][S_CODE]) then
								var_code = 0
							else
								var_code = SymTab[subsym][S_CODE][on_arg]
							end if

							name = ""
						else

							s = SymTab[s][S_NEXT]
							var_code = SymTab[s][S_CODE]
							name = SymTab[s][S_NAME]
						end if
						if sequence(var_code) then
						-- some defaulted arg follows with a default value
							putback( tok )
							default_may_use( parseargs_states[$][PS_POSITION] + 1 )
							start_playback(var_code)

							-- read the recorded tokens
							Expr()
							arg_types[$] &= type_of_arg()
							if on_arg < n then
								private_list = append(private_list,name)
								private_sym &= Top()
							end if
						else -- just not enough args
							CompileErr(ARGUMENT_1_WAS_OMITTED_BUT_THERE_IS_NO_DEFAULT_VALUE_DEFINED, on_arg)
						end if
		  		    end while
					-- all missing args had default values
					short_circuit += 1
					if backed_up_tok[$][T_ID] = PLAYBACK_ENDS then
						backed_up_tok = {}
					end if

					restore_parseargs_states()

					return
				else
					putback(tok)
					tok_match(COMMA)
				end if
			end if
		end if

	end for
	tok = next_token()
	short_circuit += 1
	if tok[T_ID] != RIGHT_ROUND then
		if tok[T_ID] = COMMA then
			WrongNumberArgs(subsym, "only ")
		else
			putback(tok)
			tok_match(RIGHT_ROUND)
		end if
	end if

	restore_parseargs_states()
end procedure

procedure Forward_var( token tok, integer init_check = -1, integer op = tok[T_ID] )
	integer ref
	ref = new_forward_reference( VARIABLE, tok[T_SYM], op )
	emit_opnd( - ref )
	if init_check != -1 then
		Forward_InitCheck( tok, init_check )
	end if
	
end procedure

function is_reserved( token tok )
-- Is it a reserved word, such as type? A field can have such a name.
	if tok[T_SYM] <= 0 or tok[T_ID] = RECORDED or tok[T_ID] = ARG_NAME then
		return 0
	end if
	if length( SymTab[tok[T_SYM]] ) < S_NAME then
		return 0
	end if
	return SymTab[tok[T_SYM]][S_SCOPE] = SC_KEYWORD
end function

function arg_name( integer short = 0 )
-- If the next argument has a name, as in f(size => 5), return the name, and leave the
-- parser after the =>. Otherwise return 0.
-- With short, for the fields of a record, an argument that is just a variable has the name
-- of the variable: rock(x, y) is rock(x => x, y => y). The parser stays before it. With
-- short = 2 it is not known yet whether this makes a record, and the name is in a list.
	token tok = next_token(), arrow
	sequence name
	if tok[T_ID] = ARG_NAME then
		-- in a default value, that was recorded below
		tok_match( MAP_ARROW )
		return Recorded[tok[T_SYM]]
	end if
	if not find( tok[T_ID], {VARIABLE, FUNC, PROC, TYPE, RECORDED} ) and not is_reserved( tok ) then
		putback( tok )
		return 0
	end if
	arrow = next_token()
	if arrow[T_ID] != MAP_ARROW then
		putback( arrow )
		putback( tok )
		if not short or not find( arrow[T_ID], {COMMA, RIGHT_ROUND} )
		or not find( tok[T_ID], {VARIABLE, RECORDED} ) then
			return 0
		end if
		if tok[T_ID] = RECORDED then
			name = Recorded[tok[T_SYM]]
		elsif length( tok ) > T_SYM then
			name = tok[$]
		else
			name = SymTab[tok[T_SYM]][S_NAME]
		end if
		if short = 2 then
			return {name}
		end if
		return name
	end if
	if tok[T_ID] = RECORDED then
		name = Recorded[tok[T_SYM]]
		canned_tokens[$-1] = {ARG_NAME, tok[T_SYM]} -- it is no variable to look for later
	else
		name = SymTab[tok[T_SYM]][S_NAME]
		if SymTab[tok[T_SYM]][S_SCOPE] = SC_UNDEFINED then
			remove_symbol( tok[T_SYM] )
		end if
	end if
	return name
end function

procedure Forward_call(token tok, integer opcode = PROC_FORWARD )
	integer args = 0
	symtab_index proc = tok[T_SYM]
	integer tok_id = tok[T_ID]
	-- When recording a default argument, the routine's name is the last
	-- identifier recorded so far. Remember it now, because its arguments
	-- may record more names before the forward reference is created.
	integer recorded_name = length( Recorded_sym )
	remove_symbol( proc )
	short_circuit -= 1
	sequence names = {}, types = {}
	integer any_name = 0, any_short = 0
	while 1 do
		object name = arg_name( 2 )
		if sequence( name ) and sequence( name[1] ) then
			any_short = 1
		elsif sequence( name ) then
			any_name = 1
		else
			tok = next_token()
			if tok[T_ID] = RIGHT_ROUND then
				exit
			end if
			if any_name then
				CompileErr( "an argument after one with a name needs a name too, such as [1] => ...", {names[$]} )
			end if
			if tok[T_ID] = COMMA then
				emit_opnd( 0 ) -- clean this up later
				names &= 0
				types &= 0
				args += 1
				continue
			end if
			putback( tok )
		end if
		call_proc( forward_expr, {} )
		names = append( names, name )
		types &= type_of_arg()
		args += 1

		tok = next_token()
		if tok[T_ID] = RIGHT_ROUND then
			exit
		elsif tok[T_ID] != COMMA then
			CompileErr( EXPECTED__OR )
		end if
	end while

	integer fc_pc = length( Code ) + 1
	emit_opnd( args )

	op_info1 = proc
	if tok_id = QUALIFIED_VARIABLE then
		set_qualified_fwd( SymTab[proc][S_FILE_NO] )
	else
		set_qualified_fwd( -1 )
	end if
	forward_call_recorded_name = recorded_name
	if any_name or any_short then
		forward_call_arg_names = names
	end if
	if OpTypeCheck and not any_name then
		forward_call_arg_types = types
	end if
	-- it may change any variable
	SymTab[CurrentSub][S_EFFECT] = or_bits( SymTab[CurrentSub][S_EFFECT], E_LATER )
	emit_op( opcode )
	forward_call_recorded_name = 0
	forward_call_arg_names = 0
	forward_call_arg_types = {}
	if not TRANSLATE then
		if OpTrace then
			emit_op(UPDATE_GLOBALS)
		end if
	end if
	short_circuit += 1
end procedure

function has_names()
-- Is this call one that makes a record: do its arguments have names, or are there none? The
-- parser is after the (. A single variable is no name: person(x) asks whether x is a person.
	token first = next_token()
	integer found = first[T_ID] = RIGHT_ROUND
	if not found and (find( first[T_ID], {VARIABLE, FUNC, PROC, TYPE, RECORDED, ARG_NAME} )
	or is_reserved( first )) then
		token second = next_token()
		found = second[T_ID] = MAP_ARROW
			or (second[T_ID] = COMMA and find( first[T_ID], {VARIABLE, RECORDED} ))
		putback( second )
	end if
	putback( first )
	return found
end function

function type_name( symtab_pointer var )
-- "an integer" and so on for a variable that cannot have a routine in it, or ""
	if length( SymTab[var] ) < S_VTYPE then
		return "" -- an argument that a default value uses can be any value
	end if
	symtab_pointer t = SymTab[var][S_VTYPE]
	if t <= 0 then
		return ""
	elsif find( t, {integer_type, atom_type, sequence_type, string_type, map_type} ) then
		return with_article( SymTab[t][S_NAME] )
	elsif record_maker( t ) then
		return with_article( call_name( record_maker( t ) ) )
	elsif element_type( t ) then
		return "a sequence"
	end if
	return ""
end function

export procedure check_callable( symtab_index var )
-- before a call of the routine in a variable
	sequence name = type_name( var )
	if length( name ) then
		CompileErr( "[1] is [2], and only a routine can be called\n" &
			"(A variable for a function or a procedure is declared with: routine [1])", {SymTab[var][S_NAME], name} )
	end if
end procedure

export constant NO_NAMES_IN_CALL = "[1] is a variable, so it is not known here which names the arguments have. Give all of them, in order"

export procedure note_params( symtab_index sub )
-- call_func() and call_proc() of a translated program may get this routine
	if SymTab[sub][S_NUM_ARGS] > last_max_params then
		last_max_params = SymTab[sub][S_NUM_ARGS]
	end if
	if last_routine_id = 0 then
		last_routine_id = 1
	end if
end procedure

function routine_as_value( token tok )
-- The value that the name of a routine without parentheses stands for: a symbol
	symtab_index sub = tok[T_SYM]
	UndefinedVar( sub )
	if SymTab[sub][S_SCOPE] = SC_PREDEF then
		CompileErr( "[1] needs its arguments here: [1](...). A built-in routine is not a value\n" &
			"(To pass it on, write a function that calls it, and pass that.)", {SymTab[sub][S_NAME]} )
	end if
	note_params( sub )
	return routine_value( sub )
end function

procedure Value_call( token tok, integer opcode )
-- parse the rest of a call of the routine in a variable, after the (
	symtab_pointer var = tok[T_SYM]
	integer args = 0
	if var < 0 then
		-- a default value calls an argument, and that is a name that comes later
		var = - new_forward_reference( VARIABLE, var )
	else
		UndefinedVar( var )
		check_callable( var )
		SymTab[var][S_USAGE] = or_bits( SymTab[var][S_USAGE], U_READ )
		InitCheck( var, TRUE )
	end if
	short_circuit -= 1
	tok = next_token()
	if tok[T_ID] != RIGHT_ROUND then
		putback( tok )
		while 1 do
			tok = next_token()
			putback( tok )
			if tok[T_ID] = COMMA or sequence( arg_name() ) then
				CompileErr( NO_NAMES_IN_CALL, {name_of( var )} )
			end if
			call_proc( forward_expr, {} )
			args += 1
			tok = next_token()
			if tok[T_ID] = RIGHT_ROUND then
				exit
			elsif tok[T_ID] != COMMA then
				CompileErr( EXPECTED__OR )
			end if
		end while
	end if
	emit_opnd( args )
	op_info1 = var
	-- it can be any routine
	SymTab[CurrentSub][S_EFFECT] = or_bits( SymTab[CurrentSub][S_EFFECT], E_ALL_EFFECT )
	emit_op( opcode )
	if not TRANSLATE then
		if OpTrace then
			emit_op(UPDATE_GLOBALS)
		end if
	end if
	short_circuit += 1
end procedure

procedure Object_call( token tok )
	token tok2, tok3
	symtab_index sym

	tok2 = next_token()
	if tok2[T_ID] = VARIABLE or tok2[T_ID] = QUALIFIED_VARIABLE then
		tok3 = next_token()
		if tok3[T_ID] = RIGHT_ROUND then
			-- what we are looking for
			sym = tok2[T_SYM]
			if SymTab[sym][S_SCOPE] = SC_UNDEFINED then
				Forward_var( tok2 )
			else
				SymTab[sym][S_USAGE] = or_bits(SymTab[sym][S_USAGE], U_READ)
				-- don't emit an INIT_CHECK, so object() can see if it is NOVALUE or not
				emit_opnd(sym)
			end if
			putback( tok3 )

		elsif tok3[T_ID] = COMMA then
			-- give a sane error message
			WrongNumberArgs(tok[T_SYM], "")

		elsif tok3[T_ID] = LEFT_ROUND then
			if SymTab[tok2[T_SYM]][S_SCOPE] = SC_UNDEFINED then
				Forward_call( tok2, FUNC_FORWARD )
			else
				Value_call( tok2, CALL_VALUE_FUNC )
			end if
		else
			-- since we can only put back
			-- one token, and we already took
			-- two, we need to manually do the
			-- parse args ourselves.
			-- The only possible valid case is
			-- a variable followed by a slice
			sym = tok2[T_SYM]
			if SymTab[sym][S_SCOPE] = SC_UNDEFINED then
				Forward_var( tok2, TRUE )
			else
				SymTab[sym][S_USAGE] = or_bits(SymTab[sym][S_USAGE], U_READ)
				InitCheck(sym, TRUE)
				emit_opnd(sym)
			end if


			putback( tok3 )
			Subscripts( sym )
		end if
		tok_match( RIGHT_ROUND )
	else
		putback(tok2)
		ParseArgs(tok[T_SYM])
	end if
end procedure

procedure Function_call( token tok )
--	token tok2, tok3
	integer id, scope, opcode, e
	sequence types

	id = tok[T_ID]
	if id = FUNC or id = TYPE then
		-- to warn if not in include tree
		UndefinedVar( tok[T_SYM] )
	end if

	e = SymTab[tok[T_SYM]][S_EFFECT]
	if tok[T_SYM] and SymTab[tok[T_SYM]][S_SCOPE] = SC_PREDEF and SymTab[tok[T_SYM]][S_OPCODE] = MACHINE_FUNC then
		-- known when its arguments are: see below
	elsif e then
		-- the routine we are calling has side-effects
		SymTab[CurrentSub][S_EFFECT] = or_bits(SymTab[CurrentSub][S_EFFECT], e)

		if may_skip > 0 and
				  and_bits(e, E_ALL_EFFECT) and find(id, FUNC_TOKS) then
			Warning(219, short_circuit_warning_flag,
				{abbreviate_path(known_files[current_file_no]), line_number,SymTab[tok[T_SYM]][S_NAME]})
		end if
	end if
	tok_match(LEFT_ROUND)
	if id = TYPE or id = QUALIFIED_TYPE then
		symtab_pointer maker = record_maker( tok[T_SYM] )
		if maker and has_names() then
			tok = {FUNC, maker} -- person(name => "Ann") makes one
		end if
	end if
	scope = SymTab[tok[T_SYM]][S_SCOPE]
	opcode = SymTab[tok[T_SYM]][S_OPCODE]
	arg_types = append( arg_types, {} )
	if equal(SymTab[tok[T_SYM]][S_NAME],"object") and scope = SC_PREDEF then
		-- handled specially to check for uninitialized variables
		Object_call( tok )
	else
		ParseArgs(tok[T_SYM])
	end if
	types = arg_types[$]
	arg_types = eu:remove( arg_types, length( arg_types ) )

	if scope = SC_PREDEF then
		emit_op(opcode)
		if length( types ) and types[1] then
			if find( opcode, {reserved:APPEND, PREPEND} ) and types[1] = ANY_RECORDS then
				if record_list( types[$] ) then
					note_type( record_list( types[$] ) )
				end if
			elsif not element_type( types[1] ) then
				-- it is a record
			elsif find( opcode, {HEAD, TAIL, REMOVE} )
			or (find( opcode, {reserved:APPEND, PREPEND} ) and types[$] = element_type( types[1] )) then
				note_type( types[1] )
			elsif opcode = reserved:APPEND then
				note_type( types[1], NEW_LAST )
			elsif opcode = PREPEND then
				note_type( types[1], NEW_FIRST )
			end if
		end if
		if opcode = MACHINE_FUNC and Last_op() != MAP_AT then
			-- MAP_AT only looks. The type map of std/map.e is made of it, and the
			-- translator leaves out the calls to types without side-effects.
			SymTab[CurrentSub][S_EFFECT] = or_bits(SymTab[CurrentSub][S_EFFECT], e)
		end if
	else
		op_info1 = tok[T_SYM]
-- 		emit_op(PROC)
		known_args = OpTypeCheck and args_known( tok[T_SYM], types )
		emit_or_inline()
		known_args = FALSE
		if not TRANSLATE then
			if OpTrace then
				emit_op(UPDATE_GLOBALS)
			end if
		end if
		if is_maker( tok[T_SYM] ) then
			note_type( made_type( tok[T_SYM] ) )
		end if
	end if
end procedure

procedure emit_last_place()
-- $, or the end of [i..]: the length of the list that the subscript is for
	if lhs_ptr and length( current_sequence ) = 1 then
		call_proc( lhs_length_rid, {} )
	else
		emit_op( DOLLAR )
	end if
end procedure

function Subscript()
-- Parse a subscript, after its [ and with its ]. Its value or values go on the stack.
-- Return 1 for a slice: [i..j], or without one of the two for the start or the end.
	token tok
	subs_depth += 1
	tok = next_token()
	if tok[T_ID] = SLICE then
		emit_opnd( NewIntSym( 1 ) )
	else
		putback( tok )
		call_proc( forward_expr, {} )
		tok = next_token()
	end if
	integer slice = tok[T_ID] = SLICE
	if slice then
		tok = next_token()
		putback( tok )
		if tok[T_ID] = RIGHT_SQUARE then
			emit_last_place()
		else
			call_proc( forward_expr, {} )
		end if
	else
		putback( tok )
	end if
	tok_match( RIGHT_SQUARE )
	subs_depth -= 1
	return slice
end function

function Field( token tok, symtab_pointer record_type )
-- Parse the rest of .name, after a value of this type, or 0 if that is not known. Its
-- name goes on the stack, as a subscript. Return the type of the field, or 0.
	symtab_pointer maker = record_maker( record_type ), field_type = 0
	sequence name = SymTab[tok[T_SYM]][S_OBJ]
	if maker then
		symtab_pointer field = record_field( maker, name )
		if field = 0 then
			CompileErr( "[1] has no field [2]. It has: [3]\n" &
				"(If it may have [2] all the same, write [4] in place of .[2].)",
				{with_article( call_name( maker ) ), name, join( record_field_names( maker ), ", " ), `["` & name & `"]`} )
		end if
		field_type = settled( SymTab[field][S_VTYPE] )
	elsif element_type( record_type ) then
		CompileErr( "a sequence has no field [1]. Each [2] in it has: [3]. Say which one, as in [4]",
			{name, call_name( record_maker( element_type( record_type ) ) ),
			join( record_field_names( record_maker( element_type( record_type ) ) ), ", " ), "x[i]." & name} )
	end if
	token after = next_token()
	if after[T_ID] = LEFT_ROUND then
		CompileErr( "a function in a field cannot be called with .[1](...)\n" &
			"Put it in a variable first: routine f = x.[1]. Then use f(...).",
			{name} )
	end if
	putback( after )
	emit_opnd( tok[T_SYM] )
	return field_type
end function

procedure Subscripts( symtab_pointer list )
-- Parse any number of [i], [i..j] and .name after the value on the stack, which is list.
-- (That is the symbol itself for a variable that may come later.)
	token tok = next_token()
	if tok[T_ID] = LEFT_SQUARE or tok[T_ID] = FIELD then
		symtab_pointer known_type = type_of( list )
		integer old_lhs_ptr = lhs_ptr
		lhs_ptr = FALSE
		short_circuit -= 1
		current_sequence = append( current_sequence, list )
		while tok[T_ID] = LEFT_SQUARE or tok[T_ID] = FIELD do
			integer slice = FALSE
			if tok[T_ID] = FIELD then
				known_type = Field( tok, known_type )
			else
				slice = Subscript()
				if not slice then
					known_type = element_type( known_type )
				elsif not element_type( known_type ) then
					known_type = 0
				end if
			end if
			current_sequence = eu:remove( current_sequence, length( current_sequence ) )
			if slice then
				emit_op( RHS_SLICE )
				current_sequence = append( current_sequence, Top() )
			else
				emit_op( RHS_SUBS ) -- adds to current_sequence
			end if
			tok = next_token()
		end while
		current_sequence = eu:remove( current_sequence, length( current_sequence ) )
		short_circuit += 1
		lhs_ptr = old_lhs_ptr
		if known_type > 0 and (record_maker( known_type ) or element_type( known_type )) then
			note_type( known_type )
		end if
	end if
	putback( tok )
end procedure

function in_format( symtab_index text )
-- a part of a text as printf() needs it
	sequence part = SymTab[text][S_OBJ]
	for i = length( part ) to 1 by -1 do
		if part[i] = '%' then
			part = part[1..i] & part[i..$]
		end if
	end for
	return part
end function

procedure Text_with_values( symtab_index first_part )
-- Parse $"text {value} text {value %.2f} text", from after its first {. It becomes
-- sprintf( "text %v text %.2f text", {value, value} ).
	sequence format = in_format( first_part )
	integer n = 0
	token tok
	while 1 do
		call_proc( forward_expr, {} )
		n += 1
		tok = next_token()
		if tok[T_ID] = TEXT_FORMAT then
			format &= SymTab[tok[T_SYM]][S_OBJ]
			tok = next_token()
		else
			format &= "%v"
		end if
		if not find( tok[T_ID], {TEXT_PART, TEXT_END} ) then
			CompileErr( SYNTAX_ERROR__EXPECTED_TO_SEE_POSSIBLY_1_NOT_2, {"}", LexName( tok[T_ID] )} )
		end if
		format &= in_format( tok[T_SYM] )
		if tok[T_ID] = TEXT_END then
			exit
		end if
	end while
	op_info1 = n
	emit_op( RIGHT_BRACE_N )
	symtab_index values = Pop()
	TempKeep( values )
	emit_opnd( NewStringSym( format, 1 ) )
	emit_opnd( values )
	emit_op( SPRINTF )
end procedure

procedure Factor()
-- parse a factor in an expression
	token tok
	integer id, n
	symtab_index sym

	tok = next_token()
	id = tok[T_ID]
	if id = RECORDED then
		tok = read_recorded_token(tok[T_SYM])
		id = tok[T_ID]
	end if
	switch id label "factor" do
		case VARIABLE, QUALIFIED_VARIABLE then
			sym = tok[T_SYM]
			if sym < 0 or SymTab[sym][S_SCOPE] = SC_UNDEFINED then
				token forward = next_token()
				if forward[T_ID] = LEFT_ROUND then
					if sym < 0 then
						Value_call( tok, CALL_VALUE_FUNC )
					else
						Forward_call( tok, FUNC_FORWARD )
					end if
					Subscripts( Top() )
					break "factor"
				else
					putback( forward )
					Forward_var( tok, TRUE )
				end if

			else
				token after = next_token()
				if after[T_ID] = LEFT_ROUND then
					Value_call( tok, CALL_VALUE_FUNC )
					Subscripts( Top() )
					break "factor"
				end if
				putback( after )
				UndefinedVar(sym)
				SymTab[sym][S_USAGE] = or_bits(SymTab[sym][S_USAGE], U_READ)
				InitCheck(sym, TRUE)
				emit_opnd(sym)
			end if

			Subscripts( sym )

		case DOLLAR then
			tok = next_token()
			putback(tok)
			if tok[T_ID] = RIGHT_BRACE then
				gListItem[$] = 0
			else
				if subs_depth > 0 and length(current_sequence) then
					emit_last_place()
				else
					CompileErr(MSG__MUST_ONLY_APPEAR_BETWEEN__AND__OR_AS_THE_LAST_ITEM_IN_A_SEQUENCE_LITERAL)
				end if
 			end if

		case ATOM then
			emit_opnd(tok[T_SYM])

		case LEFT_BRACE then
			n = Expr_list()
			tok_match(RIGHT_BRACE)
			op_info1 = n
			n = is_map_literal
			integer list_type = literal_type
			emit_op(RIGHT_BRACE_N)
			if n then
				emit_op(MAP_LITERAL) -- from {key, value, key, value, ...}
			elsif list_type then
				note_type( list_type )
			end if
			Subscripts( Top() )

		case STRING then
			emit_opnd(tok[T_SYM])
			Subscripts( tok[T_SYM] )

		case TEXT_START then
			Text_with_values(tok[T_SYM])
			Subscripts( Top() )

		case LEFT_ROUND then
			call_proc(forward_expr, {})
			tok_match(RIGHT_ROUND)
			Subscripts( Top() )

		case FUNC, TYPE, QUALIFIED_FUNC, QUALIFIED_TYPE, PROC, QUALIFIED_PROC then
			token after = next_token()
			putback( after )
			if after[T_ID] != LEFT_ROUND then
				emit_opnd( routine_as_value( tok ) )
			elsif id = PROC or id = QUALIFIED_PROC then
				CompileErr( "[1] is a procedure, so [1](...) has no value", {SymTab[tok[T_SYM]][S_NAME]} )
			else
				Function_call( tok )
				Subscripts( Top() )
			end if

		case else
			CompileErr(SYNTAX_ERROR__EXPECTED_TO_SEE_AN_EXPRESSION_NOT_1,
				{LexName(id)})
	end switch
end procedure

procedure UFactor()
-- parse an optional unary op applied to a factor
	token tok

	tok = next_token()

	if tok[T_ID] = MINUS then
		Factor()
		emit_op(UMINUS)

	elsif tok[T_ID] = NOT then
		Factor()
		emit_op(NOT)

	elsif tok[T_ID] = PLUS then
		Factor()

	else
		putback(tok)
		Factor()

	end if
end procedure

function Term()
-- parse a term in an expression
	token tok

	UFactor()
	tok = next_token()
	while tok[T_ID] = reserved:MULTIPLY or tok[T_ID] = reserved:DIVIDE or tok[T_ID] = REMAINDER do
		UFactor()
		emit_op(tok[T_ID])
		tok = next_token()
	end while
	return tok
end function

function aexpr()
-- Parse an arithmetic expression
	token tok
	integer id

	tok = Term()
	while tok[T_ID] = PLUS or tok[T_ID] = MINUS do
		id = tok[T_ID]
		tok = Term()
		emit_op(id)
	end while
	return tok
end function

function cexpr()
-- Parse a concatenation expression
	token tok
	integer concat_count, value_type = 0

	tok = aexpr()
	concat_count = 0
	if tok[T_ID] = reserved:CONCAT then
		value_type = known_type_of_top()
		if known_part != AS_IT_IS then
			value_type = 0
		end if
	end if
	while tok[T_ID] = reserved:CONCAT do
		tok = aexpr()
		if value_type then
			value_type = joined_type( value_type, known_type_of_top() )
			if known_part != AS_IT_IS then
				value_type = 0
			end if
		end if
		concat_count += 1
	end while

	if concat_count = 1 then
		emit_op( reserved:CONCAT )

	elsif concat_count > 1 then
		op_info1 = concat_count+1
		emit_op(CONCAT_N)
	end if
	if value_type and concat_count then
		note_type( value_type )
	end if

	return tok
end function

-- Parse a relational expression
function rexpr()
	token tok
	integer id

	tok = cexpr()
	while (tok[T_ID] <= GREATER and tok[T_ID] >= LESS) or tok[T_ID] = SAME do
		id = tok[T_ID]
		tok = cexpr()
		if id = SAME then
			emit_same()
		else
			emit_op(id)
		end if
	end while
	return tok
end function

constant boolOps = {OR, AND, XOR}
export sequence ExprLine
export integer expr_bp
procedure Expr()
-- Parse a general expression
-- "and" and "or" skip their right side when a number on the left settles the answer.
-- In a condition (short_circuit > 0) only numbers will do. Elsewhere a list on the left
-- goes on to an operation on each of its elements.
	token tok
	integer id
	integer patch
	integer skipping = 0

	ExprLine = ThisLine
	expr_bp = bp
	id = -1
	patch = 0
	while TRUE do
		if id != -1 then
			if id != XOR then
				if short_circuit > 0 then
					if id = OR then
						emit_op(SC1_OR)
					else
						emit_op(SC1_AND)
					end if
					patch = length(Code)+1
					emit_forward_addr()
				else
					if id = OR then
						emit_op(SC1_OR_ANY)
					else
						emit_op(SC1_AND_ANY)
					end if
					patch = length(Code)+1
					emit_forward_addr()
				end if
				may_skip += 1
				skipping += 1
			end if
		end if

		tok = rexpr()

		if id != -1 then
			if id != XOR then
				if short_circuit > 0 then
					if tok[T_ID] != THEN and tok[T_ID] != DO then
						if id = OR then
							emit_op(SC2_OR)
						else
							emit_op(SC2_AND)
						end if
					else
						SC1_type = id -- if/while/elsif must patch
						emit_op(SC2_NULL)
					end if
					if TRANSLATE then
						emit_op(NOP1)   -- to get label here
					end if
					backpatch(patch, length(Code)+1)
				else
					emit_and_or(id)
					if TRANSLATE then
						emit_op(NOP1)   -- to get label here
					end if
					backpatch(patch, length(Code)+1)
				end if
			else
				emit_op(id)
			end if
		end if
		id = tok[T_ID]
		if not find(id, boolOps) then
			exit
		end if
	end while
	may_skip -= skipping
	putback(tok)
	SC1_patch = patch -- extra line
end procedure

forward_expr = routine_id("Expr")

function holds_strings( symtab_pointer which_type )
-- Is it string, or a type of the program's own whose parameter is one? A list of characters
-- becomes a string there.
	if which_type = string_type then
		return TRUE
	end if
	if which_type <= 0 or length( SymTab[which_type] ) < S_TOKEN
	or SymTab[which_type][S_TOKEN] = VARIABLE or not SymTab[which_type][S_NEXT] then
		return FALSE
	end if
	return SymTab[SymTab[which_type][S_NEXT]][S_VTYPE] = string_type
end function

procedure TypeCheck(symtab_index var)
-- emit code to type-check a var (after it has been assigned-to)
	integer which_type

	if var < 0 or SymTab[var][S_SCOPE] = SC_UNDEFINED then
		-- forward reference, so defer type check until later
		integer ref = new_forward_reference( TYPE_CHECK, var, TYPE_CHECK_FORWARD )
		Code &= { TYPE_CHECK_FORWARD, var, OpTypeCheck }
		return
	end if

	which_type = SymTab[var][S_VTYPE]
	if which_type = 0 then
		return	-- Not a typed identifier.
	end if
	if which_type > 0 and length(SymTab[which_type]) < S_TOKEN then
		return	-- Not a typed identifier.
	end if

	if which_type < 0 or SymTab[which_type][S_TOKEN] = VARIABLE  then
		integer ref = new_forward_reference( TYPE_CHECK, which_type, TYPE )
		Code &= { TYPE_CHECK_FORWARD, var, OpTypeCheck }

		return
	end if

	if holds_strings(which_type) then
		-- with or without type checks: this makes a list of characters a string
		op_info1 = var
		emit_op(STRING_CHECK)
		if which_type = string_type then
			return
		end if
	end if

	if TRANSLATE then
		if OpTypeCheck then
			switch which_type do
				case object_type, sequence_type then
					-- do nothing
				case atom_type then
					-- (these two do nothing without run_time_checks)
					op_info1 = var
					emit_op(ATOM_CHECK)
				case map_type then
					op_info1 = var
					emit_op(MAP_CHECK)
				case routine_type then
					op_info1 = var
					emit_op(ROUTINE_CHECK)
				case integer_type then
					-- need to do this to coerce atoms to integers
					op_info1 = var
					emit_op(INTEGER_CHECK)
				case else
					if SymTab[which_type][S_EFFECT] then
						-- only call user-defined types that have side-effects
						emit_opnd(var)
						op_info1 = which_type
						--emit_op(PROC)
						emit_or_inline()
						emit_op(TYPE_CHECK)
					end if
			end switch
		end if

	else
		if OpTypeCheck then
			if which_type != object_type then
				if which_type = integer_type then
						op_info1 = var
						emit_op(INTEGER_CHECK)

				elsif which_type = sequence_type then
						op_info1 = var
						emit_op(SEQUENCE_CHECK)

				elsif which_type = map_type then
						op_info1 = var
						emit_op(MAP_CHECK)

				elsif which_type = routine_type then
						op_info1 = var
						emit_op(ROUTINE_CHECK)

				elsif which_type = atom_type then
						op_info1 = var
						emit_op(ATOM_CHECK)

				else
						-- user-defined
						if SymTab[SymTab[which_type][S_NEXT]][S_VTYPE] =
						   integer_type then
							op_info1 = var
							emit_op(INTEGER_CHECK) -- need integer conversion
						elsif element_type( which_type ) then
							op_info1 = var
							emit_op(SEQUENCE_CHECK) -- its own parameter has that type
						end if
						emit_opnd(var)
						op_info1 = which_type
						emit_or_inline()
-- 						emit_op(PROC)
						emit_op(TYPE_CHECK)
				end if
			end if
		end if
	end if

	if TRANSLATE or not OpTypeCheck then
		op_info1 = var
		if which_type = sequence_type or
			SymTab[SymTab[which_type][S_NEXT]][S_VTYPE] = sequence_type then
			-- check sequences anyway, so we can avoid it on subscripting etc.
			emit_op(SEQUENCE_CHECK)

		elsif which_type = integer_type or
				 SymTab[SymTab[which_type][S_NEXT]][S_VTYPE] = integer_type then
				 -- check integers too
			emit_op(INTEGER_CHECK)
		end if
	end if
end procedure

procedure emit_lhs_length()
-- $ in a subscript on the left side. In g[i][j][$] = x it is the length of g[i][j].
	symtab_pointer list = lhs_operands[1]
	for i = 2 to length(lhs_operands) do
		Push(list)
		Push(lhs_operands[i])
		current_sequence = eu:remove(current_sequence, length(current_sequence))
		emit_op(RHS_SUBS) -- adds to current_sequence
		TempKeep(lhs_operands[i]) -- the assignment needs it too
		list = Pop()
	end for
	emit_op(DOLLAR)
	let_go_of_temp(list) -- as another holder of the list, it would make the assignment copy it
end procedure
lhs_length_rid = routine_id("emit_lhs_length")

function subscript_text( symtab_pointer subs )
-- a subscript, for the message about a value of the wrong type
	if subs > 0 then
		if length( SymTab[subs] ) >= S_NAME and sequence( SymTab[subs][S_NAME] )
		and length( SymTab[subs][S_NAME] ) and SymTab[subs][S_MODE] != M_TEMP then
			return "[" & SymTab[subs][S_NAME] & "]"
		elsif SymTab[subs][S_MODE] = M_CONSTANT and integer( SymTab[subs][S_OBJ] )
		and SymTab[subs][S_OBJ] > 0 then
			return sprintf( "[%d]", SymTab[subs][S_OBJ] )
		end if
	end if
	return "[...]"
end function

function hidden_var( sequence name, symtab_index type_sym = object_type )
-- a variable that the program cannot refer to
	symtab_index sym
	if TRANSLATE then
		-- see plain_name() in compile.e
		name = match_replace( ".", name, "_DOT_" )
		name = match_replace( "[", name, "_OPEN_" )
		name = match_replace( "]", name, "_CLOSE_" )
		name = match_replace( "$", name, "_LAST_" )
	else
		name = " " & name -- the space keeps it out of ex.err
	end if
	if CurrentSub = TopLevelSub then
		sym = NewEntry( name, 0, SC_LOCAL, VARIABLE, NBUCKETS + 1, 0, type_sym )
	else
		sym = NewEntry( name, param_num, SC_PRIVATE, VARIABLE, NBUCKETS + 1, 0, type_sym )
		param_num += 1
	end if
	if TRANSLATE then
		SymTab[sym][S_GTYPE] = CompileType( type_sym )
	end if
	SymTab[sym][S_USAGE] = U_USED
	Block_var( sym )
	return sym
end function

procedure Read_path( integer subs )
-- Read what the left side of an assignment has at its first subs subscripts. It goes on
-- the stack.
	Push( lhs_operands[1] )
	for i = 2 to subs + 1 do
		Push( lhs_operands[i] )
		emit_op( RHS_SUBS ) -- adds to current_sequence
		current_sequence = eu:remove( current_sequence, length( current_sequence ) )
		TempKeep( lhs_operands[i] ) -- the assignment needs it too
	end for
end procedure

procedure Write_path( integer subs, symtab_index value )
-- The opposite: put value there.
	Push( lhs_operands[1] )
	for i = 2 to subs + 1 do
		Push( lhs_operands[i] )
		TempKeep( lhs_operands[i] )
		if i = subs + 1 then
			Push( value )
			if subs = 1 then
				emit_op( ASSIGN_SUBS )
			else
				emit_op( PASSIGN_SUBS )
				TempFree( lhs_subs1_copy_temp )
			end if
		elsif i = 2 then
			emit_op( LHS_SUBS1 )
		else
			emit_op( LHS_SUBS )
		end if
	end for
end procedure

integer checked_value_rid
procedure Let_go( symtab_index value )
-- A hidden variable that keeps a list or a map would make the next change copy it.
	if not find( SymTab[value][S_VTYPE], {integer_type, atom_type} ) then
		emit_opnd( value )
		emit_opnd( NewIntSym( 0 ) )
		emit_op( ASSIGN )
	end if
end procedure

function needs_check( symtab_pointer field_type )
	if not OpTypeCheck or field_type = object_type then
		return FALSE
	end if
	return not TRANSLATE or field_type < 0 or SymTab[field_type][S_EFFECT] != 0
		or find( field_type, {integer_type, atom_type, sequence_type, map_type, string_type, routine_type} )
end function

procedure Check_given( symtab_pointer var, integer var_type, integer given_type, integer part, sequence name )
-- Check the type of a variable that has just got a value of which given_type is known, and
-- which part of it is not. To look at each element of a long sequence after every append()
-- would take too long, and they are known already.
	integer one = element_type( var_type )
	if one = 0 or (given_type != var_type and given_type != ANY_RECORDS) then
		TypeCheck( var )
	elsif part != AS_IT_IS and needs_check( one ) then
		emit_opnd( var )
		if part = NEW_LAST then
			name &= "[$]"
			emit_opnd( var )
			emit_op( LENGTH )
		else
			name &= "[1]"
			emit_opnd( NewIntSym( 1 ) )
		end if
		emit_op( RHS_SUBS ) -- adds to current_sequence
		current_sequence = eu:remove( current_sequence, length( current_sequence ) )
		symtab_index value = call_func( checked_value_rid, {one, name, 0, AS_IT_IS} )
		if Pop() then end if
		Let_go( value )
	end if
end procedure

function Checked_value( symtab_pointer field_type, sequence name, integer given_type = 0, integer part = 0 )
-- Check the type of the value on the stack, which is for a field of a record or an element
-- of a sequence of them. Put a variable with the value there instead, and return the
-- variable. The last two arguments are what is known: see Check_given().
	symtab_index value = hidden_var( name, field_type )
	if TRANSLATE then
		SymTab[value][S_GTYPE] = TYPE_OBJECT -- it becomes 0 below
	end if
	symtab_pointer given = Pop()
	TempKeep( given )
	emit_opnd( value )
	emit_opnd( given )
	emit_op( ASSIGN )
	Check_given( value, field_type, given_type, part, name )
	emit_opnd( value )
	return value
end function
checked_value_rid = routine_id("Checked_value")

procedure Assignment(token left_var)
-- parse an assignment statement
--
-- In g[i][j] = x, the subscripts and x are worked out first. Only then does the
-- code go into g: LHS_SUBS1 and LHS_SUBS make each list on the way unshared, and
-- keep a pointer to the place inside it. While they have that pointer, nothing
-- may run that could change g, or give one of those lists another holder.
	token tok
	integer subs, slice, assign_op
	boolean dangerous  -- tricky subscripted assignment

	left_sym = left_var[T_SYM]
	if SymTab[left_sym][S_SCOPE] = SC_UNDEFINED then
		Forward_var( left_var, ,ASSIGN )
		left_sym = Pop() -- pops off what forward var emitted, because it gets emitted later
	else
		UndefinedVar(left_sym)
		if SymTab[left_sym][S_SCOPE] = SC_LOOP_VAR or
		SymTab[left_sym][S_SCOPE] = SC_GLOOP_VAR then
			CompileErr(MAY_NOT_ASSIGN_TO_A_FORLOOP_VARIABLE)

		elsif SymTab[left_sym][S_MODE] = M_CONSTANT then
			CompileErr(MAY_NOT_CHANGE_THE_VALUE_OF_A_CONSTANT)

		elsif find(SymTab[left_sym][S_SCOPE], SCOPE_TYPES) then
			-- this helps us to optimize things below
			SymTab[CurrentSub][S_EFFECT] = or_bits(SymTab[CurrentSub][S_EFFECT],
											power(2, remainder(left_sym, E_SIZE)))
		end if

		SymTab[left_sym][S_USAGE] = or_bits(SymTab[left_sym][S_USAGE], U_WRITTEN)
	end if



	tok = next_token()
	subs = 0
	slice = FALSE

	dangerous = FALSE

	-- Process LHS subscripts and slice
	emit_opnd(left_sym)
	current_sequence = append(current_sequence, left_sym)
	lhs_operands = {left_sym}

	-- As long as the subscripts are the fields of records, their types are known. This is
	-- of the last one of those, and how many there are.
	symtab_pointer known_type = type_of(left_sym), checked_type = 0
	integer checked_subs = 0, is_field = FALSE
	sequence path = name_of(left_sym)

	while tok[T_ID] = LEFT_SQUARE or tok[T_ID] = FIELD do
		lhs_ptr = TRUE
		subs += 1
		if subs = 1 then
			InitCheck(left_sym, TRUE)
		end if
		is_field = tok[T_ID] = FIELD
		if is_field then
			known_type = Field(tok, known_type)
			if known_type then
				checked_type = known_type
				checked_subs = subs
				path &= "." & SymTab[tok[T_SYM]][S_OBJ]
			end if
		else
			slice = Subscript()
			known_type = element_type(known_type)
			if known_type and not slice then
				checked_type = known_type
				checked_subs = subs
				path &= subscript_text(Top())
			end if
		end if
		if slice then
			tok = next_token()
			exit  -- no further subs or slices allowed
		end if
		lhs_operands = append(lhs_operands, Top())
		tok = next_token()
	end while

	lhs_ptr = FALSE

	assign_op = tok[T_ID]
	if not find(assign_op, ASSIGN_OPS) then
		sequence lname = SymTab[left_var[T_SYM]][S_NAME]
		if assign_op = COLON then
			CompileErr(SYNTAX_ERROR__UNKNOWN_NAMESPACE_1_USED, {lname})
		else
			sequence hint = ""
			if assign_op = SAME then
				hint = "\nTo give a variable a value, write one =. (== asks whether two values are the same.)"
			end if
			CompileErr(GetMsgText(EXPECTED_TO_SEE_AN_ASSIGNMENT_AFTER_1_SUCH_AS__OR) & hint, {lname})
		end if
	end if

	if subs = 0 then
		-- not subscripted
		integer var_type = known_type, given_type, given_part
		if assign_op = EQUALS then
			Expr() -- RHS expression
			given_type = known_type_of_top()
			given_part = known_part
			InitCheck(left_sym, FALSE)
		else
			InitCheck(left_sym, TRUE)
			if left_sym > 0 then
				SymTab[left_sym][S_USAGE] = or_bits(SymTab[left_sym][S_USAGE], U_READ)
			end if
			emit_opnd(left_sym)
			Expr() -- RHS expression
			given_type = 0
			given_part = AS_IT_IS
			if assign_op = CONCAT_EQUALS and element_type(var_type) then
				given_type = joined_type(var_type, known_type_of_top())
				if known_part != AS_IT_IS then
					given_type = 0
				end if
			end if
			emit_assign_op(assign_op)
		end if
		emit_op(ASSIGN)
		Check_given(left_sym, var_type, given_type, given_part, path)
	else
		-- subscripted
		if is_field and checked_subs != subs and assign_op = EQUALS then
			-- .name does not add a key to a map. This stops if it is not there.
			Read_path(subs)
			symtab_pointer there = Pop()
			let_go_of_temp(there)
			Ignore_result(there)
		end if

		Expr() -- RHS expression
		integer given_type = known_type_of_top(), given_part = known_part

		symtab_pointer checked_value = 0
		integer check_later = FALSE
		if checked_subs then
			check_later = needs_check(checked_type) or holds_strings(checked_type)
			if checked_subs = subs and given_part = AS_IT_IS and element_type(checked_type)
			and ((assign_op = EQUALS and (given_type = checked_type or given_type = ANY_RECORDS))
			or (assign_op = CONCAT_EQUALS and joined_type(checked_type, given_type) = checked_type)) then
				check_later = FALSE -- each element is known to be right
			end if
		end if
		if check_later and checked_subs = subs then
			if assign_op != EQUALS and find(checked_type, {integer_type, atom_type}) then
				symtab_pointer value = Pop()
				TempKeep(value)
				Read_path(subs)
				Push(value)
				emit_assign_op(assign_op)
				assign_op = EQUALS
			end if
			if assign_op = EQUALS then
				checked_value = Checked_value(checked_type, path, given_type, given_part)
				check_later = FALSE
			end if
		elsif find(checked_type, {map_type, sequence_type}) then
			check_later = FALSE -- it still is one
		end if

		if subs > 1 then
			-- In g[i][j] = g, the right side is the variable itself, and does not
			-- count as another holder of the list. (It does for any other value: a
			-- temp has a reference of its own.) Then put x into a copy of g, and give
			-- g that copy. (Two forward references can be the same variable.)
			dangerous = Top() = left_sym or
				((left_sym < 0 or Top() < 0) and equal(name_of(left_sym), name_of(Top())))

			-- now go into the lists
			sequence last_operands = {Pop()}
			for i = 1 to 1 + slice do
				last_operands = prepend(last_operands, Pop())
			end for
			sequence places = {}
			for i = 1 to subs - 1 do
				places = prepend(places, Pop())
			end for
			for i = 1 to length(last_operands) do
				TempKeep(last_operands[i]) -- not free yet
			end for
			for i = 1 to length(places) do
				TempKeep(places[i])
			end for
			for i = 1 to length(places) do
				Push(places[i])
				if i > 1 then
					emit_op(LHS_SUBS)
				elsif dangerous then
					emit_op(LHS_SUBS1_COPY)
				else
					emit_op(LHS_SUBS1)
				end if
			end for
			for i = 1 to length(last_operands) do
				Push(last_operands[i])
			end for
		end if

		if slice then
			if assign_op != EQUALS then
				if subs = 1 then
					emit_op(ASSIGN_OP_SLICE)
				else
					emit_op(PASSIGN_OP_SLICE)
				end if
				emit_assign_op(assign_op)
			end if
			if subs = 1 then
				emit_op(ASSIGN_SLICE)
			else
				emit_op(PASSIGN_SLICE)
			end if
		else
			if assign_op = EQUALS then
				if subs = 1 then
					emit_op(ASSIGN_SUBS)
				else
					emit_op(PASSIGN_SUBS)
				end if
			else
				if subs = 1 then
					emit_op(ASSIGN_OP_SUBS)
				else
					emit_op(PASSIGN_OP_SUBS)
				end if
				emit_assign_op(assign_op)
				if subs = 1 then
					emit_op(ASSIGN_SUBS2)
				else
					emit_op(PASSIGN_SUBS)
				end if
			end if
		end if

		if subs > 1 then
			if dangerous then
				-- copy temp back into lhs var
				emit_opnd(left_sym)
				emit_opnd(lhs_subs1_copy_temp) -- will be freed
				emit_temp( lhs_subs1_copy_temp, NEW_REFERENCE )
				emit_op(ASSIGN)

			else
				TempFree(lhs_subs1_copy_temp)
			end if
		end if

		-- Before any check, let go of the temporary that has the element as it was: the
		-- interpreter lets a sequence grow where it is only if that is what comes next
		-- (element_target() in be_execute.c).
		if checked_value then
			flush_temps()
			Let_go(checked_value)
		elsif check_later then
			flush_temps(lhs_operands)
			-- the type of the field is one that a change inside it can break
			Read_path(checked_subs)
			checked_value = Checked_value(checked_type, path)
			if Pop() then end if
			if holds_strings(checked_type) then
				-- the check may have made it a string
				Write_path(checked_subs, checked_value)
			end if
			Let_go(checked_value)
		elsif checked_subs then
			-- the rest of the record is as it was
		elsif left_sym < 0 or SymTab[left_sym][S_VTYPE] = string_type
		or (OpTypeCheck and SymTab[left_sym][S_VTYPE] != sequence_type) then
			flush_temps()
			TypeCheck(left_sym)
		end if
	end if

	current_sequence = eu:remove( current_sequence, length( current_sequence ) )

	if not TRANSLATE then
		if OpTrace then
			emit_op(DISPLAY_VAR)
			emit_addr(left_sym)
		end if
	end if
end procedure

--**
-- Automatic handling of returning multiple items.
-- Only handles simple assignment.  No subs assignment!
procedure Multi_assign()
	
	sequence lhs_syms = {}
	sequence lhs_list = {} -- make sure we don't repeat anything
	token tok
	integer need_comma = 0
	while tok[T_ID] != RIGHT_BRACE with entry do
		
		if need_comma then
			putback( tok )
			tok_match( COMMA )
			tok = next_token()
		end if
		
		if tok[T_ID] = QUESTION_MARK then
			-- these will be ignored
			lhs_syms &= 0
		elsif tok[T_ID] = VARIABLE or tok[T_ID] = QUALIFIED_VARIABLE then
			lhs_syms &= tok[T_SYM]
			if SymTab[lhs_syms[$]][S_SCOPE] = SC_UNDEFINED then
				lhs_list = append( lhs_list, sym_name( lhs_syms[$] ) )
			else
				lhs_list &= lhs_syms[$]
			end if
		else
			CompileErr( A_VARIABLE_NAME_IS_EXPECTED_HERE)
		end if
		
		need_comma = 1
	entry
		tok = next_token()
	end while
	
	-- make sure we have no duplicates in the LHS
	if length( lhs_list ) != length( remove_dups( sort( lhs_list ) ) ) then
		CompileErr( DUPLICATE_MULTI_ASSIGN )
	end if
	tok_match( EQUALS )
	
	-- Get the RHS:
	Expr()
	
	symtab_index temp_sym = Pop()
	sequence temps = pop_temps()
	sequence outer_sequence = current_sequence -- each RHS_SUBS below adds to it
	if TRANSLATE then
		emit_opnd( temp_sym )
		emit_op( REF_TEMP )
	end if
	-- super simple...explicit subscript and assign...
	for i = 1 to length( lhs_syms ) do
		if lhs_syms[i] then
			if SymTab[lhs_syms[i]][S_SCOPE] = SC_UNDEFINED then
				Forward_var( { VARIABLE, lhs_syms[i]}, ,ASSIGN )
				lhs_syms[i] = Pop()
			else
				SymTab[lhs_syms[i]][S_USAGE] = or_bits(SymTab[lhs_syms[i]][S_USAGE], U_WRITTEN)
				
			end if
			emit_opnd( lhs_syms[i] )
			
			emit_opnd( temp_sym )
			emit_opnd( NewIntSym( i ) )
			emit_op( RHS_SUBS )
			integer len = length( Code )
			if Code[len] = temp_sym then
				-- RHS_SUBS may try to NOVALUE_TEMP our temp_sym...we don't want that
				Code = eu:remove( Code, len - 1, len )
			end if
			emit_op( ASSIGN )
			
			TypeCheck( lhs_syms[i] )
			
		end if
	end for
	
	current_sequence = outer_sequence
	push_temps( temps )
	flush_temps()
	
	if TRANSLATE then
		emit_opnd( temp_sym )
		emit_op( DEREF_TEMP )
	end if
end procedure


-- The try statements around the code that is being compiled. A return, exit,
-- continue, retry or break out of one jumps to code after it, because only there it
-- is known whether there is a finally to run first.
enum
	TRY_LEAVES,   -- {{RETURNF, EXIT and so on, blocks to leave, addresses of the jumps} ...}
	TRY_OPTIONAL, -- addresses of what becomes a TRY_END if there is a finally
	TRY_VALUE     -- the hidden variable for what is returned
sequence try_stack = {}

function Try_to_leave( integer blocks, integer block_type )
	object part = Next_try( blocks, block_type )
	if sequence( part ) and part[3] = EXIT_BLOCK then
		CompileErr( "a finally cannot be left by return, exit, continue, retry or break" )
	end if
	return part
end function

procedure Leave( integer how, integer blocks = -1 )
-- Emits the end of a return (RETURNF, RETURNP), EXIT, CONTINUE, RETRY or BREAK
-- statement. blocks is how many loops, or ifs and switches for BREAK, to leave.
	integer block_type = LOOP_BLOCK
	if how = BREAK then
		block_type = CONDITIONAL_BLOCK
	end if
	object part = Try_to_leave( blocks, block_type )
	if sequence( part ) then
		Leave_to( part[1] )
		if part[3] = TRY_CATCH then
			try_stack[$][TRY_OPTIONAL] &= length( Code ) + 1
			emit_op( NOP1 )
		end if
		emit_op( ELSE )
		integer n = 0
		sequence leaves = try_stack[$][TRY_LEAVES]
		for i = 1 to length( leaves ) do
			if leaves[i][1] = how and leaves[i][2] = part[2] then
				n = i
			end if
		end for
		if n = 0 then
			leaves = append( leaves, {how, part[2], {}} )
			n = length( leaves )
		end if
		leaves[n][3] &= length( Code ) + 1
		try_stack[$][TRY_LEAVES] = leaves
		emit_forward_addr()
		return
	end if

	switch how do
		case RETURNF, RETURNP then
			emit_op( how )

		case EXIT then
			Leave_blocks( blocks, LOOP_BLOCK )
			emit_op(EXIT)
			AppendXList(length(Code)+1)
			exit_delay &= blocks
			emit_forward_addr()    -- to be back-patched

		case CONTINUE then
			Leave_blocks( blocks, LOOP_BLOCK )
			emit_op(ELSE)
			if continue_addr[$+1-blocks] then -- address is known for while loops
				emit_addr(continue_addr[$+1-blocks])
			else  -- for loop increment code/repeat loop end of loop test
				AppendNList(length(Code)+1)
				continue_delay &= blocks
				emit_forward_addr()    -- to be back-patched
			end if

		case RETRY then
			Leave_blocks( blocks, LOOP_BLOCK )
			if loop_stack[$+1-blocks]=FOR then
				emit_op(RETRY) -- for Translator to emit a label at the right place
			else
				emit_op(ELSE)
			end if
			emit_addr(retry_addr[$+1-blocks])

		case BREAK then
			Leave_blocks( blocks, CONDITIONAL_BLOCK )
			emit_op(ELSE)
			AppendEList(length(Code)+1)
			break_delay &= blocks
			emit_forward_addr()    -- to be back-patched
	end switch
end procedure

procedure Return_statement()
-- Parse a return statement
	token tok
	integer pop
	if CurrentSub = TopLevelSub then
		CompileErr(RETURN_MUST_BE_INSIDE_A_PROCEDURE_OR_FUNCTION)
	end if

	integer
		last_op = Last_op(),
		last_pc = Last_pc()

	if not TRANSLATE then
		if OpTrace then
			emit_op(ERASE_PRIVATE_NAMES)
			emit_addr(CurrentSub)
		end if
	end if
	if SymTab[CurrentSub][S_TOKEN] != PROC then
		FuncReturn = TRUE
		if sequence( Try_to_leave( -1, 0 ) ) then
			emit_opnd( try_stack[$][TRY_VALUE] )
			Expr()
			emit_op( ASSIGN )
			flush_temps()
			Leave( RETURNF )
		else
			Expr()
			last_op = Last_op()
			last_pc = Last_pc()
			emit_op(RETURNF)
		end if
	else
		Leave( RETURNP )
	end if
	tok = next_token()
	putback(tok)
	NotReached(tok[T_ID], "return")
end procedure

function exit_level(token tok, integer flag)
-- determines optional parameter for continue/exit/retry/switch
	atom arg
	integer n
	integer num_labels
	integer negative = 0
	sequence labels

	if flag then
		labels = if_labels
	else
		labels = loop_labels
	end if
	num_labels = length(labels)

	if tok[T_ID] = MINUS then
		tok = next_token()
		negative = 1
	end if

	if tok[T_ID]=ATOM then
		arg = SymTab[tok[T_SYM]][S_OBJ]
		n = floor(arg)
		if negative then
			n = num_labels - n
		elsif n = 0 then
			n = num_labels
		end if
		if n<=0 or n>num_labels then
			CompileErr(EXITBREAK_ARGUMENT_OUT_OF_RANGE)
		end if
		return {n, next_token()}
	elsif tok[T_ID]=STRING then
		n = find(SymTab[tok[T_SYM]][S_OBJ],labels)
		if n = 0 then
			CompileErr(UNKNOWN_BLOCK_LABEL)
		end if
		return {num_labels + 1 - n, next_token()}
	else
		return {1, tok} -- no parameters
	end if
end function

procedure GLabel_statement()
	token tok
	object labbel
	object laddr
	integer n

	tok = next_token()

	if tok[T_ID] != STRING then
		CompileErr(A_LABEL_CLAUSE_MUST_BE_FOLLOWED_BY_A_CONSTANT_STRING)
	end if

	labbel = SymTab[tok[T_SYM]][S_OBJ]
	laddr = length(Code) + 1

	if find(labbel, goto_labels) then
		CompileErr(DUPLICATE_LABEL_NAME)
	end if

	goto_labels = append(goto_labels, labbel)
	goto_addr = append(goto_addr, laddr)
	label_block = append( label_block, top_block() )

	while n with entry do
		backpatch(goto_list[n], laddr)
		set_glabel_block( goto_ref[n], top_block() )
		goto_delay[n] = "" --clear it
		goto_line[n] = {-1,""} --clear it

	entry
		n = find(labbel, goto_delay)
	end while

	force_uninitialize( map:get( goto_init, labbel, {} ) )
	
	if TRANSLATE then
		emit_op(GLABEL)
		emit_addr(laddr)
	end if
end procedure

procedure Goto_statement()
-- Parse an exit statement
	token tok
	integer n
	integer num_labels

	tok = next_token()
	num_labels = length(goto_labels)

	if tok[T_ID]=STRING then
		n = find(SymTab[tok[T_SYM]][S_OBJ],goto_labels)
		if n = 0 then
			goto_delay &= {SymTab[tok[T_SYM]][S_OBJ]}
			goto_list &= length(Code)+2 --not 1???
			goto_line &= {{line_number,ThisLine}}
			goto_ref &= new_forward_reference( GOTO, top_block() )
			map:put( goto_init, SymTab[tok[T_SYM]][S_OBJ], get_private_uninitialized() )
			add_data( goto_ref[$], sym_obj( tok[T_SYM] ) )
			set_line( goto_ref[$], line_number, ThisLine, bp )
		else
			Goto_block( top_block(), label_block[n] )
		end if
		tok = next_token()
	else
		CompileErr(GOTO_STATEMENT_WITHOUT_A_STRING_LABEL)
	end if

	emit_op(GOTO)
	if n = 0 then
		emit_addr(0) -- to be back-patched
	else
		emit_addr(goto_addr[n])
	end if

	putback(tok)
	NotReached(tok[T_ID], "goto")
end procedure

procedure Exit_statement()
-- Parse an exit statement
	token tok
	sequence by_ref

	if not length(loop_stack) then
		CompileErr(EXIT_STATEMENT_MUST_BE_INSIDE_A_LOOP)
	end if

	by_ref = exit_level(next_token(),0) -- can't pass tok by reference
	Leave( EXIT, by_ref[1] )
	tok = by_ref[2]
	putback(tok)
end procedure

procedure Continue_statement()
-- Parse a continue statement
	token tok
	sequence by_ref
	integer loop_level

	if not length(loop_stack) then
		CompileErr(CONTINUE_STATEMENT_MUST_BE_INSIDE_A_LOOP)
	end if

	by_ref = exit_level(next_token(),0) -- can't pass tok by reference
	loop_level = by_ref[1]
	if continue_addr[$+1-loop_level] < 0 then
		-- it's in a switch statement
		CompileErr(CONTINUE_STATEMENT_MUST_BE_INSIDE_A_LOOP)
	end if
	Leave( CONTINUE, loop_level )

	tok = by_ref[2]
	putback(tok)

	NotReached(tok[T_ID], "continue")
end procedure

procedure Retry_statement()
-- Parse a retry statement
-- no backpatching here, since top of loop is always known
	sequence by_ref
	token tok

	if not length(loop_stack) then
		CompileErr(RETRY_STATEMENT_MUST_BE_INSIDE_A_LOOP)
	end if

	by_ref = exit_level(next_token(),0) -- can't pass tok by reference
	if loop_stack[$+1-by_ref[1]] != FOR and retry_addr[$+1-by_ref[1]] < 0 then
		-- it's in a switch statement
		CompileErr(RETRY_STATEMENT_MUST_BE_INSIDE_A_LOOP)
	end if
	Leave( RETRY, by_ref[1] )
	tok = by_ref[2]
	putback(tok)
	NotReached(tok[T_ID], "retry")
end procedure

function in_switch()
	if length( if_stack ) and if_stack[$] = SWITCH then
		return 1
	else
		return 0
	end if
end function

procedure Break_statement()
	token tok
	sequence by_ref

	if not length(if_labels) then
		CompileErr(GetMsgText(BREAK_STATEMENT_MUST_BE_INSIDE_A_IF_OR_A_SWITCH_BLOCK) &
			"\nTo leave a loop, write exit.")
	end if

	by_ref = exit_level(next_token(),1)
	Leave( BREAK, by_ref[1] )
	tok = by_ref[2]
	putback(tok)
	NotReached(tok[T_ID], "break")
end procedure

integer forward_Statement_list

function finish_block_header(integer opcode)
	token tok
	object labbel
	integer has_entry

	tok = next_token()
	has_entry=0

	if tok[T_ID] = WITH then
		tok = next_token()
		switch tok[T_ID] do
		    case ENTRY then
				if not (opcode = WHILE or opcode = LOOP) then
					CompileErr(MSG_WITH_ENTRY_IS_ONLY_VALID_ON_A_WHILE_OR_LOOP_STATEMENT)
				end if

			    has_entry = 1

			case FALLTHRU then
				if not opcode = SWITCH then
					CompileErr(MSG_WITH_FALLTHRU_IS_ONLY_VALID_IN_A_SWITCH_STATEMENT)
				end if

				switch_stack[$][SWITCH_FALLTHRU] = 1

			case else
			    CompileErr(AN_UNKNOWN_WITHWITHOUT_OPTION_HAS_BEEN_SPECIFIED)
        end switch

        tok = next_token()
	elsif tok[T_ID] = WITHOUT then
		tok = next_token()
		if tok[T_ID] = FALLTHRU then
			if not opcode = SWITCH then
				CompileErr(MSG_WITHOUT_FALLTHRU_IS_ONLY_VALID_IN_A_SWITCH_STATEMENT)
			end if

			switch_stack[$][SWITCH_FALLTHRU] = 0

		else
			CompileErr(AN_UNKNOWN_WITHWITHOUT_OPTION_HAS_BEEN_SPECIFIED)
		end if
        tok = next_token()
	end if

	labbel=0
	if tok[T_ID]=LABEL then
		tok = next_token()
		if tok[T_ID] != STRING then
			CompileErr(A_LABEL_CLAUSE_MUST_BE_FOLLOWED_BY_A_LITERAL_STRING)
		end if
		labbel = SymTab[tok[T_SYM]][S_OBJ]
		block_label( labbel )
		tok = next_token()
	end if
	if opcode = IF or opcode = SWITCH then
		if_labels = append(if_labels,labbel)
	else
		loop_labels = append(loop_labels,labbel)
	end if
	if block_index=length(block_list) then
	    block_list &= opcode
	    block_index += 1
	else
	    block_index += 1
	    block_list[block_index] = opcode
	end if
	if tok[T_ID]=ENTRY then
	    if has_entry then
	        CompileErr(DUPLICATE_ENTRY_CLAUSE_IN_A_LOOP_HEADER)
	    end if
	    has_entry=1
	    tok=next_token()
	end if
	if has_entry and (opcode = IF or opcode = SWITCH) then
		CompileErr(ENTRY_KEYWORD_IS_NOT_SUPPORTED_INSIDE_AN_IF_OR_SWITCH_BLOCK_HEADER)
	end if
	if opcode = IF then
		opcode = THEN
	else
		opcode = DO
	end if
	putback(tok)
	tok_match(opcode)
	return has_entry
end function


procedure If_statement()
-- parse an if statement with optional elsif's and optional else
	token tok
	integer prev_false
	integer prev_false2
	integer elist_base

	if_stack &= IF

	Start_block( IF )

	elist_base = length(break_list)
	short_circuit += 1
	SC1_type = 0
	Expr()

	sequence temps = get_temps()

	emit_op(IF)
	prev_false = length(Code)+1
	emit_forward_addr() -- to be patched
	prev_false2=finish_block_header(IF)  -- 0
	if SC1_type = OR then
		backpatch(SC1_patch-3, SC1_OR_IF)
		if TRANSLATE then
			emit_op(NOP1)  -- to get label here
		end if
		backpatch(SC1_patch, length(Code)+1)
	elsif SC1_type = AND then
		backpatch(SC1_patch-3, SC1_AND_IF)
		prev_false2 = SC1_patch
	end if
	short_circuit -= 1


	Statement_list()
	tok = next_token()

	while tok[T_ID] = ELSIF do
		Sibling_block( IF )


		emit_op(ELSE)
		AppendEList(length(Code)+1)
		break_delay &= 1
		emit_forward_addr()  -- to be patched
		if TRANSLATE then
			emit_op(NOP1)
		end if
		backpatch(prev_false, length(Code)+1)
		if prev_false2 != 0 then
			backpatch(prev_false2, length(Code)+1)
		end if

		StartSourceLine(TRUE)
		short_circuit += 1
		SC1_type = 0

		push_temps( temps )
		Expr()

		temps = get_temps( temps )

		emit_op(IF)
		prev_false = length(Code)+1
		prev_false2 = 0
		emit_forward_addr() -- to be patched
		if SC1_type = OR then
			backpatch(SC1_patch-3, SC1_OR_IF)
			if TRANSLATE then
				emit_op(NOP1)
			end if
			backpatch(SC1_patch, length(Code)+1)
		elsif SC1_type = AND then
			backpatch(SC1_patch-3, SC1_AND_IF)
			prev_false2 = SC1_patch
		end if
		short_circuit -= 1
		tok_match(THEN)


		Statement_list()
		tok = next_token()
	end while

	if tok[T_ID] = ELSE or length(temps[1]) then
		-- if there was no else, but temps were emitted during
		-- the initial if condition check, then we need to
		-- create a 'fake' else block to release those temps

		Sibling_block( IF )

		StartSourceLine(FALSE, , COVERAGE_SUPPRESS )
		emit_op(ELSE)
		AppendEList(length(Code)+1)
		break_delay &= 1
		emit_forward_addr() -- to be patched
		if TRANSLATE then
			emit_op(NOP1)
		end if
		backpatch(prev_false, length(Code)+1)
		if prev_false2 != 0 then
			backpatch(prev_false2, length(Code)+1)
		end if

		push_temps( temps )

		if tok[T_ID] = ELSE then
			Statement_list()
		else
			putback(tok)
		end if
	else
		putback(tok)
		if TRANSLATE then
			emit_op(NOP1)
		end if
		backpatch(prev_false, length(Code)+1)
		if prev_false2 != 0 then
			backpatch(prev_false2, length(Code)+1)
		end if
	end if

	tok_match(END)
	tok_match(IF, END)

	End_block( IF )

	if TRANSLATE then
		if length(break_list) > elist_base then
			emit_op(NOP1)  -- to emit label here
		end if
	end if
	PatchEList(elist_base)
	if_labels = if_labels[1..$-1]
	block_index -= 1
	if_stack = if_stack[1..$-1]

end procedure

procedure exit_loop(integer exit_base)
	PatchXList(exit_base)
	loop_labels = loop_labels[1..$-1]
	loop_stack = loop_stack[1..$-1]
	continue_addr = continue_addr[1..$-1]
	retry_addr = retry_addr[1..$-1]
	entry_addr = entry_addr[1..$-1]
	block_index -= 1
end procedure

procedure push_switch()
	if_stack &= SWITCH
	switch_stack = append( switch_stack,
			{
				{},          -- SWITCH_CASES
				{},          -- SWITCH_JUMP_TABLE
				0,           -- SWITCH_ELSE
				0,           -- SWITCH_PC
				0,           -- SWITCH_FALLTHRU
				0,           -- SWITCH_VALUE
				map:new(),   -- SWITCH_CASE_MAP
				{},          -- SWITCH_CASE_VALUES
				0,           -- SWITCH_JUMP_OFFSET
				{},          -- SWITCH_THISLINE
				{},          -- SWTICH_BP
				{},          -- SWITCH_LINE_NUMBER
				{},          -- SWITCH_CURRENT_FILE_NO
				$
			})
end procedure

procedure pop_switch( integer break_base )
--	loop_stack    = loop_stack[1..$-1]
--	loop_labels   = loop_labels[1..$-1]
	PatchEList( break_base )
	block_index -= 1
	if length(switch_stack[$][SWITCH_CASES]) > 0 then
		End_block( CASE )
	end if
	if_labels = if_labels[1..$-1]
	if_stack  = if_stack[1..$-1]
	switch_stack  = switch_stack[1..$-1]
end procedure

procedure add_case( object sym, integer sign )

	if sign < 0 then
		sym = -sym
	end if

	if find(sym, switch_stack[$][SWITCH_CASES] ) = 0 then
		switch_stack[$][SWITCH_CASES]            = append( switch_stack[$][SWITCH_CASES], sym )
		switch_stack[$][SWITCH_JUMP_TABLE]      &= length(Code) + 1
		switch_stack[$][SWITCH_THISLINE]        &= {ThisLine}
		switch_stack[$][SWITCH_BP]              &= bp
		switch_stack[$][SWITCH_LINE_NUMBER]     &= line_number
		switch_stack[$][SWITCH_CURRENT_FILE_NO] &= current_file_no

		if TRANSLATE then
			emit_addr( CASE )
			emit_addr( length( switch_stack[$][SWITCH_CASES] ) )
		end if
	else
		CompileErr( DUPLICATE_CASE_VALUE_USED)
	end if
end procedure

function else_case()
	return switch_stack[$][SWITCH_ELSE]
end function

procedure case_else()
	switch_stack[$][SWITCH_ELSE] = length(Code) + 1
	if TRANSLATE then
		emit_addr( CASE )
		emit_addr( 0 )
	end if

end procedure

integer fallthru_case = 0
procedure Case_statement()
	token tok
	symtab_index condition

	if not in_switch() then
		CompileErr( A_CASE_MUST_BE_INSIDE_A_SWITCH)
	end if

	if length(switch_stack[$][SWITCH_CASES]) > 0 then
		-- Not the first case in this switch so end the current block and start a new one.
		-- What only the cases before it give a value to has none here.
		stmt_nest -= 1
		InitDelete()
		stmt_nest += 1
		Sibling_block( CASE )

		if not switch_stack[$][SWITCH_FALLTHRU] and
		   not fallthru_case then
			-- This is not a 'fallthru' switch and the previous case did not
			-- end with a fallthru statement so we must insert a 'break' now.
			putback( {CASE, 0} )
			Break_statement()
			tok = next_token()
		end if
	else
		Start_block( CASE )
	end if

	StartSourceLine(TRUE, , COVERAGE_SUPPRESS)

	fallthru_case = 0
	integer start_line = line_number
	while 1 do

		if else_case() then
			CompileErr( A_CASE_BLOCK_CANNOT_FOLLOW_A_CASE_ELSE_BLOCK)
		end if
		maybe_namespace()
		tok = next_token()
		integer sign = 1
		if tok[T_ID] = MINUS then
			sign = -1
			tok = next_token()
		elsif tok[T_ID] = PLUS then
			tok = next_token()
		end if

		integer fwd
		if not find( tok[T_ID], {ATOM, STRING, ELSE} ) then

			integer symi = tok[T_SYM]
			fwd = -1
			if symi > 0 then
				if find(tok[T_ID] , VAR_TOKS) then
					if SymTab[symi][S_SCOPE] = SC_UNDEFINED then
						-- forward reference to a variable
						fwd = symi
					elsif SymTab[symi][S_MODE] = M_CONSTANT then
						fwd = 0
						if SymTab[symi][S_CODE] then
							tok[T_SYM] = SymTab[symi][S_CODE]
						end if
						SymTab[symi][S_USAGE] = or_bits( SymTab[symi][S_USAGE], U_READ )
					end if
				end if
			end if
		else
			fwd = 0
		end if

		if fwd < 0 then
			CompileErr( FOUND_1_BUT_EXPECTED_ELSE_AN_ATOM_STRING_CONSTANT_OR_ENUM, {find_category(tok[T_ID])})
		end if

		if tok[T_ID] = ELSE then
			if sign = -1 then
				CompileErr( EXPECTED_AN_ATOM_STRING_OR_A_CONSTANT_ASSIGNED_AN_ATOM_OR_A_STRING)
			end if
			if length(switch_stack[$][SWITCH_CASES]) = 0 then
				CompileErr( CASE_ELSE_CANNOT_BE_FIRST_CASE_IN_SWITCH)
			end if
			case_else()
			exit

		elsif fwd then
			integer fwdref = new_forward_reference( CASE, fwd )
			add_case( {fwdref}, sign )
			fwd:set_data( fwdref, switch_stack[$][SWITCH_PC] )

		else
			condition = tok[T_SYM]
			add_case( condition, sign )
		end if

		tok = next_token()
		if tok[T_ID] = THEN then
			tok = next_token()

			if tok[T_ID] = CASE then
				if switch_stack[$][SWITCH_FALLTHRU] then
					start_line = line_number
				else
					putback( tok )
					Warning(220, empty_case_warning_flag,
						{known_files[current_file_no], start_line} )
					exit
				end if
			else
				putback( tok )
				exit
			end if

		elsif tok[T_ID] != COMMA then
			CompileErr(EXPECTED_THEN_OR__NOT_1,{LexName(tok[T_ID])})

		end if
	end while
	StartSourceLine( TRUE )
	emit_temp( switch_stack[$][SWITCH_VALUE], NEW_REFERENCE )
	flush_temps()
end procedure

procedure Fallthru_statement()
	if not in_switch() then
		CompileErr( A_FALLTHRU_MUST_BE_INSIDE_A_SWITCH)
	end if
	tok_match( CASE )
	fallthru_case = 1
	Case_statement()
end procedure

-- We modified the value of something, and need to update translator info,
-- or else it may improperly optimize things.
procedure update_translator_info( symtab_index sym, integer all_ints, integer has_integer, integer has_atom, integer has_sequence )
	SymTab[sym][S_MODE] = M_TEMP    -- override CONSTANT for compile
	SymTab[sym][S_GTYPE] = TYPE_SEQUENCE
	SymTab[sym][S_SEQ_LEN] = length( SymTab[sym][S_OBJ] )

	if SymTab[sym][S_SEQ_LEN] > 0 then
		if all_ints then
			SymTab[sym][S_SEQ_ELEM] = TYPE_INTEGER

		elsif has_atom + has_sequence + has_integer > 1 then
			SymTab[sym][S_SEQ_ELEM] = TYPE_OBJECT

		elsif has_atom then
			SymTab[sym][S_SEQ_ELEM] = TYPE_ATOM

		else
			SymTab[sym][S_SEQ_ELEM] = TYPE_SEQUENCE
		end if

	else
		SymTab[sym][S_SEQ_ELEM] = TYPE_NULL
	end if
end procedure

procedure optimize_switch( integer switch_pc, integer else_bp, integer cases, integer jump_table )

	-- fix up the case values
	sequence values = switch_stack[$][SWITCH_CASES]
	atom min =  1e+300
	atom max = -1e+300
	integer all_ints = 1
	integer has_integer    = 0
	integer has_atom       = 0
	integer has_sequence   = 0
	integer has_unassigned = 0
	integer has_fwdref     = 0
	sequence unique_values = {}
	map unique_jumps = map:new()
	
	sequence jump = switch_stack[$][SWITCH_JUMP_TABLE]
	integer jump_offset = 0
	for i = 1 to length( values ) do
		if sequence( values[i] ) then
			has_fwdref = 1
			exit
		end if
		integer sym = values[i]
		integer sign
		
		if sym < 0 then
			sign = -1
			sym = -sym
		else
			sign = 1
		end if
		if not equal(SymTab[sym][S_OBJ], NOVALUE) then
			object value_i = sign * SymTab[sym][S_OBJ]
			values[i] = value_i
			if TRANSLATE then
				if Code[jump[i]-2] = CASE then
					jump_offset -=2
				else
					jump_offset = 0
				end if
			end if
			
			if find( value_i, map:get( unique_jumps, jump[i] + jump_offset, {}) ) then
				-- do nothing...duplicate value for the same jump target...warning?
				
			elsif find( value_i, unique_values ) then
				-- error!
				-- TODO: need to identify line, plus duplicate sym
				object v = ""
				if length( SymTab[sym] ) > S_NAME and sequence( sym_name( sym ) ) then
					v = sym_name( sym ) & " = " 
				end if
				
				v &= sprint( value_i )
				ThisLine        = switch_stack[$][SWITCH_THISLINE][i]
				bp              = switch_stack[$][SWITCH_BP][i]
				line_number     = switch_stack[$][SWITCH_LINE_NUMBER][i]
				current_file_no = switch_stack[$][SWITCH_CURRENT_FILE_NO][i]
				
				CompileErr("duplicate case value used in switch: [1]", {v})
			else
				
				unique_values   &= value_i
				map:put( unique_jumps, jump[i] + jump_offset, value_i, map:APPEND )
				
				if not is_integer( value_i ) then
					all_ints = 0
					if atom( value_i ) then
						has_atom = 1
					else
						has_sequence = 1
					end if
				else
					has_integer = 1

					if value_i < min then
						min = value_i
					end if

					if value_i > max then
						max = value_i
					end if
				end if
			end if
		else
			has_unassigned = 1
			exit
		end if
	end for

	if has_unassigned or has_fwdref then
		values = switch_stack[$][SWITCH_CASES]
	end if

	if switch_stack[$][SWITCH_ELSE] then
			Code[else_bp] = switch_stack[$][SWITCH_ELSE]
	else
		-- just go to the end
		Code[else_bp] = length(Code) + 1 + TRANSLATE
	end if

	if TRANSLATE then
		-- This prevents the translator from getting confused.  It might
		-- otherwise use this as a temp somewhere else, leading to wrong
		-- code being emitted.  A '0' should never be part of a real temp
		-- string.
		SymTab[cases][S_OBJ] &= 0

	end if

	integer else_target = Code[else_bp]
	integer opcode = SWITCH
	if has_unassigned or has_fwdref then
		opcode = SWITCH_RT

	elsif all_ints then
		atom delta = max - min
		-- disabled to fix ticket 944
		if 0 and not TRANSLATE and  delta < 1024 and delta >= 0 then
			opcode = SWITCH_SPI
-- 			sequence jump = switch_stack[$][SWITCH_JUMP_TABLE]
			sequence switch_table = repeat( else_target, delta + 1 )
			integer offset = min - 1
			for i = 1 to length( values ) do
				switch_table[values[i] - offset] = jump[i]
			end for
			Code[switch_pc + 2] = offset
			switch_stack[$][SWITCH_JUMP_TABLE] = switch_table
		else
			opcode = SWITCH_I
		end if
	end if

	Code[switch_pc] = opcode
	if opcode != SWITCH_SPI then
		SymTab[cases][S_OBJ] = values
		if TRANSLATE then
			update_translator_info( cases, all_ints, has_integer, has_atom, has_sequence )
		end if
	end if
	
	-- convert to relative offsets
	SymTab[jump_table][S_OBJ] = switch_stack[$][SWITCH_JUMP_TABLE] - switch_pc

end procedure

procedure Switch_statement()
	integer break_base
	symtab_index cases, jump_table
	integer else_bp
	integer switch_pc

	push_switch()
	break_base = length(break_list)

	Expr()
	switch_stack[$][SWITCH_VALUE] = Top()
	clear_temp( switch_stack[$][SWITCH_VALUE] )

	cases = NewStringSym( {-1, length(SymTab) } )

	emit_opnd( cases )

	jump_table = NewStringSym( {-2, length(SymTab) } )
	emit_opnd( jump_table )

	if finish_block_header(SWITCH) then end if

	switch_pc = length(Code) + 1
	switch_stack[$][SWITCH_PC] = switch_pc

	emit_op(SWITCH)
	emit_forward_addr()  -- the else
	else_bp = length( Code )

	token t
	t = next_token()
	if t[T_ID] = CASE then

		Case_statement()

		Statement_list()

	else
		putback(t)
	end if

	optimize_switch( switch_pc, else_bp, cases, jump_table )
	tok_match(END)
	tok_match(SWITCH, END)
	if TRANSLATE then
		emit_op(NOPSWITCH)
	end if

	if not else_case() then
		if not TRANSLATE then
			StartSourceLine( TRUE, , COVERAGE_SUPPRESS )
			emit_temp( switch_stack[$][SWITCH_VALUE], NEW_REFERENCE )
			flush_temps()
		end if

		Warning(221, no_case_else_warning_flag,
				{known_files[current_file_no], line_number})
	end if
	pop_switch( break_base )
end procedure

function get_private_uninitialized()
	sequence uninitialized = {}
	if CurrentSub != TopLevelSub then
		symtab_pointer s = SymTab[CurrentSub][S_NEXT]
		sequence pu = { SC_PRIVATE, SC_UNDEFINED }
		while s and find( SymTab[s][S_SCOPE], pu ) do
			if SymTab[s][S_SCOPE] = SC_PRIVATE and SymTab[s][S_INITLEVEL] = -1 then
				uninitialized &= s
			end if
			s = SymTab[s][S_NEXT]
		end while
	end if
	return uninitialized
end function

procedure While_statement()
-- Parse a while loop
	integer bp1
	integer bp2
	integer exit_base, next_base

	sequence uninitialized = get_private_uninitialized()
	
	entry_stack = append( entry_stack, uninitialized )
	
	Start_block( WHILE )

	exit_base = length(exit_list)
	next_base = length(continue_list)
	entry_addr &= length(Code)+1
	emit_op(NOP2) -- Entry_statement may patch this later
	emit_addr(0)
	if TRANSLATE then
		emit_op(NOPWHILE)
	end if
	bp1 = length(Code)+1
	continue_addr &= bp1
	short_circuit += 1
	SC1_type = 0
	Expr()
	optimized_while = FALSE
	emit_op(WHILE)
	short_circuit -= 1
	if not optimized_while then
		-- WHILE was emitted or combined into IFW op
		bp2 = length(Code)+1
		emit_forward_addr() -- will be patched
	else -- WHILE TRUE was optimized to nothing
		bp2 = 0
	end if
	if finish_block_header(WHILE)=0 then
		entry_addr[$]=-1
	end if

	loop_stack &= WHILE

	exit_base = length(exit_list)
	if SC1_type = OR then
		backpatch(SC1_patch-3, SC1_OR_IF)
		if TRANSLATE then
			emit_op(NOP1)
		end if
		backpatch(SC1_patch, length(Code)+1)
	elsif SC1_type = AND then
		backpatch(SC1_patch-3, SC1_AND_IF)
		AppendXList(SC1_patch)
		exit_delay &= 1
	end if
	retry_addr &= length(Code)+1

	sequence temps = pop_temps()

	push_temps( temps )

	Statement_list()
	PatchNList(next_base)
	tok_match(END)
	tok_match(WHILE, END)

	End_block( WHILE )

	StartSourceLine(TRUE)
	emit_op(ENDWHILE)
	emit_addr(bp1)
	if TRANSLATE then
		emit_op(NOP1)
	end if
	if bp2 != 0 then
		backpatch(bp2, length(Code)+1)
	end if
	exit_loop(exit_base)
	entry_stack = eu:remove( entry_stack, length( entry_stack ) )
	push_temps( temps )
end procedure

procedure Loop_statement()
-- Parse a loop-until loop
	integer bp1
	integer exit_base,next_base
	token t

	Start_block( LOOP )

	sequence uninitialized = get_private_uninitialized()
	entry_stack = append( entry_stack, uninitialized )

	exit_base = length(exit_list)
	next_base = length(continue_list)
	emit_op(NOP2) -- Entry_statement() may patch this
	emit_addr(0)
	if finish_block_header(LOOP) then
	    entry_addr &= length(Code)-1
	else
		entry_addr &= -1
	end if
	-- do ... until <expr> is implemented as:
	-- while 1 do ... if not (<expr>) then exit end if end while
	if TRANSLATE then
		emit_op(NOP1)
	end if
	bp1 = length(Code)+1
	retry_addr &= length(Code)+1
	continue_addr &= 0
	loop_stack &= LOOP

	Statement_list()

	End_block( LOOP )

	tok_match(UNTIL)
	if TRANSLATE then
		emit_op(NOP1)
	end if
	PatchNList(next_base)
	StartSourceLine(TRUE)
	short_circuit += 1
	SC1_type = 0
	Expr()
	if SC1_type = OR then
		backpatch(SC1_patch-3, SC1_OR_IF)
		if TRANSLATE then
		    emit_op(NOP1)  -- to get label here
		end if
		backpatch(SC1_patch, length(Code)+1)
	elsif SC1_type = AND then
		backpatch(SC1_patch-3, SC1_AND_IF)
	end if
	short_circuit -= 1
	emit_op(IF)
	emit_addr(bp1)
	if TRANSLATE then
		emit_op(NOP1)
	end if
	exit_loop(exit_base)

	tok_match(END)
	tok_match(LOOP, END)

end procedure

integer top_level_parser
integer live_ifdef = 0
sequence ifdef_lineno = {}

procedure Ifdef_statement()
	sequence option
	integer matched = 0, has_matched = 0,  in_matched = 0, dead_ifdef = 0, in_elsedef = 0
	token tok
	sequence keyw ="ifdef"

	live_ifdef += 1
	ifdef_lineno &= line_number

	integer parser_id
	if CurrentSub != TopLevelSub or length(if_labels) or length(loop_labels) then
		parser_id = forward_Statement_list
	else
		parser_id = top_level_parser
	end if

	while 1 label "top" do
		if matched = 0 and in_elsedef = 0 then
			integer negate = 0, conjunction = 0
			integer at_start = 1
			sequence prev_conj = ""

			while 1 label "deflist" do
				option = StringToken()
				if equal(option, "then") then
					if at_start = 1 then
						CompileErr(MSG_1_IS_MISSING_DEFINED_WORD_BEFORE_THEN, {keyw})
					elsif conjunction = 0 then
						if negate = 0 then
							exit "deflist"
						else
							CompileErr(MSG_1_THEN_FOLLOWS_NOT, {keyw})
						end if
					else
						CompileErr(MSG_1_THEN_FOLLOWS_2, {keyw, prev_conj})
					end if
				elsif equal(option, "not") then
					if negate = 0 then
						negate = 1
						continue "deflist"
					else
						CompileErr(MSG_1_DUPLICATE_NOT, {keyw})
					end if
				elsif equal(option, "and") then
					if at_start = 1 then
						CompileErr(MSG_1_IS_MISSING_DEFINED_WORD_BEFORE_AND, {keyw})
					elsif conjunction = 0 then
						conjunction = 1
						prev_conj = option
						continue "deflist"
					else
						CompileErr(MSG_1_AND_FOLLOWS_2,{keyw,prev_conj})
					end if
				elsif equal(option, "or") then
					if at_start = 1 then
						CompileErr(MSG_1_IS_MISSING_DEFINED_WORD_BEFORE_THEN, {keyw})
					elsif conjunction = 0 then
						conjunction = 2
						prev_conj = option
						continue "deflist"
					else
						CompileErr(MSG_1_OR_FOLLOWS_2, {keyw, prev_conj})
					end if
				elsif length(option) = 0 then
					if at_start = 1 then
						CompileErr(NO_WORD_WAS_FOUND_FOLLOWING_1, {keyw})
					else
						CompileErr(EXPECTING_POSSIBLY_THEN_NOT_END_OF_LINE)
					end if
				elsif not at_start and length(prev_conj) = 0 then
					CompileErr(MSG_1_NOT_UNDERSTOOD, {keyw})
				elsif t_identifier(option) = 0 then
					CompileErr(MSG_1_WORD_MUST_BE_AN_IDENTIFIER, {keyw})
				else
					at_start = 0
				end if

				integer this_matched = find(option, OpDefines)
				if negate then
					this_matched = not this_matched
					negate = 0
				end if

				if conjunction = 0 then
					matched = this_matched
				else
					if conjunction = 1 then
						matched = matched and this_matched
					elsif conjunction = 2 then
						matched = matched or this_matched
					end if
					conjunction = 0
					prev_conj = ""
				end if
			end while

			in_matched = matched
			if matched then
				No_new_entry = 0
				call_proc(parser_id, {})
			end if
		end if

		-- Read to END IFDEF or to the next ELSIFDEF which sets the loop
		-- up for another comparison.
		integer gotword = 0
		integer gotthen = 0
		integer if_lvl  = 0
		No_new_entry = not matched
		has_matched = has_matched or matched
		keyw = "elsifdef"
		while 1 do
			tok = next_token()
			if tok[T_ID] = END_OF_FILE then
				CompileErr(END_OF_FILE_REACHED_WHILE_SEARCHING_FOR_END_IFDEF_TO_MATCH_IFDEF_ON_LINE_1, ifdef_lineno[$])
			elsif tok[T_ID] = END then
				tok = next_token()
				if tok[T_ID] = IFDEF then
					if dead_ifdef then
						dead_ifdef -= 1
					else
						exit "top"
					end if
				elsif in_matched then
					-- we hit either an "end if" or some other kind of end statement that we shouldn't have.
					CompileErr(EXPECTING_END_IFDEF_TO_MATCH_IFDEF_ON_LINE_1, ifdef_lineno[$])
				else
					if tok[T_ID] = IF then
						if if_lvl > 0 then
							if_lvl -= 1
						else
							CompileErr(MISMATCHED_END_IF_SHOULD_THIS_BE_AN_END_IFDEF_TO_MATCH_IFDEF_ON_LINE_1, ifdef_lineno[$])
						end if
					end if
				end if
			elsif tok[T_ID] = IF then
				if_lvl += 1
			elsif tok[T_ID] = ELSE then
				if not in_matched then
					if if_lvl = 0 then
						CompileErr(MISMATCHED_ELSE_SHOULD_THIS_BE_AN_ELSEDEF_TO_MATCH_IFDEF_ON_LINE_1, ifdef_lineno[$])
					end if
				end if
			elsif tok[T_ID] = ELSIFDEF and not dead_ifdef then
				if has_matched then
					in_matched = 0
					No_new_entry = 1
					gotword = 0
					gotthen = 0
					while length(option) > 0 with entry do
						if equal(option, "then") then
							gotthen = 1
							exit
						else
							gotword = 1
						end if
					entry
						option = StringToken()
					end while
					if gotword = 0 then
						CompileErr(EXPECTING_A_WORD_TO_FOLLOW_ELSIFDEF)
					end if
					if gotthen = 0 then
						CompileErr(EXPECTING_THEN_ON_ELSIFDEF_LINE)
					end if
					read_line()
				else
					exit
				end if
			elsif tok[T_ID] = ELSEDEF then
				gotword = line_number
				option = StringToken()
				if length(option) > 0 then
					if line_number = gotword then
						CompileErr(NOT_EXPECTING_ANYTHING_ON_SAME_LINE_AS_ELSDEF)
					end if
					bp -= length(option)
				end if
				if not dead_ifdef then
					if has_matched then
						in_matched = 0
						No_new_entry = 1
						read_line()
					else
						No_new_entry = 0
						in_elsedef = 1
						call_proc(parser_id, {})
						tok_match(END)
						tok_match(IFDEF, END)
						live_ifdef -= 1
						ifdef_lineno = ifdef_lineno[1..$-1]
						return
					end if
				end if
			elsif tok[T_ID] = IFDEF then
				dead_ifdef += 1

			elsif tok[T_ID] = INCLUDE then
				-- Skip whatever is on rest of current line.
				read_line()

			elsif tok[T_ID] = CASE then
				-- Skip over whatever is next token. It could be 'else' which would confuse things.
				tok = next_token()

			end if
		end while
	end while

	live_ifdef -= 1
	ifdef_lineno = ifdef_lineno[1..$-1]
	No_new_entry = 0
end procedure

function SetPrivateScope(symtab_index s, symtab_index type_sym, integer n)
-- establish private scope for variable s in SymTab
-- (index may be changed - new value is returned)
	integer hashval, scope
	symtab_index t

	scope = SymTab[s][S_SCOPE]
	switch scope do
		case SC_PRIVATE then
			DefinedYet(s)
			Block_var( s )
			return s

		case SC_LOOP_VAR then
			DefinedYet(s)
			return s

		case SC_UNDEFINED, SC_MULTIPLY_DEFINED then
			SymTab[s][S_SCOPE] = SC_PRIVATE
			SymTab[s][S_VARNUM] = n
			SymTab[s][S_VTYPE] = type_sym
			if type_sym < 0 then
				register_forward_type( s, type_sym )
			end if
			Block_var( s )
			return s

		case SC_LOCAL, SC_GLOBAL, SC_PREDEF, SC_PUBLIC, SC_EXPORT then
			hashval = SymTab[s][S_HASHVAL]
			t = buckets[hashval]
			buckets[hashval] = NewEntry(SymTab[s][S_NAME], n, SC_PRIVATE,
										VARIABLE, hashval, t, type_sym)
			Block_var( buckets[hashval] )
			return buckets[hashval]

		case else
			InternalErr(267, {scope})

	end switch

	return 0
end function

function new_loop_var( symtab_index sym )
-- a variable that a program names in a loop over a map or a list
	if CurrentSub = TopLevelSub then
		DefinedYet( sym )
		if SymTab[sym][S_SCOPE] != SC_UNDEFINED then
			-- the other one keeps its own symbol
			integer hashval = SymTab[sym][S_HASHVAL]
			sym = NewEntry( SymTab[sym][S_NAME], 0, SC_GLOOP_VAR,
							VARIABLE, hashval, buckets[hashval], object_type )
			buckets[hashval] = sym
		end if
		SymTab[sym][S_SCOPE] = SC_GLOOP_VAR
		SymTab[sym][S_VTYPE] = object_type
		Block_var( sym )
	else
		sym = SetPrivateScope( sym, object_type, param_num )
		param_num += 1
		SymTab[sym][S_SCOPE] = SC_LOOP_VAR -- so it cannot be assigned to
	end if
	SymTab[sym][S_USAGE] = or_bits( SymTab[sym][S_USAGE], U_USED )
	return sym
end function

function is_in( token tok )
-- "in" is not a reserved word: programs may use it as a name
	if not find( tok[T_ID], ADDR_TOKS ) then
		return FALSE
	end if
	return equal( SymTab[tok[T_SYM]][S_NAME], "in" )
end function

procedure match_in( token tok )
	if not is_in( tok ) then
		CompileErr( SYNTAX_ERROR__EXPECTED_TO_SEE_POSSIBLY_1_NOT_2, {"in", LexName( tok[T_ID] )} )
	end if
end procedure

function second_loop_name( token first )
-- the name after the => or the comma in a for statement
	token second = next_token()
	if not find( second[T_ID], ADDR_TOKS ) then
		CompileErr( A_LOOP_VARIABLE_NAME_IS_EXPECTED_HERE )
	end if
	if equal( SymTab[first[T_SYM]][S_NAME], SymTab[second[T_SYM]][S_NAME] ) then
		CompileErr( ATTEMPT_TO_REDEFINE_1, {SymTab[second[T_SYM]][S_NAME]} )
	end if
	return second
end function

procedure Map_loop( token key_var )
-- Parse for key => value in map do ... end for, from after the =>
--
-- The loop goes through the map as it was at the start: a hidden variable keeps
-- that, and another says how far the loop is. The variables are in a block of
-- their own, around the loop's, because the loop's is left with each round.
	token value_var
	symtab_index map_sym, row_sym, key_sym, value_sym
	integer top, end_addr, exit_base, next_base

	value_var = second_loop_name( key_var )
	match_in( next_token() )

	Start_block( EXIT_BLOCK, "map loop" )
	map_sym = hidden_var( "loop_map" )
	row_sym = hidden_var( "loop_row" )

	emit_opnd( map_sym )
	Expr()
	emit_op( ASSIGN )
	emit_opnd( row_sym )
	emit_opnd( NewIntSym( 0 ) )
	emit_op( ASSIGN )
	flush_temps()

	key_sym = new_loop_var( key_var[T_SYM] )
	value_sym = new_loop_var( value_var[T_SYM] )

	Start_block( FOR )
	exit_base = length( exit_list )
	next_base = length( continue_list )
	if TRANSLATE then
		emit_op( NOPWHILE )
	end if
	top = length( Code ) + 1
	continue_addr &= top
	emit_op( MAP_NEXT )
	emit_addr( map_sym )
	emit_addr( row_sym )
	emit_addr( key_sym )
	emit_addr( value_sym )
	end_addr = length( Code ) + 1
	emit_forward_addr()
	if finish_block_header( FOR ) then
		CompileErr( ENTRY_IS_NOT_SUPPORTED_IN_FOR_LOOPS )
	end if
	entry_addr &= 0
	retry_addr &= length( Code ) + 1
	loop_stack &= WHILE -- to exit, continue and retry it is like one

	if not TRANSLATE and OpTrace then
		emit_op( DISPLAY_VAR )
		emit_addr( key_sym )
		emit_op( DISPLAY_VAR )
		emit_addr( value_sym )
	end if

	Statement_list()
	PatchNList( next_base )
	tok_match( END )
	tok_match( FOR, END )
	End_block( FOR )

	StartSourceLine( TRUE )
	emit_op( ENDWHILE )
	emit_addr( top )
	if TRANSLATE then
		emit_op( NOP1 )
	end if
	backpatch( end_addr, length( Code ) + 1 )
	exit_loop( exit_base )

	if not TRANSLATE and OpTrace then
		emit_op( ERASE_SYMBOL )
		emit_addr( key_sym )
		emit_op( ERASE_SYMBOL )
		emit_addr( value_sym )
	end if
	End_block( EXIT_BLOCK )
	-- from here on they are like any other variable
	integer scope = SC_PRIVATE
	if CurrentSub = TopLevelSub then
		scope = SC_LOCAL
	end if
	SymTab[key_sym][S_SCOPE] = scope
	SymTab[value_sym][S_SCOPE] = scope
end procedure

function counting_var( symtab_index sym )
-- the variable of a for loop that counts
	if CurrentSub = TopLevelSub then
		DefinedYet(sym)
		if SymTab[sym][S_SCOPE] = SC_PREDEF then
			-- the built-in keeps its own symbol
			integer hashval = SymTab[sym][S_HASHVAL]
			sym = NewEntry(SymTab[sym][S_NAME], 0, SC_GLOOP_VAR,
									VARIABLE, hashval, buckets[hashval], object_type)
			buckets[hashval] = sym
		end if
		SymTab[sym][S_SCOPE] = SC_GLOOP_VAR
		SymTab[sym][S_VTYPE] = object_type
	else
		sym = SetPrivateScope(sym, object_type, param_num)
		param_num += 1
		SymTab[sym][S_SCOPE] = SC_LOOP_VAR
		Pop_block_var()
	end if
	SymTab[sym][S_USAGE] = or_bits(SymTab[sym][S_USAGE], U_USED)
	return sym
end function

function counting_top( symtab_index loop_var_sym )
-- The top of a loop that counts: its start, limit and step are operands. Returns what
-- counting_end() needs.
	integer bp1, bp2
	sequence save_syms

	op_info1 = loop_var_sym
	emit_op(FOR)
	emit_addr(loop_var_sym)
	if finish_block_header(FOR) then
		CompileErr(ENTRY_IS_NOT_SUPPORTED_IN_FOR_LOOPS)
	end if
	entry_addr &= 0
	bp1 = length(Code)+1
	emit_addr(0) -- will be patched - don't straighten

	save_syms = Code[$-5..$-3] -- could be temps, but can't get rid of them yet
	for i = 1 to 3 do
		clear_temp( save_syms[i] )
	end for
	flush_temps()

	bp2 = length(Code)
	retry_addr &= bp2 + 1
	continue_addr &= 0

	loop_stack &= FOR

	if not TRANSLATE then
		if OpTrace then
			emit_op(DISPLAY_VAR)
			emit_addr(loop_var_sym)
		end if
	end if
	return {bp1, bp2, save_syms}
end function

procedure counting_end( symtab_index loop_var_sym, sequence top, integer end_op,
		integer next_base, integer exit_base )
-- the end of a loop that counts, from its end for
	tok_match(END)
	tok_match(FOR, END)

	End_block( FOR )

	StartSourceLine(TRUE, TRANSLATE)
	op_info1 = loop_var_sym
	op_info2 = top[2] + 1
	PatchNList(next_base)
	emit_op(end_op)
	backpatch(top[1], length(Code)+1)
	if not TRANSLATE then
		if OpTrace then
			emit_op(ERASE_SYMBOL)
			emit_addr(loop_var_sym)
		end if
	end if

	Hide(loop_var_sym)
	exit_loop(exit_base)
	for i = 1 to 3 do
		emit_temp( top[3][i], NEW_REFERENCE )
	end for
	flush_temps()
end procedure

procedure List_loop( token place_var, token tok )
-- Parse for element in list do ... end for, or for place, element in list do, from after
-- the comma or the in, which is tok
--
-- As in Map_loop(), a hidden variable keeps the list as it was at the start. The
-- interpreter has instructions for this loop. The Translator makes one that counts, as
-- a program would, so all that it does for those is done for this one too.
	token element_var = place_var
	symtab_index list_sym, place_sym, element_sym
	integer has_place = tok[T_ID] = COMMA
	integer exit_base, next_base

	if has_place then
		element_var = second_loop_name( place_var )
		tok = next_token()
	end if
	match_in( tok )

	Start_block( EXIT_BLOCK, "list loop" )
	list_sym = hidden_var( "loop_list", sequence_type )
	emit_opnd( list_sym )
	Expr()
	integer element = element_type( known_type_of_top() )
	if element = 0 or known_part != AS_IT_IS then
		element = object_type
	end if
	emit_op( ASSIGN )
	flush_temps()

	if TRANSLATE then
		emit_op( LIST_CHECK )
		emit_addr( list_sym )
		element_sym = new_loop_var( element_var[T_SYM] )
		SymTab[element_sym][S_VTYPE] = element
		Start_block( FOR )
		if has_place then
			place_sym = counting_var( place_var[T_SYM] )
		else
			place_sym = hidden_var( "loop_place" )
			Pop_block_var()
			SymTab[place_sym][S_SCOPE] = SC_LOOP_VAR
			if CurrentSub = TopLevelSub then
				SymTab[place_sym][S_SCOPE] = SC_GLOOP_VAR
			end if
		end if
		exit_base = length( exit_list )
		next_base = length( continue_list )
		emit_opnd( NewIntSym( 1 ) )
		emit_opnd( list_sym )
		emit_op( LENGTH )
		emit_opnd( NewIntSym( 1 ) )
		sequence top = counting_top( place_sym )
		emit_opnd( element_sym )
		emit_opnd( list_sym )
		emit_opnd( place_sym )
		emit_op( RHS_SUBS )
		current_sequence = eu:remove( current_sequence, length( current_sequence ) ) -- (it is for $)
		emit_op( ASSIGN )
		flush_temps()
		Statement_list()
		counting_end( place_sym, top, ENDFOR_INT_UP1, next_base, exit_base )

	else
		if has_place then
			place_sym = new_loop_var( place_var[T_SYM] )
			SymTab[place_sym][S_VTYPE] = integer_type
		else
			place_sym = hidden_var( "loop_place", integer_type )
		end if
		element_sym = new_loop_var( element_var[T_SYM] )
		SymTab[element_sym][S_VTYPE] = element
		Start_block( FOR )
		exit_base = length( exit_list )
		next_base = length( continue_list )
		emit_op( LIST_START )
		emit_addr( list_sym )
		emit_addr( place_sym )
		integer start_addr = length( Code ) + 1
		emit_forward_addr()
		if finish_block_header( FOR ) then
			CompileErr( ENTRY_IS_NOT_SUPPORTED_IN_FOR_LOOPS )
		end if
		integer body = length( Code ) + 1
		entry_addr &= 0
		retry_addr &= body
		continue_addr &= 0
		loop_stack &= FOR
		if OpTrace then
			if has_place then
				emit_op( DISPLAY_VAR )
				emit_addr( place_sym )
			end if
			emit_op( DISPLAY_VAR )
			emit_addr( element_sym )
		end if

		Statement_list()
		tok_match( END )
		tok_match( FOR, END )
		End_block( FOR )

		StartSourceLine( TRUE )
		PatchNList( next_base )
		backpatch( start_addr, length( Code ) + 1 )
		emit_op( LIST_NEXT )
		emit_addr( list_sym )
		emit_addr( place_sym )
		emit_addr( element_sym )
		emit_addr( body )
		exit_loop( exit_base )
		if OpTrace then
			if has_place then
				emit_op( ERASE_SYMBOL )
				emit_addr( place_sym )
			end if
			emit_op( ERASE_SYMBOL )
			emit_addr( element_sym )
		end if
	end if
	End_block( EXIT_BLOCK )

	-- from here on they are like any other variable
	integer scope = SC_PRIVATE
	if CurrentSub = TopLevelSub then
		scope = SC_LOCAL
	end if
	SymTab[element_sym][S_SCOPE] = scope
	SymTab[element_sym][S_VTYPE] = object_type
	if has_place and not TRANSLATE then
		SymTab[place_sym][S_SCOPE] = scope
	end if
end procedure

procedure For_statement()
-- Parse a for statement
	integer exit_base, next_base, end_op
	token tok, loop_var
	symtab_index loop_var_sym

	loop_var = next_token()
	if not find(loop_var[T_ID], ADDR_TOKS) then
		CompileErr(A_LOOP_VARIABLE_NAME_IS_EXPECTED_HERE)
	end if

	tok = next_token()
	if tok[T_ID] = MAP_ARROW then
		Map_loop( loop_var )
		return
	elsif tok[T_ID] = COMMA or is_in( tok ) then
		List_loop( loop_var, tok )
		return
	end if
	putback( tok )

	Start_block( FOR )
	tok_match(EQUALS)
	next_base = length(continue_list)
	Expr()
	tok_match(TO)
	exit_base = length(exit_list)
	Expr()
	tok = next_token()
	if tok[T_ID] = BY then
		Expr()
		end_op = ENDFOR_GENERAL -- will be set at runtime by FOR op
								-- loop var might not be integer
	else
		emit_opnd(NewIntSym(1))
		putback(tok)
		end_op = ENDFOR_INT_UP1
	end if

	loop_var_sym = counting_var( loop_var[T_SYM] )
	sequence top = counting_top( loop_var_sym )
	Statement_list()
	counting_end( loop_var_sym, top, end_op, next_base, exit_base )
end procedure

export function CompileType(symtab_index type_ptr)
-- Translator only: set the compile type for a variable
	integer t

	if type_ptr < 0 then
		-- forward reference.  patch it later
		return type_ptr
	end if

	if SymTab[type_ptr][S_TOKEN] = OBJECT then
		return TYPE_OBJECT

	elsif type_ptr = integer_type then
		return TYPE_ATOM

	elsif type_ptr = atom_type then
		return TYPE_ATOM

	elsif type_ptr = sequence_type or type_ptr = string_type then
		return TYPE_SEQUENCE

	elsif find( type_ptr, {object_type, map_type, routine_type} ) then
		return TYPE_OBJECT

	else
		-- user defined - look at type of the parameter of the type
		t = SymTab[SymTab[type_ptr][S_NEXT]][S_VTYPE]
		if t = integer_type then
			return TYPE_ATOM
		elsif t = atom_type then
			return TYPE_ATOM
		elsif t = sequence_type or t = string_type then
			return TYPE_SEQUENCE
		else
			return TYPE_OBJECT
		end if
	end if
end function

function get_assigned_sym()
-- call right after an assignment to get the sym that was assigned
-- 	a = Code[pc+1]
-- 	target = Code[pc+2]
-- 	val[target] = val[a]
	if not find( Code[$-2], {ASSIGN, ASSIGN_I}) then
		return 0
	end if
	return Code[$-1]
end function

procedure Assign_Constant( symtab_index sym )
	symtab_index valsym = Pop() -- pop the sym for the constant, too
	object val = SymTab[valsym][S_OBJ]

	SymTab[sym][S_OBJ] = val
	if is_text_sym(valsym) then
		mark_text(sym)
	end if
	SymTab[sym][S_INITLEVEL] = 0

	if TRANSLATE then
		-- Let the translator know about its value
		SymTab[sym][S_GTYPE] = SymTab[valsym][S_GTYPE]
		SymTab[sym][S_SEQ_ELEM] = SymTab[valsym][S_SEQ_ELEM]
		SymTab[sym][S_OBJ_MIN] = SymTab[valsym][S_OBJ_MIN]
		SymTab[sym][S_OBJ_MAX] = SymTab[valsym][S_OBJ_MAX]
		SymTab[sym][S_SEQ_LEN] = SymTab[valsym][S_SEQ_LEN]
	end if
end procedure

procedure look_again(symtab_index sym)
-- While the value of a constant is read, its name is hidden. The word after the value
-- has been looked up by then. If that is the name of the constant, as in
--    constant A = 1
--    A = 2
-- it was taken for a name that is not declared, or for another A.
	token tok = next_token()
	if find(tok[T_ID], ADDR_TOKS) and tok[T_SYM] > 0
	and equal(SymTab[tok[T_SYM]][S_NAME], SymTab[sym][S_NAME]) then
		tok = keyfind(SymTab[sym][S_NAME], -1)
	end if
	putback(tok)
end procedure

procedure check_unknown_type(symtab_index type_sym)
-- "foo a = 2" looks like a declaration of a, with a type that is not known yet.
-- If there is an a already, the unknown word is the mistake, and not the a.
	token tok = next_token()
	if tok[T_ID] = VARIABLE
	and (find( SymTab[tok[T_SYM]][S_SCOPE], {SC_PRIVATE, SC_LOOP_VAR} )
		or (CurrentSub = TopLevelSub and is_defined_here( tok[T_SYM] ))) then
		CompileErr( "[1] is not known here.", {SymTab[type_sym][S_NAME]} )
	end if
	putback( tok )
end procedure

function Global_declaration(integer type_ptr, integer scope)
-- parse a command-level variable or constant declaration
-- type_ptr is NULL if a list of constants (where each must be assigned to something)
-- type_ptr is -1 if it is an enumerated list of constants (where the first is assigned one and
-- each value is assumed to be one greater than the previous one unless assigned )
-- type_ptr otherwise must point to a valid symbol index of a variable.
	sequence new_symbols
	token tok
	object tsym
	object prevtok = 0
	symtab_index sym, valsym, prevsym = 0, deltasym = 0
	integer h, count = 0
	atom val = 1, usedval
	integer deltafunc = '+'
	atom delta = 1

	new_symbols = {}
	integer is_fwd_ref = 0
	if type_ptr > 0 and SymTab[type_ptr][S_SCOPE] = SC_UNDEFINED then
		is_fwd_ref = 1
		check_unknown_type( type_ptr )
		Hide(type_ptr)
		type_ptr = -new_forward_reference( TYPE, type_ptr )
	end if

	if type_ptr = -1 then
		-- special enum processing
		sequence ptok = next_token()
		if ptok[T_ID] = TYPE_DECL then
			-- Handle 'auto' type defn for this enum.
			-- syntax form is "enum type TYPENAME ENUMID, ENUMID, ..., ENUMID end type"
			putback(keyfind("enum",-1))
			SubProg(TYPE_DECL, scope, 0)
			return {}
		elsif ptok[T_ID] = BY then

			integer negate = 0
			ptok = next_token()
			switch ptok[T_ID] do
				case reserved:MULTIPLY then
					deltafunc = '*'
					ptok = next_token()

				case reserved:DIVIDE then
					deltafunc = '/'
					ptok = next_token()

				case MINUS then
					deltafunc = '-'
					ptok = next_token()

				case PLUS then
					deltafunc = '+'
					ptok = next_token()

				case else
					deltafunc = '+'

			end switch

			if ptok[T_ID] = MINUS then
				negate = 1
				ptok = next_token()
			end if
			

			if ptok[T_ID] != ATOM then
				CompileErr( A_NUMERIC_LITERAL_WAS_EXPECTED)
			end if

			delta = SymTab[ptok[T_SYM]][S_OBJ]
			if negate then
				delta = -delta
			end if

			switch deltafunc do
				case '/' then
					delta = 1 / delta
					deltafunc = '*'

				case '-' then
					delta = -delta
					deltafunc = '+'

			end switch

			if integer(delta) then
				deltasym = NewIntSym(delta)
			else
				deltasym = NewDoubleSym(delta)
			end if
		else
			deltasym = NewIntSym(1)
			if deltasym > 0 then
				SymTab[deltasym][S_USAGE] = U_READ
			end if
			putback(ptok)
		end if
	end if

	valsym = 0
	while TRUE do
		tok = next_token()
		if tok[T_ID] = DOLLAR then
			if not equal(prevtok, 0) then
				if prevtok[T_ID] = COMMA then
					-- The source code sequence ",$" signals the end of a list.
					tok = next_token()
					exit
				end if
			end if
		end if
		if tok[T_ID] = END_OF_FILE then
			CompileErr( AN_IDENTIFIER_IS_EXPECTED_HERE)
		end if

		if not find(tok[T_ID], ADDR_TOKS) then
			CompileErr(FOUND__1__BUT_WAS_EXPECTING_AN_IDENTIFIER_NAME, {what_it_is(tok)} )
		end if
		sym = tok[T_SYM]
		DefinedYet(sym)
		if find(SymTab[sym][S_SCOPE], {SC_GLOBAL, SC_PREDEF, SC_PUBLIC, SC_EXPORT}) then
			h = SymTab[sym][S_HASHVAL]
			-- create a new entry at beginning of this hash chain
			sym = NewEntry(SymTab[sym][S_NAME], 0, 0, VARIABLE, h, buckets[h], 0)
			buckets[h] = sym
			-- more fields set below:
		end if
		new_symbols = append(new_symbols, sym)
		Block_var( sym )
		if SymTab[sym][S_SCOPE] = SC_UNDEFINED and SymTab[sym][S_FILE_NO] != current_file_no then
			SymTab[sym][S_FILE_NO] = current_file_no
		end if
		SymTab[sym][S_SCOPE] = scope

		if type_ptr = 0 then
			-- CONSTANT
			SymTab[sym][S_MODE] = M_CONSTANT
			-- temporarily hide sym so it can't be used in defining itself
			buckets[SymTab[sym][S_HASHVAL]] = SymTab[sym][S_SAMEHASH]
			tok_match(EQUALS)
			StartSourceLine(FALSE, , COVERAGE_OVERRIDE)
			emit_opnd(sym)
			Expr()  -- no new symbols can be defined in here
			buckets[SymTab[sym][S_HASHVAL]] = sym
			SymTab[sym][S_USAGE] = U_WRITTEN
			if TRANSLATE then
				SymTab[sym][S_GTYPE] = TYPE_OBJECT
				SymTab[sym][S_OBJ] = NOVALUE -- distinguish from literals
			end if
			valsym = Top()
			
			if valsym > 0 and eu:compare( SymTab[valsym][S_OBJ], NOVALUE ) then
				Assign_Constant( sym )
				sym = Pop()
			else
				
				emit_op(ASSIGN)
				if Last_op() = ASSIGN then
					valsym = get_assigned_sym()
				else
					-- something else happened...could be a built-in
					valsym = -1
				end if
				if valsym > 0 and eu:compare( SymTab[valsym][S_OBJ], NOVALUE ) then
					-- need to remember this for select/case statements
					SymTab[sym][S_CODE] = valsym
				end if

				if TRANSLATE then
					count += 1
					if count = 10 then
						count = 0
						-- break up really long declarations
						emit_op( RETURNT )
					end if
				end if

			end if
			
			-- end CONSTANT
		elsif type_ptr = -1 and not is_fwd_ref then
			-- ENUM
			StartSourceLine(FALSE, , COVERAGE_OVERRIDE )
			SymTab[sym][S_MODE] = M_CONSTANT
			-- temporarily hide sym so it can't be used in defining itself
			buckets[SymTab[sym][S_HASHVAL]] = SymTab[sym][S_SAMEHASH]
			tok = next_token()
			StartSourceLine(FALSE, , COVERAGE_OVERRIDE)
			emit_opnd(sym)

			if tok[T_ID] = EQUALS then
				Expr()
				buckets[SymTab[sym][S_HASHVAL]] = sym
				SymTab[sym][S_USAGE] = U_WRITTEN

				valsym = Top()
				
				if TRANSLATE then
					SymTab[sym][S_GTYPE] = TYPE_OBJECT
					SymTab[sym][S_OBJ] = NOVALUE     -- distinguish from literals
				end if

				valsym = Top()
				
				emit_op(ASSIGN)
				if Last_op() = ASSIGN then
					valsym = get_assigned_sym()
				else
					-- something else happened...could be a built-in
					valsym = -1
				end if
				if valsym > 0 and eu:compare( SymTab[valsym][S_OBJ], NOVALUE ) then
					-- need to remember this for select/case statements
					SymTab[sym][S_CODE] = valsym
				end if

				if TRANSLATE then
					count += 1
					if count = 10 then
						count = 0
						-- break up really long declarations
						emit_op( RETURNT )
					end if
					SymTab[sym][S_USAGE] = U_READ
					valsym = get_assigned_sym()
				end if
				
			else

				buckets[SymTab[sym][S_HASHVAL]] = sym
				SymTab[sym][S_USAGE] = U_WRITTEN
				if prevsym = 0 then
				    symtab_index one = NewIntSym(1)
				    SymTab[one][S_USAGE] = U_USED
					emit_opnd(one)
					emit_op(ASSIGN) -- to sym, from above
					valsym = 0
				else
					emit_opnd(deltasym)
					emit_opnd(prevsym)
					SymTab[deltasym][S_USAGE] = U_READ					
					switch deltafunc do
					case '+', '-' then
						emit_op(reserved:PLUS)
					case else
						emit_op(reserved:MULTIPLY)
					end switch
					SymTab[Top()][S_USAGE] = U_READ
					emit_op(ASSIGN) -- the result, to sym
						
					SymTab[sym][S_USAGE] = U_READ
					valsym = get_assigned_sym()
				end if
				if valsym > 0 and eu:compare( SymTab[valsym][S_OBJ], NOVALUE ) then
					-- need to remember this for select/case statements
					SymTab[sym][S_CODE] = valsym
				end if					
				putback(tok)
				valsym = 0
			end if
			-- forbid sequences
			emit_opnd(sym)
			op_info1 = sym
			emit_op(ATOM_CHECK)
			buckets[SymTab[sym][S_HASHVAL]] = sym
			SymTab[sym][S_USAGE] = U_WRITTEN

			if TRANSLATE then
				SymTab[sym][S_GTYPE] = TYPE_OBJECT
				SymTab[sym][S_OBJ] = NOVALUE     -- distinguish from literals
			end if

			-- end of ENUM
		else
			-- variable
			SymTab[sym][S_MODE] = M_NORMAL
			if type_ptr > 0 and SymTab[type_ptr][S_TOKEN] = OBJECT then
				SymTab[sym][S_VTYPE] = object_type
			else
				SymTab[sym][S_VTYPE] = type_ptr
				if type_ptr < 0 then
					register_forward_type( sym, type_ptr )
				end if
			end if

			if TRANSLATE then
				SymTab[sym][S_GTYPE] = CompileType(type_ptr)
			end if

	   		tok = next_token()
   			putback(tok)
	   		if tok[T_ID] = EQUALS then -- assign on declare
	   			StartSourceLine( FALSE, , COVERAGE_OVERRIDE )
	   			Assignment({VARIABLE,sym})
			end if
		end if
		if SymTab[sym][S_MODE] = M_CONSTANT then
			look_again(sym)
		end if
		tok = next_token()
		if tok[T_ID] != COMMA then
			exit
		end if
		prevtok = tok
		prevsym = sym
	end while
	putback(tok)
	return new_symbols
end function

procedure Private_declaration(symtab_index type_sym)
-- parse a private declaration of one or more variables
	token tok
	symtab_index sym

	if SymTab[type_sym][S_SCOPE] = SC_UNDEFINED then
		check_unknown_type( type_sym )
		Hide( type_sym )
		type_sym = -new_forward_reference( TYPE, type_sym )
	end if

	while TRUE do
		tok = next_token()
		if not find(tok[T_ID], ID_TOKS) then
			CompileErr(A_VARIABLE_NAME_IS_EXPECTED_HERE)
		end if
		sym = SetPrivateScope(tok[T_SYM], type_sym, param_num)
		param_num += 1

		if TRANSLATE then
			SymTab[sym][S_GTYPE] = CompileType(type_sym)
		end if

   		tok = next_token()
   		if tok[T_ID] = EQUALS then -- assign on declare
		    putback(tok)
		    StartSourceLine( TRUE )
		    -- TODO: MWL 7/6/08: This line and its companion below allow use of another,
		    -- previously declared variable to be used when initializing a private variable.
		    -- I think this should be removed, and caught at run-time as a variable not
		    -- assigned error.  Using a previous variable seems counter-intuitive.  It's
		    -- a side effect when a constant is declared, but I think that's because we don't
		    -- check to see if constants have been assigned already, not because we want to
		    -- allow other, earlier constants with the same name to be used to initialize
		    -- a constant.
-- 		    symtab_index old_hash = SymTab[sym][S_SAMEHASH]
-- 			buckets[SymTab[sym][S_HASHVAL]] = old_hash -- recover any shadowed var
		    -- MWL 10/14/08: removed No_new_entry, since we may need forward references
		    Assignment({VARIABLE,sym})
-- 			buckets[SymTab[sym][S_HASHVAL]] = sym  -- put new var back in place
-- 			SymTab[sym][S_SAMEHASH] = old_hash
			tok = next_token()
			if tok[T_ID]=IGNORED then
				tok = keyfind(tok[T_SYM],-1)
			end if
		end if

		if tok[T_ID] != COMMA then
			exit
		end if
	end while
	putback(tok)
end procedure


procedure Procedure_call(token tok)
-- parse a procedure call statement
	integer n, scope, opcode
	token temp_tok
	symtab_index s, sub

	tok_match(LEFT_ROUND)
	s = tok[T_SYM]
	sub=s
	n = SymTab[s][S_NUM_ARGS]
	scope = SymTab[s][S_SCOPE]
	opcode = SymTab[s][S_OPCODE]
	if SymTab[s][S_EFFECT] then
		SymTab[CurrentSub][S_EFFECT] = or_bits(SymTab[CurrentSub][S_EFFECT],
											   SymTab[s][S_EFFECT])
	end if
	arg_types = append( arg_types, {} )
	ParseArgs(s)
	sequence types = arg_types[$]
	arg_types = eu:remove( arg_types, length( arg_types ) )

	-- check for any initialisation code for variables
	for i=1 to n+1 do
		s = SymTab[s][S_NEXT]
	end for
	while s and SymTab[s][S_SCOPE]=SC_PRIVATE do
		if sequence(SymTab[s][S_CODE]) then
			start_playback(SymTab[s][S_CODE])
			Assignment({VARIABLE,s})
		end if
		s = SymTab[s][S_NEXT]
	end while

	s = sub
	if scope = SC_PREDEF then
		emit_op(opcode)
		if opcode = ABORT then
			temp_tok = next_token()
			putback(temp_tok)
			NotReached(temp_tok[T_ID], "abort()")
		end if
	else
		op_info1 = s
		--emit_op(PROC)
		known_args = OpTypeCheck and args_known( s, types )
		emit_or_inline()
		known_args = FALSE
		if not TRANSLATE then
			if OpTrace then
				emit_op(UPDATE_GLOBALS)
			end if
		end if
	end if
end procedure

procedure Ignore_result( symtab_pointer result )
-- after a function that was called as a statement
	if TRANSLATE and result > 0 and SymTab[result][S_MODE] = M_TEMP and equal( SymTab[result][S_OBJ], NOVALUE ) then
		-- (in the interpreter, flush_temps() does this)
		emit_opnd( result )
		emit_op( DEREF_TEMP )
	end if
end procedure

procedure Print_statement()
-- parse a '?' print statement
	emit_opnd(NewIntSym(1)) -- stdout
	Expr()
	emit_op(QPRINT)
	SymTab[CurrentSub][S_EFFECT] = or_bits(SymTab[CurrentSub][S_EFFECT],
										   E_OTHER_EFFECT)
end procedure

procedure Entry_statement()
-- defines an entry statement
-- must check that it is not in the middle of an if block
	integer addr

	if not length(loop_stack) or block_index=0 then
		CompileErr(THE_ENTRY_STATEMENT_MUST_APPEAR_INSIDE_A_LOOP)
	end if
	if block_list[block_index]=IF or block_list[block_index]=SWITCH then
		CompileErr(THE_INNERMOST_BLOCK_CONTAINING_AN_ENTRY_STATEMENT_MUST_BE_THE_LOOP_IT_DEFINES_AN_ENTRY_IN)
	elsif loop_stack[$] = FOR then  -- not allowed in an innermost for loop
		CompileErr(THE_ENTRY_STATEMENT_CAN_NOT_BE_USED_IN_A_FOR_BLOCK)
	end if
	addr = entry_addr[$]
	if addr=0  then
		CompileErr(THE_ENTRY_STATEMENT_MUST_APPEAR_AT_MOST_ONCE_INSIDE_A_LOOP)
	elsif addr<0 then
		CompileErr(ENTRY_STATEMENT_IS_BEING_USED_WITHOUT_A_CORRESPONDING_ENTRY_CLAUSE_IN_THE_LOOP_HEADER)
	end if
	backpatch(addr,ELSE)
	backpatch(addr+1,length(Code)+1+(TRANSLATE>0))
	entry_addr[$] = 0
	if TRANSLATE then
	    emit_op(NOP1)
	end if
	
	force_uninitialize( entry_stack[$] )

end procedure

procedure emit_label()
-- the next instruction is one that others jump to
	clear_last()
	if TRANSLATE then
		emit_op( NOP1 ) -- to get a label here
	end if
end procedure

procedure Set_hidden( symtab_index sym, integer value )
	emit_opnd( sym )
	emit_opnd( NewIntSym( value ) )
	emit_op( ASSIGN )
end procedure

function If_hidden( symtab_index sym, integer value )
-- if sym = value then; returns the address to patch for the end if
	emit_opnd( sym )
	emit_opnd( NewIntSym( value ) )
	emit_op( EQUALS )
	emit_op( IF )
	emit_forward_addr()
	return length( Code )
end function

procedure Leave_after_try( sequence leave )
-- what a return, exit or the like in the try still has to do
	if leave[1] = RETURNF then
		if sequence( Try_to_leave( -1, 0 ) ) then
			emit_opnd( try_stack[$][TRY_VALUE] )
			emit_opnd( leave[4] )
			emit_op( ASSIGN )
		else
			emit_opnd( leave[4] )
		end if
	end if
	Leave( leave[1], leave[2] )
end procedure

procedure Try_statement()
-- Parse try ... catch name ... finally ... end try, from after the try. It has a
-- catch, a finally, or both.
	token tok
	symtab_index first_block, error_sym = 0
	sequence blocks, done_addrs = {}
	integer catch_addr, guard_addr = 0

	uses_try = TRUE
	run_time_checks = TRUE -- a catch is there for the errors
	Start_block( EXIT_BLOCK, "try" ) -- for the hidden variables
	symtab_index return_sym = 0
	if CurrentSub != TopLevelSub and SymTab[CurrentSub][S_TOKEN] != PROC then
		return_sym = hidden_var( "try_value" )
	end if
	try_stack = append( try_stack, {{}, {}, return_sym} )

	Start_block( TRY_BEGIN )
	first_block = top_block()
	blocks = {first_block}
	emit_op( TRY_BEGIN )
	catch_addr = length( Code ) + 1
	emit_forward_addr()
	emit_addr( CurrentSub )

	Statement_list()
	tok = next_token()
	emit_op( TRY_END )
	End_block( TRY_BEGIN )
	emit_op( ELSE )
	done_addrs &= length( Code ) + 1
	emit_forward_addr()

	if is_word( tok, "catch" ) then
		clear_last()
		backpatch( catch_addr, length( Code ) + 1 )
		catch_addr = 0

		tok = next_token()
		if not find( tok[T_ID], ADDR_TOKS ) then
			CompileErr( "a name for the error is expected after catch" )
		end if
		integer last_block = length( SymTab )
		Start_block( TRY_CATCH )
		blocks &= top_block()
		error_sym = new_loop_var( tok[T_SYM] )
		emit_op( TRY_CATCH )
		emit_addr( error_sym )
		Clear_blocks( first_block, last_block )

		-- this becomes a TRY_BEGIN if there is a finally
		guard_addr = length( Code ) + 1
		emit_op( NOP1 )
		emit_op( NOP1 )
		emit_op( NOP1 )

		if not TRANSLATE and OpTrace then
			emit_op( DISPLAY_VAR )
			emit_addr( error_sym )
		end if

		Statement_list()
		if not TRANSLATE and OpTrace then
			emit_op( ERASE_SYMBOL )
			emit_addr( error_sym )
		end if
		try_stack[$][TRY_OPTIONAL] &= length( Code ) + 1
		emit_op( NOP1 )
		End_block( TRY_CATCH )
		tok = next_token()

	elsif not is_word( tok, "finally" ) then
		CompileErr( "a try needs a catch, followed by a name for the error, or a finally" )
	end if

	sequence leaves = try_stack[$][TRY_LEAVES], optional = try_stack[$][TRY_OPTIONAL]
	try_stack = try_stack[1..$-1]
	for i = 1 to length( leaves ) do
		leaves[i] &= return_sym
	end for

	if is_word( tok, "finally" ) then
		symtab_index last_block = length( SymTab )
		symtab_index how_sym = hidden_var( "try_how" ), thrown_sym = hidden_var( "try_thrown" )
		sequence finally_addrs = {}

		-- why it runs: 0 after everything went well or was caught, i for leaves[i],
		-- and -1 for an error that goes on after it
		emit_label()
		for i = 1 to length( done_addrs ) do
			backpatch( done_addrs[i], length( Code ) + 1 )
		end for
		done_addrs = {}
		for i = 0 to length( leaves ) do
			if i then
				emit_label()
				for j = 1 to length( leaves[i][3] ) do
					backpatch( leaves[i][3][j], length( Code ) + 1 )
				end for
			end if
			Set_hidden( how_sym, i )
			emit_op( ELSE )
			finally_addrs &= length( Code ) + 1
			emit_forward_addr()
		end for

		clear_last()
		if catch_addr then
			backpatch( catch_addr, length( Code ) + 1 )
		else
			-- the catch part is a try of its own
			backpatch( guard_addr, TRY_BEGIN )
			backpatch( guard_addr + 1, length( Code ) + 1 )
			backpatch( guard_addr + 2, CurrentSub )
			for i = 1 to length( optional ) do
				backpatch( optional[i], TRY_END )
			end for
		end if
		emit_op( TRY_CATCH )
		emit_addr( thrown_sym )
		Clear_blocks( first_block, last_block )
		Set_hidden( how_sym, -1 )

		emit_label()
		for i = 1 to length( finally_addrs ) do
			backpatch( finally_addrs[i], length( Code ) + 1 )
		end for
		Start_block( EXIT_BLOCK, "finally" )
		blocks &= top_block()
		Statement_list()
		End_block( EXIT_BLOCK )
		tok = next_token()

		integer next_addr = If_hidden( how_sym, -1 )
		emit_opnd( thrown_sym )
		emit_op( THROW )
		emit_label()
		backpatch( next_addr, length( Code ) + 1 )
		for i = 1 to length( leaves ) do
			next_addr = If_hidden( how_sym, i )
			Leave_after_try( leaves[i] )
			emit_label()
			backpatch( next_addr, length( Code ) + 1 )
		end for
		Has_finally( blocks )

	elsif length( leaves ) then
		emit_op( ELSE )
		done_addrs &= length( Code ) + 1
		emit_forward_addr()
		for i = 1 to length( leaves ) do
			emit_label()
			for j = 1 to length( leaves[i][3] ) do
				backpatch( leaves[i][3][j], length( Code ) + 1 )
			end for
			Leave_after_try( leaves[i] )
		end for
	end if

	putback( tok )
	tok_match( END )
	tok = next_token()
	if not find( tok[T_ID], ADDR_TOKS ) or not equal( SymTab[tok[T_SYM]][S_NAME], "try" ) then
		CompileErr( SYNTAX_ERROR__EXPECTED_TO_SEE_POSSIBLY_1_NOT_2, {"end try", LexName( tok[T_ID] )} )
	end if

	emit_label()
	for i = 1 to length( done_addrs ) do
		backpatch( done_addrs[i], length( Code ) + 1 )
	end for
	End_block( EXIT_BLOCK )

	-- from here on it is like any other variable
	if error_sym then
		if CurrentSub = TopLevelSub then
			SymTab[error_sym][S_SCOPE] = SC_LOCAL
		else
			SymTab[error_sym][S_SCOPE] = SC_PRIVATE
		end if
	end if
end procedure

--*
-- Make sure these symbols are marked uninitialized.  An entry or goto
-- may require extra init checks after a variable may have been initialized.
procedure force_uninitialize( sequence uninitialized )
	for i = 1 to length( uninitialized ) do
		SymTab[uninitialized[i]][S_INITLEVEL] = -1
	end for
end procedure

procedure Variable_statement( token tok )
-- a statement that starts with a variable: it is given a value, or the routine in it is called
	token after = next_token()
	if after[T_ID] = LEFT_ROUND and tok[T_SYM] > 0 and SymTab[tok[T_SYM]][S_SCOPE] != SC_UNDEFINED then
		Value_call( tok, CALL_VALUE )
		clear_op()
		Ignore_result( Pop() )
	else
		putback( after )
		Assignment( tok )
	end if
end procedure

procedure Statement_list()
-- Parse a list of statements
	token tok
	integer id

	stmt_nest += 1
	while TRUE do
		tok = Sequence_of( next_token() )
		noted_sym = 0
		id = tok[T_ID]
		if ends_part( tok ) then
			putback( tok )
			stmt_nest -= 1
			InitDelete()
			flush_temps()
			return

		elsif is_word( tok, "try" ) then
			StartSourceLine(TRUE)
			Try_statement()

		elsif starts_record( tok ) then
			CompileErr( "a record is declared outside of routines and other statements" )

		elsif id = VARIABLE or id = QUALIFIED_VARIABLE then
			if SymTab[tok[T_SYM]][S_SCOPE] = SC_UNDEFINED then
				token forward = next_token()
				switch forward[T_ID] do
					case LEFT_ROUND then
						StartSourceLine( TRUE )

						Forward_call( tok )
						flush_temps()
						continue

					case VARIABLE then
						putback( forward )
						if param_num != -1 then
							-- if we're in a routine, we need to know how much stack space will be required
							param_num += 1
							Private_declaration( tok[T_SYM] )
						else
							Global_declaration( tok[T_SYM], SC_LOCAL )
						end if
						flush_temps()
						continue

				end switch
				putback( forward )
			end if
			StartSourceLine(TRUE)
			Variable_statement(tok)

		elsif id = PROC or id = QUALIFIED_PROC then
			if id = PROC then
				-- possibly warn for non-inclusion
				UndefinedVar( tok[T_SYM] )
			end if
			StartSourceLine(TRUE)
			Procedure_call(tok)

		elsif id = FUNC or id = QUALIFIED_FUNC then
			if id = FUNC then
				-- possibly warn for non-inclusion
				UndefinedVar( tok[T_SYM] )
			end if
			StartSourceLine(TRUE)
			Procedure_call(tok)
			clear_op()
			Ignore_result( Pop() )

		elsif id = IF then
			StartSourceLine(TRUE)
			If_statement()

		elsif id = FOR then
			StartSourceLine(TRUE)
			For_statement()

		elsif id = RETURN then
			StartSourceLine(TRUE)
			Return_statement()

		elsif id = LABEL then
			StartSourceLine(TRUE, , COVERAGE_SUPPRESS )
			GLabel_statement()

		elsif id = GOTO then
			StartSourceLine(TRUE)
			Goto_statement()

		elsif id = EXIT then
			StartSourceLine(TRUE)
			Exit_statement()

		elsif id = BREAK then
			StartSourceLine(TRUE)
			Break_statement()

		elsif id = WHILE then
			StartSourceLine(TRUE)
			While_statement()

		elsif id = LOOP then
		    StartSourceLine(TRUE)
	        Loop_statement()

		elsif id = ENTRY then
		    StartSourceLine(TRUE, , COVERAGE_SUPPRESS )
		    Entry_statement()

		elsif id = QUESTION_MARK then
			StartSourceLine(TRUE)
			Print_statement()

		elsif id = CONTINUE then
			StartSourceLine(TRUE)
			Continue_statement()

		elsif id = RETRY then
			StartSourceLine(TRUE)
			Retry_statement()

		elsif id = IFDEF then
			StartSourceLine(TRUE)
			Ifdef_statement()

		elsif id = CASE then
			Case_statement()

		elsif id = SWITCH then
			StartSourceLine(TRUE)
			Switch_statement()

		elsif id = FALLTHRU then
			Fallthru_statement()

		elsif id = TYPE or id = QUALIFIED_TYPE then
			StartSourceLine(TRUE)
			token test = next_token()
			putback( test )
			if test[T_ID] = LEFT_ROUND then
				StartSourceLine( TRUE )
				Procedure_call(tok)
				clear_op()
				Ignore_result( Pop() )
				ExecCommand()
				continue
			else

				if param_num != -1 then
					-- if we're in a routine, we need to know how much stack space will be required
					param_num += 1
					Private_declaration( tok[T_SYM] )
				else
					Global_declaration( tok[T_SYM], SC_LOCAL )
				end if
			end if
		elsif id = LEFT_BRACE then
			StartSourceLine( TRUE )
			Multi_assign()
			
		else
			if id = ELSE then
				if length(if_stack) = 0 then
					if live_ifdef > 0 then
						CompileErr(SHOULD_THIS_BE_ELSEDEF_FOR_THE_IFDEF_ON_LINE_1, ifdef_lineno[$])
					else
						CompileErr(NOT_EXPECTING_ELSE)
					end if
				end if
			elsif id = ELSIF then
				if length(if_stack) = 0 then
					if live_ifdef > 0 then
						CompileErr(SHOULD_THIS_BE_ELSIFDEF_FOR_THE_IFDEF_ON_LINE_1, ifdef_lineno[$])
					else
						CompileErr(NOT_EXPECTING_ELSIF)
					end if
				end if
			end if
			
			putback( tok )
				
			switch id do
				case END, ELSEDEF, ELSIFDEF, ELSIF, ELSE, UNTIL then
					-- something to mark the end of the block...
					stmt_nest -= 1
					InitDelete()
					flush_temps()
					return
					
				case else
					tok_match( END )
			end switch

		end if

		flush_temps()
	end while
end procedure
forward_Statement_list = routine_id("Statement_list")

-- For the two routines that a record becomes. See Record_declaration().
enum
	MAKES_NONE,     -- an ordinary routine
	MAKES_RECORD,   -- the function that makes one
	CHECKS_RECORD,  -- the type
	CHECKS_RECORDS  -- the type of a sequence of them
integer record_part = MAKES_NONE
sequence field_type_toks  -- the type of each field, as the scanner gave it
sequence record_text      -- the fields and their types, for error messages
symtab_index record_type_sym

function type_word( token tok )
-- "integer" and so on for a built-in type, which run-time errors know, or "?"
	if tok[T_ID] = TYPE
	and find( tok[T_SYM], {integer_type, atom_type, sequence_type, map_type, string_type, object_type, routine_type} ) then
		return SymTab[tok[T_SYM]][S_NAME]
	end if
	return "?"
end function

procedure putback_all( sequence tokens )
	for i = length( tokens ) to 1 by -1 do
		putback( tokens[i] )
	end for
end procedure

procedure SubProg(integer prog_type, integer scope, integer deprecated)
-- parse a function, type or procedure declaration
-- global is 1 if it's global
	integer h, pt
	symtab_index p, type_sym, sym
	token tok, prog_name
	integer first_def_arg
	integer again
	integer type_enum
	object i1_sym
	sequence enum_syms = {}
	integer type_enum_gline, real_gline

	LeaveTopLevel()
	prog_name = next_token()
	if prog_name[T_ID] = END_OF_FILE then
		CompileErr( AN_IDENTIFIER_IS_EXPECTED_HERE)
	end if
	type_enum =  0
	p = prog_name[T_SYM]
	if equal(sym_name(p),"enum") and prog_type = TYPE_DECL then
		type_enum = 1
		prog_name = next_token()
		p = prog_name[T_SYM]
	end if
	
	if not find(prog_name[T_ID], ADDR_TOKS) then
		CompileErr(FOUND__1__BUT_WAS_EXPECTING_AN_IDENTIFIER_NAME, {what_it_is(prog_name)} )
	end if
	DefinedYet(p)
	if prog_type = PROCEDURE then
		pt = PROC
	elsif prog_type = FUNCTION then
		pt = FUNC
	else
		pt = TYPE
	end if

	if type_enum then
			-- because enum types are both top level declarations and type routines, we
			-- have to Enter and Leave the top level, fixing up the LineTable, in order
			-- to prevent corruption of the LineTables
			EnterTopLevel( FALSE )
			type_enum_gline = gline_number
			sequence seq_symbol
			if not find(prog_name[T_ID], ADDR_TOKS) then
				CompileErr(FOUND__1__BUT_WAS_EXPECTING_AN_IDENTIFIER_NAME, {what_it_is(prog_name)} )
			end if
			-- Add the hash of the type to buckets, so an enum constant with the name of the type
			-- wont be allowed.  See ticket 948.
			h = SymTab[p][S_HASHVAL]			
			p = NewEntry(SymTab[p][S_NAME], 0, 0, pt, h, buckets[h], 0)
			buckets[h] = p
			enum_syms = Global_declaration(-1, scope)
			seq_symbol = enum_syms
			for i = 1 to length( enum_syms ) do
				seq_symbol[i] = sym_obj(enum_syms[i])
			end for
			-- boot strap in a type routine
			-- so that anything falling in the
			-- range of the enum is accepted
			-- as valid.
			i1_sym = keyfind("i1",-1)
			putback(keyfind("return",-1))
			putback({RIGHT_ROUND,0})
			putback(i1_sym)
			putback(keyfind("object",-1))
			putback({LEFT_ROUND,0})
			
			LeaveTopLevel()
	end if

	clear_fwd_refs()
	if find(SymTab[p][S_SCOPE], {SC_PREDEF, SC_GLOBAL, SC_PUBLIC, SC_EXPORT, SC_OVERRIDE}) then
		-- redefine by creating new symbol table entry
		if scope = SC_OVERRIDE then
			if SymTab[p][S_SCOPE] = SC_PREDEF or SymTab[p][S_SCOPE] = SC_OVERRIDE then
					if SymTab[p][S_SCOPE] = SC_OVERRIDE then
						again = 223
					else
						again = 222
					end if
					Warning(again, override_warning_flag,
								{known_files[current_file_no],line_number, SymTab[p][S_NAME]})
			end if
		end if

		h = SymTab[p][S_HASHVAL]
		sym = buckets[h]
		p = NewEntry(SymTab[p][S_NAME], 0, 0, pt, h, sym, 0)
		buckets[h] = p
	end if

	Start_block( pt, p )

	CurrentSub = p
	first_def_arg = 0
	temps_allocated = 0

	SymTab[p][S_SCOPE] = scope

	SymTab[p][S_TOKEN] = pt

	if length(SymTab[p]) < SIZEOF_ROUTINE_ENTRY then
		-- expand var entry to routine entry
		SymTab[p] = SymTab[p] & repeat(0, SIZEOF_ROUTINE_ENTRY -
									   length(SymTab[p]))
	end if

	SymTab[p][S_CODE] = 0
	SymTab[p][S_LINETAB] = 0
	SymTab[p][S_EFFECT] = E_PURE
	SymTab[p][S_FIRSTLINE] = gline_number
	SymTab[p][S_TEMPS] = 0
	SymTab[p][S_RESIDENT_TASK] = 0
	SymTab[p][S_SAVED_PRIVATES] = {}
	SymTab[p][S_DEPRECATED] = deprecated
	
	if type_enum then
		SymTab[p][S_FIRSTLINE] = type_enum_gline
		real_gline = gline_number
		gline_number = type_enum_gline
		StartSourceLine( FALSE, , COVERAGE_OVERRIDE )
		gline_number = real_gline
	else
		StartSourceLine(FALSE, , COVERAGE_OVERRIDE)
	end if
	
	integer part = record_part
	record_part = MAKES_NONE
	integer params_end = RIGHT_ROUND
	token field_type
	if part = MAKES_RECORD then
		params_end = END -- of the record
		field_type_toks = {}
		record_text = ""
	else
		tok_match(LEFT_ROUND)
	end if
	tok = next_token()
	param_num = 0

	-- start of executable code for subprogram:
	sequence middle_def_args = {}
	integer last_nda = 0, start_def = 0
	symtab_index last_link = p
	while tok[T_ID] != params_end do
		-- parse the parameter declarations
		tok = Sequence_of(tok)
		field_type = tok
		if tok[T_ID] != TYPE and tok[T_ID] != QUALIFIED_TYPE then
			if tok[T_ID] = VARIABLE or tok[T_ID] = QUALIFIED_VARIABLE then
				-- I've got a name of something, so let's see if the next token is also a name.
				token temptok = next_token()
				integer undef_type = 0
				if temptok[T_ID] != TYPE and temptok[T_ID] != QUALIFIED_TYPE then
					if find( temptok[T_ID], FULL_ID_TOKS) then
						-- -- So there are two names next to each other.
						if SymTab[tok[T_SYM]][S_SCOPE] = SC_UNDEFINED then
							-- The first name is undefined so it might be a type
							-- that is declared later on. So for now, let's assume that.
							undef_type = - new_forward_reference( TYPE, tok[T_SYM] )
						else
							CompileErr(A_TYPE_IS_EXPECTED_HERE)
						end if
					end if
				end if
				putback(temptok) -- Return whatever came after the name back onto the token stream.
				if undef_type != 0 then
					-- The name is assumed to be a forward declared type.
					tok[T_SYM] = undef_type
				else
					CompileErr(A_TYPE_IS_EXPECTED_HERE)
				end if
			else
				CompileErr(A_TYPE_IS_EXPECTED_HERE)
			end if
		end if
		type_sym = tok[T_SYM]
		tok = next_token()
		if part = MAKES_RECORD and is_reserved(tok) then
			tok = {VARIABLE, NewEntry(SymTab[tok[T_SYM]][S_NAME], 0, SC_UNDEFINED, VARIABLE,
				NBUCKETS + 1, 0, 0)}
		end if
		if not find(tok[T_ID], ID_TOKS) then
			if part = MAKES_RECORD then
				CompileErr("the name of a field is expected here")
			end if
			sequence tokcat = find_category(tok[T_ID])
			if tok[T_SYM] != 0 and length(SymTab[tok[T_SYM]]) >= S_NAME then
				CompileErr(FOUND_1_2_BUT_WAS_EXPECTING_A_PARAMETER_NAME_INSTEAD, {tokcat, SymTab[tok[T_SYM]][S_NAME]})
			else
				CompileErr(FOUND_1_BUT_WAS_EXPECTING_A_PARAMETER_NAME_INSTEAD, {LexName(tok[T_ID])})
			end if
		end if
		if part = MAKES_RECORD then
			field_type_toks = append(field_type_toks, field_type)
			record_text &= sprintf("%s:%s,", {type_word(field_type), SymTab[tok[T_SYM]][S_NAME]})
		end if
		sym = SetPrivateScope(tok[T_SYM], type_sym, param_num)
		param_num += 1

		if SymTab[last_link][S_NEXT] != sym
		and SymTab[SymTab[last_link][S_NEXT]][S_SCOPE] = SC_UNDEFINED then
			-- ignore SC_UNDEFINED symbols (should be forward declared types)
			SymTab[SymTab[last_link][S_NEXT]][S_NEXT] = 0
			SymTab[last_link][S_NEXT] = sym
		end if

		last_link = sym

		if TRANSLATE then
			SymTab[sym][S_GTYPE] = CompileType(type_sym)
		end if

--		SymTab[sym][S_USAGE] = U_WRITTEN
		tok = next_token()
		if tok[T_ID] = EQUALS then -- defaulted parameter
			integer branches = length(branch_list)
			start_recording()
			Expr()
			SymTab[sym][S_CODE] = restore_parser()
			branch_list = branch_list[1..branches] -- the code of the value is not used, only its tokens
			if Pop() then end if -- don't leak the default argument
			tok = next_token()
			if first_def_arg = 0 then
				first_def_arg = param_num
			end if
			previous_op = -1 -- no interferences betwen defparms, or them and subsequent code
			if start_def = 0 then
				start_def = param_num
			end if
		else
			last_nda = param_num
			if start_def then
				if start_def = param_num-1 then
					middle_def_args &= start_def
				else
					middle_def_args = append(middle_def_args, {start_def, param_num-1})
				end if
				start_def = 0
			end if
		end if
		if part = MAKES_RECORD then
			if tok[T_ID] = RECORDED then
				-- the word after a default value: the scanner took it for a part of that
				use_private_list = 0
				tok = read_recorded_token(tok[T_SYM])
			end if
			if tok[T_ID] = COMMA then
				tok = field_type -- integer a, b
			end if
		elsif tok[T_ID] = COMMA then
			tok = next_token()
			if tok[T_ID] = RIGHT_ROUND then
				CompileErr(EXPECTED_TO_SEE_A_PARAMETER_DECLARATION_NOT)
			end if
		elsif tok[T_ID] != RIGHT_ROUND then
			CompileErr(BADLYFORMED_LIST_OF_PARAMETERS__EXPECTED__OR)
		end if
	end while
	if part = MAKES_RECORD then
		tok = next_token()
		if tok[T_ID] != VARIABLE or not equal(SymTab[tok[T_SYM]][S_NAME], "record") then
			CompileErr("expected to see \"end record\"")
		end if
		if param_num = 0 then
			CompileErr("a record needs at least one field")
		end if
		-- return {"name" => name, "age" => age} end function
		sequence body = {{RETURN, 0}, {LEFT_BRACE, 0}}
		sym = p
		for i = 1 to param_num do
			sym = SymTab[sym][S_NEXT]
			if i > 1 then
				body = append(body, {COMMA, 0})
			end if
			body &= {{STRING, field_name(SymTab[sym][S_NAME])}, {MAP_ARROW, 0}, {VARIABLE, sym}}
		end for
		putback_all(body & {{RIGHT_BRACE, 0}, {END, 0}, {FUNCTION, 0}})
	elsif part = CHECKS_RECORD or part = CHECKS_RECORDS then
		record_type_sym = p
	end if
	Code = {} -- removes any spurious code emitted while recording parameters
			  -- but don't scrub SymTab, because created temps may be referenced somewhere else
	SymTab[p][S_NUM_ARGS] = param_num
	SymTab[p][S_DEF_ARGS] = {first_def_arg, last_nda, middle_def_args}
	if TRANSLATE then
		if param_num > max_params then
			max_params = param_num
		end if
		num_routines += 1
	end if
	if SymTab[p][S_TOKEN] = TYPE and param_num != 1 then
		CompileErr(TYPES_MUST_HAVE_EXACTLY_ONE_PARAMETER)
	end if
	if part = CHECKS_RECORD and not TRANSLATE then
		sym = hidden_var("record " & record_text) -- see explain_record() in be_rterror.c
	elsif part = CHECKS_RECORDS and not TRANSLATE then
		sym = hidden_var("elements")
	end if

	include_routine()

	-- code to perform type checks on all the parameters
	sequence params = {}, records = {}
	sym = SymTab[p][S_NEXT]
	for i = 1 to SymTab[p][S_NUM_ARGS] do
		while SymTab[sym][S_SCOPE] != SC_PRIVATE do
			sym = SymTab[sym][S_NEXT]
		end while
		if is_record_type( SymTab[sym][S_VTYPE] ) then
			records &= sym
		else
			params &= sym
		end if
		sym = SymTab[sym][S_NEXT]
	end for
	if length( records ) and OpTypeCheck and not TRANSLATE and prog_type != TYPE_DECL then
		-- the records first: a call that knows that they are right skips these checks
		emit_op( KNOWN_ARGS )
		integer known_at = length( Code ) + 1
		emit_addr( 0 )
		emit_addr( 0 )
		for i = 1 to length( records ) do
			TypeCheck( records[i] )
		end for
		backpatch( known_at, length( Code ) + 1 )
		records = {}
	end if
	params = records & params
	for i = 1 to length( params ) do
		TypeCheck( params[i] )
	end for

	-- parse private variable declarations
	-- (parameters are numbered: 0, 1, ... num_args-1 and
	--  other privates are numbered: num_args, num_args+1, ...)
	tok = Sequence_of(next_token())
	while tok[T_ID] = TYPE or tok[T_ID] = QUALIFIED_TYPE do
		Private_declaration(tok[T_SYM])
		tok = Sequence_of(next_token())
	end while

	if not TRANSLATE then
		if OpTrace then
			-- clear any private names from screen
			emit_op(ERASE_PRIVATE_NAMES)
			emit_addr(p)
			-- display initial values of all the parameters
			sym = SymTab[p][S_NEXT]
			for i = 1 to SymTab[p][S_NUM_ARGS] do
				emit_op(DISPLAY_VAR)
				emit_addr(sym)
				sym = SymTab[sym][S_NEXT]
			end for
			-- globals may have changed
			emit_op(UPDATE_GLOBALS)
		end if
	end if
	putback(tok)

	-- parse body of routine.
	FuncReturn = FALSE
	if type_enum then
		-- Parse a list of statements
		stmt_nest += 1
		tok_match(RETURN)
		emit_opnd(i1_sym[T_SYM])
		emit_opnd(enum_syms[1])
		emit_op(EQUAL)
		SymTab[Top()][S_USAGE] = U_USED
		for ei = 2 to length(enum_syms) do
			symtab_index last_comparison = Top()
			emit_opnd(i1_sym[T_SYM])
			emit_opnd(enum_syms[ei])
			emit_op(EQUAL)
			SymTab[Top()][S_USAGE] = U_USED
			emit_opnd(Top())
			emit_opnd(last_comparison)
			emit_op(OR)
			SymTab[Top()][S_USAGE] = U_USED
		end for
		emit_opnd(Top())
		emit_op(RETURNF)
		flush_temps()
		stmt_nest -= 1
		InitDelete()
		flush_temps()
		FuncReturn = TRUE
		tok_match(END)
	else
		Statement_list()
		-- parse routine end.
		tok_match(END)
	end if

	-- parse routine end.
	tok_match(prog_type, END)

	if prog_type != PROCEDURE then
		if not FuncReturn then
			if prog_type = FUNCTION then
				CompileErr(NO_VALUE_RETURNED_FROM_FUNCTION)
			else
				CompileErr(TYPE_MUST_RETURN_TRUE__FALSE_VALUE)
			end if
		end if
		emit_op(BADRETURNF) -- function/type shouldn't reach here

	else
		StartSourceLine(TRUE)
		if not TRANSLATE then
			if OpTrace then
				emit_op(ERASE_PRIVATE_NAMES)
				emit_addr(p)
			end if
		end if
		emit_op(RETURNP)
		if TRANSLATE then
			emit_op(BADRETURNF) -- just to mark end of procedure
		end if
	end if
	Drop_block( pt )

	if Strict_Override > 0 then
		Strict_Override -= 1	-- Reset at the end of each routine.
	end if

	SymTab[p][S_STACK_SPACE] += temps_allocated + param_num
	if temps_allocated + param_num > max_stack_per_call then
		max_stack_per_call = temps_allocated + param_num
	end if
	param_num = -1
	
	StraightenBranches()
	if part = MAKES_NONE or (part = MAKES_RECORD and not TRANSLATE) then
		-- (the call of a record's type is what an error message starts from)
		check_inline( p )
	end if
	param_num = -1
	EnterTopLevel()

	-- need to patch up the SYM_NEXT chain in case of enum type
	if length( enum_syms ) then
		SymTab[p][S_NEXT] = SymTab[enum_syms[$]][S_NEXT]
		SymTab[last_sym][S_NEXT] = enum_syms[1]
		last_sym = enum_syms[$]
		SymTab[last_sym][S_NEXT] = 0
	end if
end procedure

function new_type_sym( symtab_index sym )
-- a new symbol with the same name: the parameter of a routine has to come after its symbol
	integer hashval = SymTab[sym][S_HASHVAL]
	sequence name = SymTab[sym][S_NAME]
	if SymTab[sym][S_SCOPE] = SC_UNDEFINED then
		remove_symbol( sym )
	end if
	sym = NewEntry( name, 0, SC_UNDEFINED, VARIABLE, hashval, buckets[hashval], 0 )
	buckets[hashval] = sym
	return sym
end function

procedure Records_type( symtab_index record_type, integer scope, integer deprecated )
-- The type of a sequence of these records. Its name has spaces, and Sequence_of() finds it.
--     type sequence of person( sequence value )
--         for each = 1 to length( value ) do
--             if not person( value[each] ) then
--                 return 0
--             end if
--         end for
--         return 1
--     end type
	token name_tok = keyfind( list_name( SymTab[record_type][S_NAME] ), -1 )
	symtab_index sym = new_type_sym( name_tok[T_SYM] )
	symtab_index value = NewEntry( "value", 0, SC_UNDEFINED, VARIABLE, NBUCKETS + 1, 0, 0 )
	symtab_index each = NewEntry( "each", 0, SC_UNDEFINED, VARIABLE, NBUCKETS + 1, 0, 0 )
	putback_all( {{VARIABLE, sym}, {LEFT_ROUND, 0}, {TYPE, sequence_type}, {VARIABLE, value}, {RIGHT_ROUND, 0},
		{FOR, 0}, {VARIABLE, each}, {EQUALS, 0}, {ATOM, NewIntSym( 1 )}, {TO, 0},
			{FUNC, predefined( "length" )}, {LEFT_ROUND, 0}, {VARIABLE, value}, {RIGHT_ROUND, 0}, {DO, 0},
		{IF, 0}, {NOT, 0}, {TYPE, record_type}, {LEFT_ROUND, 0}, {VARIABLE, value},
			{LEFT_SQUARE, 0}, {VARIABLE, each}, {RIGHT_SQUARE, 0}, {RIGHT_ROUND, 0}, {THEN, 0},
		{RETURN, 0}, {ATOM, NewIntSym( 0 )}, {END, 0}, {IF, 0}, {END, 0}, {FOR, 0},
		{RETURN, 0}, {ATOM, NewIntSym( 1 )}, {END, 0}, {TYPE_DECL, 0}} )
	record_part = CHECKS_RECORDS
	SubProg( TYPE_DECL, scope, deprecated )
	new_record_list( record_type_sym )
	SymTab[record_type_sym][S_EFFECT] = SymTab[record_type][S_EFFECT]
	SymTab[record_type_sym][S_USAGE] = or_bits( SymTab[record_type_sym][S_USAGE], U_USED )
end procedure

procedure Record_declaration( integer scope, integer deprecated )
-- record person                It becomes a function that is only used for person(name => x),
--     string name             and a type that looks at the fields of a map:
--     integer age = 0
-- end record                      function person( string name, integer age = 0 )
--                                     return {"name" => name, "age" => age}
--                                 end function
--                                 type person( object value )
--                                     return map( value ) and string( value["name"] ) and ...
--                                 end type
	token name_tok = next_token()
	symtab_index sym = name_tok[T_SYM]
	sequence name = SymTab[sym][S_NAME]
	DefinedYet( sym )

	sequence maker_name = name
	if TRANSLATE then
		maker_name &= "_MAKER" -- in C, the type needs the name
	end if
	symtab_index maker = NewEntry( maker_name, 0, SC_UNDEFINED, FUNC, NBUCKETS + 1, 0, 0 )
	putback( {VARIABLE, maker} )
	record_part = MAKES_RECORD
	SubProg( FUNCTION, SC_LOCAL, 0 )
	SymTab[maker][S_USAGE] = or_bits( SymTab[maker][S_USAGE], U_USED )

	sym = new_type_sym( sym )
	symtab_index value = NewEntry( "value", 0, SC_UNDEFINED, VARIABLE, NBUCKETS + 1, 0, 0 )
	token machine_tok = {FUNC, predefined( "machine_func" )}
	sequence body = {{LEFT_ROUND, 0}, {TYPE, object_type}, {VARIABLE, value}, {RIGHT_ROUND, 0},
		{RETURN, 0}, {TYPE, map_type}, {LEFT_ROUND, 0}, {VARIABLE, value}, {RIGHT_ROUND, 0}}
	sequence field_types = field_type_toks
	symtab_index field = maker
	for i = 1 to SymTab[maker][S_NUM_ARGS] do
		field = SymTab[field][S_NEXT]
		token key = {STRING, field_name( SymTab[field][S_NAME] )}, type_tok = field_type_toks[i]
		sequence word = type_word( type_tok ), read
		body = append( body, {AND, 0} )
		if equal( word, "object" ) or equal( word, "?" ) then
			-- machine_func(M_MAP, {has, value, "name"})
			body &= {machine_tok, {LEFT_ROUND, 0}, {ATOM, NewIntSym( M_MAP )}, {COMMA, 0},
				{LEFT_BRACE, 0}, {ATOM, NewIntSym( DATA_HAS )}, {COMMA, 0}, {VARIABLE, value},
				{COMMA, 0}, key, {RIGHT_BRACE, 0}, {RIGHT_ROUND, 0}}
		end if
		if equal( word, "?" ) then
			if type_tok[T_ID] = VARIABLE then
				type_tok = keyfind( SymTab[type_tok[T_SYM]][S_NAME], -1 ) -- it comes later
			end if
			body &= {{AND, 0}, type_tok, {LEFT_ROUND, 0}, {VARIABLE, value}, {FIELD, key[T_SYM]},
				{RIGHT_ROUND, 0}}
		elsif not equal( word, "object" ) then
			-- the type of what is there, or of a value of another type if there is nothing:
			-- integer(machine_func(M_MAP, {get, value, "age", ""}))
			token other = {ATOM, NewIntSym( 0 )}
			if equal( word, "integer" ) or equal( word, "atom" ) then
				other = {STRING, NewStringSym( "", 1 )}
			end if
			body &= {type_tok, {LEFT_ROUND, 0}, machine_tok, {LEFT_ROUND, 0},
				{ATOM, NewIntSym( M_MAP )}, {COMMA, 0},
				{LEFT_BRACE, 0}, {ATOM, NewIntSym( DATA_GET )}, {COMMA, 0}, {VARIABLE, value},
				{COMMA, 0}, key, {COMMA, 0}, other, {RIGHT_BRACE, 0},
				{RIGHT_ROUND, 0}, {RIGHT_ROUND, 0}}
		end if
	end for
	putback_all( {{VARIABLE, sym}} & body & {{END, 0}, {TYPE_DECL, 0}} )
	record_part = CHECKS_RECORD
	SubProg( TYPE_DECL, scope, deprecated )
	new_record( record_type_sym, maker )

	-- It only looks, unless one of the types in it does more. The translator leaves out
	-- the calls to types that only look.
	integer effect = E_PURE
	for i = 1 to length( field_types ) do
		sequence type_name = SymTab[field_types[i][T_SYM]][S_NAME]
		if equal( type_name, name ) or equal( type_name, list_name( name ) ) then
			-- it does what the others do
		elsif field_types[i][T_ID] = VARIABLE or field_types[i][T_ID] = QUALIFIED_VARIABLE then
			effect = SymTab[record_type_sym][S_EFFECT] -- it comes later
		else
			effect = or_bits( effect, SymTab[field_types[i][T_SYM]][S_EFFECT] )
		end if
	end for
	SymTab[record_type_sym][S_EFFECT] = effect
	Records_type( record_type_sym, scope, deprecated )
end procedure

export procedure InitGlobals()
-- initialize global variables
	ResetTP()
	OpTypeCheck = TRUE

	OpDefines &= {
		"NEUPHORIA", -- Euphoria 4 has the EU words too
	    sprintf("EU%d", { version_major() }),
		sprintf("EU%d_%d", { version_major(), version_minor() }),
		sprintf("EU%d_%d_%d", { version_major(), version_minor(), version_patch() })
	}

	OpDefines &= GetPlatformDefines()

	if repl then
		-- disable inlining in REPL mode
		OpInline = 0
	else
		OpInline = DEFAULT_INLINE
	end if
	OpIndirectInclude = 1
end procedure

procedure not_supported_compile(sequence feature)
-- Report that a compile-time feature is not supported in this platform
	CompileErr(MSG_1_IS_NOT_SUPPORTED_IN_EUPHORIA_FOR_2, {feature, version_name})
end procedure

procedure SetWith(integer on_off)
-- set a with/without option
	sequence option
	integer idx
	integer reset_flags = 1


	option = StringToken("&+=")

	if equal(option, "type_check") then
		OpTypeCheck = on_off

	elsif equal(option, "profile") then
		if not TRANSLATE then
			OpProfileStatement = on_off
			if OpProfileStatement then
				if AnyTimeProfile then
					Warning(224, mixed_profile_warning_flag)
					OpProfileStatement = FALSE
				else
					AnyStatementProfile = TRUE
				end if
			end if
		end if

	elsif equal(option, "profile_time") then
		if not TRANSLATE then
			if not IWINDOWS then
				if on_off then
					not_supported_compile("profile_time")
				end if
			end if
			OpProfileTime = on_off
			if OpProfileTime then
				if AnyStatementProfile then
					Warning(224,mixed_profile_warning_flag)
					OpProfileTime = FALSE
				end if
				token tok = next_token()
				if tok[T_ID] = ATOM then
					if is_integer(SymTab[tok[T_SYM]][S_OBJ]) then
						sample_size = SymTab[tok[T_SYM]][S_OBJ]
					else
						sample_size = -1
					end if
					if sample_size < 1 and OpProfileTime then
						CompileErr(SAMPLE_SIZE_MUST_BE_A_POSITIVE_INTEGER)
					end if
				else
					putback(tok)
					sample_size = DEFAULT_SAMPLE_SIZE
				end if
				if OpProfileTime then
					if IWINDOWS then
						AnyTimeProfile = TRUE
					end if
				end if
			end if
		end if

	elsif equal(option, "trace") then
		OpTrace = on_off

	elsif equal(option, "warning") then
		integer good_sofar = line_number
		reset_flags = 1
		token tok = next_token()
		integer warning_extra = 1
		if find(tok[T_ID], {CONCAT_EQUALS, PLUS_EQUALS}) != 0 then
			tok = next_token()
			if tok[T_ID] != LEFT_BRACE and tok[T_ID] != LEFT_ROUND then
				CompileErr(WARNING_NAMES_MUST_BE_ENCLOSED_IN)
			end if
			reset_flags = 0
		elsif tok[T_ID] = EQUALS then
			tok = next_token()
			if tok[T_ID] != LEFT_BRACE and tok[T_ID] != LEFT_ROUND then
				CompileErr(WARNING_NAMES_MUST_BE_ENCLOSED_IN)
			end if
			reset_flags = 1
		elsif tok[T_ID] = VARIABLE then
			option = SymTab[tok[T_SYM]][S_NAME]
			if equal(option, "save") then
				prev_OpWarning = OpWarning
				warning_extra = FALSE

			elsif equal(option, "restore") then
				OpWarning = prev_OpWarning
				warning_extra = FALSE

			elsif equal(option, "strict") then
				if on_off = 0 then
					Strict_Override += 1
				elsif Strict_Override > 0 then
					Strict_Override -= 1
				end if
				warning_extra = FALSE
			end if
		end if

		if warning_extra = TRUE then
			if reset_flags then
				-- with a list, start from the opposite: "with" gives only those
				-- in it, and "without" all but those
				if on_off = (find(tok[T_ID], {LEFT_BRACE, LEFT_ROUND}) != 0) then
					OpWarning = no_warning_flag
				else
					OpWarning = all_warning_flag
				end if
			end if

			if find(tok[T_ID], {LEFT_BRACE, LEFT_ROUND}) then
				integer endlist
				if tok[T_ID] = LEFT_BRACE then
					endlist = RIGHT_BRACE
				else
					endlist = RIGHT_ROUND
				end if
				tok = next_token()
				while tok[T_ID] != endlist do
					if tok[T_ID] = COMMA then
						tok = next_token()
						continue
					end if

					if tok[T_ID] = STRING then
						option = SymTab[tok[T_SYM]][S_OBJ]
					elsif length(SymTab[tok[T_SYM]]) >= S_NAME then
						option = SymTab[tok[T_SYM]][S_NAME]
					else
						option = ""
						for k = 1 to length(keylist) do
							if keylist[k][S_SCOPE] = SC_KEYWORD and
								keylist[k][S_TOKEN] = tok[T_ID]
							then
									option = keylist[k][S_NAME]
									exit
							end if
						end for

					end if

					idx = find(option, warning_names)
					if idx = 0 then
	 					if good_sofar != line_number then
 							CompileErr(TOO_MANY_WARNING_ERRORS)
 						end if
						Warning(225, 0,
							{known_files[current_file_no], line_number, option})
						tok = next_token()
						continue
					end if

					idx = warning_flags[idx]
					if idx = 0 then
						if on_off then
							OpWarning = no_warning_flag
						else
						    OpWarning = all_warning_flag
						end if
					else
						if on_off then
							OpWarning = or_bits(OpWarning, idx)
						else
						    OpWarning = and_bits(OpWarning, not_bits(idx))
						end if
					end if
					tok = next_token()
				end while
			else
				putback(tok)
			end if
		end if
	elsif equal(option, "define") then
		option = StringToken()
		if length(option) = 0 then
			CompileErr(EXPECTING_TO_FIND_A_WORD_TO_DEFINE_BUT_REACHED_END_OF_LINE_FIRST)

		elsif not t_identifier(option) then
			CompileErr(DEFINED_WORD_MUST_ONLY_HAVE_ALPHANUMERICS_AND_UNDERSCORE)

		end if
		if on_off = 0 then
			idx = find(option, OpDefines)
			if idx then
				OpDefines = OpDefines[1..idx-1]&OpDefines[idx+1..$]
			end if
		else
			OpDefines &= {option}
		end if

	elsif equal(option, "inline") then
		-- disable inlining in REPL mode
		if on_off and not repl then
			token tok = next_token()
			if tok[T_ID] = ATOM then
				OpInline = floor( SymTab[tok[T_SYM]][S_OBJ] )
			else
				putback(tok)
				OpInline = DEFAULT_INLINE
			end if
		else
			OpInline = 0

		end if

	elsif equal( option, "indirect_includes" ) then
		OpIndirectInclude = on_off

	elsif equal(option, "batch") then
		batch_job = on_off

	elsif integer(to_number(option, -1)) then
		-- ignore security stamp as it is no longer required.

	else
		CompileErr(UNKNOWN_WITHWITHOUT_OPTION_1, {option})

	end if
end procedure

procedure ExecCommand()
-- execute a top-level command
	if TRANSLATE then
		emit_op(RETURNT)
	end if
	StraightenBranches()  -- straighten top-level
end procedure

function undefined_var( token tok, integer scope )
	token forward = next_token()
		switch forward[T_ID] do
			case LEFT_ROUND then
				StartSourceLine( TRUE )
				Forward_call( tok )
				-- clean up here, or the code for it lands in the next routine
				flush_temps()
				return 1

			case VARIABLE then
				putback( forward )
				Global_declaration( tok[T_SYM], scope )
				flush_temps()
				return 1

			case else
				putback( forward )
				return 0
		end switch
end function

export procedure real_parser(integer nested)
-- top level of the parser - command level
	token tok
	integer id
	integer scope

	while TRUE do  -- infinite loop until scanner aborts
		if OpInline = 25000 then
			CompileErr("OpInline went nuts: [1]", OpInline )
		end if
		start_index = length(Code)+1
		tok = Sequence_of( next_token() )
		noted_sym = 0
		id = tok[T_ID]
		if is_word( tok, "try" ) then
			StartSourceLine(TRUE)
			Try_statement()
			ExecCommand()

		elsif starts_record( tok ) then
			Record_declaration( SC_LOCAL, 0 )

		elsif id = VARIABLE or id = QUALIFIED_VARIABLE then
			if SymTab[tok[T_SYM]][S_SCOPE] = SC_UNDEFINED
			and undefined_var( tok, SC_LOCAL ) then
				continue
			end if
			StartSourceLine(TRUE)
			Variable_statement(tok)
			ExecCommand()

		elsif id = PROCEDURE or id = FUNCTION or id = TYPE_DECL then
			SubProg(tok[T_ID], SC_LOCAL, 0)

		elsif id = GLOBAL or id = EXPORT or id = OVERRIDE or id = PUBLIC or id = DEPRECATE then
			integer deprecated = 0
			
			if id = DEPRECATE then
				deprecated = 1
				
				tok = next_token()
				id = tok[T_ID]
			end if
			
			scope = SC_LOCAL
			if id = GLOBAL then
			    scope = SC_GLOBAL
			elsif id = EXPORT then
				scope = SC_EXPORT
			elsif id = OVERRIDE then
				scope = SC_OVERRIDE
			elsif id = PUBLIC then
				scope = SC_PUBLIC
			end if
			
			-- Did we parse a scope modifier? If so, advance to the next token
			if scope != SC_LOCAL then
				tok = Sequence_of( next_token() )
				id = tok[T_ID]
			end if

			if id = TYPE or id = QUALIFIED_TYPE then
				Global_declaration(tok[T_SYM], scope )

			elsif id = CONSTANT then
				Global_declaration(0, scope )
				ExecCommand()

			elsif id = ENUM then
				Global_declaration(-1, scope )
				ExecCommand()

			elsif id = PROCEDURE or id = FUNCTION or id = TYPE_DECL then
				SubProg(id, scope, deprecated)

			elsif starts_record( tok ) then
				Record_declaration( scope, deprecated )

			elsif (scope = SC_PUBLIC) and id = INCLUDE then
				IncludeScan( 1 )
				PushGoto()
			elsif (id = VARIABLE or id = QUALIFIED_VARIABLE)
					and SymTab[tok[T_SYM]][S_SCOPE] = SC_UNDEFINED
					and undefined_var( tok, scope ) then
				
				continue
				
			elsif scope = SC_GLOBAL then
				CompileErr( MSG_GLOBAL_MUST_BE_FOLLOWED_BYA_TYPE_CONSTANT_ENUM_PROCEDURE_TYPE_OR_FUNCTION)
			else
				CompileErr( MSG_PUBLIC_OR_EXPORT_MUST_BE_FOLLOWED_BYA_TYPE_CONSTANT_ENUM_PROCEDURE_TYPE_OR_FUNCTION)
			end if
			
		elsif id = TYPE or id = QUALIFIED_TYPE then
			token test = next_token()
			putback( test )
			if test[T_ID] = LEFT_ROUND then
					StartSourceLine( TRUE )
					Procedure_call(tok)
					clear_op()
					Ignore_result( Pop() )
					ExecCommand()

			else
				Global_declaration( tok[T_SYM], SC_LOCAL )

			end if
			flush_temps()
			continue

		elsif id = CONSTANT then
			Global_declaration(0, SC_LOCAL)
			ExecCommand()

		elsif id = ENUM then
			Global_declaration(-1, SC_LOCAL)
			ExecCommand()

		elsif id = IF then
			StartSourceLine(TRUE)
			If_statement()
			ExecCommand()

		elsif id = FOR then
			StartSourceLine(TRUE)
			For_statement()
			ExecCommand()

		elsif id = WHILE then
			StartSourceLine(TRUE)
			While_statement()
			ExecCommand()

		elsif id = LOOP then
		    StartSourceLine(TRUE)
		    Loop_statement()
		    ExecCommand()

		elsif id = PROC or id = QUALIFIED_PROC then
			StartSourceLine(TRUE)
			if id = PROC then
				-- to check for warning if proc not in include tree
				UndefinedVar( tok[T_SYM] )
			end if

			Procedure_call(tok)
			ExecCommand()

		elsif id = FUNC or id = QUALIFIED_FUNC then
			StartSourceLine(TRUE)
			if id = FUNC then
				-- to check for warning if proc not in include tree
				UndefinedVar( tok[T_SYM] )
			end if

			Procedure_call(tok)
			clear_op()
			Ignore_result( Pop() )
			ExecCommand()

		elsif id = RETURN then
			Return_statement() -- will fail - not allowed at top level

		elsif id = EXIT then
			if nested then
			StartSourceLine(TRUE)
			Exit_statement()
			else
			CompileErr(EXIT_MUST_BE_INSIDE_A_LOOP)
			end if

		elsif id = INCLUDE then
			IncludeScan( 0 )
			PushGoto()

		elsif id = WITH then
			SetWith(TRUE)

		elsif id = WITHOUT then
			SetWith(FALSE)

		elsif id = END_OF_FILE then
			if not nested then
				prompt_ran_out = FALSE -- what was typed is complete
			end if
			if IncludePop() then
				backed_up_tok = {}
				PopGoto()
				read_line()
				
				last_ForwardLine     = ThisLine
				last_fwd_line_number = line_number
				last_forward_bp      = bp
				
				putback_ForwardLine     = ThisLine
				putback_fwd_line_number = line_number
				putback_forward_bp      = bp
				
				ForwardLine     = ThisLine
				fwd_line_number = line_number
				forward_bp      = bp
				
			else
				CheckForUndefinedGotoLabels()
				exit -- all finished
			end if

		elsif id = QUESTION_MARK then
			StartSourceLine(TRUE)
			Print_statement()
			ExecCommand()

		elsif id = LABEL then
			StartSourceLine(TRUE, , COVERAGE_SUPPRESS)
			GLabel_statement()

		elsif id = GOTO then
			StartSourceLine(TRUE)
			Goto_statement()

		elsif id = CONTINUE then
			if nested then
				StartSourceLine(TRUE)
				Continue_statement()
			else
				CompileErr(CONTINUE_MUST_BE_INSIDE_A_LOOP)
			end if

		elsif id = RETRY then
			if nested then
				StartSourceLine(TRUE)
				Retry_statement()
			else
				CompileErr(RETRY_MUST_BE_INSIDE_A_LOOP)
			end if

		elsif id = BREAK then
			if nested then
				StartSourceLine(TRUE)
				Break_statement()
			else
				CompileErr(BREAK_MUST_BE_INSIDE_AN_IF_BLOCK)
			end if

		elsif id = ENTRY then
			if nested then
			    StartSourceLine(TRUE, , COVERAGE_SUPPRESS)
			    Entry_statement()
			else
				CompileErr(ENTRY_MUST_BE_INSIDE_A_LOOP)
			end if

		elsif id = IFDEF then
			StartSourceLine(TRUE)
			Ifdef_statement()

		elsif id = CASE then
			Case_statement()

		elsif id = SWITCH then
			StartSourceLine(TRUE)
			Switch_statement()
		
		elsif id = LEFT_BRACE then
			StartSourceLine( TRUE )
			Multi_assign()

		elsif id = ILLEGAL_CHAR then
			CompileErr(ILLEGAL_CHARACTER)

		else
			if nested then
				if id = ELSE then
					if length(if_stack) = 0 then
						if live_ifdef > 0 then
							CompileErr(SHOULD_THIS_BE_ELSEDEF_FOR_THE_IFDEF_ON_LINE_1, ifdef_lineno[$])
						else
							CompileErr(NOT_EXPECTING_ELSE)
						end if
					end if
				elsif id = ELSIF then
					if length(if_stack) = 0 then
						if live_ifdef > 0 then
							CompileErr(SHOULD_THIS_BE_ELSIFDEF_FOR_THE_IFDEF_ON_LINE_1, ifdef_lineno[$])
						else
							CompileErr(NOT_EXPECTING_ELSIF)
						end if
					end if
				end if
				putback(tok)
				if stmt_nest > 0 then
					stmt_nest -= 1
					InitDelete()
				end if
				return
			else
				if id = END then
					tok = next_token()
					CompileErr(MSG_END_HAS_NO_MATCHING_1, {find_token_text(tok[T_ID])})
				end if

				CompileErr(NOT_EXPECTING_TO_SEE_1_HERE,
					{ match_replace(",", find_token_text(id), "") })

			end if

		end if
		flush_temps()
	end while
	emit_op(RETURNT)
	clear_last()
	StraightenBranches()
	SymTab[TopLevelSub][S_CODE] = Code
	EndLineTable()
	SymTab[TopLevelSub][S_LINETAB] = LineTable
end procedure

export procedure parser()
	real_parser(0)
	mark_final_targets()
	resolve_unincluded_globals( 1 )
	Resolve_forward_references( 1 )
	SymTab[TopLevelSub][S_CODE] = Code
	SymTab[TopLevelSub][S_LINETAB] = LineTable
	Code = {}
	LineTable = {}
	inline_deferred_calls()
	if not repl then
	End_block( PROC )
	Code = {}
	LineTable = {}
	end if
end procedure

export procedure nested_parser()
	real_parser(1)
end procedure

top_level_parser = routine_id("nested_parser")

-- For the prompt: see front_end_state() in prompt.e
ifdef EU_EX then
	export function parser_state()
		return {branch_list, branch_stack, short_circuit, may_skip, backed_up_tok, param_num,
			goto_line, goto_labels, goto_addr, goto_stack, goto_ref, label_block, goto_init,
			break_list, break_delay, exit_list, exit_delay, continue_list, continue_delay,
			entry_addr, continue_addr, retry_addr, entry_stack, loop_labels, if_labels, block_list,
			block_index, stmt_nest, init_stack, loop_stack, if_stack, gListItem,
			left_sym, lhs_operands, subs_depth, canned_tokens, canned_index, psm_stack,
			can_stack, idx_stack, tok_stack, parseargs_states, private_list, lock_scanner, on_arg, visible,
			nested_calls, switch_stack, try_stack, fallthru_case, live_ifdef, ifdef_lineno}
	end function

	export procedure set_parser_state(sequence state)
		{branch_list, branch_stack, short_circuit, may_skip, backed_up_tok, param_num,
			goto_line, goto_labels, goto_addr, goto_stack, goto_ref, label_block, goto_init,
			break_list, break_delay, exit_list, exit_delay, continue_list, continue_delay,
			entry_addr, continue_addr, retry_addr, entry_stack, loop_labels, if_labels, block_list,
			block_index, stmt_nest, init_stack, loop_stack, if_stack, gListItem,
			left_sym, lhs_operands, subs_depth, canned_tokens, canned_index, psm_stack,
			can_stack, idx_stack, tok_stack, parseargs_states, private_list, lock_scanner, on_arg, visible,
			nested_calls, switch_stack, try_stack, fallthru_case, live_ifdef, ifdef_lineno} = state
	end procedure
end ifdef

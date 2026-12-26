-- (c) Copyright - See License.txt
--
--****
-- == prompt.e: the interactive prompt of repl.ex
--
-- What is typed is one //entry//: a line, or several when the first does not
-- complete a statement. The parser gets each entry as if it were all that is
-- left of the program, and execute.e then runs the code for it. Symbols and
-- variables stay, so later entries can use them.
--
-- Whether more lines are needed is for the parser to say: if it runs out of lines
-- in the middle of something, it forgets the entry, and gets it again with the
-- next line added. After a mistake it forgets the entry too. That works because
-- all the front end knows is in variables: see front_end_state().

ifdef ETYPE_CHECK then
	with type_check
elsedef
	without type_check
end ifdef

include std/dll.e
include std/machine.e
include std/text.e
include std/seqops.e
include std/types.e
include euphoria/info.e

include global.e
include common.e
include reswords.e
include mode.e
include error.e
include scanner.e
include symtab.e
include block.e
include emit.e
include fwdref.e
include parser.e
include execute.e

function global_state()
	return {SymTab, known_files, known_files_paths, finished_files, file_include_depend,
		file_include, include_matrix, indirect_include, file_public, file_include_by,
		file_public_by,
		current_file_no, line_number, fwd_line_number, putback_fwd_line_number,
		last_fwd_line_number, gline_number, file_start_sym, CurrentSub, num_routines,
		Strict_is_on, Strict_Override, OpWarning, prev_OpWarning, OpTrace, OpTypeCheck,
		OpProfileStatement, OpProfileTime, OpDefines, OpInline, OpIndirectInclude,
		Code, LineTable, slist, previous_op, max_stack_per_call, Parser_mode,
		Recorded, Ns_recorded, Recorded_sym, Ns_recorded_sym, goto_delay, goto_list,
		private_sym, use_private_list, src_file,
		ThisLine, ForwardLine, putback_ForwardLine, last_ForwardLine,
		bp, forward_bp, putback_forward_bp, last_forward_bp}
end function

procedure set_global_state(sequence state)
	{SymTab, known_files, known_files_paths, finished_files, file_include_depend,
		file_include, include_matrix, indirect_include, file_public, file_include_by,
		file_public_by,
		current_file_no, line_number, fwd_line_number, putback_fwd_line_number,
		last_fwd_line_number, gline_number, file_start_sym, CurrentSub, num_routines,
		Strict_is_on, Strict_Override, OpWarning, prev_OpWarning, OpTrace, OpTypeCheck,
		OpProfileStatement, OpProfileTime, OpDefines, OpInline, OpIndirectInclude,
		Code, LineTable, slist, previous_op, max_stack_per_call, Parser_mode,
		Recorded, Ns_recorded, Recorded_sym, Ns_recorded_sym, goto_delay, goto_list,
		private_sym, use_private_list, src_file,
		ThisLine, ForwardLine, putback_ForwardLine, last_ForwardLine,
		bp, forward_bp, putback_forward_bp, last_forward_bp} = state
end procedure

function front_end_state()
-- All that the parser changes. A variable that is added to one of these files,
-- and that keeps something from one statement to the next, belongs in here.
	return {global_state(), scanner_state(), symtab_state(), block_state(),
		fwdref_state(), emit_state(), parser_state()}
end function

procedure go_back_to(sequence state)
	if src_file >= 0 and src_file != repl_file then
		close(src_file) -- the mistake was in an include file
	end if
	cleanup_open_includes()
	set_global_state(state[1])
	set_scanner_state(state[2])
	set_symtab_state(state[3])
	set_block_state(state[4])
	set_fwdref_state(state[5])
	set_emit_state(state[6])
	set_parser_state(state[7])
end procedure

object parse_error = 0

procedure prompt_error(sequence message)
-- CompileErr() comes here
	parse_error = message
	throw("on the way to the prompt")
end procedure

enum
	COMPLETE,    -- it can run
	NEEDS_MORE,  -- the lines end in the middle of something
	UNDECLARED,  -- all of it can be parsed, but it uses something that is not there
	WRONG

function parse(sequence lines, integer first_line)
-- returns {one of the above, message}
	sequence before = front_end_state()

	parse_error = 0
	prompt_lines = lines
	prompt_ran_out = FALSE
	current_file_no = 1
	finished_files[1] = 0
	file_include_depend[1] &= 1
	src_file = repl_file
	line_number = first_line - 1
	CurrentSub = TopLevelSub
	resolve_unincluded_globals(0)
	try
		read_line()
		parser()
		return {COMPLETE, ""}
	catch problem
		integer outcome = WRONG
		if prompt_ran_out then
			outcome = NEEDS_MORE
		elsif src_file = -1 and current_file_no = 1 then
			outcome = UNDECLARED
		end if
		if atom(parse_error) then
			-- the parser itself failed
			parse_error = sprintf("<prompt>:%d\n%s\n\n", {line_number, problem["message"]})
		end if
		go_back_to(before)
		return {outcome, parse_error}
	end try
end function

function looks_like_call(sequence line)
-- Does it start with a name and a parenthesis?
	line = trim_head(line)
	integer i = 1
	while i <= length(line) and (t_alnum(line[i]) or find(line[i], "_:")) do
		i += 1
	end while
	return i > 1 and match("(", trim_head(line[i..$])) = 1
end function

function run_entry(sequence lines, integer first_line)
-- Returns the message if it was not run, and whether more lines may help.
--
-- An expression without a statement around it is shown, as ? does. A call can be
-- both, and then its value is of interest.
	sequence results = {0, 0}
	sequence shown = lines
	shown[1] = "? " & shown[1]

	sequence order = {1, 2}
	if looks_like_call(lines[1]) then
		order = {2, 1}
	end if
	for i = 1 to 2 do
		if order[i] = 1 then
			results[1] = parse(lines, first_line)
		else
			results[2] = parse(shown, first_line)
		end if
		if results[order[i]][1] = COMPLETE then
			ExecuteTyped()
			return {"", FALSE}
		end if
	end for

	if equal("try", trim(lines[1])) and results[1][1] = NEEDS_MORE then
		-- The start of a block. It is not a reserved word, so as an expression it is
		-- a variable, which is not there.
		return {results[1][2], TRUE}
	elsif results[1][1] != UNDECLARED and results[2][1] = UNDECLARED then
		return {results[2][2], FALSE}
	end if
	return {results[1][2], results[1][1] != UNDECLARED
		and (results[1][1] = NEEDS_MORE or results[2][1] = NEEDS_MORE)}
end function

function is_typed()
-- Is there someone at a keyboard, or does the input come from a file or a pipe?
	atom isatty
	ifdef WINDOWS then
		isatty = define_c_func(open_dll("msvcrt.dll"), "_isatty", {C_INT}, C_INT)
	elsifdef OSX then
		isatty = define_c_func(open_dll("libc.dylib"), "isatty", {C_INT}, C_INT)
	elsedef
		isatty = define_c_func(open_dll(""), "isatty", {C_INT}, C_INT)
	end ifdef
	return isatty != -1 and c_func(isatty, {0}) != 0
end function

procedure Prompt(atom ignore)
-- The back end of repl.ex: runs the program that was named on the command line, if
-- any, and then what is typed, up to the end of the input.
	integer typed = is_typed()
	integer line_no = 0, first_line = 1
	sequence lines = {}
	sequence message = ""

	ExecuteTyped()
	prompt_error_rid = routine_id("prompt_error")
	if typed then
		printf(1, "Neuphoria %s\n", {version_string_short()})
		ifdef WINDOWS then
			puts(1, "Ctrl+Z and Enter to leave\n")
		elsedef
			puts(1, "Ctrl+D to leave\n")
		end ifdef
	end if

	while TRUE do
		if typed then
			if length(lines) then
				puts(1, ". ")
			else
				puts(1, "> ")
			end if
		end if
		object line = gets(0)
		if atom(line) then
			exit
		end if
		line_no += 1
		if length(lines) = 0 then
			first_line = line_no
		end if
		lines = append(lines, text_to_bytes(trim_tail(line, "\r\n")) & '\n')
		integer more
		{message, more} = run_entry(lines, first_line)
		if not more then
			puts(2, message)
			message = ""
			lines = {}
		end if
	end while

	-- the input ends in the middle of an entry
	puts(2, message)
	if typed then
		puts(1, '\n')
	end if
	Cleanup(0)
end procedure
set_backend( routine_id("Prompt") )

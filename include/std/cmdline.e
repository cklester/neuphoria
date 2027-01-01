--****
-- # The command line
--
-- What the user typed after the name of the program. [`command_line`] gives the words as they are.
-- [`cmd_parse`] understands options in them, such as `-v` or `--output=report.txt`, checks them, and
-- shows help for them.
--
-- ```text
-- -- count.neu
-- include std/cmdline.e
-- include std/map.e
--
-- constant OPTIONS = {
--     {"v", "verbose", "Tell more about what happens", {}},
--     {"o", "output", "Write to this file", {HAS_PARAMETER, "file"}},
--     {0, 0, "The names of the files to count.", {MANDATORY}}
-- }
--
-- map args = cmd_parse(OPTIONS)
-- if map:has(args, "verbose") then
--     puts(1, "Counting...\n")
-- end if
-- sequence output = map:get(args, "output", "report.txt")
-- for name in map:get(args, EXTRAS) do
--     count(name, output)
-- end for
-- ```
--
-- The user can type `neu count.neu -v -o sizes.txt a.txt b.txt`. With a mistake, or with `-h`, the
-- program ends and shows this:
--
-- ```text
-- count.neu options:
--    [-v], [--verbose]            Tell more about what happens
--    [-o file], [--output=file]   Write to this file
--    [-h], [--help]               Display the command options
--    [-?]                         Display the command options
--
-- The names of the files to count.
-- ```
namespace cmdline

include std/console.e
include std/error.e
include std/io.e
include std/map.e
include std/os.e
include std/sequence.e
include std/text.e
include std/types.e


--****
-- ## What an option can be
--
-- For the fourth element of an option: see [`cmd_parse`].

public constant
	NO_PARAMETER  = 'n', -- Nothing comes after it. This is usual
	HAS_PARAMETER = 'p', -- A value comes after it. The next element can be a name for the value, which the help shows: `{HAS_PARAMETER, "file"}`
	NO_CASE       = 'i', -- Capitals and small letters are the same. This is usual
	HAS_CASE      = 'c', -- Capitals and small letters are different
	MANDATORY     = 'm', -- It must be there
	OPTIONAL      = 'o', -- It can be left out. This is usual
	ONCE          = '1', -- It can be there only once. This is usual
	MULTIPLE      = '*', -- It can be there several times
	HELP          = 'h', -- It shows the help, and the program ends
	HEADER        = 'H', -- Not for the fourth element, but for the first: a line between the options in the help
	VERSIONING    = 'v'  -- It shows the next element, and the program ends: `{VERSIONING, "count 1.2"}`

--****
-- ## Settings
--
-- For the second parameter of [`cmd_parse`]: one of these, or a sequence of them.

public enum
	HELP_RID, -- The next element is shown below the help: a text, a sequence of lines, or a procedure without parameters that writes it
	VALIDATE_ALL, -- A mistake ends the program. This is usual
	NO_VALIDATION, -- An option that the program does not know is skipped
	NO_VALIDATION_AFTER_FIRST_EXTRA, -- All that comes after the first other word is an other word too. `neu` uses this: in `neu -d TEST greet.neu -name Ann`, `-name` is for `greet.neu`
	SHOW_ONLY_OPTIONS, -- Not used
	AT_EXPANSION, -- `@name` stands for the lines of a file. This is usual
	NO_AT_EXPANSION, -- `@name` is a word as any other
	PAUSE_MSG, -- The next element is a text that is shown before the program ends, and then it waits for a key. Only in a window of its own, that would be gone before anyone could read it
	NO_HELP, -- `-h`, `-?` and `--help` do not show the help, unless the program has an option with `HELP`
	NO_HELP_ON_ERROR, -- After a mistake, only that is shown, and not the help
	$

--****
-- ## What a function for an option gets
--
-- See [A function for an option](#a-function-for-an-option).

public enum
	OPT_IDX, -- Which option it is: its place in the options
	OPT_CNT, -- How often the option was there so far
	OPT_VAL, -- The value
	OPT_REV -- 1 if the user took the option back

--****
-- ## The other words

public constant
	--** The key for the words that are not options, in the map from [`cmd_parse`]
	EXTRAS = {{"extras"}},
	
	--**
	-- @nodoc@
	OPT_EXTRAS = EXTRAS

-- Record fields in 'opts' argument.
enum
	SHORTNAME   = 1,
	LONGNAME    = 2,
	DESCRIPTION = 3,
	OPTIONS     = 4,
	CALLBACK    = 5,
	MAPNAME     = 6

sequence pause_msg = "" -- User defined message that is displayed if an abortable error found.

--------------------------------
procedure local_abort(integer lvl)
--------------------------------
	if length(pause_msg) != 0 then  -- check for a user-defined message 
	   console:maybe_any_key(pause_msg, 1)  -- If there is one, display and wait for keystroke.
	end if

	abort(lvl)  -- Stop execution of program.
end procedure


--------------------------------
procedure check_for_bad_combos( sequence opts, integer opt1, integer opt2, sequence error_message )
--------------------------------
	-- Checks for illegal combinations of options, and crashes if found
	if find( opt1, opts[OPTIONS]) then
		if find( opt2, opts[OPTIONS]) then
			error:crash( error_message )
		end if
	end if
end procedure

--------------------------------
function has_duplicate( sequence opts, sequence opt, integer name_type, integer start_from )
--------------------------------
	if sequence( opt[name_type] ) then
		sequence opt_name = opt[name_type]
		for i = start_from + 1 to length( opts ) do
			if equal( opt_name, opts[i][name_type] ) then
				return 1
			end if
		end for
	end if
	return 0
end function

--------------------------------
procedure check_for_duplicates( sequence opts )
--------------------------------
	-- Check for duplicate option records.
	for i = 1 to length(opts) do
		sequence opt
		opt = opts[i]
		if has_duplicate( opts, opt, SHORTNAME, i ) then
			
			error:crash("cmd_opts: Duplicate Short Names (%s) are not allowed in an option record.\n",
				{ opt[SHORTNAME]})
			
		elsif has_duplicate( opts, opt, LONGNAME, i ) then
			
			error:crash("cmd_opts: Duplicate Long Names (%s) are not allowed in an option record.\n",
				{opt[LONGNAME]})
		end if
	end for

end procedure

--------------------------------
function update_opts( sequence opts )
--------------------------------
	-- Cleans up the options, making sure they're appropriate size,
	-- adds default values where appropriate, and checks for 
	-- some illegal combinations.
	
	integer lExtras = 0 -- Ensure that there is zero or one 'extras' record only.
	for i = 1 to length(opts) do
		sequence opt = opts[i]
		opts[i] = 0

		if length(opt) < MAPNAME then
			opt &= repeat(-1, MAPNAME - length(opt))
		end if

		if sequence(opt[SHORTNAME]) and length(opt[SHORTNAME]) = 0 then
			opt[SHORTNAME] = 0
		end if

		if sequence(opt[LONGNAME]) and length(opt[LONGNAME]) = 0 then
			opt[LONGNAME] = 0
		end if

		if atom(opt[LONGNAME]) and atom(opt[SHORTNAME]) then
			if lExtras != 0 then
				error:crash("cmd_opts: There must be less than two 'extras' option records.\n")
			else
				lExtras = i
				if atom(opt[MAPNAME]) then
					opt[MAPNAME] = EXTRAS
				end if
			end if
		end if

		if atom(opt[DESCRIPTION]) then
			opt[DESCRIPTION] = ""
		end if


		if atom(opt[OPTIONS]) then
			if equal(opt[OPTIONS], HAS_PARAMETER) then
				opt[OPTIONS] = {HAS_PARAMETER,"x"}
			else
				opt[OPTIONS] = {}
			end if
		else
			for j = 1 to length(opt[OPTIONS]) do
				if find(opt[OPTIONS][j], opt[OPTIONS], j + 1) != 0 then
					error:crash("cmd_opts: Duplicate processing options are not allowed in an option record.\n")
				end if
			end for

			check_for_bad_combos( opt, HAS_PARAMETER, NO_PARAMETER, 
				"cmd_opts: Cannot have both HAS_PARAMETER and NO_PARAMETER in an option record.\n")
			
			check_for_bad_combos( opt, HAS_CASE, NO_CASE, 
				"cmd_opts: Cannot have both HAS_CASE and NO_CASE in an option record.\n")
			
			check_for_bad_combos( opt, MANDATORY, OPTIONAL, 
				"cmd_opts: Cannot have both MANDATORY and OPTIONAL in an option record.\n")
			
			check_for_bad_combos( opt, ONCE, MULTIPLE, 
				"cmd_opts: Cannot have both ONCE and MULTIPLE in an option record.\n")
			
		end if

		if sequence(opt[CALLBACK]) then
			opt[CALLBACK] = -1
		elsif atom(opt[CALLBACK]) and not integer(opt[CALLBACK]) then
			opt[CALLBACK] = -1
		elsif integer(opt[CALLBACK]) and opt[CALLBACK] < 0 then
			opt[CALLBACK] = -1
		end if

		if sequence(opt[MAPNAME]) and length(opt[MAPNAME]) = 0 then
			opt[MAPNAME] = 0
		end if

		if atom(opt[MAPNAME]) then
			if sequence(opt[LONGNAME]) then
				opt[MAPNAME] = opt[LONGNAME]
			elsif sequence(opt[SHORTNAME]) then
				opt[MAPNAME] = opt[SHORTNAME]
			else
				opt[MAPNAME] = EXTRAS
			end if
		end if

		opts[i] = opt
	end for
	return opts
end function

--------------------------------
function standardize_help_options( sequence opts, integer auto_help_switches )
--------------------------------
	
	-- Insert the default 'help' options if one is not already being used.
	integer has_h = 0, has_help = 0, has_question = 0
	for i = 1 to length(opts) do
		if equal(opts[i][SHORTNAME], "h") then
			has_h = 1
		elsif equal(opts[i][SHORTNAME], "?") then
			has_question = 1
		end if
		
		if equal(opts[i][LONGNAME], "help") then
			has_help = 1
		end if
	end for
	
	if auto_help_switches then
		integer appended_opts = 0
		if not has_h and not has_help then
			opts = append(opts, {"h", "help", "Display the command options", {HELP}, -1})
			appended_opts = 1
			
		elsif not has_h then
			opts = append(opts, {"h", 0, "Display the command options", {HELP}, -1})
			appended_opts = 1
			
		elsif not has_help then
			opts = append(opts, {0, "help", "Display the command options", {HELP}, -1})
			appended_opts = 1
			
		end if
		
		if not has_question then			
			opts = append(opts, {"?", 0, "Display the command options", {HELP}, -1})
			appended_opts = 1
		end if

		if appended_opts then
			-- We have to standardize the above additions
			opts = standardize_opts(opts, 0)
		end if
	end if
	return opts
end function

-- Local routine to validate and reformat option records if they are not in the standard format.
--------------------------------
function standardize_opts(sequence opts, integer auto_help_switches)
--------------------------------
	
	opts = update_opts( opts )
	
	check_for_duplicates( opts )
	
	opts = standardize_help_options( opts, auto_help_switches )
	
	-- Patch a few either/or cases
	for i = 1 to length(opts) do
		if not find(HAS_PARAMETER, opts[i][OPTIONS]) then
			opts[i][OPTIONS] &= NO_PARAMETER
		end if
		
		if not find(MULTIPLE, opts[i][OPTIONS]) and not find(ONCE, opts[i][OPTIONS]) then
			opts[i][OPTIONS] &= ONCE
		end if
		
		if not find(HAS_CASE, opts[i][OPTIONS]) and not find(NO_CASE, opts[i][OPTIONS]) then
			opts[i][OPTIONS] &= NO_CASE
		end if
	end for
	
	return opts
end function

--------------------------------
function print_help( sequence opts, sequence cmds )
--------------------------------
	-- Calculate the size of the padding required to keep option text aligned.
	-- Prints help for each option and the extras.
	integer pad_size = 0
	integer this_size
	integer extras_mandatory = 0
	integer extras_opt = 0
	
	for i = 1 to length(opts) do
		if atom(opts[i][SHORTNAME]) and opts[i][SHORTNAME] = HEADER then
			continue
		end if

		if atom(opts[i][SHORTNAME]) and atom(opts[i][LONGNAME]) then
			extras_opt = i
			if find(MANDATORY, opts[i][OPTIONS]) then
				extras_mandatory = 1
			end if
			-- Ignore 'extras' record
			continue
		end if

		this_size = length(option_text(opts[i]))
		if pad_size < this_size then
			pad_size = this_size
		end if
	end for
	pad_size += 3 -- Allow for minimum gap between cmd and its description
	
	printf(1, "%s options:\n", {cmds[2]})

	for i = 1 to length(opts) do
		if atom(opts[i][1]) and opts[i][1] = HEADER then
			if i > 1 then
				printf(1, "\n")
			end if
			
			printf(1, "%s\n", { opts[i][2] })
			continue
		end if
		
		print_option_help( opts[i], pad_size )
	end for
	
	print_extras_help( opts, extras_mandatory, extras_opt )
	
	return pad_size
end function

--------------------------------
procedure print_extras_help( sequence opts, integer extras_mandatory, integer extras_opt )
--------------------------------
	-- Print help about the extras
	if extras_mandatory != 0 then
		if length(opts[extras_opt][DESCRIPTION]) > 0 then
			puts(1, "\n" & opts[extras_opt][DESCRIPTION])
			puts(1, '\n')
		else
			puts(1, "One or more additional arguments are also required\n")
		end if
	elsif extras_opt > 0 then
		if length(opts[extras_opt][DESCRIPTION]) > 0 then
			puts(1, "\n" & opts[extras_opt][DESCRIPTION])
			puts(1, '\n')
		else
			puts(1, "One or more additional arguments can be supplied.\n")
		end if
	end if
end procedure

--------------------------------
procedure local_help(sequence opts, object add_help_rid = -1, sequence cmds = command_line(), 
--------------------------------
		integer std = 0, object parse_options = {})
	
	sequence cmd
	integer is_mandatory
	integer extras_mandatory = 0
	integer extras_opt = 0
	integer auto_help = 1

	integer po = 1
	if atom(parse_options) then
		parse_options = {parse_options}
	end if

	while po <= length(parse_options) do
		switch parse_options[po] do
			case HELP_RID then
				if po < length(parse_options) then
					po += 1
					add_help_rid = parse_options[po]
				else
					error:crash("HELP_RID was given to cmd_parse with no procedure or text")
				end if
			
			case NO_HELP then
				auto_help = 0
		
			case else
			-- do nothing as we don't care about other options at this point.
				
		end switch
		po += 1
	end while
	
	if std = 0 then
		opts = standardize_opts(opts, auto_help)
	end if

	integer pad_size = print_help( opts, cmds )
	
	call_user_help( add_help_rid )
	
end procedure

--------------------------------
procedure call_user_help( object add_help_rid )
--------------------------------
	if not sequence(add_help_rid) then
		if not integer(add_help_rid) or add_help_rid >= 0 then
			puts(1, "\n")
			call_proc(add_help_rid, {})
			puts(1, "\n")
		end if
	else
		if length(add_help_rid) > 0 then
			puts(1, "\n")
			if types:t_display(add_help_rid) then
				add_help_rid = {add_help_rid}
			end if
			
			for i = 1 to length(add_help_rid) do
				puts(1, add_help_rid[i])
				if length(add_help_rid[i]) = 0 or add_help_rid[i][$] != '\n' then
					puts(1, '\n')
				end if
			end for

			puts(1, "\n")
		end if
	end if
end procedure

--------------------------------
function option_text( sequence opt )
--------------------------------
	-- an option as the help shows it, such as [-o file], [--output=file]
	integer has_param = find(HAS_PARAMETER, opt[OPTIONS])
	sequence param_name
	if has_param != 0 then
		if has_param < length(opt[OPTIONS]) then
			has_param += 1
			if sequence(opt[OPTIONS][has_param]) then
				param_name = opt[OPTIONS][has_param]
			else
				param_name = "x"
			end if
		else
			param_name = "x"
		end if
	end if
	integer is_mandatory = (find(MANDATORY, opt[OPTIONS]) != 0)
	sequence cmd = ""

	if sequence(opt[SHORTNAME]) then
		if not is_mandatory then
			cmd &= '['
		end if
		cmd &= '-' & opt[SHORTNAME]
		if has_param != 0 then
			cmd &= ' ' & param_name
		end if
		if not is_mandatory then
			cmd &= ']'
		end if
	end if

	if sequence(opt[LONGNAME]) then
		if length(cmd) > 0 then cmd &= ", " end if
		if not is_mandatory then
			cmd &= '['
		end if
		cmd &= "--" & opt[LONGNAME]
		if has_param != 0 then
			cmd &= '=' & param_name
		end if
		if not is_mandatory then
			cmd &= ']'
		end if
	end if
	return cmd
end function

--------------------------------
procedure print_option_help( sequence opt, integer pad_size )
--------------------------------
	if atom(opt[SHORTNAME]) and atom(opt[LONGNAME]) then
		-- Ignore 'extras' record
		return
	end if
	
	puts(1, "   " & stdseq:pad_tail(option_text(opt), pad_size) & opt[DESCRIPTION] & '\n')
end procedure

--****
-- ## Routines

--****
-- Built-in: function command_line()
--
-- Gives the words of the command that started the program.
--
-- Returns:
-- A sequence of texts:
--
-- 1. the interpreter, such as `C:\neuphoria\bin\neu.exe`. In a program made with `neuc`, the program
--    itself
-- 2. the program, as it was typed. In a program made with `neuc`, the program itself again
-- 3. and from there on, what the user typed after it
--
-- So the user's words start at the third, in both cases.
--
-- What is between double quotes is one word. Options for `neu` itself, before the name of the
-- program, are not in it: for these, see [`option_switches`].
--
-- Example:
-- ```text
-- -- neu myprog.neu letter.txt 12 "the end"
-- ? command_line()
-- -- {"C:\\neuphoria\\bin\\neu.exe", "myprog.neu", "letter.txt", "12", "the end"}
-- ```
--
-- See Also:
-- [`cmd_parse`], [`option_switches`], [`getenv`]

--****
-- Built-in: function option_switches()
--
-- Gives the options that `neu` itself got.
--
-- Returns:
-- A sequence of texts, with small letters as they were typed. In a program made with `neuc` it is
-- empty.
--
-- It can have more than was typed, such as the folders that `neu` looks in. With these options, a
-- program can start another one the same way.
--
-- Example:
-- ```text
-- -- neu -d TEST myprog.neu
-- ? option_switches()     -- such as {"-d", "TEST"}
-- ```
--
-- See Also:
-- [`command_line`], [Command line switches](../using/command-line.md)

--**
-- Shows the options of a program, as `-h` does.
--
-- Parameters:
-- - `opts`: the options, as for [`cmd_parse`]
-- - `add_help_rid`: more to show below them: a text, a sequence of lines, or a procedure without
--   parameters that writes it
-- - `cmds`: the words of the command. The second is the name that is shown
-- - `parse_options`: settings, as for [`cmd_parse`]. `NO_HELP` leaves out `-h`, `-?` and `--help`
--
-- The program goes on afterwards.
--
-- Example:
-- ```
-- show_help({
--     {"q", "quiet", "Show nothing on the screen", {}},
--     {"n", 0, "How many lines to show", {HAS_PARAMETER, "lines"}}
-- }, "Shows the weather of last week.", {"neu", "weather.neu"}, NO_HELP)
-- -- weather.neu options:
-- --    [-q], [--quiet]   Show nothing on the screen
-- --    [-n lines]        How many lines to show
-- --
-- -- Shows the weather of last week.
-- --
-- ```
--
-- See Also:
-- [`cmd_parse`]

--------------------------------
public procedure show_help(sequence opts, object add_help_rid=-1, sequence cmds = command_line(), object parse_options = {})
--------------------------------
    local_help(opts, add_help_rid, cmds, 0, parse_options)
end procedure

--------------------------------
function find_opt(sequence opts, sequence opt_style, object cmd_text)
--------------------------------
	sequence opt_name
	object opt_param
	integer param_found = 0
	integer reversed = 0

	if length(cmd_text) >= 2 then
		-- Strip off any enclosing quotes
		if cmd_text[1] = '\'' or cmd_text[1] = '"' then
			if cmd_text[$] = cmd_text[1] then
				cmd_text = cmd_text[2 .. $-1]
			end if
		end if
	end if

	if length(cmd_text) > 0 then
		if find(cmd_text[1], "!-") then
			reversed = 1
			cmd_text = cmd_text[2 .. $]
		end if
	end if

	if length(cmd_text) < 1 then
		return {-1, "Empty command text"}
	end if

	opt_name = repeat(' ', length(cmd_text))
	opt_param = 0
	for i = 1 to length(cmd_text) do
		if find(cmd_text[i], ":=") then
			opt_name = opt_name[1 .. i - 1]
			opt_param = cmd_text[i + 1 .. $]
			if length(opt_param) >= 2 then
				-- Strip off any enclosing quotes
				if opt_param[1] = '\'' or opt_param[1] = '"' then
					if opt_param[$] = opt_param[1] then
						opt_param = opt_param[2 .. $-1]
					end if
				end if
			end if

			if length(opt_param) > 0 then
				param_found = 1
			end if

			exit
		else
			opt_name[i] = cmd_text[i]
		end if
	end for

	if param_found then
		if find( text:lower(opt_param), {"1", "on", "yes", "y", "true", "ok", "+"}) then
			opt_param = 1
		elsif find( text:lower(opt_param), {"0", "off", "no", "n", "false", "-"}) then
			opt_param = 0
		end if
	end if

	for i = 1 to length(opts) do
		if find(NO_CASE,  opts[i][OPTIONS]) then
			if not equal( text:lower(opt_name), text:lower(opts[i][opt_style[1]])) then
				continue
			end if
		else
			if not equal(opt_name, opts[i][opt_style[1]]) then
				continue
			end if
		end if

		if find(HAS_PARAMETER,  opts[i][OPTIONS]) = 0 then
			if param_found then
				return {0, "Option should not have a parameter"}
			end if
		end if

		if param_found then
			return {i, opt_name, reversed, opt_param}
		else
			if find(HAS_PARAMETER, opts[i][OPTIONS]) = 0 then
				return {i, opt_name, reversed, 1 }
			end if

			return {i, opt_name, reversed}
		end if
	end for

	return {0, "Unrecognised"}
end function

--------------------------------
function get_help_options( sequence opts )
--------------------------------
	sequence help_opts = {}
	
	for i = 1 to length(opts) do
		if find(HELP, opts[i][OPTIONS]) then
			if sequence(opts[i][SHORTNAME]) then
				help_opts = append(help_opts, opts[i][SHORTNAME])
			end if
			
			if sequence(opts[i][LONGNAME]) then
				help_opts = append(help_opts, opts[i][LONGNAME])
			end if
			
			if find(NO_CASE, opts[i][OPTIONS]) then
				help_opts = text:lower(help_opts)
				for j = 1 to length(help_opts) do
					help_opts = append( help_opts, text:upper(help_opts[j]) )
				end for
			end if
		end if
	end for
	return help_opts
end function

--------------------------------
function parse_at_cmds( sequence cmd, sequence cmds, sequence opts, integer arg_idx, object add_help_rid,
						object parse_options, integer help_on_error, integer auto_help )
--------------------------------
	-- Called to parse out a command option that's an @file
	-- returns the new list of commands after expansion
	
	object at_cmds
	integer j

	if length(cmd) > 2 and cmd[2] = '@' then
		-- Read in the lines from the optional file.
		at_cmds = io:read_lines(cmd[3..$])
		if equal(at_cmds, -1) then
			-- File didn't exist but this is not an error, so just
			-- remove it from the commands.
			cmds = eu:remove(cmds, arg_idx)
			return cmds
		end if
	else
		-- Read in the lines from the file.
		at_cmds = io:read_lines(cmd[2..$])
		if equal(at_cmds, -1) then
			printf(2, "Cannot access '@' argument file '%s'\n", {cmd[2..$]})
			if help_on_error then
				local_help(opts, add_help_rid, cmds, 1, parse_options)
			elsif auto_help then
				printf(2,"Try '--help' for more information.\n",{})          
			end if
			local_abort(1)
		end if
	end if
	-- Parse the 'at' commands removing comment lines and empty lines,
	-- and stripping off any enclosing quotes from lines.
	j = 0
	while j < length(at_cmds) do
		j += 1
		at_cmds[j] = text:trim(at_cmds[j])
		if length(at_cmds[j]) = 0 then
			at_cmds = at_cmds[1 .. j-1] & at_cmds[j+1 ..$]
			j -= 1

		elsif at_cmds[j][1] = '#' then
			at_cmds = at_cmds[1 .. j-1] & at_cmds[j+1 ..$]
			j -= 1

		elsif at_cmds[j][1] = '"' and at_cmds[j][$] = '"' and length(at_cmds[j]) >= 2 then
			at_cmds[j] = at_cmds[j][2 .. $-1]

		elsif at_cmds[j][1] = '\'' and at_cmds[j][$] = '\'' and length(at_cmds[j]) >= 2 then
			sequence cmdex = stdseq:split(at_cmds[j][2 .. $-1],' ', 1) -- Empty words removed.

			at_cmds = replace(at_cmds, cmdex, j)
			j = j + length(cmdex) - 1

		end if
	end while

	-- Replace the '@' argument with the contents of the file.
	cmds = replace(cmds, at_cmds, arg_idx)
	return cmds
end function


--------------------------------
procedure check_mandatory( sequence opts, map parsed_opts, object add_help_rid, sequence cmds, object parse_options,
	integer help_on_error, integer auto_help )
--------------------------------
	-- Check options to make sure all the manadory options are covered
	for i = 1 to length(opts) do
		if find(MANDATORY, opts[i][OPTIONS]) then
			if atom(opts[i][SHORTNAME]) and atom(opts[i][LONGNAME]) then
				if length(map:get(parsed_opts, opts[i][MAPNAME])) = 0 then
					puts(1, "Additional arguments were expected.\n\n")
					if help_on_error then
						local_help(opts, add_help_rid, cmds, 1, parse_options)
					elsif auto_help then
						printf(2,"Try '--help' for more information.\n",{})          
					end if
					local_abort(1)
				end if
			else
				if not map:has(parsed_opts, opts[i][MAPNAME]) then
					printf(1, "option '%s' is mandatory but was not supplied.\n\n", {opts[i][MAPNAME]})
					if help_on_error then
						local_help(opts, add_help_rid, cmds, 1, parse_options)
					elsif auto_help then
						printf(2,"Try '--help' for more information.\n",{})          
					end if
					local_abort(1)
				end if
			end if
		end if
	end for
end procedure

--------------------------------
procedure parse_abort( sequence format_msg, sequence msg_data,
		sequence opts, object add_help_rid, sequence cmds, object parse_options, integer help_on_error, integer auto_help )
--------------------------------
-- something is wrong with the option
	printf(1, format_msg, msg_data)
	if help_on_error then
		local_help(opts, add_help_rid, cmds, 1, parse_options)
	elsif auto_help then
		printf(2,"Try '--help' for more information.\n",{})          
	end if
	local_abort(1)
end procedure

--------------------------------
function parse_commands( sequence cmds, sequence opts, map parsed_opts, sequence help_opts, 
		object add_help_rid, object parse_options, integer use_at, integer validation, 
		integer has_extra, sequence call_count, integer help_on_error, integer auto_help )
--------------------------------
	-- Parses the actual command line vs the options
	-- Returns a two element sequence:
	--  1: the list of command line options (may be altered due to @file expansion)
	--  2: the option call_count tally
	
	integer arg_idx = 2
	integer opts_done = 0
	sequence find_result
	sequence type_
	integer from_
	sequence cmd
    integer find_extra      = 0  -- Idx into the option definitions for the 'EXTRA' ones
    object extras_callback = -1 -- the function that handles extra values.
    object extra_wanted = 1 -- what it returned: 0 to leave the value out of the map

    -- Locate which, of any, of the option specs, relates to the 'EXTRA' values 
    for i = length(opts) to 1 by -1 do
        if atom(opts[i][SHORTNAME]) and atom(opts[i][LONGNAME]) then
            find_extra = i
            extras_callback = opts[find_extra][CALLBACK]
            exit
        end if
    end for
    
	while arg_idx < length(cmds) do
		arg_idx += 1

		cmd = cmds[arg_idx]
		if length(cmd) = 0 then
			continue
		end if

		if cmd[1] = '@' and use_at then
			cmds = parse_at_cmds( cmd, cmds, opts, arg_idx, add_help_rid, parse_options, help_on_error, auto_help )
			arg_idx -= 1
			continue
		end if

		if (opts_done or find(cmd[1], os:CMD_SWITCHES) = 0 or length(cmd) = 1) then
              
            if not integer(extras_callback) or extras_callback >= 0 then
       		    --                              OPT_IDX        OPT_CNT         OPT_VAL  OPT_REV
                call_count[find_extra] += 1
                extra_wanted = call_func(extras_callback, {{find_extra, call_count[find_extra], cmd,  0}})
            end if

            if extra_wanted then
                map:put(parsed_opts, EXTRAS, cmd, map:APPEND)
            end if
    		has_extra = 1
    		if validation = NO_VALIDATION_AFTER_FIRST_EXTRA then
    			for i = arg_idx + 1 to length(cmds) do
                    if not integer(extras_callback) or extras_callback >= 0 then
                        --                              OPT_IDX        OPT_CNT         OPT_VAL  OPT_REV
                        call_count[find_extra] += 1
                        extra_wanted = call_func(extras_callback, {{find_extra, call_count[find_extra], cmds[i],  0}})
                    end if
                    if extra_wanted then
                        map:put(parsed_opts, EXTRAS, cmds[i], map:APPEND)
                    end if
    			end for
    				
    			exit
    		else
    			continue
    		end if
		end if

		if equal(cmd, "--") then
			opts_done = 1
			continue
		end if

		if equal(cmd[1..2], "--") then	  -- found --opt-name
			type_ = {LONGNAME, "--"}
			from_ = 3
		elsif cmd[1] = '-' then -- found -opt
			type_ = {SHORTNAME, "-"}
			from_ = 2
		else  -- found /opt
			type_ = {SHORTNAME, "/"}
			from_ = 2
		end if

		if find(cmd[from_..$], help_opts) then
			local_help(opts, add_help_rid, cmds, 1, parse_options)
			ifdef UNITTEST then
				return 0
			end ifdef
			local_abort(0)  -- Do not execute program if HELP was requested.
		end if

		find_result = find_opt(opts, type_, cmd[from_..$])

		if find_result[1] < 0 then
			continue -- Couldn't use this command argument for anything.
		end if

		if find_result[1] = 0 then
			if validation = VALIDATE_ALL or
				(validation = NO_VALIDATION_AFTER_FIRST_EXTRA and has_extra = 0)
			then
				-- something is wrong with the option
				parse_abort( "option '%s': %s\n\n", {cmd, find_result[2]}, 
					opts, add_help_rid, cmds, parse_options, help_on_error, auto_help )
			end if

			continue
		end if

		sequence handle_result = handle_opt( find_result, arg_idx, opts, parsed_opts, cmds, add_help_rid,
			parse_options, call_count, validation, help_on_error, auto_help )
		arg_idx     = handle_result[1]
		call_count = handle_result[2]
	end while
	return { cmds, call_count }
end function

--------------------------------
function handle_opt( sequence find_result, integer arg_idx, sequence opts, map parsed_opts,
		sequence cmds, object add_help_rid, object parse_options, sequence call_count,
		integer validation, integer help_on_error, integer auto_help )
--------------------------------
	-- Called to deal with an option found on the command line
	-- Returns 2 element sequence:
	--  1: the new arg_idx
	--  2: the call_count tally
	
	integer map_add_operation = map:ADD
	sequence opt = opts[find_result[1]]
	object param
	
	if find(HAS_PARAMETER, opt[OPTIONS]) != 0 then
		map_add_operation = map:APPEND
		if length(find_result) < 4 then
			arg_idx += 1
			if arg_idx <= length(cmds) then
				param = cmds[arg_idx]
				if length(param) = 2 and find(param[1], "-/") then
					param = ""
				end if
			else
				param = ""
			end if

			if length(param) = 0 and (validation = VALIDATE_ALL or (
				validation = NO_VALIDATION_AFTER_FIRST_EXTRA))
			then
				parse_abort( "option '%s' must have a parameter\n\n", {find_result[2]}, 
					opts, add_help_rid, cmds, parse_options, help_on_error, auto_help )
			end if
		else
			param = find_result[4]
		end if
	else
		param = find_result[4]
	end if

	if not integer(opt[CALLBACK]) or opt[CALLBACK] >= 0 then
		integer pos = find_result[1]
		call_count[pos] += 1
		--                              OPT_IDX        OPT_CNT         OPT_VAL  OPT_REV
		if call_func(opt[CALLBACK], {{find_result[1], call_count[pos], param,  find_result[3]}}) = 0 then
			return { arg_idx, call_count }
		end if
	end if

	if find_result[3] = 1 then
		map:remove(parsed_opts, opt[MAPNAME])
	else
		if find(MULTIPLE, opt[OPTIONS]) = 0 then
			if map:has(parsed_opts, opt[MAPNAME]) and (validation = VALIDATE_ALL or
				(validation = NO_VALIDATION_AFTER_FIRST_EXTRA))
			then
				if find(HAS_PARAMETER, opt[OPTIONS]) or find(ONCE, opt[OPTIONS]) then
					parse_abort( "option '%s' must not occur more than once in the command line.\n\n", 
						{find_result[2]}, opts, add_help_rid, cmds, parse_options, help_on_error, auto_help )
				end if
			else
				map:put(parsed_opts, opt[MAPNAME], param)
			end if
		else
			map:put(parsed_opts, opt[MAPNAME], param, map_add_operation)
		end if
	end if

	if find(VERSIONING, opt[OPTIONS]) then
		integer ver_pos = find(VERSIONING, opt[OPTIONS]) + 1
		if length(opt[OPTIONS]) >= ver_pos then
			printf(1, "%s\n", { opt[OPTIONS][ver_pos] })
			abort(0)
		else
			error:crash("help options are incorrect,\n" &
				"VERSIONING was used with no version string supplied")
		end if
	end if
	return {arg_idx, call_count}
end function

--**
-- Finds the options and the other words in the command that started the program.
--
-- Parameters:
-- - `opts`: the options that the program knows: see below
-- - `parse_options`: one setting, or a sequence of them: see [Settings](#settings)
-- - `cmds`: the words. The first two are skipped, as in [`command_line`]
--
-- Returns:
-- A map with the options that were there. The key is the long name of the option, or the short one
-- if it has no long name.
--
-- | Option | Value in the map |
-- |---|---|
-- | without a parameter | 1 |
-- | without a parameter, `MULTIPLE` | how often it was there |
-- | with a parameter | its text |
-- | with a parameter, `MULTIPLE` | a sequence of texts |
--
-- The key `EXTRAS` has the other words, such as names of files. It is always there.
--
-- If something is wrong, the program shows what, and the help, and ends with the exit code 1.
-- `-h`, `-?` and `--help` show the help and end it with 0, unless the program has options with these
-- names.
--
-- Example:
-- ```
-- include std/map.e
--
-- constant OPTIONS = {
--     {"v", "verbose", "Tell more", {MULTIPLE}},
--     {"o", "output", "Write to this file", {HAS_PARAMETER, "file"}},
--     {"i", 0, "Also look in this folder", {HAS_PARAMETER, "folder", MULTIPLE}}
-- }
-- map args = cmd_parse(OPTIONS, {}, {"neu", "count.neu",
--     "-v", "-i", "old", "-v", "a.txt", "--output=sizes.txt", "-i", "new", "b.txt"})
-- ? map:get(args, "verbose")     -- 2
-- ? map:get(args, "output")      -- "sizes.txt"
-- ? map:get(args, "i")           -- {"old", "new"}
-- ? map:get(args, EXTRAS)        -- {"a.txt", "b.txt"}
-- ```
--
-- ### How to describe the options
--
-- Each option is a sequence:
--
-- 1. its short name, for after `-`, or 0
-- 2. its long name, for after `--`, or 0
-- 3. what it does, for the help
-- 4. what it can be: a sequence of the [constants above](#what-an-option-can-be), in any order. It can
--    be empty
-- 5. a function to call when the option is there, or -1. It can be left out
-- 6. the key in the map, if it is not to be the name. It can be left out
--
-- An option without names, `{0, 0, "The files to read", {MANDATORY}}`, is for the other words: its text
-- is shown below the options, `MANDATORY` asks for at least one word, and its function gets them one by
-- one.
--
-- `{HEADER, "Output"}` is not an option, but a line between them in the help.
--
-- ### What the user can type
--
-- | | |
-- |---|---|
-- | `-v` | an option by its short name. On Windows also `/v` |
-- | `--verbose` | an option by its long name |
-- | `-o name`, `-o=name`, `-o:name` | an option with a parameter. The same with `--output` |
-- | `-!v`, `--!verbose` | takes back the option, if it was there before |
-- | `--` | the words after it are not options, even if they begin with `-` |
-- | `-` | not an option, but one of the other words |
-- | `@name` | the lines of the file `name`, as if they had been typed here |
-- | `@@name` | the same, but it is no mistake if there is no such file |
--
-- `-vo` is not `-v -o`: a short name can have more than one letter.
--
-- A parameter of two letters that begins with `-`, such as `-5`, has to be written with `=`:
-- `--count=-5`.
--
-- After `=` or `:`, the words `1`, `on`, `yes`, `y`, `true`, `ok` and `+` become the number 1, and `0`,
-- `off`, `no`, `n`, `false` and `-` become 0. After a space they stay texts. If the program needs a text,
-- it has to look for both.
--
-- In a file for `@name`, each line is one word. Lines that begin with `#` are skipped. For a word that
-- begins with `#`, put the line between double quotes. A line between single quotes is taken apart at
-- the spaces, as in `'-o sizes.txt'`.
--
-- ### A function for an option
--
-- The function gets one sequence, with these places:
--
-- | Place | What is there |
-- |---|---|
-- | `OPT_IDX` | which option it is: its place in `opts` |
-- | `OPT_CNT` | how often this option was there so far |
-- | `OPT_VAL` | the value: the parameter, or 1 |
-- | `OPT_REV` | 1 if the user took the option back, as with `-!v` |
--
-- If it returns 0, the option is not put in the map.
--
-- ```
-- integer level = 0
-- function more(sequence option)
--     if option[OPT_REV] then
--         level = 0
--     else
--         level += 1
--     end if
--     return 1
-- end function
--
-- cmd_parse({{"l", 0, "Tell more", {MULTIPLE}, more}}, {}, {"neu", "count.neu", "-l", "-l"})
-- ? level     -- 2
-- ```
--
-- See Also:
-- [`command_line`], [`show_help`]

--------------------------------
public function cmd_parse(sequence opts, object parse_options = {}, sequence cmds = command_line())
--------------------------------
	sequence cmd
	sequence help_opts
	sequence call_count
	object add_help_rid = -1
	integer validation = VALIDATE_ALL
	integer has_extra = 0
	integer use_at = 1
	integer auto_help = 1
	integer help_on_error = 1

	integer po = 1
	if atom(parse_options) then
		parse_options = {parse_options}
	end if
	
	-- set flags based on the parse options
	while po <= length(parse_options) do
		switch parse_options[po] do
		
			case NO_HELP then                         auto_help = 0
			case VALIDATE_ALL then                    validation = VALIDATE_ALL
			case NO_VALIDATION then                   validation = NO_VALIDATION
			case NO_VALIDATION_AFTER_FIRST_EXTRA then validation = NO_VALIDATION_AFTER_FIRST_EXTRA
			case NO_AT_EXPANSION then                 use_at = 0
			case AT_EXPANSION then                    use_at = 1
			
			case HELP_RID then
				if po < length(parse_options) then
					po += 1
					add_help_rid = parse_options[po]
				else
					error:crash("HELP_RID was given to cmd_parse with no procedure or text")
				end if

			case NO_HELP_ON_ERROR then
				-- if this is not from show_
				help_on_error = 0

			case PAUSE_MSG then
				if po < length(parse_options) then
					po += 1
					pause_msg = parse_options[po]  -- Grab the user defined abort message text.
				else
					error:crash("PAUSE_MSG is missing any message text")
				end if
				
			case else
				error:crash(sprintf("Unrecognised cmdline PARSE OPTION - %d", parse_options[po]) )
				
		end switch
		po += 1
	end while

	opts = standardize_opts(opts, auto_help)
	call_count = repeat(0, length(opts))

	map:map parsed_opts = map:new()
	map:put(parsed_opts, EXTRAS, {})

	-- Find if there are any help options.
	help_opts = get_help_options( opts )
	
	object cmds_ok = parse_commands( cmds, opts, parsed_opts, help_opts, add_help_rid, parse_options, 
		use_at, validation, has_extra, call_count, help_on_error, auto_help )
	if atom( cmds_ok ) then
		return 0
	end if
	cmds       = cmds_ok[1]
	call_count = cmds_ok[2]
	
	-- Check that all mandatory options have been supplied. (may abort)
	check_mandatory( opts, parsed_opts, add_help_rid, cmds, parse_options, help_on_error, auto_help )
	
	return parsed_opts
end function


-- Between quotes a backslash is only special before a quote, for Windows programs and Unix
-- shells alike: there, and at the end, it has to be doubled.
function quote_argument(sequence arg)
	if not find(' ', arg) then
		return arg
	end if
	sequence quoted = "\""
	integer slashes = 0
	for i = 1 to length(arg) do
		if equal(arg[i], '\\') then
			slashes += 1
		else
			if equal(arg[i], '"') then
				quoted &= repeat('\\', slashes + 1)
			end if
			slashes = 0
		end if
		quoted = append(quoted, arg[i])
	end for
	return quoted & repeat('\\', slashes) & '"'
end function

--**
-- Makes one text of several words, for [`system`] or [`system_exec`].
--
-- Parameters:
-- - `cmds`: the words
--
-- Returns:
-- The words with spaces between them. A word with a space in it gets quotes.
--
-- It does nothing about characters with a meaning for the shell, such as `*`, `&` and `>`, and an
-- empty word is lost.
--
-- Example:
-- ```
-- puts(1, build_commandline({"copy", "my file.txt", "backup"}))
-- -- copy "my file.txt" backup
-- ```
--
-- See Also:
-- [`parse_commandline`], [`system`], [`system_exec`]

--------------------------------
public function build_commandline(sequence cmds)
--------------------------------
	for i = 1 to length(cmds) do
		if sequence(cmds[i]) then
			cmds[i] = quote_argument(cmds[i])
		end if
	end for
	return stdseq:flatten(cmds, " ")
end function

--**
-- Takes a command apart into words.
--
-- Parameters:
-- - `cmdline`: the command
--
-- Returns:
-- A sequence of texts. What is between quotes, single or double, is one word.
--
-- Example:
-- ```
-- ? parse_commandline("-v -f '%Y-%m-%d %H:%M'")     -- {"-v", "-f", "%Y-%m-%d %H:%M"}
-- ```
--
-- See Also:
-- [`build_commandline`], [`cmd_parse`]

--------------------------------
public function parse_commandline(sequence cmdline)
--------------------------------
	return keyvalues(cmdline, " ", ":=", "\"'`", " \t\r\n", 0)
end function

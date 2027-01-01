--****
-- # Printing values over several lines
--
-- Shows a value so that a person can see how it is built.
--
-- ```
-- pretty_print(1, {{"Ann", 31}, {"Bo", 28}})
-- -- {
-- --   {
-- --     "Ann",
-- --     31
-- --   },
-- --   {
-- --     "Bo",
-- --     28
-- --   }
-- -- }
-- ```
--
-- `?` shows values over several lines too, and needs no include. These routines are for when you
-- want another layout, or the text itself.
--
-- ## Options
--
-- Both routines take a sequence of options. What is missing at its end keeps its usual value, so
-- `{}` is all as usual, and `{2, 4}` only changes the first two. To change a later one, start from
-- `PRETTY_DEFAULT`:
--
-- ```
-- sequence options = PRETTY_DEFAULT
-- options[LINE_BREAKS] = 0
-- options[FP_FORMAT] = "%.2f"
-- puts(1, pretty_sprint({{1, 2.5}, {3, 1 / 3}}, options))
-- -- {{1,2.50},{3,0.33}}
-- ```
namespace pretty
include std/seqops.e

constant M_MAP = 115, MAP_PAIRS = 5

-- pretty print variables
integer pretty_end_col, pretty_chars, pretty_start_col, pretty_level, 
		pretty_file, pretty_ascii, pretty_indent, pretty_ascii_min,
		pretty_ascii_max, pretty_line_count, pretty_line_max, pretty_dots,
		pretty_line_breaks, pretty_printing
sequence pretty_fp_format, pretty_int_format, pretty_line

procedure pretty_out(object text)
-- Output text, keeping track of line length.
-- Buffering lines speeds up Windows console output.
	pretty_line &= text
	if equal(text, '\n') and pretty_printing then
		puts(pretty_file, pretty_line)
		pretty_line = ""
		pretty_line_count += 1
	end if
	if atom(text) then
		pretty_chars += 1
	else
		pretty_chars += length(text)
	end if
end procedure

procedure cut_line(integer n)
-- check for time to do line break
	if not pretty_line_breaks then	
		pretty_chars = 0
		return
	end if
	if pretty_chars + n > pretty_end_col then
		pretty_out('\n')
		pretty_chars = 0
	end if
end procedure

procedure indent()
-- indent the display of a sequence
	if pretty_line_breaks = 0 then	
		pretty_chars = 0
		return
	elsif pretty_line_breaks = -1 then
		
		cut_line( 0 )
		
	else
		if pretty_chars > 0 then
			pretty_out('\n')
			pretty_chars = 0
		end if
		pretty_out(seqops:to_string(repeat(' ', (pretty_start_col-1) + 
								pretty_level * pretty_indent)))	
	end if
	
end procedure

function esc_char(integer a)
-- show escaped characters
	switch a do
		case'\t' then
			return `\t`
			
		case'\n' then
			return `\n`
			
		case'\r' then
			return `\r`
			
		case'\\' then
			return `\\`
			
		case'"' then
			return `\"`
			
		case else
			return a
	end switch
end function

procedure print_map(object a)
-- print a map as {key => value, ...}
	integer multi_line = 0
	sequence entries = machine_func(M_MAP, {MAP_PAIRS, a})

	if length(entries) = 0 then
		pretty_out("{=>}")
		return
	end if
	cut_line(1)
	for i = 1 to length(entries) do
		if not atom(entries[i][1]) or not atom(entries[i][2]) then
			multi_line = 1
			exit
		end if
	end for
	pretty_out('{')
	pretty_level += 1
	for i = 1 to length(entries) do
		if multi_line then
			indent()
		end if
		rPrint(entries[i][1])
		pretty_out(" => ")
		rPrint(entries[i][2])
		if pretty_line_count >= pretty_line_max then
			if not pretty_dots then
				pretty_out(" ...")
			end if
			pretty_dots = 1
			return
		end if
		if i != length(entries) then
			pretty_out(',')
			cut_line(6)
		end if
	end for
	pretty_level -= 1
	if multi_line then
		indent()
	end if
	pretty_out('}')
end procedure

procedure rPrint(object a)
-- recursively print a Euphoria object  
	sequence sbuff
	integer multi_line, all_ascii
	
	if object(a) = 5 then
		pretty_out(sprintf("%v", {a})) -- the name of a routine

	elsif not atom(a) and not sequence(a) then
		print_map(a)

	elsif atom(a) then
		if integer(a) then
			sbuff = sprintf(pretty_int_format, a)
			if pretty_ascii then 
				if pretty_ascii >= 3 then 
					-- replace number with display character?
					if (a >= pretty_ascii_min and a <= pretty_ascii_max) then
						sbuff = '\'' & a & '\''  -- display char only
					
					elsif find(a, "\t\n\r\\") then
						sbuff = '\'' & esc_char(a) & '\''  -- display char only
					
					end if
				else -- pretty ascii 1 or 2
					 -- add display character to number?
					if (a >= pretty_ascii_min and a <= pretty_ascii_max) and pretty_ascii < 2 then
						sbuff &= '\'' & a & '\'' -- add to numeric display
					end if
				end if
			end if
		else    
			sbuff = sprintf(pretty_fp_format, a)
		end if
		pretty_out(sbuff)
	
	elsif pretty_ascii and seqops:is_string(a) then
		cut_line(1)
		pretty_out(seqops:quoted(a))

	else
		-- sequence 
		cut_line(1)
		multi_line = 0
		all_ascii = pretty_ascii > 1
		for i = 1 to length(a) do
			if sequence(a[i]) and length(a[i]) > 0 then
				multi_line = 1
				all_ascii = 0
				exit
			end if
			if not integer(a[i]) or
			   (a[i] < pretty_ascii_min and 
				(pretty_ascii < 2 or not find(a[i], "\t\r\n\\"))) or 
				a[i] > pretty_ascii_max then
				all_ascii = 0
			end if
		end for
		
		if all_ascii then
			pretty_out('\"')
		else
			pretty_out('{')
		end if
		pretty_level += 1
		for i = 1 to length(a) do
			if multi_line then
				indent()
			end if
			if all_ascii then
				pretty_out(esc_char(a[i]))
			else    
				rPrint(a[i])
			end if
			if pretty_line_count >= pretty_line_max then
				if not pretty_dots then
					pretty_out(" ...")
				end if
				pretty_dots = 1
				return
			end if
			if i != length(a) and not all_ascii then
				pretty_out(',')
				cut_line(6)
			end if
		end for
		pretty_level -= 1
		if multi_line then
			indent()
		end if
		if all_ascii then
			pretty_out('\"')
		else
			pretty_out('}')
		end if
	end if
end procedure

--** The usual options: `{1, 2, 1, 78, "%d", "%.10g", 32, 126, 1000000000, 1}`
public constant PRETTY_DEFAULT = {1, 2, 1, 78, "%d", "%.10g", 32, 126, 1000000000, 1}

--** The places of the options in the sequence
public enum
	DISPLAY_ASCII = 1, -- When to show numbers as characters. 0: never, not even in texts. 1: texts between quotes, and the character after each other number that has one, as in `65'A'`. 2: also a sequence of numbers that all have a character as a text. 3: as 2, and other numbers with a character as `'A'`
	INDENT,            -- How many spaces each level goes to the right: 2
	START_COLUMN,      -- The column where the value starts: 1
	WRAP,              -- The column after which a line is broken: 78. A line can be a little longer
	INT_FORMAT,        -- How to write whole numbers, as for [`printf`]: `"%d"`
	FP_FORMAT,         -- How to write other numbers: `"%.10g"`
	MIN_ASCII,         -- The first number that is shown as a character: 32
	MAX_ASCII,         -- The last number that is shown as a character: 126
	MAX_LINES,         -- How many lines to write at most: 1_000_000_000. Then comes `...`
	LINE_BREAKS        -- 1: a new line for each element with others in it. 0: all on one line. -1: a new line only where the last one is full

--****
-- ## Routines

procedure pretty( object x, sequence options )
	if length(options) < length( PRETTY_DEFAULT ) then
		options &= PRETTY_DEFAULT[length(options)+1..$]
	end if
	
	-- set options 
	pretty_ascii = options[DISPLAY_ASCII] 
	pretty_indent = options[INDENT]
	pretty_start_col = options[START_COLUMN]
	pretty_end_col = options[WRAP]
	pretty_int_format = options[INT_FORMAT]
	pretty_fp_format = options[FP_FORMAT]
	pretty_ascii_min = options[MIN_ASCII]
	pretty_ascii_max = options[MAX_ASCII]
	pretty_line_max = options[MAX_LINES]
	pretty_line_breaks = options[LINE_BREAKS]
	
	pretty_chars = pretty_start_col
	
	pretty_level = 0 
	pretty_line = ""
	pretty_line_count = 0
	pretty_dots = 0
	rPrint(x)
end procedure

--**
-- Writes a value to the screen or a file, over several lines.
--
-- Parameters:
-- - `fn`: where to write: 1 for the screen, or an open file
-- - `x`: the value
-- - `options`: see [Options](#options)
--
-- A sequence with other sequences in it gets a line for each element. A sequence of numbers only
-- stays on one line, as long as it fits.
--
-- It does not go to a new line at the end.
--
-- Example:
-- ```
-- pretty_print(1, {{1, 2, 3}, {4, 5, 6}})
-- -- {
-- --   {1,2,3},
-- --   {4,5,6}
-- -- }
-- ```
--
-- If there is something on the line already, give the column where the value starts, so that the
-- braces stand below each other:
--
-- ```
-- puts(1, "sizes = ")
-- pretty_print(1, {{1, 2}, {3, 4}}, {1, 4, 9})
-- -- sizes = {
-- --             {1,2},
-- --             {3,4}
-- --         }
-- ```
--
-- See Also:
-- [`pretty_sprint`], [`print`], [`display`]
public procedure pretty_print(integer fn, object x, sequence options = PRETTY_DEFAULT )
	pretty_printing = 1
	pretty_file = fn
	pretty( x, options )
	puts(pretty_file, pretty_line)
end procedure

--**
-- Gives the text that [`pretty_print`] would write.
--
-- Parameters:
-- - `x`: the value
-- - `options`: see [Options](#options)
--
-- Returns:
-- The text. There is no new line at its end.
--
-- Example:
-- ```
-- puts(1, pretty_sprint({1, 2.5, 1 / 3}))       -- {1,2.5,0.3333333333}
-- puts(1, pretty_sprint({65, 200}))             -- {65'A',200}
-- puts(1, pretty_sprint({65, 200}, {3}))        -- {'A',200}
-- puts(1, pretty_sprint({65, 200}, {0}))        -- {65,200}
-- ```
--
-- See Also:
-- [`pretty_print`], [`sprint`]

public function pretty_sprint(object x, sequence options = PRETTY_DEFAULT )
	pretty_printing = 0
	pretty( x, options )
	return pretty_line
end function

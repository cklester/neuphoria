

--****
-- # Coloring source code
--
-- This splits a line of Neuphoria into pieces that each have one color. Showing them is up to you. The
-- [trace screen](../guides/debugging.md#step-by-step-trace) uses it.
--
-- ```
-- include euphoria/syncolor.e
--
-- set_colors({{"NORMAL", 7}, {"COMMENT", 2}, {"KEYWORD", 11}})
-- for piece in SyntaxColor("return x -- done") do
--     ? piece
-- end for
-- -- {11,"return "}
-- -- {7,"x "}
-- -- {2,"-- done"}
-- ```
--
-- To know only what the words are, use [tokenize.e](euphoria-tokenize.md).

namespace syncolor

include std/text.e
include std/eumem.e

public include tokenize.e

integer NORMAL_COLOR,
		COMMENT_COLOR,
		KEYWORD_COLOR,
		BUILTIN_COLOR,
		STRING_COLOR

sequence BRACKET_COLOR

enum
	S_TOKENIZER,
	S_BRACKET_LEVEL,
	S_KEEP_NEWLINES


--****
-- ## Colors

--**
-- Chooses the colors.
--
-- Parameters:
-- - `pColorList`: a sequence of pairs, `{name, color}`. What is not in it stays as it is.
--
-- Comments:
-- A color can be any number: you get it back from [`SyntaxColor`]. The names are:
--
-- | Name | Is for |
-- | --- | --- |
-- | `"NORMAL"` | names, numbers and signs |
-- | `"COMMENT"` | comments |
-- | `"KEYWORD"` | words of the language, such as `while` |
-- | `"BUILTIN"` | built-in routines and types, such as `length` |
-- | `"STRING"` | texts and characters |
-- | `"BRACKET"` | brackets: a sequence of colors, the first for the outer ones |
--
-- Brackets that are deeper than the sequence is long get the color `"NORMAL"`.
--
-- See Also:
-- [`init_class`]
public procedure set_colors(sequence pColorList)
	sequence lColorName
	for i = 1 to length(pColorList) do
		lColorName = text:upper(pColorList[i][1])
		switch lColorName do
			case "NORMAL" then
				NORMAL_COLOR  = pColorList[i][2]
			case "COMMENT" then
				COMMENT_COLOR  = pColorList[i][2]
			case "KEYWORD" then
				KEYWORD_COLOR  = pColorList[i][2]
			case "BUILTIN" then
				BUILTIN_COLOR  = pColorList[i][2]
			case "STRING" then
				STRING_COLOR  = pColorList[i][2]
			case "BRACKET" then
				BRACKET_COLOR  = pColorList[i][2]
			case else
				printf(2, "syncolor.e: Unknown color name '%s', ignored.\n", {lColorName})
		end switch
	end for
end procedure

--**
-- Sets all colors back to those at the start, which are numbers such as `#FF0055`: red, green and blue.
public procedure init_class()
-- set default color scheme
	NORMAL_COLOR  = #330033
	COMMENT_COLOR = #FF0055
	KEYWORD_COLOR = #0000FF
	BUILTIN_COLOR = #FF00FF
	STRING_COLOR  = #00A033
	BRACKET_COLOR = {NORMAL_COLOR, #993333, #0000FF, #5500FF, #00FF00}

end procedure

constant DONT_CARE = -1  -- any color is ok - blanks, tabs

sequence line           -- the line being processed
sequence color_segments -- the value returned
sequence linebuf = "" -- a buffer for same color segments of a line
integer current_color, seg -- token of current segment of line

procedure seg_flush(integer new_color)
-- if the color must change,
-- add the current color segment to the sequence
-- and start a new segment
	if new_color != current_color then
		if current_color != DONT_CARE then
			color_segments = append(color_segments,
					{current_color, linebuf})
			linebuf = ""
		end if
		current_color = new_color
	end if
	linebuf &= line[seg][tokenize:TDATA]
end procedure

function default_state(atom token = 0)
	if not token then
		token = tokenize:new()
	end if
	return {
		token, -- S_TOKENIZER
		0,  -- S_BRACKET_LEVEL
		0  -- S_KEEP_NEWLINES
	}
end function

atom g_state = eumem:malloc()
eumem:ram_space[g_state] = default_state()


--**
-- Makes a state, which remembers how many brackets are open and what [`keep_newlines`] chose. You need one
-- only to color two files at the same time.
--
-- Returns:
-- An atom, to give to the other routines.
--
-- See Also:
-- [`reset`]
public function new()
	atom state = eumem:malloc()
	
	reset(state)
	
	return state
end function

--
-- the tokenizer of a state, as it was at the start
procedure tokenize_reset(atom token)
	if token then
		tokenize:reset(token)
	end if
end procedure

--**
-- Makes a state as it was at the start. Do this before you color another file.
--
-- Parameters:
-- - `state`: a state made with [`new`]. By default the shared one.
public procedure reset(atom state = g_state)
	atom token = eumem:ram_space[state][S_TOKENIZER]
	tokenize_reset(token)
	eumem:ram_space[state] = default_state(token)
end procedure

--**
-- Chooses if [`SyntaxColor`] gives the end of the line too. At the start it does not.
--
-- Parameters:
-- - `val`: 1 to have it, 0 to leave it out. The default is 1.
-- - `state`: a state made with [`new`]. By default the shared one.
public procedure keep_newlines(integer val = 1, atom state = g_state)
	eumem:ram_space[state][S_KEEP_NEWLINES] = val
end procedure


--****
-- ## Coloring

--**
-- Splits a line into pieces of one color.
--
-- Parameters:
-- - `pline`: the line.
-- - `state`: a state made with [`new`]. By default all calls share one.
-- - `multi`: what the line starts in the middle of: what [`last_multiline_token`] gave after the line before
--   it. The default is 0, for nothing.
-- - `multi_depth`: what [`last_multiline_depth`] gave after the line before it. The default is 1.
--
-- Returns:
-- A sequence of pairs, `{color, text}`. Blanks belong to the piece before them.
--
-- Comments:
-- A comment or a text can go on for several lines. So to color a file, go through it from the start, and
-- give each line what the line before it left open:
--
-- ```
-- include euphoria/syncolor.e
-- include std/io.e
--
-- integer multi = 0, depth = 1
-- for line in read_lines("hello.neu") do
--     sequence pieces = SyntaxColor(line, , multi, depth)
--     multi = last_multiline_token()
--     depth = last_multiline_depth()
-- end for
-- ```
--
-- See Also:
-- [`set_colors`], [`tokenize_string`]
public function SyntaxColor(sequence pline, atom state=g_state, multiline_token multi = 0, integer multi_depth = 1)
	integer class, last, i
	sequence word, c
	atom token = eumem:ram_space[state][S_TOKENIZER]

	tokenize:keep_builtins(,token)
	tokenize:keep_keywords(,token)
	tokenize:keep_whitespace(,token)
	tokenize:keep_newlines(,token)
	tokenize:keep_comments(,token)
	tokenize:string_numbers(,token)
	tokenize:return_literal_string(,token)
	tokenize:string_strip_quotes(0,token)

	line = tokenize:tokenize_string(pline, token, 0, multi, multi_depth)
	-- TODO error checking?
	line = line[1]
	current_color = DONT_CARE
	seg = 1
	color_segments = {}

	while 1 do
		if seg > length(line) then
			exit
		end if

		c = line[seg]
		class = c[tokenize:TTYPE]

		if class = tokenize:T_WHITE then
			linebuf &= c[tokenize:TDATA]-- continue with current color
		elsif class = tokenize:T_KEYWORD then
			seg_flush(KEYWORD_COLOR)

		elsif class = tokenize:T_BUILTIN then
			seg_flush(BUILTIN_COLOR)

		elsif class = tokenize:T_IDENTIFIER then
			seg_flush(NORMAL_COLOR)

		elsif class = tokenize:T_LPAREN or class = tokenize:T_RPAREN or
		class = tokenize:T_LBRACKET or class = tokenize:T_RBRACKET or
		class = tokenize:T_LBRACE or class = tokenize:T_RBRACE then
			if class = tokenize:T_LPAREN or class = tokenize:T_LBRACKET or
			class = tokenize:T_LBRACE then
				eumem:ram_space[state][S_BRACKET_LEVEL] += 1
			end if

			if eumem:ram_space[state][S_BRACKET_LEVEL] >= 1 and
			   eumem:ram_space[state][S_BRACKET_LEVEL] <= length(BRACKET_COLOR)
			then
				seg_flush(BRACKET_COLOR[eumem:ram_space[state][S_BRACKET_LEVEL]])
			else
				seg_flush(NORMAL_COLOR)
			end if

			if class = tokenize:T_RPAREN or class = tokenize:T_RBRACKET or
			class = tokenize:T_RBRACE then
				eumem:ram_space[state][S_BRACKET_LEVEL] -= 1
			end if

		elsif class = tokenize:T_NEWLINE then
			if eumem:ram_space[state][S_KEEP_NEWLINES] then
				-- continue with current color
				if equal(c[tokenize:TDATA],"") then
					linebuf &= '\n'
				else
					linebuf &= c[tokenize:TDATA]
				end if
			end if
			exit  -- end of line

		elsif class = tokenize:T_EOF then
			exit  -- end of line

		elsif class = tokenize:T_COMMENT then
			seg_flush(COMMENT_COLOR)

		elsif class = tokenize:T_STRING or class = tokenize:T_CHAR then
			seg_flush(STRING_COLOR)

		else
			seg_flush(NORMAL_COLOR)
		end if
		seg += 1
	end while

	-- add the final piece:
	if current_color = DONT_CARE then
		current_color = NORMAL_COLOR
	end if

	sequence ret = linebuf
	if not eumem:ram_space[state][S_KEEP_NEWLINES] and length(ret) and ret[$] = '\n' then
		ret = remove(ret, length(ret)) -- in the middle of a comment or a text
	end if
	linebuf = ""
	return append(color_segments, {current_color, ret})
end function

init_class()

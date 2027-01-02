


--****
-- # Taking source code apart
--
-- This splits Neuphoria source code into tokens: words, numbers, texts and signs.
--
-- ```
-- include euphoria/tokenize.e
--
-- sequence result = tokenize_string("count += 10 -- more")
-- for token in result[ET_TOKENS] do
--     ? {token_names[token[TTYPE]], token[TDATA]}
-- end for
-- -- {"T_IDENTIFIER","count"}
-- -- {"T_PLUSEQ","+="}
-- -- {"T_NUMBER",10}
-- ```
--
-- Comments, blanks and line ends are left out unless you ask for them: see [Choices](#choices). The code is not
-- checked, so you get tokens for a program with mistakes too.

namespace tokenize

include std/convert.e
public include std/io.e
include std/eumem.e

include keywords.e

constant 
	EOL = '\n',
	TRUE = 1,
	FALSE = 0


--****
-- ## What you get
--
-- `result[ET_TOKENS]` has the tokens. The others tell about an error:

public enum
	--** the tokens, a sequence
	ET_TOKENS,
	--** 0, or one of the [errors](#errors)
	ET_ERROR,
	--** the line of the error
	ET_ERR_LINE,
	--** the column of the error
	ET_ERR_COLUMN


--****
-- ## Kinds of tokens
--
-- `token[TTYPE]` is one of these:

public enum


	--** the end. It is not in the list of tokens
	T_EOF,
	--** not used
	T_NULL,
	--** a first line that starts with `#!`
	T_SHBANG,
	--** the end of a line
	T_NEWLINE,
	--** a comment
	T_COMMENT,
	--** a number
	T_NUMBER,
	--** a character between `'`
	T_CHAR,
	--** a text
	T_STRING,
	--** a name
	T_IDENTIFIER,
	--** a word of the language
	T_KEYWORD,
	--** the first of the signs of two characters
	T_DOUBLE_OPS,
	--** `+=`
	T_PLUSEQ = T_DOUBLE_OPS,
	--** `-=`
	T_MINUSEQ,
	--** `*=`
	T_MULTIPLYEQ,
	--** `/=`
	T_DIVIDEEQ,
	--** `%=`
	T_REMAINDEREQ,
	--** `<=`
	T_LTEQ,
	--** `>=`
	T_GTEQ,
	--** `!=`
	T_NOTEQ,
	--** `&=`
	T_CONCATEQ,
	--** the first of the signs of one character
	T_DELIMITER,
	--** `+`
	T_PLUS = T_DELIMITER,
	--** `-`
	T_MINUS,
	--** `*`
	T_MULTIPLY,
	--** `/`
	T_DIVIDE,
	--** `%`
	T_REMAINDER,
	--** `<`
	T_LT,
	--** `>`
	T_GT,
	--** `!`
	T_NOT,
	--** `&`
	T_CONCAT,
	--** the first of the signs that no `=` can follow
	T_SINGLE_OPS,
	--** `=`
	T_EQ = T_SINGLE_OPS,
	--** `(`
	T_LPAREN,
	--** `)`
	T_RPAREN,
	--** `{`
	T_LBRACE,
	--** `}`
	T_RBRACE,
	--** `[`
	T_LBRACKET,
	--** `]`
	T_RBRACKET,
	--** `?`
	T_QPRINT,
	--** `,`
	T_COMMA,
	--** `.`
	T_PERIOD,
	--** `:`
	T_COLON,
	--** `$`
	T_DOLLAR,
	--** `..`
	T_SLICE,
	--** blanks and tabs
	T_WHITE,
	--** the name of a built-in routine or type
	T_BUILTIN,
	--** a sign or letter that the language does not have
	T_TEXT,
	--** `=>`
	T_ARROW,
	--** `==`
	T_SAME,
	$


--****
-- ## Forms of tokens
--
-- `token[TFORM]` is one of these for a number, a text or a comment, and otherwise -1:

public enum
	--** a number such as `#FF` or `0xFF`
	TF_HEX = 1,
	--** a number without a point
	TF_INT,
	--** a number with a point or an exponent
	TF_ATOM,
	--** a text between `"`
	TF_STRING_SINGLE,
	--** a text between `"""`
	TF_STRING_TRIPLE,
	--** a text between backquotes
	TF_STRING_BACKTICK,
	--** a text such as `x"41 42"` or `b"1 10"`
	TF_STRING_HEX,
	--** a comment after `--`
	TF_COMMENT_SINGLE,
	--** a comment between `/*` and `*/`
	TF_COMMENT_MULTIPLE,
	--** a text with values, such as `$"{name}"`. All of it is one token
	TF_STRING_VALUES,
	$

-- this list of delimiters must match the order of the corresponding T_ codes above
constant Delimiters = "+-*/%<>!&" & "=(){}[]?,.:$" -- double & single ops

--****
-- ## A token
--
-- Each token is a sequence. `token[TTYPE]` tells what it is, and so on:

public enum


	--** the [kind](#kinds-of-tokens)
	TTYPE,
	--** the text or the value
	TDATA,
	--** the line, from 1
	TLNUM,
	--** the column, from 1
	TLPOS,
	--** the [form](#forms-of-tokens)
	TFORM,
	$

sequence Token = { T_EOF, "", 0, 0, 0 }

sequence source_text = ""
integer	 sti  = 0
integer	 LNum = 0
integer	 LPos = 0
integer	 Look = EOL

integer ERR		  = 0
integer ERR_LNUM  = 0
integer ERR_LPOS  = 0


--****
-- ## Errors
--
-- `result[ET_ERROR]` is one of these:

public enum


	--** no error
	ERR_NONE = 0,
	--** the file could not be read
	ERR_OPEN,
	--** no such sign can follow a `\`
	ERR_ESCAPE,
	--** the line ends after a `'`
	ERR_EOL_CHAR,
	--** the second `'` is missing
	ERR_CLOSE_CHAR,
	--** the second `"` is missing
	ERR_EOL_STRING,
	--** not used
	ERR_HEX,
	--** a point has no digit after it
	ERR_DECIMAL,
	--** something unknown
	ERR_UNKNOWN,
	--** not used
	ERR_EOF,
	--** a text such as `x"41` has no end
	ERR_EOF_STRING,
	--** a text such as `x"41"` has something that is not a digit
	ERR_HEX_STRING,
	$

-- use error_string(code) to retrieve these
constant ERROR_STRING = { 
	"Failed to open file",
	"Expected an escape character",
	"End of line reached without closing \' char",
	"Expected a closing \' char",
	"End of line reached without closing \" char",
	"Expected a hex value",
	"Expected a decimal value",
	"Unknown token type",
	"Expected EOF",
	"End of file reached without closing \" char",
	"Invalid hexadecimal or unicode string",
	$
}

integer report_and_stop_on_error = 0
procedure report_error(integer err)
	if report_and_stop_on_error then
		Look = io:EOF
		ERR = err
		ERR_LNUM = Token[TLNUM]
		ERR_LPOS = Token[TLPOS]
	end if
end procedure


--**
-- Gives the words for an error.
--
-- Parameters:
-- - `err`: one of the [errors](#errors).
--
-- Returns:
-- A text. It is empty if there is no such error.
public function error_string(integer err)
	if err >= ERR_OPEN and err <= length(ERROR_STRING) then
		return ERROR_STRING[err]
	else
		return ""
	end if
end function

function default_state()
	return {
		TRUE, --IGNORE_NEWLINES
		TRUE, --IGNORE_COMMENTS
		FALSE, --STRING_NUMBERS
		TRUE, --DELETE_WHITE
		FALSE, --ID_BUILTIN
		TRUE, --ID_KEYWORD
		FALSE, --LITERAL_STRING
		FALSE --STRING_KEEP_QUOTES
	}
end function

atom g_state = eumem:malloc()
eumem:ram_space[g_state] = default_state()


--****
-- ## States

--**
-- Makes a state, which remembers the choices. You need one only to split code in two ways in the same program.
--
-- Returns:
-- An atom, to give to the other routines.
public function new()
	atom state = eumem:malloc()
	
	reset(state)
	
	return state
end function


--**
-- Makes all choices as they were at the start.
--
-- Parameters:
-- - `state`: a state made with [`new`]. By default the shared one.
public procedure reset(atom state = g_state)
	eumem:ram_space[state] = default_state()
end procedure


enum
IGNORE_NEWLINES,
IGNORE_COMMENTS,
STRING_NUMBERS,
DELETE_WHITE,
ID_BUILTIN,
ID_KEYWORD,
LITERAL_STRING,
STRING_KEEP_QUOTES


--****
-- ## Choices
--
-- Each of these changes what you get from then on. `val` is 1 for yes, which is the default, or 0 for no.
-- `state` is a state made with [`new`], by default the one that all calls share.

--**
-- Gives the names of built-in routines as `T_BUILTIN`. At the start they are `T_IDENTIFIER`, like other names.
public procedure keep_builtins(integer val = 1, atom state = g_state)
	eumem:ram_space[state][ID_BUILTIN] = val
end procedure


--**
-- Gives the words of the language as `T_KEYWORD`. That is so from the start: with 0 they are
-- `T_IDENTIFIER`.
public procedure keep_keywords(integer val = 1, atom state = g_state)
	eumem:ram_space[state][ID_KEYWORD] = val
end procedure


--**
-- Gives the blanks and tabs too, as `T_WHITE`. At the start they are left out.
public procedure keep_whitespace(integer val = 1, atom state = g_state)
	eumem:ram_space[state][DELETE_WHITE] = not val
end procedure


--**
-- Gives the line ends too, as `T_NEWLINE`. At the start they are left out.
public procedure keep_newlines(integer val = 1, atom state = g_state)
	eumem:ram_space[state][IGNORE_NEWLINES] = not val
end procedure


--**
-- Gives the comments too, as `T_COMMENT`. At the start they are left out.
public procedure keep_comments(integer val = 1, atom state = g_state)
	eumem:ram_space[state][IGNORE_COMMENTS] = not val
end procedure


--**
-- Gives a text such as `x"41 42"` as it is in the code. At the start you get its value, here `"AB"`.
--
-- Comments:
-- Other texts always come as they are in the code, so with `\n` as two characters.
public procedure return_literal_string(integer val = 1, atom state = g_state)
	eumem:ram_space[state][LITERAL_STRING] = val
end procedure


--**
-- Leaves out the quotes around texts and characters. That is so from the start: with 0 you get them too.
public procedure string_strip_quotes(integer val = 1, atom state = g_state)
	eumem:ram_space[state][STRING_KEEP_QUOTES] = not val
end procedure


--**
-- Gives numbers as the text that is in the code. At the start you get their value.
--
-- Example:
-- ```
-- string_numbers()
-- sequence result = tokenize_string("#FF")
-- ? result[ET_TOKENS][1][TDATA]      -- "#FF"
-- ```
public procedure string_numbers(integer val = 1, atom state = g_state)
	eumem:ram_space[state][STRING_NUMBERS] = val
end procedure

---------------------------------------------------------------------------------
--
-- CHAR TYPE ROUTINES
--
---------------------------------------------------------------------------------

type White_Char(object c)
	return integer(c) and (c >= 0) and (c <= ' ')
end type

type Digit_Char(object c)
	return integer(c) and ((('0' <= c) and (c <= '9')) or (c = '_'))
end type

type uHex_Char(object c)
	return integer(c) and ('A' <= c) and (c <= 'F')
end type

type lHex_Char(object c)
	return integer(c) and ('a' <= c) and (c <= 'f')
end type

type Hex_Char(object c)
	return integer(c) and (Digit_Char(c) or uHex_Char(c) or lHex_Char(c))
end type

type uAlpha_Char(object c)
	return integer(c) and ('A' <= c) and (c <= 'Z')
end type

type lAlpha_Char(object c)
	return integer(c) and ('a' <= c) and (c <= 'z')
end type

type Alpha_Char(object c)
	return integer(c) and (uAlpha_Char(c) or lAlpha_Char(c))
end type

type Alphanum_Char(object c)
	return integer(c) and (Alpha_Char(c) or Digit_Char(c))
end type

type Identifier_Char(object c)
	return Alphanum_Char(c)
end type

procedure scan_char(atom state = g_state)
	state = state -- supress warning
	if Look = EOL then
		if sti < length(source_text) and source_text[sti+1] = '\r' then
			sti += 1
			source_text[sti] = EOL
		end if
		LNum += 1
		LPos = 0
		if length(Token[TDATA]) = 0 then
			Token[TLNUM] = LNum
			Token[TLPOS] = 1
		end if
	end if
	LPos += 1
	sti += 1
	if sti > length(source_text) then
		Look = io:EOF
	else
		Look = source_text[sti]
	end if
end procedure

function lookahead(integer dist = 1, atom state = g_state)
	state = state -- supress warning
	if sti + dist <= length(source_text) then
		return source_text[sti + dist]
	else
		return io:EOF
	end if
end function

-- returns TRUE if a newline was parsed
function scan_white(atom state = g_state)
	Token[TTYPE] = T_NEWLINE
	Token[TDATA] = ""

	while White_Char(Look) do
		scan_char(state)
		if Look = EOL then
			return TRUE
		end if
	end while

	return FALSE
end function

-- returns TRUE if a newline was parsed
function scankeep_white(atom state = g_state)
	Token[TTYPE] = T_WHITE
	Token[TDATA] = ""

	while White_Char(Look) do
		Token[TDATA] &= Look
		scan_char(state)
		if Look = EOL then
			exit
		end if
	end while

	if length(Token[TDATA]) then
		return TRUE
	end if
	return FALSE
end function

-- Block comments nest, as they do in the interpreter: each /* inside a
-- comment must be matched by its own */ (ticket 902). depth is the
-- nesting level already open when resuming a comment from a previous line.
function scan_multicomment(atom state = g_state, multiline_token multi = 0, integer depth = 1)
	Token[TTYPE] = T_COMMENT
	if not multi then
		-- Look is the '*' of the opening /*
		Token[TDATA] = "/*"
		scan_char(state)
	end if
	Token[TFORM] = TF_COMMENT_MULTIPLE

	while 1 do
		if (Look = io:EOF) then
			last_multi = TF_COMMENT_MULTIPLE
			last_multi_depth = depth
			return TRUE
		end if

		if (Look = '*') and lookahead(1) = '/' then
			Token[TDATA] &= "*/"

			scan_char(state) -- skip the */
			scan_char(state)
			depth -= 1
			if depth = 0 then
				exit
			end if

		elsif (Look = '/') and lookahead(1) = '*' then
			Token[TDATA] &= "/*"

			scan_char(state) -- skip the /*
			scan_char(state)
			depth += 1

		else
			Token[TDATA] &= Look
			scan_char(state)
		end if
	end while

	return TRUE
end function

-- what can follow a \ in a text
constant QFLAGS = "t\\r\'n\"0eExuUb"

procedure scan_escaped_char(atom state = g_state)
	integer f
	Token[TDATA] &= Look
	if (Look = '\\') then
		scan_char(state)
		Token[TDATA] &= Look
		f = find(Look,QFLAGS)
		if not f then
			report_error(ERR_ESCAPE)
		end if
	end if
	scan_char(state)
end procedure

function scan_qchar(atom state = g_state)
	if (Look != '\'') then return FALSE end if
	scan_char(state)
	Token[TTYPE] = T_CHAR
	Token[TDATA] = ""
	if (Look = EOL) then
		if eumem:ram_space[state][STRING_KEEP_QUOTES] then
			Token[TDATA] = "'" & Token[TDATA]
		end if
		report_error(ERR_EOL_CHAR)
		return TRUE
	end if
	scan_escaped_char(state)
	while Look != '\'' and Look != EOL and Look != EOF do
		Token[TDATA] &= Look
		scan_char( state )
	end while
	if (Look != '\'') then
		if eumem:ram_space[state][STRING_KEEP_QUOTES] then
			Token[TDATA] = "'" & Token[TDATA]
		end if
		report_error(ERR_CLOSE_CHAR)
		return TRUE
	end if
	scan_char(state)
	if eumem:ram_space[state][STRING_KEEP_QUOTES] then
		Token[TDATA] = "'" & Token[TDATA] & "'"
	end if
	return TRUE
end function

function lookahead_for( object needle, integer look_at =  1 )
	if atom( needle ) then
		needle = {needle}
	end if
	for i = 1 to length( needle ) do
		if lookahead( look_at ) != needle[i] then
			return FALSE
		end if
		look_at += 1
	end for
	return TRUE
end function


--****
-- ## Line by line

--**
-- True for 0 and for what [`last_multiline_token`] can give.
public type multiline_token( object mlt )
	if not atom( mlt ) then
		return 0
	end if
	if mlt = 0
	or mlt = TF_STRING_BACKTICK
	or mlt = TF_STRING_TRIPLE
	or mlt = TF_STRING_VALUES
	or mlt = TF_COMMENT_MULTIPLE then
		return 1
	end if
	return 0
end type

multiline_token last_multi = 0


--**
-- Tells if the last code ended in the middle of something that can have several lines.
--
-- Returns:
-- 0, or what it was: `TF_COMMENT_MULTIPLE`, `TF_STRING_BACKTICK`, `TF_STRING_TRIPLE` or `TF_STRING_VALUES`.
--
-- Comments:
-- For texts this only works after [`string_strip_quotes`]`(0)`, because without the quotes you could not see that
-- the end is missing.
--
-- Example:
-- ```
-- tokenize_string("x = 1 /* start")
-- ? last_multiline_token() = TF_COMMENT_MULTIPLE      -- 1
-- ```
--
-- See Also:
-- [`last_multiline_depth`]
public function last_multiline_token()
	return last_multi
end function

integer last_multi_depth = 0


--**
-- Tells how many comments were still open at the end of the last code. Comments between `/*` and `*/` can be in
-- each other.
--
-- Returns:
-- An integer: how many `*/` are missing.
public function last_multiline_depth()
	return last_multi_depth
end function

function raw_string( sequence delimiter, atom state, multiline_token multi = 0 )
	Token[TTYPE] = T_STRING
	Token[TDATA] = ""

	if equal( delimiter, "`" ) then
		Token[TFORM] = TF_STRING_BACKTICK
	else
		Token[TFORM] = TF_STRING_TRIPLE
	end if
	
	while lookahead(1) != io:EOF and not lookahead_for( delimiter ) with entry do
		scan_char(state)
		Token[TDATA] &= Look
		
	end while

	if Look != io:EOF then
		sti += length( delimiter )
		scan_char(state)
	end if

	if eumem:ram_space[state][STRING_KEEP_QUOTES] then
		if Look = io:EOF then
			if not multi then
				Token[TDATA] = delimiter & Token[TDATA]
			end if
			last_multi = Token[TFORM]
		else
			if multi then
				Token[TDATA] = Token[TDATA] & delimiter
			else
				Token[TDATA] = delimiter & Token[TDATA] & delimiter
			end if
		end if
	end if
	
	return TRUE
end function

-- $"{name} is {age}": all of it is one token. Between the braces can be other texts.
function values_string(atom state, multiline_token multi = 0)
	integer long = (multi != 0), depth = 0, closed = FALSE
	sequence quotes = `"`, text = ""
	Token[TTYPE] = T_STRING
	Token[TFORM] = TF_STRING_VALUES
	scan_char(state)
	if not multi then
		scan_char(state) -- over the $ and the "
		if Look = '"' and lookahead(1) = '"' then
			long = TRUE
			scan_char(state)
			scan_char(state)
		end if
	end if
	if long then
		quotes = `"""`
	end if

	while Look != io:EOF and (long or Look != EOL) do
		integer more = 0 -- how many characters go together with this one
		if depth = 0 then
			if Look = '"' and (not long or lookahead_for(`""`)) then
				for i = 1 to length(quotes) do
					scan_char(state)
				end for
				closed = TRUE
				exit
			elsif Look = '\\' then
				more = 1
			elsif Look = '{' then
				if lookahead(1) = '{' then
					more = 1
				else
					depth = 1
				end if
			end if
		elsif Look = '{' then
			depth += 1
		elsif Look = '}' then
			depth -= 1
		elsif find(Look, "\"'`") then
			-- a text in a value
			integer quote = Look
			while find(lookahead(more + 1), {quote, EOL, io:EOF}) = 0 do
				if lookahead(more + 1) = '\\' and quote != '`' then
					more += 1
				end if
				more += 1
			end while
			if lookahead(more + 1) = quote then
				more += 1
			end if
		end if
		for i = 0 to more do
			if Look != io:EOF then
				text &= Look
				scan_char(state)
			end if
		end for
	end while

	if not closed then
		if long then
			last_multi = TF_STRING_VALUES
		else
			report_error(ERR_EOL_STRING)
		end if
	end if
	if eumem:ram_space[state][STRING_KEEP_QUOTES] then
		if not multi then
			text = '$' & quotes & text
		end if
		if closed then
			text &= quotes
		end if
	end if
	Token[TDATA] = text
	return TRUE
end function

function scan_string(atom state = g_state)
	if Look = '$' and lookahead(1) = '"' then
		return values_string(state)
	end if
	if (Look = '`') then
		return raw_string( "`", state )
	end if
	if (Look != '"') then
		return FALSE 
	end if

	if sti + 3 < length(source_text) then
		if equal(source_text[sti .. sti + 2], "\"\"\"") then
			-- Got a raw string
			sti += 2
			return raw_string( `"""`, state )
		end if
	end if

	scan_char(state)
	Token[TTYPE] = T_STRING
	Token[TDATA] = ""
	Token[TFORM] = TF_STRING_SINGLE

	while (Look != '"') do
		if (Look = EOL or Look = EOF) then 
			if eumem:ram_space[state][STRING_KEEP_QUOTES] then
				Token[TDATA] = "\"" & Token[TDATA] -- & "\""
			end if
			report_error(ERR_EOL_STRING)
			return TRUE
		end if

		scan_escaped_char(state)

		if ERR then 
			if eumem:ram_space[state][STRING_KEEP_QUOTES] then
				Token[TDATA] = "\"" & Token[TDATA] & "\""
			end if
			return TRUE
		end if
	end while

	scan_char(state)

	if eumem:ram_space[state][STRING_KEEP_QUOTES] then
		Token[TDATA] = "\"" & Token[TDATA] & "\""
	end if
	return TRUE
end function

function hex_val(integer h)
	if h >= 'a' then
		return h - 'a' + 10
	elsif h >= 'A' then
		return h - 'A' + 10
	else
		return h - '0'
	end if
end function

-- what the letter after a 0 means: 0b101, 0t17, 0d99, 0xFF
constant BASE_LETTERS = "bBtTdDxX", BASES = {2, 2, 8, 8, 10, 10, 16, 16}

-- the value of digits, with any _ between them
function based_value(sequence digits, integer base)
	object v = 0
	for i = 1 to length(digits) do
		if digits[i] != '_' then
			v = v * base + hex_val(digits[i])
		end if
	end for
	return v
end function

function scan_number(atom state = g_state)
	integer start = sti, digits_start = sti, base = 10, form = TF_INT
	if Look = '#' and Hex_Char(lookahead(1)) then
		base = 16
		scan_char(state)
	elsif not Digit_Char(Look) then
		return FALSE
	elsif Look = '0' and find(lookahead(1), BASE_LETTERS) and Hex_Char(lookahead(2)) then
		base = BASES[find(lookahead(1), BASE_LETTERS)]
		scan_char(state)
		scan_char(state)
	end if

	if base != 10 or sti != start then
		digits_start = sti
		while Hex_Char(Look) do
			scan_char(state)
		end while
		if base = 16 then
			form = TF_HEX
		end if
	else
		while Digit_Char(Look) do
			scan_char(state)
		end while
		-- not in a slice, such as 1..3
		if Look = '.' and lookahead(1) != '.' then
			form = TF_ATOM
			scan_char(state)
			if not Digit_Char(Look) then
				report_error(ERR_DECIMAL)
			end if
			while Digit_Char(Look) do
				scan_char(state)
			end while
		end if
		if scan_exponent(state) then
			form = TF_ATOM
		end if
	end if

	Token[TTYPE] = T_NUMBER
	Token[TFORM] = form
	Token[TDATA] = source_text[start .. sti - 1]
	if not eumem:ram_space[state][STRING_NUMBERS] then
		if base = 10 and sti > start and digits_start = start then
			Token[TDATA] = decimal_value(Token[TDATA])
		else
			Token[TDATA] = based_value(source_text[digits_start .. sti - 1], base)
		end if
	end if
	return TRUE
end function

-- goes over an exponent, such as e-3, if there is one
function scan_exponent(atom state)
	integer sign = 0
	if Look != 'e' and Look != 'E' then
		return FALSE
	end if
	if find(lookahead(1), "+-") then
		sign = 1
	end if
	if not Digit_Char(lookahead(1 + sign)) then
		return FALSE
	end if
	for i = 1 to 1 + sign do
		scan_char(state)
	end for
	while Digit_Char(Look) do
		scan_char(state)
	end while
	return TRUE
end function

function decimal_value(sequence text)
	sequence plain = ""
	for i = 1 to length(text) do
		if text[i] != '_' then
			plain &= text[i]
		end if
	end for
	return convert:to_number(plain)
end function

-- b"1 10 11_0100": a number for each group
function binary_string(sequence textdata)
	sequence string_text = ""
	integer inside = FALSE
	for i = 1 to length(textdata) do
		integer ch = textdata[i]
		if ch = '0' or ch = '1' then
			if not inside then
				string_text &= 0
				inside = TRUE
			end if
			string_text[$] = string_text[$] * 2 + ch - '0'
		elsif find(ch, " \t\n\r") then
			inside = FALSE
		elsif ch != '_' then
			return 0
		end if
	end for
	return string_text
end function

function hex_string(sequence textdata, integer string_type)
	integer ch
	integer digit
	atom val
	integer nibble
	integer maxnibbles
	sequence string_text

	switch string_type do
		case 'x' then
			maxnibbles = 2
		case 'u' then
			maxnibbles = 4
		case 'U' then
			maxnibbles = 8
		case else
			printf(2, "tokenize.e: Unknown base code '%s', ignored.\n", {string_type})
	end switch

	string_text = ""
	nibble = 1
	val = -1
	for cpos = 1 to length(textdata) do
		ch = textdata[cpos]

		digit = find(ch, "0123456789ABCDEFabcdef _\t\n\r")
		if digit = 0 then
			return 0
		end if

		if digit < 23 then
			if digit > 16 then
				digit -= 6
			end if
			if nibble = 1 then
				val = digit - 1
			else
				val = val * 16 + digit - 1
				if nibble = maxnibbles then
					string_text &= val
					val = -1
					nibble = 0
				end if
			end if
			nibble += 1

		else
			if val >= 0 then
				-- Expecting 2nd hex digit but didn't get one, so assume we got everything.
				string_text &= val
				val = -1
			end if
			nibble = 1
		end if
	end for

	if val >= 0 then
		-- Expecting 2nd hex digit but didn't get one, so assume we got everything.
		string_text &= val
	end if

	return string_text
end function

integer INCLUDE_NEXT = FALSE

function scan_identifier(atom state = g_state)
	integer nextch
	integer startpos
	object textdata

	if not Alpha_Char(Look) and Look != '_' then
		return FALSE
	end if

	if find(Look, "xuUb") then
		nextch = lookahead( 1, state)
		if nextch = '"' then
			-- A special string token
			integer whichhex = Look
			textdata = ""
			scan_char(state)	-- Skip over starting quote
			scan_char(state) -- First char of string
			startpos = sti

			while not find(Look, {'"', io:EOF}) do
				scan_char(state)
			end while

			if Look = io:EOF then
				if eumem:ram_space[state][STRING_KEEP_QUOTES] then
					Token[TDATA] = whichhex &"\"" & Token[TDATA] & "\""
				end if
				-- No matching end-quote
				report_error(ERR_EOF_STRING)
				return TRUE
			end if

			textdata = source_text[startpos .. sti-1]
			if not eumem:ram_space[state][LITERAL_STRING] then
				if whichhex = 'b' then
					textdata = binary_string(textdata)
				else
					textdata = hex_string(textdata, whichhex)
				end if
			end if
			if atom(textdata) then
				-- Invalid hex string
				if eumem:ram_space[state][STRING_KEEP_QUOTES] then
					Token[TDATA] = whichhex &"\"" & Token[TDATA] & "\""
				end if
				report_error(ERR_HEX_STRING)
				return TRUE
			end if

			Token[TTYPE] = T_STRING
			Token[TDATA] = textdata
			Token[TFORM] = TF_STRING_HEX

			scan_char(state)	-- go to next char after end of string
			if eumem:ram_space[state][STRING_KEEP_QUOTES] then
				Token[TDATA] = whichhex &"\"" & Token[TDATA] & "\""
			end if

			return TRUE
		end if
	end if

	Token[TTYPE] = T_IDENTIFIER
	Token[TDATA] = ""

	while Identifier_Char(Look) do
		Token[TDATA] &= Look
		scan_char(state)
	end while

	if find(Token[TDATA],keywords) then
		if eumem:ram_space[state][ID_KEYWORD] then
			Token[TTYPE] = T_KEYWORD
		end if
		if equal(Token[TDATA],"include") then
			INCLUDE_NEXT = TRUE
		end if
	end if

	if find(Token[TDATA],builtins) and eumem:ram_space[state][ID_BUILTIN] then
		Token[TTYPE] = T_BUILTIN
	end if

	return TRUE
end function

function scan_include(atom state = g_state)
	if not INCLUDE_NEXT then
		return FALSE
	end if

	INCLUDE_NEXT = FALSE

	Token[TTYPE] = T_IDENTIFIER
	Token[TDATA] = ""

	if not scan_string(state) then
		-- scan until whitespace
		while not White_Char(Look) and Look != EOF do
			Token[TDATA] &= Look
			scan_char(state)
		end while
	end if

	return TRUE
end function

procedure next_token(atom state = g_state)
	Token[TLNUM] = LNum
	Token[TLPOS] = LPos
	Token[TFORM] = -1

	if Look = EOL and not eumem:ram_space[state][IGNORE_NEWLINES] then
		-- We have a left over EOL, process it
		Token[TDATA] = ""
		Token[TTYPE] = T_NEWLINE

		scan_char(state) -- advance past this newline

		return
	end if

	if not eumem:ram_space[state][DELETE_WHITE] and scankeep_white(state) then
		-- got whitespace token
		return
	end if

	-- scan_white returns TRUE if it hit a T_NEWLINE
	if scan_white(state) then
		if eumem:ram_space[state][IGNORE_NEWLINES] then next_token(state) end if
		return
	end if

	if scan_include(state) then
		return
	end if

	if Look = '$' and lookahead(1) = '"' then
		scan_string(state)
		return
	elsif Look = '=' and find(lookahead(1), "=>") then
		if lookahead(1) = '>' then
			Token[TTYPE] = T_ARROW
		else
			Token[TTYPE] = T_SAME
		end if
		Token[TDATA] = "" & Look & lookahead(1)
		scan_char(state)
		scan_char(state)
		return
	end if

	Token[TTYPE] = find(Look, Delimiters)

	if Token[TTYPE] then
		-- handle delimiters and special cases
		Token[TTYPE] += T_DELIMITER - 1
		Token[TDATA] = "" & Look

		scan_char(state)

		if (Look = '=') and (Token[TTYPE] < T_SINGLE_OPS) then
			-- double operators: += -= *= /= etc..
			Token[TTYPE] -= T_DELIMITER - T_DOUBLE_OPS
			Token[TDATA] &= Look

			scan_char(state)

		elsif (Token[TTYPE] = T_PERIOD) then
			-- check for .. or .number
			if (Look = '.') then
				-- scan for ..
				Token[TTYPE] = T_SLICE
				Token[TDATA] &= Look

				scan_char(state)
			elsif Look >= '0' and Look <= '9' then
				-- .5, but not .name
				integer start_char = sti - 1
				while Digit_Char(Look) do
					scan_char(state)
				end while
				scan_exponent(state)
				Token[TTYPE] = T_NUMBER
				Token[TFORM] = TF_ATOM
				Token[TDATA] = source_text[start_char..sti-1]
				if not eumem:ram_space[state][STRING_NUMBERS] then
					Token[TDATA] = decimal_value(Token[TDATA])
				end if
			end if

		elsif (Look = '-') and (Token[TTYPE] = T_MINUS) then
			-- check for comment
			Token[TTYPE] = T_COMMENT
			Token[TDATA] = "--"
			Token[TFORM] = TF_COMMENT_SINGLE

			scan_char(state)

			while (Look != EOL) do
				Token[TDATA] &= Look
				scan_char(state)
			end while

			if eumem:ram_space[state][IGNORE_COMMENTS] then
				next_token(state)
			end if

		elsif (Look = '*') and (Token[TTYPE] = T_DIVIDE) then
			-- check for multi-line comment
			scan_multicomment(state)
		end if

	elsif scan_identifier(state) then

	elsif scan_qchar(state) then

	elsif scan_string(state) then

	elsif scan_number(state) then

	elsif Look != io:EOF and not White_Char( Look ) then
		-- signs that the language does not have, and letters such as é
		Token[TDATA] = "" & Look
		scan_char(state)
		while Look > 126 do
			Token[TDATA] &= Look
			scan_char(state)
		end while
		Token[TTYPE] = T_TEXT
	else
		
		-- error or end of file
		Token[TTYPE] = T_EOF
		Token[TDATA] = Look

		if (Look != io:EOF) then
			report_error(ERR_UNKNOWN)
		end if
	end if
end procedure


--****
-- ## Splitting

--**
-- Splits source code into tokens.
--
-- Parameters:
-- - `code`: the source code.
-- - `state`: a state made with [`new`]. By default all calls share one.
-- - `stop_on_error`: 1 to stop at an error, 0 to go on. The default is 1.
-- - `multi`: what the code starts in the middle of: what [`last_multiline_token`] gave after the code before
--   it. The default is 0, for nothing.
-- - `multi_depth`: what [`last_multiline_depth`] gave after the code before it. The default is 1.
--
-- Returns:
-- `{tokens, error, line, column}`. See [What you get](#what-you-get).
--
-- Comments:
-- To go through a file line by line, as an editor does, give each call what the one before it left open.
--
-- Example:
-- ```
-- sequence result = tokenize_string("x = 'ab")
-- ? length(result[ET_TOKENS])              -- 2
-- ? error_string(result[ET_ERROR])         -- "Expected a closing ' char"
-- ```
--
-- See Also:
-- [`tokenize_file`]
public function tokenize_string(sequence code, atom state = g_state, integer stop_on_error = TRUE, multiline_token multi = 0, integer multi_depth = 1)
	sequence tokens
	report_and_stop_on_error = stop_on_error
	ERR = FALSE
	ERR_LNUM = 0
	ERR_LPOS = 0
	last_multi = 0
	last_multi_depth = 0
	
	INCLUDE_NEXT = FALSE

	tokens = {}

	source_text = code
	if not length( source_text ) or source_text[$] != EOL then
		source_text &= EOL
	end if
	source_text &= io:EOF
	LNum = 1
	LPos = 1
	sti = 1
	Look = source_text[sti]
	Token[TTYPE] = io:EOF
	Token[TDATA] = ""
	Token[TLNUM] = 1
	Token[TLPOS] = 1

	if multi then
		sti = 0
		switch multi do
			case TF_STRING_BACKTICK then
				raw_string( "`", state, multi )
				
			case TF_STRING_TRIPLE then
				raw_string( `"""`, state, multi )
			case TF_STRING_VALUES then
				values_string( state, multi )
			case TF_COMMENT_MULTIPLE then
				scan_char( state )
				if multi_depth < 1 then
					multi_depth = 1
				end if
				scan_multicomment( state, multi, multi_depth )
			case else
				-- error?
		end switch
		tokens &= { Token }
	elsif (Look = '#') and (lookahead(1) = '!') then
		sti += 1
		scan_char(state)
		if eumem:ram_space[state][DELETE_WHITE] then
			scan_white(state)
		end if
		Token[TTYPE] = T_SHBANG
		Token[TDATA] = "#!"
		while Look != EOL do
			Token[TDATA] &= Look
			scan_char(state)
		end while
		tokens &= { Token }
	end if

	next_token(state)
	if not stop_on_error or not ERR then
		while Token[TTYPE] != T_EOF do
			tokens &= { Token }
			next_token(state)
			if stop_on_error and ERR then
				exit
			end if
		end while
	end if

	return { tokens, ERR, ERR_LNUM, ERR_LPOS }
end function

--**
-- Splits the source code in a file into tokens.
--
-- Parameters:
-- - `fname`: the path of the file.
-- - `state`: a state made with [`new`]. By default all calls share one.
-- - `mode`: how to read the file, [`io:PLAIN_TEXT`] or [`io:TEXT_MODE`]. The default is [`io:PLAIN_TEXT`].
--
-- Returns:
-- What [`tokenize_string`] does. If the file cannot be read, the error is `ERR_OPEN`.
public function tokenize_file(sequence fname, atom state = g_state, integer mode = io:PLAIN_TEXT )
	object txt = io:read_file(fname, mode )
	if atom(txt) and txt = -1 then
		return {{}, ERR_OPEN, ERR_LNUM, ERR_LPOS}
	end if

	return tokenize_string(txt, state)
end function


--****
-- ## Showing tokens

--**
-- The names of the kinds of tokens: `token_names[T_NUMBER]` is `"T_NUMBER"`.
public constant token_names = {
	"T_EOF", "T_NULL", "T_SHBANG", "T_NEWLINE", "T_COMMENT", "T_NUMBER", "T_CHAR", "T_STRING",
	"T_IDENTIFIER", "T_KEYWORD", "T_PLUSEQ", "T_MINUSEQ", "T_MULTIPLYEQ", "T_DIVIDEEQ", "T_REMAINDEREQ", "T_LTEQ", 
	"T_GTEQ", "T_NOTEQ", "T_CONCATEQ", "T_PLUS", "T_MINUS", "T_MULTIPLY", "T_DIVIDE", "T_REMAINDER", "T_LT", "T_GT", 
	"T_NOT", "T_CONCAT", "T_EQ", "T_LPAREN", "T_RPAREN", "T_LBRACE", "T_RBRACE", "T_LBRACKET",
	"T_RBRACKET", "T_QPRINT", "T_COMMA", "T_PERIOD", "T_COLON", "T_DOLLAR", "T_SLICE", "T_WHITE", "T_BUILTIN",
	"T_TEXT", "T_ARROW", "T_SAME"
}

--**
-- The names of the forms of tokens: `token_forms[TF_HEX]` is `"TF_HEX"`.
public constant token_forms = {
	"TF_HEX", "TF_INT", "TF_ATOM", "TF_STRING_SINGLE", "TF_STRING_TRIPLE",
	"TF_STRING_BACKTICK", "TF_STRING_HEX", "TF_COMMENT_SINGLE", "TF_COMMENT_MULTIPLE", "TF_STRING_VALUES"
}


--**
-- Writes a list of tokens, one on each line.
--
-- Parameters:
-- - `fh`: the file to write to, such as 1 for the screen.
-- - `tokens`: the tokens: what [`tokenize_string`] gives at `ET_TOKENS`.
public procedure show_tokens(integer fh, sequence tokens)
	for i = 1 to length(tokens) do
		switch tokens[i][TTYPE] do
			case T_STRING then
				printf(fh, "T_STRING %20s : [[[%s]]]\n", { 
					token_forms[tokens[i][TFORM]], tokens[i][TDATA] 
				})

			case T_NUMBER then
				object v = tokens[i][TDATA]
				if integer(v) then
					v = sprintf("%d", { v })
				elsif atom(v) then
					v = sprintf("%f", { v })
				end if

				printf(fh, "T_NUMBER %20s : %s\n", { 
					token_forms[tokens[i][TFORM]], v
				})

			case T_NEWLINE then
				printf(fh, "T_NEWLINE                     : \\n\n", {})

			case else
				if tokens[i][TTYPE] < 1 or tokens[i][TTYPE] > length(token_names) then
					printf(fh, "UNKNOWN                       : %d\n", { tokens[i][TTYPE] })
				else
					printf(fh, "%-29s : %s\n", { 
						token_names[tokens[i][TTYPE]], tokens[i][TDATA]
					})
				end if
		end switch
	end for
end procedure

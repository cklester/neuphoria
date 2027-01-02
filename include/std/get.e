--****
-- # Reading values from text and files
--
-- Turns text such as `{1, "two", 3.5}` into the value that it describes.
--
-- ```
-- ? value("12.5")                     -- {0, 12.5}
-- ? value(`{1, "two", {3}}`)          -- {0, {1, "two", {3}}}
-- ? defaulted_value("no number", 7)   -- 7
-- ```
--
-- [`get`] does the same with a file. What [`print`] writes, `get` can read.
--
-- The text can have:
--
-- | | For example |
-- |---|---|
-- | numbers | `12`, `-3.5`, `1e6`, `1_000`, `#FF`, `0xFF`, `0b101` |
-- | characters | `'A'`, `'\n'` |
-- | texts | `"John"`, `` `C:\new` ``, and texts between `"""` |
-- | sequences | `{1, {2, 3}, "four"}` |
-- | comments | `-- up to the end of the line` |
--
-- It cannot have names, sums or maps. [`serialize`] can keep maps. For one number that a person
-- typed, [`to_number`] is better: it does not accept `36P`.
namespace stdget

include std/error.e
include std/io.e
include std/seqops.e

--****
-- ## How it went
--
-- The first element of what [`get`] and [`value`] return:

public constant
	GET_SUCCESS = 0, -- 0: there is a value
	GET_EOF = -1,    -- -1: the file or text ended before a value, or in the middle of a sequence
	GET_FAIL = 1,    -- 1: there is something else than a value, or sequences are more than 1024 deep in each other
	GET_NOTHING = -2 -- -2: there was only a comment

constant DIGITS = "0123456789",
		 HEX_DIGITS = DIGITS & "ABCDEFabcdef",
		 START_NUMERIC = DIGITS & "-+.#"

constant DIGITS_AND_LINE = DIGITS & "_"
constant BASES = {2, 2, 8, 8, 10, 10, 16, 16} -- of bBtTdDxX
constant TRUE = 1

type natural(integer x)
	return x >= 0
end type

type char(integer x)
	return x >= -1 and x <= #10FFFF
end type

natural input_file  -- file to be read from

object input_string -- string to be read from
natural string_next

char ch  -- the current character

procedure get_ch()
-- set ch to the next character in the input stream (either string or file)
	if sequence(input_string) then
		if string_next <= length(input_string) then
			ch = input_string[string_next]
			string_next += 1
		else
			ch = GET_EOF
		end if
	else
		ch = getc(input_file)
		-- Count characters read, as for string input, so that
		-- GET_LONG_ANSWER can report them for files as well.
		if ch != GET_EOF then
			string_next += 1
		end if
	end if
end procedure

constant white_space = " \t\n\r"
procedure skip_blanks()
-- skip white space
-- ch is "live" at entry and exit

	while find(ch, white_space) do
		get_ch()
	end while
end procedure

constant BAD_ESCAPE = -1 -- no character
constant ESCAPE_CHARS = "n'\"t\\r0e",
		 ESCAPED_CHARS = "\n'\"\t\\\r" & {0, 27}

function escape_char(char c)
-- return escape character
	natural i

	i = find(c, "xuU")
	if i then
		-- the number of the character, in 2, 4 or 8 hexadecimal digits
		atom number = 0
		for d = 1 to power(2, i) do
			get_ch()
			integer digit = find(ch, "0123456789ABCDEFabcdef")
			if digit = 0 then
				return BAD_ESCAPE
			end if
			if digit > 16 then
				digit -= 6
			end if
			number = number * 16 + digit - 1
		end for
		if number > #10FFFF then
			return BAD_ESCAPE
		end if
		return number
	end if
	i = find(c, ESCAPE_CHARS)
	if i = 0 then
		return BAD_ESCAPE
	else
		return ESCAPED_CHARS[i]
	end if
end function

function get_qchar()
-- get a single-quoted character
-- ch is "live" at exit
	char c

	get_ch()
	c = ch
	if ch = '\\' then
		get_ch()
		c = escape_char(ch)
		if c = BAD_ESCAPE then
			return {GET_FAIL, 0}
		end if
	elsif ch = '\'' then
		return {GET_FAIL, 0}
	end if
	get_ch()
	if ch != '\'' then
		return {GET_FAIL, 0}
	else
		get_ch()
		return {GET_SUCCESS, c}
	end if
end function

function get_heredoc( sequence terminator )
	sequence text = ""
	integer ends_at = 1 - length( terminator )
	while ends_at < 1 or not match( terminator, text, ends_at ) with entry do
		if ch = GET_EOF then
			return { GET_FAIL, 0 }
		end if
	entry
		get_ch()
		text &= ch
		ends_at += 1
	end while
	return { GET_SUCCESS, head( text, length( text ) - length( terminator ) ) }
end function

function get_string()
-- get a double-quoted character string
-- ch is "live" at exit
	sequence text

	text = ""
	while TRUE do
		get_ch()
		if ch = GET_EOF or ch = '\n' then
			return {GET_FAIL, 0}
		elsif ch = '"' then
			get_ch()
			if length( text ) = 0 and ch = '"' then
				if ch = '"' then
					return get_heredoc( `"""` )
				end if
			end if
			return {GET_SUCCESS, text}
		elsif ch = '\\' then
			get_ch()
			ch = escape_char(ch)
			if ch = BAD_ESCAPE then
				return {GET_FAIL, 0}
			end if
		end if
		text = text & ch
	end while
end function


type plus_or_minus(integer x)
	return x = -1 or x = +1
end type

constant GET_IGNORE = GET_NOTHING
function read_comment()
	if atom(input_string) then
		while ch!='\n' and ch!='\r' and ch!=-1 do
			get_ch()
		end while
		get_ch()
		if ch=-1 then
			return {GET_EOF, 0}
		else
			return {GET_IGNORE, 0}
		end if
	else
		for i=string_next to length(input_string) do
			ch=input_string[i]
			if ch='\n' or ch='\r' then
				string_next=i+1
				return {GET_IGNORE, 0}
			end if
		end for
		return {GET_EOF, 0}
	end if
end function

-- the lines in 1_000_000 are only there for the eye
function without_lines(sequence text)
	sequence result = ""
	for i = 1 to length(text) do
		if text[i] != '_' then
			result &= text[i]
		end if
	end for
	return result
end function

function get_number()
-- read a number or a comment
-- ch is "live" at entry and exit
	plus_or_minus sign
	natural ndigits
	integer hex_digit
	atom mantissa
	sequence number_string = { ch }

	sign = +1
	mantissa = 0
	ndigits = 0

	-- process sign
	if ch = '-' then
		sign = -1
		get_ch()
		number_string &= ch
		if ch='-' then
			return read_comment()
		end if
	elsif ch = '+' then
		get_ch()
		number_string &= ch
	end if

	-- #FF, or 0xFF, 0b101, 0t17 and 0d99
	integer base = 0
	if ch = '#' then
		base = 16
		get_ch()
	elsif ch = '0' then
		ndigits = 1
		get_ch()
		base = find(ch, "bBtTdDxX")
		if base then
			base = BASES[base]
			ndigits = 0
			get_ch()
		else
			number_string &= ch
		end if
	end if
	if base then
		while TRUE do
			hex_digit = find(ch, HEX_DIGITS)-1
			if hex_digit > 15 then
				hex_digit -= 6 -- a small letter
			end if
			if hex_digit >= 0 and hex_digit < base then
				ndigits += 1
				mantissa = mantissa * base + hex_digit
			elsif ch != '_' or ndigits = 0 then
				exit
			end if
			get_ch()
		end while
		if ndigits > 0 then
			return {GET_SUCCESS, sign * mantissa}
		end if
		return {GET_FAIL, 0}
	end if

	-- decimal integer or floating point
	while find(ch, DIGITS_AND_LINE) do
		ndigits += ch != '_'
		get_ch()
		number_string &= ch
	end while

	if ch = '.' then
		-- get fraction
		get_ch()
		number_string &= ch
		while find(ch, DIGITS_AND_LINE) do
			ndigits += ch != '_'
			get_ch()
			number_string &= ch
		end while
	end if

	if ndigits = 0 then
		return {GET_FAIL, 0}
	end if

	if ch = 'e' or ch = 'E' then
		
		-- get exponent sign
		get_ch()
		number_string &= ch
		if ch = '-' then
			get_ch()
			number_string &= ch
		elsif ch = '+' then
			get_ch()
			number_string &= ch
		end if
		
		-- get exponent magnitude
		if ch >= '0' and ch <= '9' then
			
			while find(ch, DIGITS_AND_LINE) do
				get_ch()
				number_string &= ch
			end while
		else
			return {GET_FAIL, 0} -- no exponent
		end if
	end if

	-- the last character is the one after the number
	return {GET_SUCCESS, seqops:plain_number( without_lines( number_string[1 .. $ - 1] ), '.' )}
end function

constant MAX_DEPTH = 1024 -- how deep sequences can be in each other: a task has a small stack
integer depth = 0

function Get()
-- read a Euphoria data object as a string of characters
-- and return {error_flag, value}
-- Note: ch is "live" at entry and exit of this routine
	sequence s, e
	integer e1

	-- init
	while find(ch, white_space) do
		get_ch()
	end while

	if ch = -1 then -- string is made of whitespace only
		return {GET_EOF, 0}
	end if

	while 1 do
		if find(ch, START_NUMERIC) then
			e = get_number()
			if e[1] != GET_IGNORE then -- either a number or something illegal was read, so exit: the other goto
				return e
			end if          -- else go read next item, starting at top of loop
			skip_blanks()
			if ch=-1 or ch='}' then -- '}' is expected only in the "{--\n}" case
				return {GET_NOTHING, 0} -- just a comment
			end if
		elsif ch = '{' then
			-- process a sequence
			if depth >= MAX_DEPTH then
				return {GET_FAIL, 0}
			end if
			s = {}
			get_ch()
			skip_blanks()
			if ch = '}' then -- empty sequence
				get_ch()
				return {GET_SUCCESS, s} -- empty sequence
			end if

			while TRUE do -- read: comment(s), element, comment(s), comma and so on till it terminates or errors out
				while 1 do -- read zero or more comments and an element
					depth += 1
					e = Get() -- read next element, using standard function
					depth -= 1
					e1 = e[1]
					if e1 = GET_SUCCESS then
						s = append(s, e[2])
						exit  -- element read and added to result
					elsif e1 != GET_IGNORE then
						return e
					-- else it was a comment, keep going
					elsif ch='}' then
						get_ch()
						return {GET_SUCCESS, s} -- empty sequence
					end if
				end while

				while 1 do -- now read zero or more post element comments
					skip_blanks()
					if ch = '}' then
						get_ch()
					return {GET_SUCCESS, s}
					elsif ch!='-' then
						exit
					else -- comment starts after item and before comma
						e = get_number() -- reads anything starting with '-'
						if e[1] != GET_IGNORE then  -- it wasn't a comment, this is illegal
							return {GET_FAIL, 0}
						end if
						-- read next comment or , or }
					end if
			end while
				if ch != ',' then
				return {GET_FAIL, 0}
				end if
			get_ch() -- skip comma
			end while

		elsif ch = '\"' then
			return get_string()
		elsif ch = '`' then
			return get_heredoc("`")
		elsif ch = '\'' then
			return get_qchar()
		else
			return {GET_FAIL, 0}

		end if

	end while

end function

integer leading_whitespace

function Get2()
-- read a Euphoria data object as a string of characters
-- and return {error_flag, value, total number of characters, leading whitespace}
-- Note: ch is "live" at entry and exit of this routine.
-- Uses the regular Get() to read sequence elements.
	sequence s, e
	integer e1
    natural offset

	-- init
	offset = string_next-1
	get_ch()
	while find(ch, white_space) do
		get_ch()
	end while

	if ch = -1 then -- string is made of whitespace only
		return {GET_EOF, 0, string_next-1-offset ,string_next-1}
	end if

	leading_whitespace = string_next-2-offset -- index of the last whitespace: string_next points past the first non whitespace

	while 1 do
		if find(ch, START_NUMERIC) then
			e = get_number()
			if e[1] != GET_IGNORE then -- either a number or something illegal was read, so exit: the other goto
				return e & {string_next-1-offset-(ch!=-1), leading_whitespace}
			end if          -- else go read next item, starting at top of loop
			-- After a comment, ch is either the line break that ended it
			-- (string input) or the first character of the next line (file
			-- input), so skip all white space rather than one character.
			skip_blanks()
			if ch=-1 then
				return {GET_NOTHING, 0, string_next-1-offset-(ch!=-1), leading_whitespace} -- empty sequence
			end if

		elsif ch = '{' then
			-- process a sequence
			s = {}
			get_ch()
			skip_blanks()
			if ch = '}' then -- empty sequence
				get_ch()
				return {GET_SUCCESS, s, string_next-1-offset-(ch!=-1), leading_whitespace} -- empty sequence
			end if

			while TRUE do -- read: comment(s), element, comment(s), comma and so on till it terminates or errors out
				while 1 do -- read zero or more comments and an element
					depth += 1
					e = Get() -- read next element, using standard function
					depth -= 1
					e1 = e[1]
					if e1 = GET_SUCCESS then
						s = append(s, e[2])
						exit  -- element read and added to result
					elsif e1 != GET_IGNORE then
						return e & {string_next-1-offset-(ch!=-1), leading_whitespace}
					-- else it was a comment, keep going
					elsif ch='}' then
						get_ch()
						return {GET_SUCCESS, s, string_next-1-offset-(ch!=-1),leading_whitespace} -- empty sequence
					end if
				end while

				while 1 do -- now read zero or more post element comments
					skip_blanks()
					if ch = '}' then
						get_ch()
					return {GET_SUCCESS, s, string_next-1-offset-(ch!=-1), leading_whitespace}
					elsif ch!='-' then
						exit
					else -- comment starts after item and before comma
						e = get_number() -- reads anything starting with '-'
						if e[1] != GET_IGNORE then  -- it was not a comment, this is illegal
							return {GET_FAIL, 0, string_next-1-offset-(ch!=-1),leading_whitespace}
						end if
						-- read next comment or , or }
					end if
			end while
				if ch != ',' then
				return {GET_FAIL, 0, string_next-1-offset-(ch!=-1), leading_whitespace}
				end if
			get_ch() -- skip comma
			end while

		elsif ch = '\"' then
			e = get_string()
			return e & {string_next-1-offset-(ch!=-1), leading_whitespace}
		elsif ch = '`' then
			e = get_heredoc("`")
			return e & {string_next-1-offset-(ch!=-1), leading_whitespace}
		elsif ch = '\'' then
			e = get_qchar()
			return e & {string_next-1-offset-(ch!=-1), leading_whitespace}
		else
			return {GET_FAIL, 0, string_next-1-offset-(ch!=-1), leading_whitespace}

		end if

	end while

end function

--****
-- ## Short and long answers
--
-- What [`get`] and [`value`] have to return:

public constant
	GET_SHORT_ANSWER = routine_id("Get"), -- `{status, value}`
	GET_LONG_ANSWER  = routine_id("Get2") -- `{status, value, characters read, blanks before the value}`

function get_value(object target, integer start_point, integer answer_type)
	if answer_type != GET_SHORT_ANSWER and answer_type != GET_LONG_ANSWER then
		error:crash("Invalid type of answer, please only use %s (the default) or %s.", {"GET_SHORT_ANSWER", "GET_LONG_ANSWER"})
	end if
	if atom(target) then -- get()
		input_file = target
		if start_point then
			if io:seek(target, io:where(target)+start_point) then
				error:crash("Initial seek() for get() failed!")
			end if
		end if
		string_next = 1
		input_string = 0
	else
		input_string = target
		string_next = start_point
	end if
	depth = 0
	if answer_type = GET_SHORT_ANSWER then
		get_ch()
	end if
	return call_func(answer_type, {})
end function

--****
-- ## Routines

--**
-- Reads one value from a file.
--
-- Parameters:
-- - `file`: an open file, or 0 for what the user types
-- - `offset`: how many bytes to skip first
-- - `answer`: `GET_SHORT_ANSWER`, or `GET_LONG_ANSWER` to know also how much was read
--
-- Returns:
-- `{status, value}`. The value only means something if the status is `GET_SUCCESS`.
--
-- A long answer is `{status, value, characters read, blanks before the value}`.
--
-- Each call goes on where the last one stopped. Between two values there must be a space or a new
-- line: write one after each [`print`].
--
-- Example:
-- ```
-- integer f = open("values.txt", "w")
-- print(f, {1, "two", 3.5})
-- puts(f, "\n")
-- print(f, 99)
-- close(f)
--
-- f = open("values.txt", "r")
-- ? get(f)      -- {0, {1, "two", 3.5}}
-- ? get(f)      -- {0, 99}
-- ? get(f)      -- {-1, 0}
-- close(f)
-- ```
--
-- See Also:
-- [`value`], [`print`], [`serialize`]

public function get(integer file, integer offset=0, integer answer=GET_SHORT_ANSWER)
-- Read the string representation of a Euphoria object
-- from a file. Convert to the value of the object.
-- Return {error_status, value}.
-- Embedded comments inside sequences are now supported.
	return get_value(file, offset, answer)
end function

--**
-- Reads one value from a text.
--
-- Parameters:
-- - `st`: the text
-- - `start_point`: where to start in it
-- - `answer`: `GET_SHORT_ANSWER`, or `GET_LONG_ANSWER` to know also how much was read
--
-- Returns:
-- `{status, value}`. The value only means something if the status is `GET_SUCCESS`.
--
-- A long answer is `{status, value, characters read, blanks before the value}`.
--
-- It stops after the value, and does not look at what follows. So `36P` gives 36, and `1_000`
-- gives 1.
--
-- Example:
-- ```
-- ? value("{0, 1, -99.9}")                  -- {0, {0, 1, -99.9}}
-- ? value("36P")                            -- {0, 36}
-- ? value("price")                          -- {1, 0}
-- ? value("")                               -- {-1, 0}
-- ? value("  12 x", 1, GET_LONG_ANSWER)     -- {0, 12, 4, 2}
-- ```
--
-- See Also:
-- [`defaulted_value`], [`get`], [`to_number`]

public function value(sequence st, integer start_point=1, integer answer=GET_SHORT_ANSWER)
-- Read the representation of a Euphoria object
-- from a sequence of characters. Convert to the value of the object.
-- Trailing whitespace or comments are not considered.
-- Return {error_status, value}.
-- Embedded comments inside sequence are now supported.
	return get_value(st, start_point, answer)
end function

--**
-- Reads one value from a text, and gives another value if that fails.
--
-- Parameters:
-- - `st`: the text. For a number, the result is `def`
-- - `def`: what to return if there is no value to read
-- - `start_point`: where to start in the text
--
-- Returns:
-- The value, or `def`.
--
-- Example:
-- ```
-- ? defaulted_value("10", 0)          -- 10
-- ? defaulted_value("abc", 39)        -- 39
-- ? defaulted_value(12, 42)           -- 42
-- ? defaulted_value("{1, 2}", 42)     -- {1, 2}
-- ```
--
-- See Also:
-- [`value`]

public function defaulted_value(object st, object def, integer start_point=1)
	if atom(st) then
		return def
	end if

	object result = get_value(st,start_point, GET_SHORT_ANSWER)

	if result[1] = GET_SUCCESS then
		return result[2]
	end if

	return def
end function

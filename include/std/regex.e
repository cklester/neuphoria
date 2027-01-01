--****
-- # Regular expressions
--
-- A regular expression is a pattern for text: "some digits, then a minus, then two letters". With it
-- you can find, take apart, and change texts.
--
-- ```
-- constant ORDER = regex:new(`([0-9]+)-([A-Z]{2})`)
-- ? regex:has_match(ORDER, "order 1234-AB, please")       -- 1
-- ? regex:matches(ORDER, "order 1234-AB, please")         -- {"1234-AB", "1234", "AB"}
-- ? regex:find_replace(ORDER, "order 1234-AB", `\2/\1`)   -- "order AB/1234"
-- ```
--
-- Write a pattern between backquotes, so that a `\` in it stays a `\`.
--
-- Many of these routines have names that others have too, such as `find` and `split`. Write `regex:`
-- before them.
--
-- Making a pattern takes time. Do it once, in a constant, and not in a loop.
--
-- To find a plain text, use [`match`](search.md#match). For patterns with only `*` and `?`, such as
-- names of files, see [`std/wildcard.e`].
--
-- ## What a pattern can have
--
-- | In the pattern | What it finds |
-- | --- | --- |
-- | `abc` | That text |
-- | `.` | Any character, except a new line |
-- | `[abc]`, `[a-z]` | One of these characters |
-- | `[^abc]` | One character that is not one of these |
-- | `\d`, `\w`, `\s` | A digit; a letter, digit or `_`; a space, tab or new line |
-- | `\D`, `\W`, `\S` | One character that is not one of those |
-- | `x*`, `x+`, `x?` | `x` any number of times; at least once; once or not at all |
-- | `x{3}`, `x{2,5}` | `x` 3 times; 2 to 5 times |
-- | `x*?`, `x+?` | The same, but as few as it can |
-- | `a\|b` | `a` or `b` |
-- | `(...)` | A group: its text is also in the result |
-- | `(?:...)` | A group that is not in the result |
-- | `^`, `$` | The start and the end of the text |
-- | `\b` | The start or the end of a word |
-- | `\.`, `\(`, `\\` | The character itself, as it has a meaning without the `\` |
--
-- Letters and digits are those of every language: `\d` also finds the digits of other scripts, and
-- `[0-9]` only ours.
--
-- This is the PCRE library. It can do much more: see
-- [the description of its patterns](https://www.pcre.org/original/doc/html/pcrepattern.html).

namespace regex
include std/types.e
include std/seqops.e
include std/flags.e as flags
include std/machine.e
include std/math.e
include std/search.e
include std/text.e

enum 
	M_PCRE_COMPILE          = 68,
	M_PCRE_EXEC             = 70,
	M_PCRE_REPLACE          = 71,
	M_PCRE_ERROR_MESSAGE    = 95,
	M_PCRE_GET_OVECTOR_SIZE = 97,
	$

--****
-- ## Options
--
-- Most routines have a parameter `options`. Give one of these, or a sequence with more of them:
-- `{CASELESS, DOTALL}`.
--
-- Most are for [`new`]. `NOTBOL`, `NOTEOL`, `NOTEMPTY`, `PARTIAL` and `STRING_OFFSETS` are for the
-- other routines, and `ANCHORED` and the `NEWLINE_` ones are for both.
--
-- ```
-- constant YES = regex:new("^yes$", {CASELESS, MULTILINE})
-- ? regex:has_match(YES, "no\nYes\nno")      -- 1
-- ```

public constant
	DEFAULT            = #00000000,  -- no options
	CASELESS           = #00000001,  -- capitals and small letters are the same
	MULTILINE          = #00000002,  -- `^` and `$` also fit at the start and end of each line
	DOTALL             = #00000004,  -- `.` also fits a new line
	EXTENDED           = #00000008,  -- skips spaces, and what follows a `#`, so that a pattern can have comments
	ANCHORED           = #00000010,  -- has to fit at the position where it begins
	DOLLAR_ENDONLY     = #00000020,  -- `$` does not fit before a new line at the end of the text
	EXTRA              = #00000040,  -- a `\` before a letter without a meaning is an error
	NOTBOL             = #00000080,  -- `^` does not fit at the start of the text
	NOTEOL             = #00000100,  -- `$` does not fit at the end of the text
	UNGREEDY           = #00000200,  -- `*` and `+` take as few as they can, and `*?` and `+?` as many
	NOTEMPTY           = #00000400,  -- an empty text does not count
	UTF8               = #00000800,  -- has no effect
	NO_AUTO_CAPTURE    = #00001000,  -- only groups with a name, `(?<name>...)`, are in the result
	NO_UTF8_CHECK      = #00002000,  -- has no effect
	AUTO_CALLOUT       = #00004000,  -- has no effect
	PARTIAL            = #00008000,  -- gives `ERROR_PARTIAL` if the text ends before the pattern does
	DFA_SHORTEST       = #00010000,  -- not used
	DFA_RESTART        = #00020000,  -- not used
	FIRSTLINE          = #00040000,  -- has to begin in the first line
	DUPNAMES           = #00080000,  -- two groups can have the same name
	NEWLINE_CR         = #00100000,  -- a line ends with a carriage return
	NEWLINE_LF         = #00200000,  -- a line ends with a new line
	NEWLINE_CRLF       = #00300000,  -- a line ends with both
	NEWLINE_ANY        = #00400000,  -- a line ends with any of these, or one of Unicode
	NEWLINE_ANYCRLF    = #00500000,  -- a line ends with any of the first three
	BSR_ANYCRLF        = #00800000,  -- `\R` fits only those three
	BSR_UNICODE        = #01000000,  -- `\R` fits every end of a line in Unicode
	STRING_OFFSETS     = #0C000000   -- for [`matches`] and [`all_matches`]: gives the positions too

constant option_names = {
	{ DEFAULT,         "DEFAULT"         },
	{ CASELESS,        "CASELESS"        },
	{ MULTILINE,       "MULTILINE"       },
	{ DOTALL,          "DOTALL"          },
	{ EXTENDED,        "EXTENDED"        },
	{ ANCHORED,        "ANCHORED"        },
	{ DOLLAR_ENDONLY,  "DOLLAR_ENDONLY"  },
	{ EXTRA,           "EXTRA"           },
	{ NOTBOL,          "NOTBOL"          },
	{ NOTEOL,          "NOTEOL"          },
	{ UNGREEDY,        "UNGREEDY"        },
	{ NOTEMPTY,        "NOTEMPTY"        },
	{ UTF8,            "UTF8"            },
	{ NO_AUTO_CAPTURE, "NO_AUTO_CAPTURE" },
	{ NO_UTF8_CHECK,   "NO_UTF8_CHECK"   },
	{ AUTO_CALLOUT,    "AUTO_CALLOUT"    },
	{ PARTIAL,         "PARTIAL"         },
	{ DFA_SHORTEST,    "DFA_SHORTEST"    },
	{ DFA_RESTART,     "DFA_RESTART"     },
	{ FIRSTLINE,       "FIRSTLINE"       },
	{ DUPNAMES,        "DUPNAMES"        },
	{ NEWLINE_CR,      "NEWLINE_CR"      },
	{ NEWLINE_LF,      "NEWLINE_LF"      },
	{ NEWLINE_CRLF,    "NEWLINE_CRLF"    },
	{ NEWLINE_ANY,     "NEWLINE_ANY"     },
	{ NEWLINE_ANYCRLF, "NEWLINE_ANYCRLF" },
	{ BSR_ANYCRLF,     "BSR_ANYCRLF"     },
	{ BSR_UNICODE,     "BSR_UNICODE"     },
	{ STRING_OFFSETS,  "STRING_OFFSETS"  }
}

--****
-- ## Errors
--
-- [`find`](#find) gives one of these numbers if it finds nothing. [`error_to_string`] gives the
-- name. Only those with a meaning in the table matter to a program.

public constant
	ERROR_NOMATCH        = (-1),  -- nothing fits
	ERROR_NULL           = (-2),  -- not a pattern that [`new`] has made
	ERROR_BADOPTION      = (-3),  -- an option that is not for this routine
	ERROR_BADMAGIC       = (-4),
	ERROR_UNKNOWN_OPCODE = (-5),
	ERROR_UNKNOWN_NODE   = (-5),
	ERROR_NOMEMORY       = (-6),  -- there is not enough memory
	ERROR_NOSUBSTRING    = (-7),
	ERROR_MATCHLIMIT     = (-8),  -- gave up, as there are too many ways to try
	ERROR_CALLOUT        = (-9),
	ERROR_BADUTF8        = (-10),
	ERROR_BADUTF8_OFFSET = (-11),
	ERROR_PARTIAL        = (-12),  -- see `PARTIAL`
	ERROR_BADPARTIAL     = (-13),
	ERROR_INTERNAL       = (-14),
	ERROR_BADCOUNT       = (-15),
	ERROR_DFA_UITEM      = (-16),
	ERROR_DFA_UCOND      = (-17),
	ERROR_DFA_UMLIMIT    = (-18),
	ERROR_DFA_WSSIZE     = (-19),
	ERROR_DFA_RECURSE    = (-20),
	ERROR_RECURSIONLIMIT = (-21),  -- gave up, as the pattern goes too deep
	ERROR_NULLWSLIMIT    = (-22),
	ERROR_BADNEWLINE     = (-23),
	ERROR_BADOFFSET      = (-24),  -- `from` is not a position in the text
	ERROR_SHORTUTF8      = (-25),
	ERROR_SHORTUTF16     = (-25),
	ERROR_RECURSELOOP    = (-26),
	ERROR_JIT_STACKLIMIT = (-27),
	ERROR_BADMODE        = (-28),
	ERROR_BADENDIANNESS  = (-29),
	ERROR_DFA_BADRESTART = (-30),
	ERROR_JIT_BADOPTION  = (-31),
	ERROR_BADLENGTH      = (-32),
	ERROR_UNSET          = (-33),
	$

--**
-- All errors with their names: `{{number, name}, ...}`

public constant error_names = {
	{ERROR_NOMATCH,        "ERROR_NOMATCH"             },
	{ERROR_NULL,           "ERROR_NULL"                },
	{ERROR_BADOPTION,      "ERROR_BADOPTION"           },
	{ERROR_BADMAGIC,       "ERROR_BADMAGIC"            },
	{ERROR_UNKNOWN_OPCODE, "ERROR_UNKNOWN_OPCODE/NODE" },
	{ERROR_UNKNOWN_NODE,   "ERROR_UNKNOWN_OPCODE/NODE" },
	{ERROR_NOMEMORY,       "ERROR_NOMEMORY"            },
	{ERROR_NOSUBSTRING,    "ERROR_NOSUBSTRING"         },
	{ERROR_MATCHLIMIT,     "ERROR_MATCHLIMIT"          },
	{ERROR_CALLOUT,        "ERROR_CALLOUT"             },
	{ERROR_BADUTF8,        "ERROR_BADUTF8"             },
	{ERROR_BADUTF8_OFFSET, "ERROR_BADUTF8_OFFSET"      },
	{ERROR_PARTIAL,        "ERROR_PARTIAL"             },
	{ERROR_BADPARTIAL,     "ERROR_BADPARTIAL"          },
	{ERROR_INTERNAL,       "ERROR_INTERNAL"            },
	{ERROR_BADCOUNT,       "ERROR_BADCOUNT"            },
	{ERROR_DFA_UITEM,      "ERROR_DFA_UITEM"           },
	{ERROR_DFA_UCOND,      "ERROR_DFA_UCOND"           },
	{ERROR_DFA_UMLIMIT,    "ERROR_DFA_UMLIMIT"         },
	{ERROR_DFA_WSSIZE,     "ERROR_DFA_WSSIZE"          },
	{ERROR_DFA_RECURSE,    "ERROR_DFA_RECURSE"         },
	{ERROR_RECURSIONLIMIT, "ERROR_RECURSIONLIMIT"      },
	{ERROR_NULLWSLIMIT,    "ERROR_NULLWSLIMIT"         },
	{ERROR_BADNEWLINE,     "ERROR_BADNEWLINE"          },
    {ERROR_BADOFFSET,      "ERROR_BADOFFSET"},
    {ERROR_SHORTUTF8,      "ERROR_SHORTUTF"},
    {ERROR_RECURSELOOP,    "ERROR_RECURSELOOP"},
    {ERROR_JIT_STACKLIMIT, "ERROR_JIT_STACKLIMIT"},
    {ERROR_BADMODE,        "ERROR_BADMODE"},
    {ERROR_BADENDIANNESS,  "ERROR_BADENDIANNESS"},
    {ERROR_DFA_BADRESTART, "ERROR_DFA_BADRESTART"},
    {ERROR_JIT_BADOPTION, "ERROR_JIT_BADOPTION"},
    {ERROR_BADLENGTH,     "ERROR_BADLENGTH"},
    {ERROR_UNSET,         "ERROR_UNSET"}
}

constant all_options = math:or_all({
	DEFAULT,
	CASELESS,
	MULTILINE,
	DOTALL,
	EXTENDED,
	ANCHORED,
	DOLLAR_ENDONLY,
	EXTRA,
	NOTBOL,
	NOTEOL,
	UNGREEDY,
	NOTEMPTY,
	UTF8,
	NO_AUTO_CAPTURE,
	NO_UTF8_CHECK,
	AUTO_CALLOUT,
	PARTIAL,
	DFA_SHORTEST,
	DFA_RESTART,
	FIRSTLINE,
	DUPNAMES,
	NEWLINE_CR,
	NEWLINE_LF,
	NEWLINE_CRLF,
	NEWLINE_ANY,
	NEWLINE_ANYCRLF,
	BSR_ANYCRLF,
	BSR_UNICODE,
	STRING_OFFSETS
})

--****
-- ## Making a pattern

--**
-- A variable of this type holds a pattern that [`new`] has made. It takes any sequence, but not the 0
-- that [`new`] gives for a wrong pattern.

public type regex(object o)
	return sequence(o)
end type

--**
-- The type of `options`: a number, or a sequence of them. See [Options](#options).

public type option_spec(object o)
	if atom(o) then
		if not integer(o) then
			return 0
		else
			if (or_bits(o,all_options) != all_options) then
				return 0
			else
				return 1
			end if
		end if
	elsif integer_array(o) then
		return option_spec( math:or_all(o) )
	else
		return 0
	end if
end type

--**
-- Gives the names of options, to show them while you look for an error.
--
-- Parameters:
-- - `o`: the options
--
-- Example:
-- ```
-- ? regex:option_spec_to_string(CASELESS)      -- {"CASELESS"}
-- ```

public function option_spec_to_string(option_spec o)
	return flags:flags_to_string(o, option_names)
end function

--**
-- Gives the name of an error number.
--
-- Parameters:
-- - `i`: the number, such as from [`find`](#find)
--
-- Example:
-- ```
-- ? regex:error_to_string(-1)      -- "ERROR_NOMATCH"
-- ```
--
-- See Also:
-- [`error_message`]

public function error_to_string(integer i)
	if i > ERROR_NOMATCH or i < ERROR_UNSET then
		return sprintf("%d",{i})
	else
		return search:vlookup(i, error_names, 1, 2, "Unknown Error")
	end if
end function

--**
-- Makes a pattern that the other routines can use.
--
-- Parameters:
-- - `pattern`: the pattern, as a text
-- - `options`: see [Options](#options)
--
-- Returns:
-- The pattern, or 0 if there is an error in it: see [`error_message`].
--
-- Example:
-- ```
-- constant WORD = regex:new(`[a-z]+`, CASELESS)
-- ? regex:matches(WORD, "12 Apples")      -- {"Apples"}
-- ```
--
-- See Also:
-- [`error_message`], [`escape`]

public function new(string pattern, option_spec options=DEFAULT)
	if sequence(options) then 
		options = math:or_all(options) 
	end if
		
	-- concatenation ensures we really get a new sequence, and don't just use the
	-- one passed in, which could be another regex previously created...this may
	-- be a bug with the refcount/delete_instance/regex code
	return machine_func(M_PCRE_COMPILE, { pattern, options })
end function

--**
-- Tells what is wrong with a pattern.
--
-- Parameters:
-- - `re`: the 0 that [`new`] gave
--
-- Returns:
-- A text, or 0 if there is no error.
--
-- Example:
-- ```
-- object pattern = regex:new("[a-z")
-- if atom(pattern) then
--     printf(1, "Wrong pattern: %s\n", {regex:error_message(pattern)})
-- end if
-- ```
--
-- See Also:
-- [`new`]

public function error_message(object re)
	return machine_func(M_PCRE_ERROR_MESSAGE, { re })
end function

--****
-- ## Help with patterns

--**
-- Puts a `\` before each character that has a meaning in a pattern. Use it for a text that someone
-- has typed, to find exactly that.
--
-- Parameters:
-- - `s`: the text
--
-- Example:
-- ```
-- ? regex:escape("$5.00")      -- `\$5\.00`
-- ```
--
-- See Also:
-- [`new`]

public function escape(string s)
	return text:escape(s, ".\\+*?[^]$(){}=!<>|:-")
end function

--**
-- Gives the number of groups in a pattern.
--
-- Parameters:
-- - `ex`: the pattern
-- - `maxsize`: the highest number that you want back, or 0 for no limit
--
-- Example:
-- ```
-- ? regex:get_ovector_size(regex:new(`(\d+)-(\d+)`))      -- 2
-- ```

public function get_ovector_size(regex ex, integer maxsize=0)
	integer m = machine_func(M_PCRE_GET_OVECTOR_SIZE, {ex})
	if maxsize > 0 and m > maxsize then
		return maxsize
	end if
	
	return m
end function

--****
-- ## Finding

--**
-- Finds the first place that fits, and gives its position. If you want the text, use [`matches`].
--
-- Parameters:
-- - `re`: the pattern
-- - `haystack`: the text to look in
-- - `from`: the position to begin at
-- - `options`: see [Options](#options)
-- - `size`: how many groups you want at most. Leave it out
--
-- Returns:
-- A sequence of `{first, last}`: one for the whole, and then one for each group. If nothing fits, it
-- is a number below 0: mostly -1, `ERROR_NOMATCH`. So test it with `sequence`, not with `if` alone.
--
-- A group that took no part has `{0, 0}`. If no group after it took part either, it is left out.
--
-- Example:
-- ```
-- constant PERSON = regex:new(`([A-Za-z]+) ([0-9]+)`)
-- ? regex:find(PERSON, "John 20")      -- {{1, 7}, {1, 4}, {6, 7}}
-- ? regex:find(PERSON, "John")         -- -1
-- ```
--
-- See Also:
-- [`find_all`], [`matches`], [`has_match`]

public function find(regex re, string haystack, integer from=1, option_spec options=DEFAULT, integer size = get_ovector_size(re, 30))
	if sequence(options) then 
		options = math:or_all(options) 
	end if
	
	if size < 0 then
		size = 0
	end if

	return machine_func(M_PCRE_EXEC, { re, haystack, length(haystack), options, from, size })
end function

--**
-- Finds all places that fit, and gives their positions.
--
-- Parameters:
-- - `re`: the pattern
-- - `haystack`: the text to look in
-- - `from`: the position to begin at
-- - `options`: see [Options](#options)
-- - `size`: how many groups you want at most. Leave it out
--
-- Returns:
-- A sequence with for each place what [`find`](#find) gives. It is empty if nothing fits.
--
-- Example:
-- ```
-- ? regex:find_all(regex:new("[0-9]+"), "10 20 30")
-- -- {{{1, 2}}, {{4, 5}}, {{7, 8}}}
-- ```
--
-- See Also:
-- [`all_matches`], [`find`](#find)

public function find_all(regex re, string haystack, integer from=1, option_spec options=DEFAULT, integer size = get_ovector_size(re, 30))
	if sequence(options) then 
		options = math:or_all(options) 
	end if
	
	if size < 0 then
		size = 0
	end if
	
	return seqops:all_matches_of(re, haystack, options, from, size)
end function

--**
-- Says whether the pattern fits somewhere in a text.
--
-- Parameters:
-- - `re`: the pattern
-- - `haystack`: the text
-- - `from`: the position to begin at
-- - `options`: see [Options](#options)
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- ? regex:has_match(regex:new("[0-9]"), "room 12")      -- 1
-- ```
--
-- See Also:
-- [`is_match`], [`find`](#find)

public function has_match(regex re, string haystack, integer from=1, option_spec options=DEFAULT)
	return sequence(find(re, haystack, from, options))
end function

--**
-- Says whether the pattern fits the whole text.
--
-- Parameters:
-- - `re`: the pattern
-- - `haystack`: the text
-- - `from`: the position to begin at
-- - `options`: see [Options](#options)
--
-- Returns:
-- 1 or 0.
--
-- It looks only at the first way in which the pattern fits. With alternatives, that can be too short.
-- Put the pattern between `^(?:` and `)$` to be sure.
--
-- Example:
-- ```
-- ? regex:is_match(regex:new("[0-9]+"), "12")                 -- 1
-- ? regex:is_match(regex:new("[0-9]+"), "room 12")            -- 0
-- ? regex:is_match(regex:new("car|carpet"), "carpet")         -- 0
-- ? regex:is_match(regex:new("^(?:car|carpet)$"), "carpet")   -- 1
-- ```
--
-- See Also:
-- [`has_match`]

public function is_match(regex re, string haystack, integer from=1, option_spec options=DEFAULT)
	object m = find(re, haystack, from, options)
	
	if sequence(m) and length(m) > 0 and m[1][1] = from and m[1][2] = length(haystack) then
		return 1
	end if
	
	return 0
end function

--**
-- Finds the first place that fits, and gives its text.
--
-- Parameters:
-- - `re`: the pattern
-- - `haystack`: the text to look in
-- - `from`: the position to begin at
-- - `options`: see [Options](#options). With `STRING_OFFSETS` you get the positions too
--
-- Returns:
-- A sequence with the whole text that fits, and then the text of each group. If nothing fits, it is
-- -1, `ERROR_NOMATCH`.
--
-- With `STRING_OFFSETS`, each of them is `{text, first, last}`.
--
-- A group that took no part is an empty text. If no group after it took part either, it is left out.
--
-- Example:
-- ```
-- constant NAME = regex:new("([A-Z][a-z]+) ([A-Z][a-z]+)")
-- ? regex:matches(NAME, "John Doe and Jane Doe")      -- {"John Doe", "John", "Doe"}
-- ? regex:matches(NAME, "John Doe", 1, STRING_OFFSETS)
-- -- {{"John Doe", 1, 8}, {"John", 1, 4}, {"Doe", 6, 8}}
-- ```
--
-- See Also:
-- [`all_matches`], [`find`](#find)
public function matches(regex re, string haystack, integer from=1, option_spec options=DEFAULT)
	if sequence(options) then 
		options = math:or_all(options) 
	end if
	integer str_offsets = and_bits(STRING_OFFSETS, options)
	object match_data = find(re, haystack, from, and_bits(options, not_bits(STRING_OFFSETS)))
	
	if atom(match_data) then 
		return ERROR_NOMATCH 
	end if
			
	for i = 1 to length(match_data) do
		sequence tmp
		if match_data[i][1] = 0 then
			tmp = ""
		else
			tmp = haystack[match_data[i][1]..match_data[i][2]]
		end if
		if str_offsets then
			match_data[i] = { tmp, match_data[i][1], match_data[i][2] }
		else
			match_data[i] = tmp
		end if
	end for
	
	return match_data
end function

--**
-- Finds all places that fit, and gives their texts.
--
-- Parameters:
-- - `re`: the pattern
-- - `haystack`: the text to look in
-- - `from`: the position to begin at
-- - `options`: see [Options](#options). With `STRING_OFFSETS` you get the positions too
--
-- Returns:
-- A sequence with for each place what [`matches`] gives. If nothing fits, it is -1, `ERROR_NOMATCH`.
--
-- Example:
-- ```
-- constant NAME = regex:new("([A-Z][a-z]+) ([A-Z][a-z]+)")
-- ? regex:all_matches(NAME, "John Doe and Jane Roe")
-- -- {{"John Doe", "John", "Doe"}, {"Jane Roe", "Jane", "Roe"}}
-- ```
--
-- See Also:
-- [`matches`], [`find_all`]

public function all_matches(regex re, string haystack, integer from=1, option_spec options=DEFAULT)
	if sequence(options) then 
		options = math:or_all(options) 
	end if
	integer str_offsets = and_bits(STRING_OFFSETS, options)
	object match_data = find_all(re, haystack, from, and_bits(options, not_bits(STRING_OFFSETS)))
	
	if length(match_data) = 0 then 
		return ERROR_NOMATCH 
	end if
		
	for i = 1 to length(match_data) do
		for j = 1 to length(match_data[i]) do
			sequence tmp
			integer a,b
			a = match_data[i][j][1]
			if a = 0 then
				b = 0
				tmp = ""
			else
				b = match_data[i][j][2]
				tmp = haystack[a..b]
			end if
			if str_offsets then
				match_data[i][j] = { tmp, a, b }
			else
				match_data[i][j] = tmp
			end if
		end for
	end for

	return match_data
end function

--****
-- ## Splitting

--**
-- Cuts a text at each place that fits.
--
-- Parameters:
-- - `re`: the pattern of what stands between the pieces
-- - `text`: the text to cut
-- - `from`: the position to begin looking at
-- - `options`: see [Options](#options)
--
-- Returns:
-- A sequence with the pieces. If nothing fits, it has only the whole text.
--
-- Example:
-- ```
-- ? regex:split(regex:new(`,\s*`), "red, blue,green")      -- {"red", "blue", "green"}
-- ? regex:split(regex:new(","), ",a,")                     -- {"", "a", ""}
-- ```
--
-- See Also:
-- [`split_limit`], [`stdseq:split`]

public function split(regex re, string text, integer from=1, option_spec options=DEFAULT)
	return split_limit(re, text, 0, from, options)
end function

--**
-- Does the same as [`split`], but cuts not more than a number of times.
--
-- Parameters:
-- - `re`: the pattern of what stands between the pieces
-- - `text`: the text to cut
-- - `limit`: how many times, or 0 for no limit
-- - `from`: the position to begin looking at
-- - `options`: see [Options](#options)
--
-- Returns:
-- A sequence with the pieces. The last one is the rest.
--
-- Example:
-- ```
-- ? regex:split_limit(regex:new(","), "a,b,c", 1)      -- {"a", "b,c"}
-- ```
--
-- See Also:
-- [`split`]

public function split_limit(regex re, string text, integer limit=0, integer from=1, option_spec options=DEFAULT)
	if sequence(options) then 
		options = math:or_all(options) 
	end if
	sequence match_data = find_all(re, text, from, options), result
	integer last = 1
	
	if limit = 0 or limit > length(match_data) then
		limit = length(match_data)
	end if
	
	result = repeat(0, limit)
	
	for i = 1 to limit do
		integer a
		a = match_data[i][1][1]
		if a = 0 then
			result[i] = ""
		else
			result[i] = text[last..a - 1]
			last = match_data[i][1][2] + 1
		end if
	end for
	
	return append(result, text[last..$])
end function

--****
-- ## Replacing

--**
-- Puts another text in each place that fits.
--
-- Parameters:
-- - `ex`: the pattern
-- - `text`: the text to change
-- - `replacement`: what to put there. The table shows what it can have
-- - `from`: the position to begin at
-- - `options`: see [Options](#options)
--
-- Returns:
-- The new text.
--
-- | In the replacement | What comes there |
-- | --- | --- |
-- | `\0` | All that was found |
-- | `\1` to `\9` | The text of that group |
-- | `\u`, `\l` | The next character as a capital, or as a small letter |
-- | `\U`, `\L` | All as capitals, or as small letters, up to `\E` or `\e` |
-- | `\n`, `\r`, `\t` | A new line, a carriage return, a tab |
-- | `\\` | A `\` |
--
-- Example:
-- ```
-- ? regex:find_replace(regex:new(`\d+`), "room 12", `[\0]`)
-- -- "room [12]"
-- ? regex:find_replace(regex:new(`(\w+)\.(\w+)`), "notes.txt", `\u\1, \U\2\E file`)
-- -- "Notes, TXT file"
-- ```
--
-- See Also:
-- [`find_replace_limit`], [`find_replace_callback`]

public function find_replace(regex ex, string text, sequence replacement, integer from=1,
			option_spec options=DEFAULT)
	return find_replace_limit(ex, text, replacement, -1, from, options)
end function

--**
-- Does the same as [`find_replace`], but not more than a number of times.
--
-- Parameters:
-- - `ex`: the pattern
-- - `text`: the text to change
-- - `replacement`: what to put there, as for [`find_replace`]
-- - `limit`: how many times. With 0 it changes nothing, and with -1 there is no limit
-- - `from`: the position to begin at
-- - `options`: see [Options](#options)
--
-- Example:
-- ```
-- ? regex:find_replace_limit(regex:new("b"), "abcb", "X", 1)      -- "aXcb"
-- ```
--
-- See Also:
-- [`find_replace`]

public function find_replace_limit(regex ex, string text, sequence replacement,
			integer limit, integer from=1, option_spec options=DEFAULT)
	if sequence(options) then 
		options = math:or_all(options) 
	end if

    return machine_func(M_PCRE_REPLACE, { ex, text, replacement, options, 
			from, limit })
end function

--**
-- Calls a function of yours for each place that fits, and puts there what it returns.
--
-- Parameters:
-- - `ex`: the pattern
-- - `text`: the text to change
-- - `rid`: the function. It gets one sequence: the whole text that fits, and then the text of each
--   group, or 0 for a group that took no part. It returns the new text
-- - `limit`: how many times, or 0 for no limit
-- - `from`: the position to begin at
-- - `options`: see [Options](#options)
--
-- Example:
-- ```
-- include std/convert.e
--
-- function double(sequence found)
--     return sprintf("%d", 2 * to_number(found[1]))
-- end function
--
-- ? regex:find_replace_callback(regex:new("[0-9]+"), "3 eggs, 50 g sugar", double)
-- -- "6 eggs, 100 g sugar"
-- ```
--
-- See Also:
-- [`find_replace`]
public function find_replace_callback(regex ex, string text, object rid, integer limit=0,
                integer from=1, option_spec options=DEFAULT)
	if sequence(options) then 
		options = math:or_all(options) 
	end if
	sequence match_data = find_all(ex, text, from, options), replace_data
	
	if limit = 0 or limit > length(match_data) then
		limit = length(match_data)
	end if
	replace_data = repeat(0, limit)

	for i = 1 to limit do
		sequence params = repeat(0, length(match_data[i]))
		for j = 1 to length(match_data[i]) do
			if equal(match_data[i][j],{0,0}) then
				params[j] = 0
			else
				params[j] = text[match_data[i][j][1]..match_data[i][j][2]]
			end if
		end for
		
		replace_data[i] = call_func(rid, { params })
	end for

	sequence result = ""
	integer next = 1
	for i = 1 to limit do
		result &= text[next .. match_data[i][1][1] - 1]
		result &= replace_data[i]
		next = match_data[i][1][2] + 1
	end for
	
	return result & text[next .. $]
end function

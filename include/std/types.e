--****
-- # More types
namespace types

include std/seqops.e

--**
-- [`object`] gives this for a variable that has no value yet.
public constant OBJ_UNASSIGNED = 0

--**
-- [`object`] gives this for an integer.
public constant OBJ_INTEGER = 1

--**
-- [`object`] gives this for a number that is not an integer.
public constant OBJ_ATOM = 2

--**
-- [`object`] gives this for a sequence.
public constant OBJ_SEQUENCE = 3

--**
-- [`object`] gives this for a map.
public constant OBJ_MAP = 4

--**
-- [`object`] gives this for a function or a procedure.
public constant OBJ_ROUTINE = 5

--****
-- Built-in: type object(object x)
-- Says what kind of value this is, or whether a variable has a value at all.
--
-- Returns:
-- [`OBJ_UNASSIGNED`], [`OBJ_INTEGER`], [`OBJ_ATOM`], [`OBJ_SEQUENCE`], [`OBJ_MAP`] or
-- [`OBJ_ROUTINE`]. The first one is 0, and the others are not.
--
-- Example:
-- ```
-- ? object(5) = OBJ_INTEGER         -- 1
-- ? object(5.5) = OBJ_ATOM          -- 1
-- ? object("5") = OBJ_SEQUENCE      -- 1
-- object x
-- ? object(x) = OBJ_UNASSIGNED      -- 1
-- ```
--
-- See Also:
-- [`integer`], [`atom`], [`sequence`]

--****
-- Built-in: type integer(object x)
-- Says whether a value is an integer: a whole number that is not too large.
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- ? integer(5)        -- 1
-- ? integer(5.5)      -- 0
-- ? integer("5")      -- 0
-- ```
--
-- See Also:
-- [`atom`], [`sequence`], [`object`], [the kinds of values](../language/values.md)

--****
-- Built-in: type atom(object x)
-- Says whether a value is a number.
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- ? atom(5)        -- 1
-- ? atom(5.5)      -- 1
-- ? atom("5")      -- 0
-- ```
--
-- See Also:
-- [`integer`], [`sequence`], [`object`]

--****
-- Built-in: type sequence( object x)
-- Says whether a value is a sequence. A text is one too.
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- ? sequence({5})      -- 1
-- ? sequence("5")      -- 1
-- ? sequence(5)        -- 0
-- ```
--
-- See Also:
-- [`integer`], [`atom`], [`object`]

--**
-- The value of something that is not true: 0.

public constant FALSE = (1=0)

--**
-- The value of something that is true: 1.

public constant TRUE = (1=1)

--****
-- ## Sets of characters
--
-- Each type below that begins with `t_` has a set of characters, which a program can change with
-- [`set_charsets`]. These are the names of the sets:
--
-- | Set | Type | What is in it |
-- | --- | --- | --- |
-- | `CS_Alphabetic` | [`t_alpha`] | Letters |
-- | `CS_Alphanumeric` | [`t_alnum`] | Letters and digits |
-- | `CS_Uppercase`, `CS_Lowercase` | [`t_upper`], [`t_lower`] | Capitals, small letters |
-- | `CS_Digit`, `CS_Hexadecimal` | [`t_digit`], [`t_xdigit`] | 0 to 9, and with A to F |
-- | `CS_Identifier` | [`t_identifier`] | Letters without accents, digits and `_` |
-- | `CS_Vowel`, `CS_Consonant` | [`t_vowel`], [`t_consonant`] | a, e, i, o, u, and the other letters |
-- | `CS_Whitespace` | [`t_space`] | Space, tab, new line and the like |
-- | `CS_Punctuation` | [`t_punct`] | Signs such as `.` and `(`, and the space |
-- | `CS_Graphic` | [`t_graph`] | All that you can see |
-- | `CS_Printable` | [`t_print`] | The same, and the space |
-- | `CS_Displayable` | [`t_display`] | The same, and tab, new line, backspace and bell |
-- | `CS_Control` | [`t_cntrl`] | The numbers 0 to 31, and 127 |
-- | `CS_ASCII`, `CS_Bytes` | [`t_ascii`], [`t_bytearray`] | The numbers 0 to 127, and 0 to 255 |
-- | `CS_SpecWord` | [`t_specword`] | `_` |
-- | `CS_Boolean` | [`t_boolean`] | The numbers 0 and 1 |
--
-- Letters, capitals, small letters and what you can see are those of every alphabet. Digits, signs,
-- spaces, vowels and consonants are only those of English.


public enum
	CS_FIRST = 0,	
	CS_Consonant,
	CS_Vowel,
	CS_Hexadecimal,
	CS_Whitespace,
	CS_Punctuation,
	CS_Printable,
	CS_Displayable,
	CS_Lowercase,
	CS_Uppercase,
	CS_Alphanumeric,
	CS_Identifier,
	CS_Alphabetic,
	CS_ASCII,
	CS_Control,
	CS_Digit,
	CS_Graphic,
	CS_Bytes,
	CS_SpecWord,
	CS_Boolean,
	CS_LAST

--****
-- ## Changing and testing the sets

--**
-- Says whether a character, or each one of a text, is in a set of your own.
--
-- Parameters:
-- - `test_data`: the character or the text
-- - `char_set`: a text with the characters, or a sequence of pairs `{first, last}`
--
-- Returns:
-- 1 or 0. For an empty text it is 0.
--
-- Example:
-- ```
-- ? char_test("2A7F", "0123456789ABCDEF")          -- 1
-- ? char_test("ABCD", {{'A', 'D'}})                -- 1
-- ? char_test("Harry", {{'a', 'z'}, {'A', 'Z'}})   -- 1
-- ? char_test("Potter", "novel")                   -- 0
-- ```
--
-- See Also:
-- [`t_alpha`], [`regex:is_match`]

public function char_test(object test_data, sequence char_set)
	integer lChr

	if integer(test_data) then
		if sequence(char_set[1]) then
			for j = 1 to length(char_set) do
				if test_data >= char_set[j][1] and test_data <= char_set[j][2] then 
					return TRUE 
				end if
			end for
			return FALSE
		else
			return find(test_data, char_set) > 0
		end if
	elsif sequence(test_data) then
		if length(test_data) = 0 then 
			return FALSE 
		end if
		for i = 1 to length(test_data) label "NXTCHR" do
			if sequence(test_data[i]) then 
				return FALSE
			end if
			if not integer(test_data[i]) then 
				return FALSE
			end if
			lChr = test_data[i]
			if sequence(char_set[1]) then
				for j = 1 to length(char_set) do
					if lChr >= char_set[j][1] and lChr <= char_set[j][2] then
						continue "NXTCHR" 
					end if
				end for
			else
				if find(lChr, char_set) > 0 then
					continue "NXTCHR"
				end if
			end if
			return FALSE
		end for
		return TRUE
	else
		return FALSE
	end if
end function

sequence Defined_Sets

-- For the sets that have letters of every alphabet, or what goes with them, unless a
-- program has defined them itself: {set, what kind of character, its characters below
-- 128 as all_of_kind() takes them, or 0 if they have not been asked for}
sequence every_alphabet

function default_test(object test_data, integer set)
	for i = 1 to length(every_alphabet) do
		if every_alphabet[i][1] = set then
			if atom(every_alphabet[i][3]) then
				sequence ascii = repeat(0, 128)
				for c = 0 to 127 do
					ascii[c + 1] = char_test(c, Defined_Sets[set])
				end for
				every_alphabet[i][3] = ascii
			end if
			return seqops:all_of_kind(test_data, every_alphabet[i][2], every_alphabet[i][3])
		end if
	end for
	return char_test(test_data, Defined_Sets[set])
end function

--**
-- Gives all sets what they had when the program started.
--
-- See Also:
-- [`set_charsets`]

public procedure set_default_charsets()
	Defined_Sets = repeat(0, CS_LAST - CS_FIRST - 1)
	Defined_Sets[CS_Alphabetic	] = {{'a', 'z'}, {'A', 'Z'}}
	Defined_Sets[CS_Alphanumeric] = {{'0', '9'}, {'a', 'z'}, {'A', 'Z'}}
	Defined_Sets[CS_Identifier]   = {{'0', '9'}, {'a', 'z'}, {'A', 'Z'}, {'_', '_'}}
	Defined_Sets[CS_Uppercase 	] = {{'A', 'Z'}}
	Defined_Sets[CS_Lowercase 	] = {{'a', 'z'}}
	Defined_Sets[CS_Printable 	] = {{' ', '~'}}
	Defined_Sets[CS_Displayable ] = {{' ', '~'}, "  ", "\t\t", "\n\n", "\r\r", {8,8}, {7,7} }
	Defined_Sets[CS_Whitespace 	] = " \t\n\r" & 11 & 160
	Defined_Sets[CS_Consonant 	] = "bcdfghjklmnpqrstvwxyzBCDFGHJKLMNPQRSTVWXYZ"
	Defined_Sets[CS_Vowel 		] = "aeiouAEIOU"
	Defined_Sets[CS_Hexadecimal ] = {{'0', '9'}, {'A', 'F'},{'a', 'f'}}
	Defined_Sets[CS_Punctuation ] = {{' ', '/'}, {':', '?'}, {'[', '`'}, {'{', '~'}}
	Defined_Sets[CS_Control 	] = {{0, 31}, {127, 127}}
	Defined_Sets[CS_ASCII 		] = {{0, 127}}
	Defined_Sets[CS_Digit 		] = {{'0', '9'}}
	Defined_Sets[CS_Graphic 	] = {{'!', '~'}}
	Defined_Sets[CS_Bytes	 	] = {{0, 255}}
	Defined_Sets[CS_SpecWord 	] = "_"
	Defined_Sets[CS_Boolean     ] = {TRUE,FALSE}
	every_alphabet = {
		{CS_Alphabetic, A_LETTER, 0},
		{CS_Alphanumeric, A_LETTER, 0},
		{CS_Uppercase, A_CAPITAL, 0},
		{CS_Lowercase, A_SMALL_LETTER, 0},
		{CS_Printable, SHOWN, 0},
		{CS_Displayable, SHOWN, 0},
		{CS_Graphic, SHOWN, 0}
	}
end procedure

--**
-- Gives what is in each set.
--
-- Returns:
-- A sequence of `{set, characters}`, as [`set_charsets`] takes it. For the sets with letters of every
-- alphabet, it has only those of English.
--
-- See Also:
-- [`set_charsets`], [`set_default_charsets`]

public function get_charsets()
	sequence result_

	result_ = {}
	for i = CS_FIRST + 1 to CS_LAST - 1 do
		result_ = append(result_, {i, Defined_Sets[i]} )
	end for

	return result_
end function

--**
-- Changes what is in one or more of the sets.
--
-- Parameters:
-- - `charset_list`: a sequence of `{set, characters}`. The characters are a text, or a sequence of
--   pairs `{first, last}`
--
-- The set then has only these characters. You cannot add a set of your own: use [`char_test`] for
-- that.
--
-- Example:
-- ```
-- ? t_specword("-$")                          -- 0
-- set_charsets({{CS_SpecWord, "_-#$%"}})
-- ? t_specword("-$")                          -- 1
-- set_default_charsets()
-- ```
--
-- See Also:
-- [`get_charsets`], [`set_default_charsets`]

public procedure set_charsets(sequence charset_list)
	for i = 1 to length(charset_list) do
		if sequence(charset_list[i]) and length(charset_list[i]) = 2 then
			if integer(charset_list[i][1]) and charset_list[i][1] > CS_FIRST and charset_list[i][1] < CS_LAST then
				if not equal(Defined_Sets[charset_list[i][1]], charset_list[i][2]) then
					for j = length(every_alphabet) to 1 by -1 do
						if every_alphabet[j][1] = charset_list[i][1] then
							every_alphabet = every_alphabet[1..j-1] & every_alphabet[j+1..$]
						end if
					end for
				end if
				Defined_Sets[charset_list[i][1]] = charset_list[i][2]
			end if
		end if
	end for
end procedure

--****
-- ## Types
--
-- You can call these as a function, or declare a variable with them. The program then stops if the
-- variable gets a value that does not fit.
--
-- Those that begin with `t_` take one character, or a text. For a text, each character must fit. They
-- give 0 for an empty text, for a number that is not whole, and for a sequence with others inside.
--
-- Example:
-- ```
-- include std/types.e
-- ? t_digit('7')         -- 1
-- ? t_digit("1984")      -- 1
-- ? t_digit("19.84")     -- 0
-- ? t_digit("")          -- 0
--
-- t_digit year = "1984"
-- ```

--**
-- Says whether a value is 1 or 0.
--
-- Example:
-- ```
-- ? boolean(1)      -- 1
-- ? boolean(5)      -- 0
-- ? boolean({1, 0})      -- 0
-- ```
--
-- See Also:
-- [`t_boolean`]

public type boolean(object test_data)
	-- A boolean is a value that is either zero or one.

	return find(test_data,{1,0}) != 0

end type

--**
-- Says whether a value is 1 or 0, or a sequence of them.
--
-- Example:
-- ```
-- ? t_boolean(1)      -- 1
-- ? t_boolean({1, 0, 1})      -- 1
-- ? t_boolean({1, 5})      -- 0
-- ```
--
-- See Also:
-- [`boolean`]
public type t_boolean(object test_data)
	return char_test(test_data, Defined_Sets[CS_Boolean])
end type

--**
-- Says whether all characters are letters or digits, of any alphabet.
--
-- Example:
-- ```
-- ? t_alnum("ab3")      -- 1
-- ? t_alnum("café")      -- 1
-- ? t_alnum("a b")      -- 0
-- ```
--
-- See Also:
-- [`t_alpha`], [`t_digit`], [`t_identifier`]

public type t_alnum(object test_data)
	return default_test(test_data, CS_Alphanumeric)
end type

--**
-- Says whether a text can be a name in a program: letters of English, digits and `_`, and no digit at the start.
--
-- It does not look whether the name is a word of Neuphoria, such as `if`.
--
-- Example:
-- ```
-- ? t_identifier("total_2")      -- 1
-- ? t_identifier("2nd")      -- 0
-- ? t_identifier("my name")      -- 0
-- ```
--
-- See Also:
-- [`t_alnum`]

public type t_identifier(object test_data)
	-- Test to make sure the first character is not a number
	if t_digit(test_data) then
		return 0
	elsif sequence(test_data) and length(test_data) > 0 and t_digit(test_data[1]) then
		return 0
	end if

	return char_test(test_data, Defined_Sets[CS_Identifier])
end type

--**
-- Says whether all characters are letters, of any alphabet.
--
-- Example:
-- ```
-- ? t_alpha("abc")      -- 1
-- ? t_alpha("Жук")      -- 1
-- ? t_alpha("ab3")      -- 0
-- ```
--
-- See Also:
-- [`t_alnum`], [`t_upper`], [`t_lower`]

public type t_alpha(object test_data)
	return default_test(test_data, CS_Alphabetic)
end type

--**
-- Says whether all characters have a number from 0 to 127.
--
-- Example:
-- ```
-- ? t_ascii("cafe")      -- 1
-- ? t_ascii("café")      -- 0
-- ```
--
-- See Also:
-- [`ascii_string`]

public type t_ascii(object test_data)
	return char_test(test_data, Defined_Sets[CS_ASCII])
end type

--**
-- Says whether all characters are control characters: those with a number from 0 to 31, and 127.
--
-- Example:
-- ```
-- ? t_cntrl('\n')      -- 1
-- ? t_cntrl("abc")      -- 0
-- ```
--
-- See Also:
-- [`t_print`]

public type t_cntrl(object test_data)
	return char_test(test_data, Defined_Sets[CS_Control])
end type

--**
-- Says whether all characters are digits, 0 to 9.
--
-- To find out if a text is a number, use [`to_number`].
--
-- Example:
-- ```
-- ? t_digit("1984")      -- 1
-- ? t_digit("-5")      -- 0
-- ```
--
-- See Also:
-- [`t_xdigit`], [`t_alnum`]

public type t_digit(object test_data)
	return char_test(test_data, Defined_Sets[CS_Digit])
end type

--**
-- Says whether you can see all characters. That leaves out the space.
--
-- Example:
-- ```
-- ? t_graph("abc!")      -- 1
-- ? t_graph("a b")      -- 0
-- ```
--
-- See Also:
-- [`t_print`], [`t_display`]

public type t_graph(object test_data)
	return default_test(test_data, CS_Graphic)
end type

--**
-- Says whether all characters are special ones that can be in a word. That is only `_`, until you change it with [`set_charsets`].
--
-- Example:
-- ```
-- ? t_specword('_')      -- 1
-- ? t_specword('a')      -- 0
-- ```
--
-- See Also:
-- [`set_charsets`]

public type t_specword(object test_data)
	return char_test(test_data, Defined_Sets[CS_SpecWord])
end type

--**
-- Says whether all numbers are bytes: from 0 to 255.
--
-- Example:
-- ```
-- ? t_bytearray({0, 128, 255})      -- 1
-- ? t_bytearray({1, 256})      -- 0
-- ```
--
-- See Also:
-- [`t_ascii`]

public type t_bytearray(object test_data)
	return char_test(test_data, Defined_Sets[CS_Bytes])
end type

--**
-- Says whether all characters are small letters, of any alphabet.
--
-- Example:
-- ```
-- ? t_lower("abc")      -- 1
-- ? t_lower("Abc")      -- 0
-- ? t_lower("abc1")      -- 0
-- ```
--
-- See Also:
-- [`t_upper`], [`lower`]

public type t_lower(object test_data)
	return default_test(test_data, CS_Lowercase)
end type

--**
-- Says whether all characters can be seen, or are a space.
--
-- Example:
-- ```
-- ? t_print("a b")      -- 1
-- ? t_print("a\n")      -- 0
-- ```
--
-- See Also:
-- [`t_graph`], [`t_display`]

public type t_print(object test_data)
	return default_test(test_data, CS_Printable)
end type

--**
-- Says whether all characters can be seen, or are a space, tab, new line, backspace or bell.
--
-- Example:
-- ```
-- ? t_display("a b\n")      -- 1
-- ? t_display({1, 2})      -- 0
-- ```
--
-- See Also:
-- [`t_graph`], [`t_print`]

public type t_display(object test_data)
	return default_test(test_data, CS_Displayable)
end type

--**
-- Says whether all characters are signs, such as `.`, `(` and `+`. The space counts too, and `@` does not.
--
-- Example:
-- ```
-- ? t_punct("(-)")      -- 1
-- ? t_punct("a.")      -- 0
-- ```
--
-- See Also:
-- [`t_alnum`]

public type t_punct(object test_data)
	return char_test(test_data, Defined_Sets[CS_Punctuation])
end type

--**
-- Says whether all characters are white space: space, tab, new line, return, and the numbers 11 and 160.
--
-- Example:
-- ```
-- ? t_space(" \t\n")      -- 1
-- ? t_space(" a")      -- 0
-- ```
--
-- See Also:
-- [`trim`]

public type t_space(object test_data)
	return char_test(test_data, Defined_Sets[CS_Whitespace])
end type

--**
-- Says whether all characters are capitals, of any alphabet.
--
-- Example:
-- ```
-- ? t_upper("ABC")      -- 1
-- ? t_upper("Abc")      -- 0
-- ```
--
-- See Also:
-- [`t_lower`], [`upper`]

public type t_upper(object test_data)
	return default_test(test_data, CS_Uppercase)
end type

--**
-- Says whether all characters are digits of a hexadecimal number.
--
-- Example:
-- ```
-- ? t_xdigit("2aF")      -- 1
-- ? t_xdigit("2g")      -- 0
-- ```
--
-- See Also:
-- [`t_digit`], [`hex_text`]

public type t_xdigit(object test_data)
	return char_test(test_data, Defined_Sets[CS_Hexadecimal])
end type

--**
-- Says whether all characters are a vowel of English: a, e, i, o or u.
--
-- Example:
-- ```
-- ? t_vowel("aiu")      -- 1
-- ? t_vowel("abc")      -- 0
-- ```
--
-- See Also:
-- [`t_consonant`]

public type t_vowel(object test_data)
	return char_test(test_data, Defined_Sets[CS_Vowel])
end type

--**
-- Says whether all characters are a letter of English that is not a vowel.
--
-- Example:
-- ```
-- ? t_consonant("rhythm")      -- 1
-- ? t_consonant("abc")      -- 0
-- ```
--
-- See Also:
-- [`t_vowel`]

public type t_consonant(object test_data)
	return char_test(test_data, Defined_Sets[CS_Consonant])
end type

set_default_charsets()

--**
-- Says whether a value is a sequence of integers. It can be empty.
--
-- Example:
-- ```
-- ? integer_array({1, 2, 3})      -- 1
-- ? integer_array({1, 2.5})      -- 0
-- ? integer_array(5)      -- 0
-- ```
--
-- See Also:
-- [`number_array`], [`sequence_array`]
public type integer_array( object x )
	if not sequence(x) then
		return 0
	end if

	for i = 1 to length(x) do
		if not integer(x[i]) then
			return 0
		end if
	end for
	return 1
end type

--**
-- Says whether a value is a sequence of whole numbers that are not below 0. It can be empty.
--
-- For a text, use [`all_characters`]: it takes only numbers that are a character.
--
-- Example:
-- ```
-- ? t_text("abc")      -- 1
-- ? t_text({1, -2})      -- 0
-- ? t_text(65)      -- 0
-- ```
--
-- See Also:
-- [`all_characters`], [`cstring`]
public type t_text( object x )
	if not sequence(x) then
		return 0
	end if

	for i = 1 to length(x) do
		if not integer(x[i]) then
			return 0
		end if
		if x[i] < 0 then
			return 0
		end if
	end for
	return 1
end type

--**
-- Says whether a value is a sequence of numbers. It can be empty.
--
-- Example:
-- ```
-- ? number_array({1, 2.5})      -- 1
-- ? number_array({1, "abc"})      -- 0
-- ```
--
-- See Also:
-- [`integer_array`], [`sequence_array`]
public type number_array( object x )
	if not sequence(x) then
		return 0
	end if

	for i = 1 to length(x) do
		if not atom(x[i]) then
			return 0
		end if
	end for
	return 1
end type

--**
-- Says whether a value is a sequence of sequences. It can be empty.
--
-- Example:
-- ```
-- ? sequence_array({"abc", {1, 2}})      -- 1
-- ? sequence_array({"abc", 5})      -- 0
-- ```
--
-- See Also:
-- [`integer_array`], [`number_array`]
public type sequence_array( object x )
	if not sequence(x) then
		return 0
	end if

	for i = 1 to length(x) do
		if not sequence(x[i]) then
			return 0
		end if
	end for
	return 1
end type

--**
-- Says whether a value is a sequence of numbers from 0 to 127. It can be empty.
--
-- Example:
-- ```
-- ? ascii_string("cafe")      -- 1
-- ? ascii_string("café")      -- 0
-- ? ascii_string("")      -- 1
-- ```
--
-- See Also:
-- [`t_ascii`], [`all_characters`]
public type ascii_string( object x )
	if not sequence(x) then
		return 0
	end if

	for i = 1 to length(x) do
		if not integer(x[i]) then
			return 0
		end if
		if x[i] < 0 then
			return 0
		end if
		if x[i] > 127 then
			return 0
		end if
	end for
	return 1
end type

--**
-- Says whether a value is a sequence of characters: whole numbers from 0 to #10FFFF. It can be empty.
--
-- So `{65, 66}` and `"AB"` both fit. The type `string` of the language tells them apart: see
-- [the kinds of values](../language/values.md).
--
-- Example:
-- ```
-- ? all_characters("abc")      -- 1
-- ? all_characters({65, 66})      -- 1
-- ? all_characters({1, -2})      -- 0
-- ```
--
-- See Also:
-- [`cstring`], [`t_text`]
public type all_characters( object x )
	if seqops:is_string(x) then
		return 1
	end if
	if not sequence(x) then
		return 0
	end if

	for i = 1 to length(x) do
		if not integer(x[i]) then
			return 0
		end if
		if x[i] < 0 then
			return 0
		end if
		if x[i] > #10FFFF then
			return 0
		end if
	end for
	return 1
end type

--**
-- Says whether a value is a text without the character 0, which ends a text in C. It can be empty.
--
-- Example:
-- ```
-- ? cstring("abc")      -- 1
-- ? cstring({65, 0})      -- 0
-- ```
--
-- See Also:
-- [`all_characters`], [`allocate_string`]
public type cstring( object x )
	if not sequence(x) then
		return 0
	end if

	for i = 1 to length(x) do
		if not integer(x[i]) then
			return 0
		end if
		if x[i] <= 0 then
			return 0
		end if
		if x[i] > #10FFFF then
			return 0
		end if
	end for
	return 1
end type

--**
-- [`routine_id`] gives this if there is no routine with that name: -1.
public constant INVALID_ROUTINE_ID = routine_id("#")

--**
-- Some routines of the library take this where you do not give them a function.
public constant NO_ROUTINE_ID = -99999

-- Maximum and minimum values for Euphoria 31-bit integers (as implemented by 32-bit Euphoria)
constant
	MAXSINT31 = power(2,30)-1,
	MINSINT31 = -power(2,30)

--**
-- Says whether a value is an integer that also fits in Euphoria for 32 bits: from -1073741824 to 1073741823.
--
-- Example:
-- ```
-- ? t_integer32(1000)      -- 1
-- ? t_integer32(5_000_000_000)      -- 0
-- ```
--
-- See Also:
-- [`integer`]

public type t_integer32( object o )
	ifdef EU32 then
		return integer( o )
	elsedef
		if integer( o ) and o <= MAXSINT31 and o >= MINSINT31 then
			return 1
		else
			return 0
		end if
	end ifdef
end type


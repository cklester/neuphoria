-- (c) Copyright - See License.txt
--
-- What std/sort.e, std/text.e, std/sequence.e, std/convert.e and std/io.e have the runtime do for
-- them (source/be_seqops.c), because it takes many times as long in Euphoria code.
-- Programs should use those libraries, not this file.
--
-- Euphoria 4.1.0 and older Neuphorias cannot do these: when one builds the compiler, it
-- uses source/bootstrap/std/seqops.e, which has the same functions in Euphoria code.

namespace seqops

constant
	M_SEQOPS = 116,
	SORT = 1,
	UPPER = 2,
	LOWER = 3,
	JOIN = 4,
	READ_REST = 5,
	SPLIT = 6,
	SPLIT_ANY = 7,
	TRIM = 8,
	PLAIN_NUMBER = 9,
	TO_BYTES = 10,
	TO_TEXT = 11,
	ALL_OF_KIND = 12,
	IS_STRING = 13,
	TO_STRING = 14,
	QUOTED = 15,
	READ_SOME = 16,
	FIRST_PLACES = 17

-- the elements of s in the order of compare(), or the reverse if order < 0
export function sort_elements(sequence s, integer order)
	return machine_func(M_SEQOPS, {SORT, s, order})
end function

-- x, or anything within it, with its letters changed to capitals
export function upper_letters(object x)
	return machine_func(M_SEQOPS, {UPPER, x})
end function

-- the same, to small letters
export function lower_letters(object x)
	return machine_func(M_SEQOPS, {LOWER, x})
end function

-- the bytes of a text, in UTF-8
export function text_to_bytes(sequence text)
	return machine_func(M_SEQOPS, {TO_BYTES, text})
end function

-- the text in bytes of UTF-8. A byte that is not part of valid UTF-8 is the
-- character with that number.
export function bytes_to_text(sequence bytes)
	return machine_func(M_SEQOPS, {TO_TEXT, bytes})
end function

export enum
	A_LETTER = 1,
	A_CAPITAL,
	A_SMALL_LETTER,
	SHOWN

-- Whether x, or each element of x if it is a sequence that is not empty, is a
-- character of a kind, one of the four above. ascii has a 1 for each character below
-- 128 that is to pass.
export function all_of_kind(object x, integer kind, sequence ascii)
	return machine_func(M_SEQOPS, {ALL_OF_KIND, x, kind, ascii})
end function

-- items[1] & delimiter & items[2] & ...
export function join_elements(sequence items, object delimiter)
	return machine_func(M_SEQOPS, {JOIN, items, delimiter})
end function

-- for each element of items, the first place in set that has its equal, or 0: what find()
-- gives, but the time does not depend on the length of set
export function first_places(sequence items, sequence set)
	return machine_func(M_SEQOPS, {FIRST_PLACES, items, set})
end function

-- s split where delimiter is, which is one element or a sequence of some, but only at
-- the first limit of them if that is more than 0
export function split_at(sequence s, object delimiter, integer limit, integer no_empty)
	return machine_func(M_SEQOPS, {SPLIT, s, delimiter, limit, no_empty})
end function

-- the same, where any one of delimiters is
export function split_at_any(sequence s, object delimiters, integer limit, integer no_empty)
	return machine_func(M_SEQOPS, {SPLIT_ANY, s, delimiters, limit, no_empty})
end function

-- which ends of a sequence to trim: add these up
export constant
	AT_HEAD = 1,
	AT_TAIL = 2

-- s without any of unwanted, which is one element or a sequence of some, at its ends
export function trim_ends(sequence s, object unwanted, integer ends)
	return machine_func(M_SEQOPS, {TRIM, s, unwanted, ends, 0})
end function

-- where in s that is: {first, last}
export function trimmed_part(sequence s, object unwanted, integer ends)
	return machine_func(M_SEQOPS, {TRIM, s, unwanted, ends, 1})
end function

-- the number in text, if there is only a sign, digits, a decimal mark and an exponent in
-- it; else "". It is the integer, or the atom nearest to it. The compiler reads the
-- numbers in programs with this too.
export function plain_number(sequence text, integer decimal_mark)
	return machine_func(M_SEQOPS, {PLAIN_NUMBER, text, decimal_mark})
end function

-- the bytes, or the characters in text mode, from where a file is to its end
export function read_rest(integer fn)
	return machine_func(M_SEQOPS, {READ_REST, fn})
end function

-- at most n bytes from a binary file, or 0 if it must be read one character at a time
export function read_some(integer fn, integer n)
	return machine_func(M_SEQOPS, {READ_SOME, fn, n})
end function

constant M_PCRE_EXEC = 70

-- where a compiled regular expression matches in text, from an index on: for each
-- match {{first, last}, ...} of all of it and of its groups
export function all_matches_of(object re, sequence text, integer options, integer from,
		integer groups)
	return machine_func(M_PCRE_EXEC, {re, text, length(text), options, from, groups, 1})
end function

-- whether x is a string; this is for code that 4.1.0 must be able to run, too
export function is_string(object x)
	return machine_func(M_SEQOPS, {IS_STRING, x})
end function

-- x as a string if it is a list of characters, else x itself
export function to_string(object x)
	return machine_func(M_SEQOPS, {TO_STRING, x})
end function

-- the string s in quotes, as it is written in a program
export function quoted(object s)
	return machine_func(M_SEQOPS, {QUOTED, s})
end function

-- x as a string if model is one and x can be
export function like(object x, object model)
	if is_string(model) then
		return to_string(x)
	end if
	return x
end function

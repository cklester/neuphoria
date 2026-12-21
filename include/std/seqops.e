-- (c) Copyright - See License.txt
--
-- What std/sort.e, std/text.e, std/sequence.e, std/convert.e and std/io.e have the runtime do for
-- them (source/be_seqops.c), because it takes many times as long in Euphoria code.
-- Programs should use those libraries, not this file.
--
-- Euphoria 4.1.0 cannot do these: when it builds the compiler, it uses
-- source/bootstrap/std/seqops.e, which has the same functions in Euphoria code.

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
	PLAIN_NUMBER = 9

-- the elements of s in the order of compare(), or the reverse if order < 0
export function sort_elements(sequence s, integer order)
	return machine_func(M_SEQOPS, {SORT, s, order})
end function

-- s, or anything within it, with a-z changed to A-Z; or 0 if it has characters
-- in it that need more than that
export function upper_ascii(sequence s)
	return machine_func(M_SEQOPS, {UPPER, s})
end function

-- the same with A-Z changed to a-z
export function lower_ascii(sequence s)
	return machine_func(M_SEQOPS, {LOWER, s})
end function

-- items[1] & delimiter & items[2] & ...
export function join_elements(sequence items, object delimiter)
	return machine_func(M_SEQOPS, {JOIN, items, delimiter})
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

-- the number in text, if there is only a sign, digits and a decimal mark in it, and
-- not too many digits; else ""
export function plain_number(sequence text, integer decimal_mark)
	return machine_func(M_SEQOPS, {PLAIN_NUMBER, text, decimal_mark})
end function

-- the bytes from where a file is to its end
export function read_rest(integer fn)
	return machine_func(M_SEQOPS, {READ_REST, fn})
end function

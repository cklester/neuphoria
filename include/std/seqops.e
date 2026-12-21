-- (c) Copyright - See License.txt
--
-- What std/sort.e, std/text.e, std/sequence.e and std/io.e have the runtime do for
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
	READ_REST = 5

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

-- the bytes from where a file is to its end
export function read_rest(integer fn)
	return machine_func(M_SEQOPS, {READ_REST, fn})
end function

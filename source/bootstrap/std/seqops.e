-- (c) Copyright - See License.txt
--
-- include/std/seqops.e for Euphoria 4.1.0, which runs the compiler when it is first
-- built. See there for what these do.

namespace seqops

export function sort_elements(sequence s, integer order)
	-- a Shell sort
	integer gap = length(s), j
	while gap > 1 do
		gap = floor(gap / 3) + 1
		for i = gap + 1 to length(s) do
			object x = s[i]
			j = i - gap
			while j > 0 do
				integer c = compare(s[j], x)
				if c = 0 or (c < 0) = (order >= 0) then
					exit
				end if
				s[j + gap] = s[j]
				j -= gap
			end while
			s[j + gap] = x
		end for
	end while
	return s
end function

export function upper_ascii(sequence s)
	return 0
end function

export function lower_ascii(sequence s)
	return 0
end function

export function join_elements(sequence items, object delimiter)
	sequence s = {}
	for i = 1 to length(items) do
		if i > 1 then
			s &= delimiter
		end if
		s &= items[i]
	end for
	return s
end function

export function read_rest(integer fn)
	sequence s = {}
	integer c
	while c != -1 with entry do
		s &= c
	entry
		c = getc(fn)
	end while
	return s
end function

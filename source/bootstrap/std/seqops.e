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

export function split_at(sequence s, object delimiter, integer limit, integer no_empty)
	sequence parts = {}
	integer start = 1, pos
	if atom(delimiter) then
		delimiter = {delimiter}
	end if
	while start <= length(s) with entry do
		if pos = 0 then
			exit
		end if
		if pos > start or not no_empty then
			parts = append(parts, s[start .. pos - 1])
		end if
		start = pos + length(delimiter)
		limit -= 1
		if limit = 0 then
			exit
		end if
	entry
		pos = match(delimiter, s, start)
	end while
	if start <= length(s) or not no_empty then
		parts = append(parts, s[start .. $])
	end if
	return parts
end function

export function split_at_any(sequence s, object delimiters, integer limit, integer no_empty)
	sequence parts = {}
	integer start = 1
	if atom(delimiters) then
		delimiters = {delimiters}
	end if
	for i = 1 to length(s) do
		if find(s[i], delimiters) then
			if i > start or not no_empty then
				parts = append(parts, s[start .. i - 1])
			end if
			start = i + 1
			limit -= 1
			if limit = 0 then
				exit
			end if
		end if
	end for
	if start <= length(s) or not no_empty then
		parts = append(parts, s[start .. $])
	end if
	return parts
end function

export constant
	AT_HEAD = 1,
	AT_TAIL = 2

export function trimmed_part(sequence s, object unwanted, integer ends)
	integer first = 1, last = length(s)
	if atom(unwanted) then
		unwanted = {unwanted}
	end if
	if ends != AT_TAIL then
		while first <= length(s) do
			if not find(s[first], unwanted) then
				exit
			end if
			first += 1
		end while
	end if
	if ends != AT_HEAD then
		while last >= first do
			if not find(s[last], unwanted) then
				exit
			end if
			last -= 1
		end while
	end if
	return {first, last}
end function

export function trim_ends(sequence s, object unwanted, integer ends)
	sequence part = trimmed_part(s, unwanted, ends)
	return s[part[1] .. part[2]]
end function

export function plain_number(sequence text, integer decimal_mark)
	return ""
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

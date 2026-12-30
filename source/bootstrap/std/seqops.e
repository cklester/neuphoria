-- (c) Copyright - See License.txt
--
-- include/std/seqops.e for the interpreter that first runs the compiler: Euphoria
-- 4.1.0, or a Neuphoria older than what that file needs. See there for what these do.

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

-- the source of the compiler is ASCII

export function upper_letters(object x)
	return x - (x >= 'a' and x <= 'z') * 32
end function

export function lower_letters(object x)
	return x + (x >= 'A' and x <= 'Z') * 32
end function

export function text_to_bytes(sequence text)
-- in UTF-8: a sequence of numbers in the source can look like text
	sequence bytes = ""
	for i = 1 to length(text) do
		integer c = text[i]
		if c < #80 then
			bytes &= c
		elsif c < #800 then
			bytes &= {#C0 + floor(c / 64), #80 + remainder(c, 64)}
		elsif c < #10000 then
			bytes &= {#E0 + floor(c / 4096), #80 + remainder(floor(c / 64), 64),
				#80 + remainder(c, 64)}
		else
			bytes &= {#F0 + floor(c / 262144), #80 + remainder(floor(c / 4096), 64),
				#80 + remainder(floor(c / 64), 64), #80 + remainder(c, 64)}
		end if
	end for
	return bytes
end function

export function bytes_to_text(sequence bytes)
	return bytes -- Euphoria 4.1 reads and writes bytes
end function

export enum
	A_LETTER = 1,
	A_CAPITAL,
	A_SMALL_LETTER,
	SHOWN

export function all_of_kind(object x, integer kind, sequence ascii)
	if atom(x) then
		x = {x}
	end if
	for i = 1 to length(x) do
		if not integer(x[i]) or x[i] < 0 or x[i] > 127 or not ascii[x[i] + 1] then
			return 0
		end if
	end for
	return length(x) > 0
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

ifdef EU4_1 then
function near_number(sequence text)
	atom number = 0, exponent = 0, places = 0
	integer sign = 1, part = 0
	for i = 1 to length(text) do
		integer digit = find(text[i], "0123456789") - 1
		if digit >= 0 and part = 2 then
			exponent = exponent * 10 + digit
		elsif digit >= 0 then
			number = number * 10 + digit
			places += part
		elsif text[i] = '.' and part = 0 then
			part = 1
		elsif find(text[i], "eE") and part < 2 then
			part = 2
		elsif text[i] = '-' then
			sign = -1
		elsif text[i] != '+' then
			return ""
		end if
	end for
	return number * power(10, sign * exponent - places)
end function
end ifdef

export function plain_number(sequence text, integer decimal_mark)
-- The numbers in the source must come out as neuc itself reads them, or it would not
-- translate itself to the same C twice. Any Neuphoria can read JSON, which is exact.
	integer sign = 1, first
	object parsed
	if length(text) and find(text[1], "+-") then
		if text[1] = '-' then
			sign = -1
		end if
		text = text[2 .. $]
	end if
	first = find(decimal_mark, text)
	if first then
		text[first] = '.'
		if first = length(text) or not find(text[first + 1], "0123456789") then
			text = text[1 .. first] & '0' & text[first + 1 .. $]
		end if
	end if
	-- JSON has no zeros in front, but it needs a digit before the point
	first = 1
	while first < length(text) and text[first] = '0' and find(text[first + 1], "0123456789") do
		first += 1
	end while
	text = text[first .. $]
	if length(text) and text[1] = '.' then
		text = '0' & text
	end if
	if length(text) = 0 or not find(text[1], "0123456789") then
		return ""
	end if
	ifdef EU4_1 then
		-- Euphoria itself: near enough for a neuc that will translate itself again
		parsed = near_number(text)
	elsedef
		parsed = machine_func(112, text)
	end ifdef
	if atom(parsed) then
		return sign * parsed
	end if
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

-- 0: one character at a time
export function read_some(integer fn, integer n)
	return 0
end function

export function all_matches_of(object re, sequence text, integer options, integer from,
		integer groups)
	sequence matches = {}
	object found
	while 1 do
		found = machine_func(70, {re, text, length(text), options, from, groups})
		if atom(found) then
			return matches
		end if
		matches = append(matches, found)
		for i = 1 to length(found) do
			for k = 1 to 2 do
				if found[i][k] >= from then
					from = found[i][k] + 1
				end if
			end for
		end for
		if from > length(text) then
			return matches
		end if
	end while
end function

export function first_places(sequence items, sequence set)
	for i = 1 to length(items) do
		items[i] = find(items[i], set)
	end for
	return items
end function

-- there are no strings in 4.1.0: a string is what string() is true of
export function is_string(object x)
	return 0
end function

export function to_string(object x)
	return x
end function

export function quoted(object s)
	return s
end function

-- the type that is built into Neuphoria, as far as 4.1.0 can have it
export type string(object x)
	if not sequence(x) then
		return 0
	end if
	for i = 1 to length(x) do
		if not integer(x[i]) or x[i] < 0 or x[i] > #10FFFF then
			return 0
		end if
	end for
	return 1
end type

-- x as a string if model is one and x can be
export function like(object x, object model)
	if is_string(model) then
		return to_string(x)
	end if
	return x
end function

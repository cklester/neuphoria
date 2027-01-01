--****
-- # Working with sequences
namespace stdseq

include std/error.e
include std/types.e
include std/search.e
include std/seqops.e
include std/sort.e

--****
-- ## Constants

public enum
	ADD_PREPEND,
	ADD_APPEND,
	ADD_SORT_UP,
	ADD_SORT_DOWN

public constant
	ROTATE_LEFT  = 1,
	ROTATE_RIGHT = -1

--****
-- ## Basics

--**
-- Says whether two objects have shapes that go together, so that `a + b` and the like work on
-- them.
--
-- Parameters:
-- - `a`, `b`: the two objects
--
-- Returns:
-- 1 or 0. An atom goes with everything. Two sequences must have the same length, and so must the
-- sequences inside them.
--
-- Example:
-- ```
-- ? binop_ok({1, 2, 3}, {4, 5})             -- 0
-- ? binop_ok({1, 2, 3}, 4)                  -- 1
-- ? binop_ok({1, 2, 3}, {4, {5, 6}, 7})     -- 1
-- ```
--
-- See Also:
-- [`series`]

public function binop_ok(object a, object b)
	if atom(a) or atom(b) then
		return 1
	end if
	
	if length(a) != length(b) then
		return 0
	end if
	
	for i = 1 to length(a) do
		if not binop_ok(a[i], b[i]) then
			return 0
		end if
	end for
	
	return 1
end function

--**
-- Gets an element from deep inside a sequence.
--
-- Parameters:
-- - `source`: the sequence
-- - `indexes`: the way to the element: `{5, 2, 3}` is `source[5][2][3]`. The last one can be a
--   pair, for a slice: `{5, 2, {1, 2}}` is `source[5][2][1 .. 2]`
--
-- Errors:
-- The program stops if there is no such element. [`get_in`] gives a value of your choice instead,
-- and works with maps too.
--
-- Example:
-- ```
-- sequence s = {0, 1, {"abc", "def"}, 6}
-- ? fetch(s, {3, 2, 1})           -- 'd'
-- ? fetch(s, {3, 2, {2, 3}})      -- "ef"
-- ```
--
-- See Also:
-- [`store`], [`get_in`]

public function fetch(sequence source, sequence indexes)
	object x

	for i=1 to length(indexes)-1 do
		source = source[indexes[i]]
	end for
	x = indexes[$]
	if atom(x) then
		return source[x]
	else
		return source[x[1]..x[2]]
	end if
end function

--**
-- Changes an element deep inside a sequence.
--
-- Parameters:
-- - `target`: the sequence
-- - `indexes`: the way to the element, as for [`fetch`]. If the last one is a pair, a slice is
--   changed
-- - `x`: what to put there
--
-- Returns:
-- A changed copy. To change a variable, assign the result to it: `s = store(s, ...)`.
--
-- Errors:
-- The program stops if there is no such element.
--
-- Example:
-- ```
-- sequence s = {0, 1, {"abc", "def"}, 6}
-- ? store(s, {3, 2, 1}, 'D')      -- {0, 1, {"abc", "Def"}, 6}
-- ```
--
-- See Also:
-- [`fetch`], [`set_in`]

public function store(sequence target, sequence indexes, object x)
	sequence partials,result,branch
	object last_idx

	if length(indexes) = 1 then
		target[indexes[1]] = x
		return target
	end if

	partials = repeat(target,length(indexes)-1)
	branch = target
	for i=1 to length(indexes)-1 do
		branch=branch[indexes[i]]
		partials[i]=branch
	end for

	last_idx = indexes[$]
	if atom(last_idx) then
		branch[last_idx]=x
	else
		branch[last_idx[1]..last_idx[2]]=x
	end if

	partials = prepend(partials,0) -- avoids computing temp=i+1 a few times

	for i=length(indexes)-1 to 2 by -1 do
		result = partials[i]
		result[indexes[i]] = branch
		branch = result
	end for
	target[indexes[1]] = branch
	return target
end function

--**
-- Says whether a sequence has an element at a position.
--
-- Parameters:
-- - `st`: the sequence
-- - `x`: the position
--
-- Returns:
-- 1 if `st[x]` works, or 0.
--
-- Example:
-- ```
-- ? valid_index({51, 27, 33}, 3)      -- 1
-- ? valid_index({51, 27, 33}, 4)      -- 0
-- ```

public function valid_index(sequence st, object x)
	if not atom(x) then
		return 0
	end if
	if x < 1 then
		return 0
	end if
	if floor(x) > length(st) then
		return 0
	end if
	return 1
end function

--**
-- Moves the elements of a sequence to the left or to the right. Those that fall off at one end
-- come back at the other.
--
-- Parameters:
-- - `source`: the sequence
-- - `shift`: `ROTATE_LEFT` or `ROTATE_RIGHT`, for one place. For more, multiply it:
--   `ROTATE_LEFT * 5`
-- - `start`, `stop`: to rotate only this part. Without them it is the whole sequence
--
-- Errors:
-- The program stops if `start` is before `stop` and one of them is no position in `source`.
--
-- Example:
-- ```
-- ? rotate({1, 2, 3, 4, 5}, ROTATE_LEFT)            -- {2, 3, 4, 5, 1}
-- ? rotate({1, 2, 3, 4, 5}, ROTATE_RIGHT * 2)       -- {4, 5, 1, 2, 3}
-- ? rotate({1, 2, 3, 4, 5}, ROTATE_LEFT, 2, 4)      -- {1, 3, 4, 2, 5}
-- ```

public function rotate(sequence source, integer shift, integer start=1, integer stop=length(source))
	sequence shifted
	integer len
	integer lSize

	if start >= stop or length(source)=0 or not shift then
		return source
	end if

	if not valid_index(source, start) then
		error:crash("sequence:rotate(): invalid 'start' parameter %d", start)
	end if

	if not valid_index(source, stop) then
		error:crash("sequence:rotate(): invalid 'stop' parameter %d", stop)
	end if

	len = stop - start + 1
	lSize = remainder(shift, len)
	if lSize = 0 then
		return source
	end if

	if lSize < 0 then -- convert right shift to left shift
		lSize += len
	end if

	shifted = source[start .. start + lSize-1]
	source[start .. stop - lSize] = source[start + lSize .. stop]
	source[stop - lSize + 1.. stop] = shifted
	return source
end function

--**
-- Turns rows into columns.
--
-- Parameters:
-- - `source`: the rows. An atom counts as a row with one element
-- - `cols`: the number of a column, or a list of them. Without it you get all
-- - `defval`: what to put where a row is too short
--
-- Returns:
-- A sequence of columns, also if there is only one.
--
-- Example:
-- ```
-- ? columnize({{1, 2}, {3, 4}, {5, 6}})             -- {{1, 3, 5}, {2, 4, 6}}
-- ? columnize({{1, 2}, {3, 4}, {5, 6, 7}})          -- {{1, 3, 5}, {2, 4, 6}, {0, 0, 7}}
-- ? columnize({{1, 2}, {3, 4}, {5, 6, 7}}, 2)       -- {{2, 4, 6}}
-- ? columnize({{1, 2}, {3, 4}}, {2, 1})             -- {{2, 4}, {1, 3}}
-- ? columnize({{1, 2}, {3}}, {}, -1)                -- {{1, 3}, {2, -1}}
-- ? columnize({"abc", "def", "ghi"})                -- {"adg", "beh", "cfi"}
-- ```
--
-- See Also:
-- [`vslice`], [`project`]

public function columnize(sequence source, object cols = {}, object defval = 0)
	sequence result
	sequence collist

	if sequence(cols) then
		collist = cols
	else
		collist = {cols}
	end if

	if length(collist) = 0 then
		cols = 0
		for i = 1 to length(source) do
			if cols < length(source[i]) then
				cols = length(source[i])
			end if
		end for
		for i = 1 to cols do
			collist &= i
		end for
	end if

	result = repeat({}, length(collist))
	for i = 1 to length(collist) do
		integer col = collist[i]
		for j = 1 to length(source) do
			if sequence(source[j]) and length(source[j]) < col then
				result[i] = append(result[i], defval)
			else
				if atom(source[j]) then
					result[i] = append(result[i], source[j])
				else
					result[i] = append(result[i], source[j][col])
				end if
			end if
		end for
	end for

	return result
end function


constant M_ROUTINE_INFO = 114

function takes_one(object rid)
-- does this function have only one parameter, so that it does not get the user data?
	object info = machine_func(M_ROUTINE_INFO, rid)
	return sequence(info) and info[2] = 1
end function

--**
-- Calls a function for each element, and gives a sequence of the results.
--
-- Parameters:
-- - `source`: the sequence
-- - `rid`: the function: its name, without parentheses. It gets an element, and also `userdata`
--   if it has a second parameter
-- - `userdata`: anything that the function needs besides the element
--
-- Example:
-- ```
-- include std/text.e
--
-- function greet(sequence name, sequence mark)
-- 	return "Hello, " & name & mark
-- end function
--
-- ? apply({"ann", "bob"}, proper)          -- {"Ann", "Bob"}
-- ? apply({"Ann", "Bob"}, greet, "!")      -- {"Hello, Ann!", "Hello, Bob!"}
-- ```
--
-- See Also:
-- [`filter`], [`transform`], [`build_list`]

public function apply(sequence source, object rid, object userdata = {})
	if takes_one(rid) then
		for a = 1 to length(source) do
			source[a] = call_func(rid, {source[a]})
		end for
		return source
	end if
	for a = 1 to length(source) do
		source[a] = call_func(rid, {source[a], userdata})
	end for
	return source
end function

--**
-- Replaces elements by others: what is in one list becomes what is at the same place in another.
--
-- Parameters:
-- - `source_arg`: the sequence, or an atom
-- - `from_set`: what to replace
-- - `to_set`: what to put in its place
-- - `one_level`: with 0, atoms are replaced at every depth. With 1, only the elements of
--   `source_arg` itself are, and they can be sequences
--
-- Example:
-- ```
-- ? mapping("The Cat in the Hat", "aeiou", "AEIOU")                -- "ThE CAt In thE HAt"
-- ? mapping({"one", "two"}, {"one", "two"}, {"uno", "dos"}, 1)     -- {"uno", "dos"}
-- ```
--
-- See Also:
-- [`transmute`], [`match_replace`]

public function mapping(object source_arg, sequence from_set, sequence to_set, integer one_level = 0)
	integer pos

	if atom(source_arg) then
		pos = find(source_arg, from_set)
		if pos >= 1  and pos <= length(to_set) then
			source_arg = to_set[pos]
		end if
	else
		sequence places = {}
		if length(from_set) > MANY_DIFFERENT and length(source_arg) > MANY_DIFFERENT then
			places = seqops:first_places(source_arg, from_set)
		end if
		for i = 1 to length(source_arg) do
			if atom(source_arg[i]) or one_level then
				if length(places) then
					pos = places[i]
				else
					pos = find(source_arg[i], from_set)
				end if
				if pos >= 1  and pos <= length(to_set) then
					source_arg[i] = to_set[pos]
				end if
			else
				source_arg[i] = mapping(source_arg[i], from_set, to_set)
			end if
		end for
	end if

	return source_arg
end function

--****
-- Built-in: function length(object target)
-- Gives the number of elements of a sequence, or the number of characters of a text. The length
-- of an atom is 1.
--
-- It is a fast operation, however long the sequence is.
--
-- Example:
-- ```
-- ? length({{1, 2}, {3, 4}, {5, 6}})      -- 3
-- ? length("")                            -- 0
-- ? length(3.14)                          -- 1
-- ```

--**
-- Turns a sequence around.
--
-- Parameters:
-- - `target`: the sequence. An atom stays as it is
-- - `pFrom`, `pTo`: to turn only this part. 0 is the last element, -1 the one before it, and so on
--
-- Only the elements of `target` itself change places, not those of sequences inside it.
--
-- Example:
-- ```
-- ? reverse({1, 3, 5, 7})               -- {7, 5, 3, 1}
-- ? reverse({1, 3, 5, 7, 9}, 2)         -- {1, 9, 7, 5, 3}
-- ? reverse({1, 3, 5, 7, 9}, 2, -1)     -- {1, 7, 5, 3, 9}
-- ? reverse({"abc", "def"})             -- {"def", "abc"}
-- ```

public function reverse(object target, integer pFrom = 1, integer pTo = 0)
	integer uppr, n, lLimit
	sequence t

	n = length(target)
	if n < 2 then
		return target
	end if
	if pFrom < 1 then
		pFrom = 1
	end if
	if pTo < 1 then
		pTo = n + pTo
	end if
	if pTo < pFrom or pFrom >= n then
		return target
	end if
	if pTo > n then
		pTo = n
	end if

	lLimit = floor((pFrom+pTo-1)/2)
	t = target
	uppr = pTo
	for lowr = pFrom to lLimit do
		t[uppr] = target[lowr]
		t[lowr] = target[uppr]
		uppr -= 1
	end for
	return t
end function

--**
-- Puts the elements of a sequence in a random order.
--
-- Example:
-- ```
-- ? shuffle({1, 2, 3, 4})      -- such as {3, 1, 4, 2}
-- ```
--
-- See Also:
-- [`rand`], [`set_rand`]

public function shuffle(object seq)
-- 1963 shuffle algorithm written by L.E. Moses and R.V. Oakford

	for toIdx = length(seq) to 2 by -1 do
		-- Get a random spot in the remaining items
		integer fromIdx = rand(toIdx)

		-- Swap the newly picked item with whatever is at the receiving spot
		object swapValue = seq[fromIdx]

		seq[fromIdx] = seq[toIdx]
		seq[toIdx] = swapValue

	end for

	return seq
end function

--****
-- ## Making sequences

--**
-- Makes a sequence in which each element is the one before plus a number, or times a number.
--
-- Parameters:
-- - `start`: the first element
-- - `increment`: what to add, or to multiply by
-- - `count`: how many elements
-- - `op`: `'+'` or `'*'`
--
-- Returns:
-- The sequence. It is 0 if `count` is negative, `op` is something else, or `start` and
-- `increment` do not go together: see [`binop_ok`].
--
-- Example:
-- ```
-- ? series(1, 4, 5)                     -- {1, 5, 9, 13, 17}
-- ? series(1, 2, 6, '*')                -- {1, 2, 4, 8, 16, 32}
-- ? series({1, 2, 3}, 4)                -- {{1, 2, 3}, {5, 6, 7}}
-- ? series({1, 2, 3}, {4, -1, 10})      -- {{1, 2, 3}, {5, 1, 13}}
-- ```
--
-- See Also:
-- [`repeat_pattern`]

public function series(object start, object increment, integer count = 2, integer op = '+')
	sequence result

	if count < 0 then
		return 0
	end if
	
	if not binop_ok(start, increment) then
		return 0
	end if
	
	if count = 0 then
		return {}
	end if
	
	result = repeat(0, count )
	result[1] = start
	switch op do
		case '+' then
			for i = 2 to count  do
				start += increment
				result[i] = start
			end for
			
		case '*' then
			for i = 2 to count do
				start *= increment
				result[i] = start
			end for
			
		case else
			return 0
	end switch
	return result
end function

--**
-- Joins a sequence to itself a number of times.
--
-- Parameters:
-- - `pattern`: the sequence
-- - `count`: how many times. If it is less than 1, the result is empty
--
-- Example:
-- ```
-- ? repeat_pattern({1, 2, 5}, 3)      -- {1, 2, 5, 1, 2, 5, 1, 2, 5}
-- ? repeat_pattern("ab", 2)           -- "abab"
-- ```
--
-- See Also:
-- [`repeat`]

public function repeat_pattern(object pattern, integer count)
	integer ls
	sequence result

	if count<=0 then
		return head(pattern, 0)
	end if
	ls = length(pattern)
	count *= ls
	result=repeat(0,count)
	for i=1 to count by ls do
		result[i..i+ls-1] = pattern
	end for
	return seqops:like(result, pattern)
end function

--****
-- Built-in: function repeat(object item, atom count)
-- Makes a sequence that has the same element a number of times.
--
-- Parameters:
-- - `item`: the element
-- - `count`: how many times, 0 or more
--
-- If `item` is a sequence, it is in memory only once, however large `count` is. When one of the
-- elements is changed, only that one gets a copy of its own.
--
-- Example:
-- ```
-- ? repeat(0, 5)               -- {0, 0, 0, 0, 0}
-- ? repeat('-', 3)             -- "---"
-- ? repeat("ab", 3)            -- {"ab", "ab", "ab"}
-- ? repeat(repeat(0, 3), 2)    -- {{0, 0, 0}, {0, 0, 0}}
-- ```
--
-- See Also:
-- [`repeat_pattern`], [`series`]

--****
-- ## Adding

--****
-- Built-in: function append(sequence target, object x)
-- Adds one element at the end of a sequence.
--
-- Parameters:
-- - `target`: the sequence
-- - `x`: the new element
--
-- The result is always one longer. That is the difference with [&](../language/expressions.md#joining),
-- which adds each element of `x` if that is a sequence.
--
-- It is fast to let a sequence grow in this way: `s = append(s, x)`.
--
-- Example:
-- ```
-- ? append({"ann"}, "bob")      -- {"ann", "bob"}
-- ? {"ann"} & "bob"             -- {"ann", 'b', 'o', 'b'}
-- ? append({1, 2}, 3)           -- {1, 2, 3}
-- ```
--
-- See Also:
-- [`prepend`], [`insert`]

--****
-- Built-in: function prepend(sequence target, object x)
-- Adds one element at the start of a sequence.
--
-- Parameters:
-- - `target`: the sequence
-- - `x`: the new element
--
-- The result is always one longer. That is the difference with [&](../language/expressions.md#joining),
-- which adds each element of `x` if that is a sequence.
--
-- It is fast to let a sequence grow in this way: `s = prepend(s, x)`.
--
-- Example:
-- ```
-- ? prepend({1, 2, 3}, {0, 0})      -- {{0, 0}, 1, 2, 3}
-- ? {0, 0} & {1, 2, 3}              -- {0, 0, 1, 2, 3}
-- ```
--
-- See Also:
-- [`append`], [`insert`]


--****
-- Built-in: function insert(sequence target, object what, integer index)
-- Puts one element into a sequence. What is there and after it moves up.
--
-- Parameters:
-- - `target`: the sequence
-- - `what`: the new element
-- - `index`: the position that it gets
--
-- The result is always one longer. To put in each element of `what`, such as a word into a text,
-- use [`splice`].
--
-- Example:
-- ```
-- ? insert({10, 30, 40}, 20, 2)         -- {10, 20, 30, 40}
-- ? insert({"ann", "cas"}, "bob", 2)    -- {"ann", "bob", "cas"}
-- ```
--
-- See Also:
-- [`splice`], [`remove`], [`append`], [`prepend`]

--****
-- Built-in: function splice(sequence target, object what, integer index)
-- Puts the elements of one sequence into another. What is there and after it moves up.
--
-- Parameters:
-- - `target`: the sequence
-- - `what`: the elements to put in, or an atom
-- - `index`: the position that the first one gets
--
-- Example:
-- ```
-- ? splice("John Doe", " Middle", 5)      -- "John Middle Doe"
-- ? splice({10, 40}, {20, 30}, 2)         -- {10, 20, 30, 40}
-- ```
--
-- See Also:
-- [`insert`], [`remove`], [`replace`]

--**
-- Makes a sequence longer by adding an element at the start, as often as needed.
--
-- Parameters:
-- - `target`: the sequence
-- - `size`: the length that it should have at least. If it is longer, it stays as it is
-- - `ch`: what to add
--
-- Example:
-- ```
-- ? pad_head("ABC", 6)           -- "   ABC"
-- ? pad_head("7", 3, '0')        -- "007"
-- ```
--
-- See Also:
-- [`pad_tail`], [`trim_head`]

public function pad_head(object target, integer size, object ch=' ')
	if size <= length(target) then
		return target
	end if

	return seqops:like(repeat(ch, size - length(target)), target) & target
end function

--**
-- Makes a sequence longer by adding an element at the end, as often as needed.
--
-- Parameters:
-- - `target`: the sequence
-- - `size`: the length that it should have at least. If it is longer, it stays as it is
-- - `ch`: what to add
--
-- Example:
-- ```
-- ? pad_tail("ABC", 6)           -- "ABC   "
-- ? pad_tail("ABC", 6, '.')      -- "ABC..."
-- ```
--
-- See Also:
-- [`pad_head`], [`trim_tail`]

public function pad_tail(object target, integer size, object ch=' ')
	if size <= length(target) then
		return target
	end if

	return target & seqops:like(repeat(ch, size - length(target)), target)
end function

--**
-- Adds an element to a sequence, unless it is already in it.
--
-- Parameters:
-- - `needle`: the element
-- - `haystack`: the sequence
-- - `pOrder`: where it goes
--
-- | `pOrder` | What happens |
-- | --- | --- |
-- | `ADD_PREPEND` | It comes first. This is the default |
-- | `ADD_APPEND` | It comes last |
-- | `ADD_SORT_UP` | It is added, and the whole is sorted |
-- | `ADD_SORT_DOWN` | The same, with the largest first |
--
-- Errors:
-- The program stops for another `pOrder`.
--
-- Example:
-- ```
-- ? add_item(1, {3, 4, 2})                     -- {1, 3, 4, 2}
-- ? add_item(1, {3, 4, 2}, ADD_APPEND)         -- {3, 4, 2, 1}
-- ? add_item(1, {3, 4, 2}, ADD_SORT_UP)        -- {1, 2, 3, 4}
-- ? add_item(1, {3, 4, 2}, ADD_SORT_DOWN)      -- {4, 3, 2, 1}
-- ? add_item(3, {3, 4, 2})                     -- {3, 4, 2}
-- ```
--
-- See Also:
-- [`remove_item`]

public function add_item(object needle, sequence haystack, integer pOrder = 1)
	if find(needle, haystack) then
		return haystack
	end if
	switch pOrder do
		case ADD_PREPEND then
			return prepend(haystack, needle)

		case ADD_APPEND then
			return append(haystack, needle)

		case ADD_SORT_UP then
			return stdsort:sort(append(haystack, needle))

		case ADD_SORT_DOWN then
			return stdsort:sort(append(haystack, needle), stdsort:DESCENDING)

		case else
			error:crash("sequence.e:add_item() invalid Order argument '%d'", pOrder)
	end switch

	return haystack
end function

--**
-- Removes an element from a sequence. If it is there more than once, only the first goes.
--
-- Parameters:
-- - `needle`: the element. If it is not there, nothing changes
-- - `haystack`: the sequence
--
-- Example:
-- ```
-- ? remove_item(1, {3, 1, 4, 1})      -- {3, 4, 1}
-- ? remove_item(5, {3, 1, 4, 1})      -- {3, 1, 4, 1}
-- ```
--
-- See Also:
-- [`remove_all`], [`remove`], [`add_item`]

public function remove_item(object needle, sequence haystack)
	integer lIdx
	
	lIdx = find(needle, haystack)
	if not lIdx then
		return haystack
	end if
	
	if lIdx = 1 then
		return haystack[2 .. $]
		
	elsif lIdx = length(haystack) then
		return haystack[1 .. $-1]
		
	else
		return haystack[1 .. lIdx - 1] & haystack[lIdx + 1 .. $]
	end if
end function

--****
-- ## Taking, removing and replacing

--****
-- Built-in: function head(sequence source, atom size=1)
-- Gives the first elements of a sequence.
--
-- Parameters:
-- - `source`: the sequence
-- - `size`: how many. If there are fewer, you get all
--
-- Example:
-- ```
-- ? head("John Doe", 4)               -- "John"
-- ? head("John Doe", 50)              -- "John Doe"
-- ? head({1, 5.4, "John", 30})        -- {1}
-- ```
--
-- See Also:
-- [`tail`], [`mid`], [`slice`]

--****
-- Built-in: function tail(sequence source, atom size=length(source) - 1)
-- Gives the last elements of a sequence.
--
-- Parameters:
-- - `source`: the sequence
-- - `size`: how many. If there are fewer, you get all. Without it you get all but the first
--
-- Example:
-- ```
-- ? tail("John Doe", 3)               -- "Doe"
-- ? tail("John Doe", 50)              -- "John Doe"
-- ? tail({1, 5.4, "John", 30})        -- {5.4, "John", 30}
-- ```
--
-- See Also:
-- [`head`], [`mid`], [`slice`]

--**
-- Gives a part of a sequence, from a position and with a length. If you know where the part ends,
-- use `source[start .. stop]` or [`slice`].
--
-- Parameters:
-- - `source`: the sequence
-- - `start`: where the part starts. Below 1 it is 1
-- - `len`: how many elements. If there are fewer, you get those. If it is negative, the length of
--   `source` is added to it
--
-- Errors:
-- The program stops if `len` is negative and `source` is shorter than that.
--
-- Example:
-- ```
-- ? mid("John Middle Doe", 6, 6)            -- "Middle"
-- ? mid("John Middle Doe", 6, 50)           -- "Middle Doe"
-- ? mid({1, 5.4, "John", 30}, 2, 2)         -- {5.4, "John"}
-- ```
--
-- See Also:
-- [`head`], [`tail`], [`slice`]

public function mid(sequence source, atom start, atom len)
	if len<0 then
		len += length(source)
		if len<0 then
			error:crash("mid(): len was %d and should be greater than %d.",
				{len-length(source),-length(source)})
	end if
			end if
	if start > length(source) or len=0 then
		return ""
	end if
	if start<1 then
		start=1
	end if
	if start+len-1 >= length(source) then
		return source[start..$]
	else
		return source[start..len+start-1]
	end if
end function

--**
-- Gives a part of a sequence, as `source[start .. stop]` does, but a position that is too small
-- or too large is no error.
--
-- Parameters:
-- - `source`: the sequence
-- - `start`: the first element. Below 1 it is 1
-- - `stop`: the last one. 0 is the end, -1 the one before it, and so on. Past the end it is the end
--
-- Returns:
-- The part. It is empty if `start` comes after `stop`.
--
-- Example:
-- ```
-- ? slice("John Doe", 6, 50)             -- "Doe"
-- ? slice({1, 2, 3, 4, 5}, 2, -1)        -- {2, 3, 4}
-- ? slice({1, 2, 3, 4, 5}, 2)            -- {2, 3, 4, 5}
-- ? slice({1, 2, 3, 4, 5}, , 4)          -- {1, 2, 3, 4}
-- ```
--
-- See Also:
-- [`head`], [`tail`], [`mid`]

public function slice(sequence source, atom start = 1, atom stop = 0)
		
	if stop < 1 then 
		stop += length(source) 
		
	elsif stop > length(source) then 
		stop = length(source) 
		
	end if
		
	if start < 1 then 
		start = 1 
	end if
	
	if start > stop then
		return ""
	end if

	return source[start..stop]
end function

--**
-- Gives one column of a list of rows.
--
-- Parameters:
-- - `source`: the rows
-- - `colno`: the number of the column
-- - `error_control`: what to do if a row is too short. With 0, the program stops. With another
--   atom, the result ends before that row. If it is a sequence, its elements are used in turn for
--   the missing ones
--
-- Errors:
-- The program stops if `colno` is less than 1.
--
-- Example:
-- ```
-- ? vslice({{5, 1}, {6, 2}, {7, 3}}, 2)             -- {1, 2, 3}
-- ? vslice({{5, 1}, {6}, {7, 3}}, 2, 1)             -- {1}
-- ? vslice({{5, 1}, {6}, {7, 3}}, 2, {0})           -- {1, 0, 3}
-- ```
--
-- See Also:
-- [`columnize`], [`project`]

public function vslice(sequence source, atom colno, object error_control=0)
	integer substitutes, current_sub

	if colno < 1 then
		error:crash("sequence:vslice(): colno should be a valid index, but was %d",colno)
	end if

	if atom(error_control) then
		substitutes =-(not error_control)
	else
		substitutes = length(error_control)
		current_sub = 0
	end if

	for i = 1 to length(source) do
		if colno > length(source[i]) then
			if substitutes = -1 then
				error:crash("sequence:vslice(): colno should be a valid index on the %d-th element, but was %d", {i, colno})
			elsif substitutes = 0 then
				return source[1..i-1]
			else
				current_sub += 1
				if current_sub > length(error_control) then
					current_sub = 1
				end if
				source[i] = error_control[current_sub]
				
			end if
		else
			if sequence(source[i]) then
				source[i] = source[i][colno]
			end if
		end if
	end for

	return source
end function

--****
-- Built-in: function remove(sequence target, atom start, atom stop=start)
-- Removes an element, or all from one position to another.
--
-- Parameters:
-- - `target`: the sequence
-- - `start`: the position of the element, or of the first one
-- - `stop`: the position of the last one
--
-- Example:
-- ```
-- ? remove("Johnn Doe", 4)                -- "John Doe"
-- ? remove("John Middle Doe", 6, 12)      -- "John Doe"
-- ? remove({1, 2, 3, 3, 4}, 4)            -- {1, 2, 3, 4}
-- ```
--
-- See Also:
-- [`remove_all`], [`remove_item`], [`replace`], [`insert`]


--**
-- Writes one sequence over another, from a position on. It can also stick out, or come before or
-- after it with a gap.
--
-- Parameters:
-- - `target`: the sequence to write over
-- - `source`: what to write
-- - `start`: the position in `target` where it starts. 0 is just before the first element
-- - `filler`: what to put in a gap
--
-- Example:
-- ```
-- ? patch("John Doe", "abc", 6)             -- "John abc"
-- ? patch("John Doe", "abc", 7)             -- "John Dabc"
-- ? patch("John Doe", "abc", 11, '.')       -- "John Doe..abc"
-- ? patch("John Doe", "abc", -1)            -- "abcohn Doe"
-- ? patch("John Doe", "abc", -4, '.')       -- "abc..John Doe"
-- ```
--
-- See Also:
-- [`replace`], [`splice`]

public function patch(sequence target, sequence source, integer start, object filler = ' ')
	if start + length(source) <= 0 then
		return seqops:like(source & repeat(filler, -start-length(source)+1) & target, target)
	elsif start + length(source) <= length(target) then
		if start<=0 then
			return source & target[start+length(source)..$]
		else
        	return target[1..start-1] & source &  target[start+length(source)..$]
        end if
	elsif start <= 1 then
		return source
	elsif start <= length(target)+1 then
		return target[1..start-1] & source
	else
		return seqops:like(target & repeat(filler,start-length(target)-1) & source, target)
	end if
end function

--**
-- Removes an element as often as it is in a sequence.
--
-- Parameters:
-- - `needle`: the element
-- - `haystack`: the sequence
--
-- It is for one element, so to remove a word from a text use [`match_replace`].
--
-- Example:
-- ```
-- ? remove_all(1, {1, 2, 4, 1, 3})              -- {2, 4, 3}
-- ? remove_all('x', "I'm toox sexcretx")        -- "I'm too secret"
-- ```
--
-- See Also:
-- [`remove_item`], [`retain_all`], [`filter`]

public function remove_all(object needle, sequence haystack)
	integer found = find( needle, haystack ), from = 1
	sequence result

	if not found then
		return haystack
	end if
	result = head( haystack, 0 )
	while found do
		result &= haystack[from .. found - 1]
		from = found + 1
		found = find( needle, haystack, from )
	end while
	return result & haystack[from .. $]
end function

--**
-- Keeps only the elements that are in a list.
--
-- Parameters:
-- - `needles`: what to keep
-- - `haystack`: the sequence
--
-- Example:
-- ```
-- ? retain_all({1, 3, 5}, {1, 2, 4, 1, 3})               -- {1, 1, 3}
-- ? retain_all("0123456789", "+34 (04) 555-44392")       -- "340455544392"
-- ```
--
-- See Also:
-- [`remove_all`], [`filter`]

public function retain_all(object needles, sequence haystack)
	integer kept = 0
	sequence result

	if atom(needles) then
		needles = {needles}
	end if
	if length(needles) = 0 then
		return {}
	end if
	if length(haystack) = 0 then
		return {}
	end if

	if length(needles) > MANY_DIFFERENT and length(haystack) > MANY_DIFFERENT then
		return only_in(haystack, needles, 1)
	end if

	result = haystack
	for i = 1 to length(haystack) do
		if find(haystack[i], needles) then
			kept += 1
			result[kept] = haystack[i]
		end if
	end for
	return result[1 .. kept]
end function

--**
-- Keeps only the elements that pass a test.
--
-- Parameters:
-- - `source`: the sequence
-- - `rid`: the test: the name of a function, without parentheses, or one of the texts below. The
--   function gets an element, and also `userdata` if it has a second parameter. What it returns
--   says whether the element stays: 0 is no
-- - `userdata`: what to compare with
-- - `rangetype`: for `"in"` and `"out"`, says that `userdata` is a range
--
-- | Test | What stays |
-- | --- | --- |
-- | `"<"` or `"lt"` | What is less than `userdata` |
-- | `"<="` or `"le"` | What is less or equal |
-- | `"="`, `"=="` or `"eq"` | What is equal |
-- | `"!="` or `"ne"` | What is not equal |
-- | `">"` or `"gt"` | What is greater |
-- | `">="` or `"ge"` | What is greater or equal |
-- | `"in"` | What is in the list `userdata` |
-- | `"out"` | What is not in it |
--
-- With a `rangetype`, `userdata` is `{lowest, highest}`. A square bracket says that the limit
-- itself belongs to the range, and a round one that it does not: `"[]"`, `"[)"`, `"(]"` or `"()"`.
--
-- Example 1:
-- ```
-- function is_even(integer n)
-- 	return n % 2 = 0
-- end function
--
-- function divides(integer n, integer d)
-- 	return n % d = 0
-- end function
--
-- sequence data = {5, 8, 20, 19, 3, 2, 10}
-- ? filter(data, is_even)                    -- {8, 20, 2, 10}
-- ? filter(data, divides, 5)                 -- {5, 20, 10}
-- ? filter(data, ">", 8)                     -- {20, 19, 10}
-- ? filter(data, "in", {3, 4, 5, 6})         -- {5, 3}
-- ? filter(data, "in", {3, 8}, "[]")         -- {5, 8, 3}
-- ? filter(data, "in", {3, 8}, "()")         -- {5}
-- ? filter(data, "out", {3, 8}, "[]")        -- {20, 19, 2, 10}
-- ```
--
-- Example 2:
-- ```
-- -- a short way to sort
-- function quicksort(sequence s)
-- 	if length(s) < 2 then
-- 		return s
-- 	end if
-- 	sequence others = tail(s)
-- 	return quicksort(filter(others, "<=", s[1])) & s[1] & quicksort(filter(others, ">", s[1]))
-- end function
--
-- ? quicksort({5, 4, 7, 2, 4})      -- {2, 4, 4, 5, 7}
-- ```
--
-- See Also:
-- [`apply`], [`retain_all`], [`remove_all`]

public function filter(sequence source, object rid, object userdata = {}, object rangetype = "")
	sequence dest
	integer idx

	if length(source) = 0 then
		return source
	end if
	dest = repeat(0, length(source))
	idx = 0
	switch rid do
		case "<", "lt" then
			for a = 1 to length(source) do
				if compare(source[a], userdata) < 0 then
					idx += 1
					dest[idx] = source[a]
				end if
			end for
		
		case "<=", "le" then
			for a = 1 to length(source) do
				if compare(source[a], userdata) <= 0 then
					idx += 1
					dest[idx] = source[a]
				end if
			end for
		
		case "=", "==", "eq" then
			for a = 1 to length(source) do
				if compare(source[a], userdata) = 0 then
					idx += 1
					dest[idx] = source[a]
				end if
			end for
		
		case "!=", "ne" then
			for a = 1 to length(source) do
				if compare(source[a], userdata) != 0 then
					idx += 1
					dest[idx] = source[a]
				end if
			end for
		
		case ">", "gt" then
			for a = 1 to length(source) do
				if compare(source[a], userdata) > 0 then
					idx += 1
					dest[idx] = source[a]
				end if
			end for
		
		case ">=", "ge" then
			for a = 1 to length(source) do
				if compare(source[a], userdata) >= 0 then
					idx += 1
					dest[idx] = source[a]
				end if
			end for
		
		case "in" then
			switch rangetype do
				case "" then
					if sequence(userdata) and length(userdata) > MANY_DIFFERENT
							and length(source) > MANY_DIFFERENT then
						return only_in(source, userdata, 1)
					end if
					for a = 1 to length(source) do
						if find(source[a], userdata)  then
							idx += 1
							dest[idx] = source[a]
						end if
					end for
					
				case "[]" then
					for a = 1 to length(source) do
						if compare(source[a], userdata[1]) >= 0 then
							if compare(source[a], userdata[2]) <= 0 then
								idx += 1
								dest[idx] = source[a]
							end if
						end if
					end for
					
				case "[)" then
					for a = 1 to length(source) do
						if compare(source[a], userdata[1]) >= 0 then
							if compare(source[a], userdata[2]) < 0 then
								idx += 1
								dest[idx] = source[a]
							end if
						end if
					end for
				case "(]" then
					for a = 1 to length(source) do
						if compare(source[a], userdata[1]) > 0 then
							if compare(source[a], userdata[2]) <= 0 then
								idx += 1
								dest[idx] = source[a]
							end if
						end if
					end for
				case "()" then
					for a = 1 to length(source) do
						if compare(source[a], userdata[1]) > 0 then
							if compare(source[a], userdata[2]) < 0 then
								idx += 1
								dest[idx] = source[a]
							end if
						end if
					end for

				case else
					-- ignore type
										
			end switch
		
		case "out" then
			switch rangetype do
				case "" then
					if sequence(userdata) and length(userdata) > MANY_DIFFERENT
							and length(source) > MANY_DIFFERENT then
						return only_in(source, userdata, 0)
					end if
					for a = 1 to length(source) do
						if not find(source[a], userdata)  then
							idx += 1
							dest[idx] = source[a]
						end if
					end for
					
				case "[]" then
					for a = 1 to length(source) do
						if compare(source[a], userdata[1]) < 0 then
							idx += 1
							dest[idx] = source[a]
						elsif compare(source[a], userdata[2]) > 0 then
							idx += 1
							dest[idx] = source[a]
						end if
					end for
					
				case "[)" then
					for a = 1 to length(source) do
						if compare(source[a], userdata[1]) < 0 then
							idx += 1
							dest[idx] = source[a]
						elsif compare(source[a], userdata[2]) >= 0 then
							idx += 1
							dest[idx] = source[a]
						end if
					end for
				case "(]" then
					for a = 1 to length(source) do
						if compare(source[a], userdata[1]) <= 0 then
							idx += 1
							dest[idx] = source[a]
						elsif compare(source[a], userdata[2]) > 0 then
							idx += 1
							dest[idx] = source[a]
						end if
					end for
				case "()" then
					for a = 1 to length(source) do
						if compare(source[a], userdata[1]) <= 0 then
							idx += 1
							dest[idx] = source[a]
						elsif compare(source[a], userdata[2]) >= 0 then
							idx += 1
							dest[idx] = source[a]
						end if
					end for
				case else
					-- ignore type
					
			end switch
		
		case else
			if takes_one(rid) then
				for a = 1 to length(source) do
					if call_func(rid, {source[a]}) then
						idx += 1
						dest[idx] = source[a]
					end if
				end for
				return seqops:like(dest[1..idx], source)
			end if
			for a = 1 to length(source) do
				if call_func(rid, {source[a], userdata}) then
					idx += 1
					dest[idx] = source[a]
				end if
			end for
	end switch
	return seqops:like(dest[1..idx], source)
end function

without warning strict
function filter_alpha(object elem, object ud)
	return t_alpha(elem)
end function

--**
-- A test for [`filter`] that keeps only letters, of any alphabet.
--
-- Example:
-- ```
-- ? filter("Room 101, 2nd floor", STDFLTR_ALPHA)      -- "Roomndfloor"
-- ```

public constant STDFLTR_ALPHA = routine_id("filter_alpha")

--****
-- Built-in: function replace(sequence target, object replacement, integer start, integer stop=start)
-- Puts something in the place of an element, or of all from one position to another.
--
-- Parameters:
-- - `target`: the sequence
-- - `replacement`: what comes there. If it is a sequence, each of its elements does. To put in a
--   sequence as one element, write braces around it
-- - `start`: the position of the element, or of the first one
-- - `stop`: the position of the last one
--
-- Example:
-- ```
-- ? replace("John Middle Doe", "Smith", 6, 11)        -- "John Smith Doe"
-- ? replace({1, 2, 3, 4}, 0, 2, 3)                    -- {1, 0, 4}
-- ? replace({"ann", "bob"}, {"cas"}, 2)               -- {"ann", "cas"}
-- ```
--
-- See Also:
-- [`splice`], [`remove`], [`match_replace`]

--**
-- Gives the elements at a list of positions.
--
-- Parameters:
-- - `source`: the sequence
-- - `indexes`: the positions, in any order. One can be there more than once
--
-- Errors:
-- The program stops for a position that `source` does not have.
--
-- Example:
-- ```
-- ? extract({11, 13, 15, 17}, {3, 1, 2, 1})      -- {15, 11, 13, 11}
-- ? extract("abcd", {4, 1})                      -- "da"
-- ```
--
-- See Also:
-- [`slice`], [`project`]

public function extract(sequence source, sequence indexes)
	object p

	for i = 1 to length(indexes) do
		p = indexes[i]
		if not valid_index(source,p) then
			error:crash("%d is not a valid index for the input sequence",p)
		end if
		indexes[i] = source[p]
	end for
	return seqops:like(indexes, source)
end function

--**
-- Takes the same elements from each row of a list, in groups.
--
-- Parameters:
-- - `source`: the rows
-- - `coords`: the groups: each is a list of positions, as for [`extract`]
--
-- Returns:
-- A row for each row of `source`, with a sequence for each group.
--
-- Example:
-- ```
-- ? project({"ABCD", "789"}, {{1, 2}, {3, 1}, {2}})
-- -- {{"AB", "CA", "B"}, {"78", "97", "8"}}
-- ```
--
-- See Also:
-- [`extract`], [`vslice`], [`columnize`]

public function project(sequence source, sequence coords)
	sequence result

	result = repeat( repeat(0, length(coords)), length(source) )
	for i = 1 to length(source) do
		for j = 1 to length(coords) do
			result[i][j] = extract(source[i], coords[j])
		end for
	end for
	return result
end function

--****
-- ## Splitting, joining and other shapes

--**
-- Cuts a text, or another sequence, at each separator.
--
-- Parameters:
-- - `st`: the text
-- - `delim`: the separator, which can be longer than one character. If it is `""`, each character
--   is a part
-- - `no_empty`: with 1, empty parts are left out
-- - `limit`: the largest number of cuts. 0 is no limit
--
-- Returns:
-- A sequence of the parts, without the separators. It is `{}` if `st` is empty.
--
-- Example:
-- ```
-- ? split("John Middle Doe")                  -- {"John", "Middle", "Doe"}
-- ? split("a, b, c", ", ")                    -- {"a", "b", "c"}
-- ? split("name=a=b", "=", 0, 1)              -- {"name", "a=b"}
-- ? split("a||b|", '|')                       -- {"a", "", "b", ""}
-- ? split("a||b|", '|', 1)                    -- {"a", "b"}
-- ? split("abc", "")                          -- {"a", "b", "c"}
-- ```
--
-- See Also:
-- [`split_any`], [`join`], [`breakup`]

public function split( sequence st, object delim=' ', integer no_empty = 0, integer limit=0)
	if length(st) = 0 then
		return {}
	end if

	if equal(delim, "") then
		-- Handle the simple case of split("123", ""), opposite is join({"1","2","3"}, "") -- "123"
		sequence pieces = repeat(0, length(st))
		for i = 1 to length(st) do
			pieces[i] = st[i .. i]
			limit -= 1
			if limit = 0 then
				return append(pieces[1 .. i],st[i+1 .. $])
			end if
		end for
		return pieces
	end if

	return seqops:split_at(st, delim, limit, no_empty)
end function

--**
-- Cuts a text, or another sequence, at each of several separators.
--
-- Parameters:
-- - `source`: the text
-- - `delim`: the separators: each element is one. Without it they are the comma, the space, the
--   tab and `|`
-- - `limit`: the largest number of cuts. 0 is no limit
-- - `no_empty`: with 1, empty parts are left out
--
-- The last two are in another order than those of [`split`].
--
-- Example:
-- ```
-- ? split_any("One,Two|Three Four")                  -- {"One", "Two", "Three", "Four"}
-- ? split_any("192.168.1.103:8080", ".:")            -- {"192", "168", "1", "103", "8080"}
-- ? split_any("One,Two|Three Four", , 2)             -- {"One", "Two", "Three Four"}
-- ? split_any(",One,,Two| Three", , , 1)             -- {"One", "Two", "Three"}
-- ```
--
-- See Also:
-- [`split`], [`join`], [`breakup`]

public function split_any(sequence source, object delim=", \t|", integer limit=0, integer no_empty=0)
	if length(delim) = 0 then
		return {source}
	end if

	return seqops:split_at_any(source, delim, limit, no_empty)
end function

--**
-- Joins texts, or other sequences, with a separator between them.
--
-- Parameters:
-- - `items`: the texts
-- - `delim`: the separator. For none, give `""`
--
-- Example:
-- ```
-- ? join({"John", "Middle", "Doe"})            -- "John Middle Doe"
-- ? join({"one", "two", "three"}, ", ")        -- "one, two, three"
-- ? join({"a", "b", "c"}, "")                  -- "abc"
-- ```
--
-- See Also:
-- [`split`], [`split_any`], [`flatten`]

public function join(sequence items, object delim=" ")
	return seqops:join_elements(items, delim)
end function

-- Style options for breakup()

public enum
	BK_LEN,
	BK_PIECES

--**
-- Cuts a sequence into parts of a size, or into a number of parts.
--
-- Parameters:
-- - `source`: the sequence
-- - `size`: a number, or a list with the length of each part
-- - `style`: what a number is. With `BK_LEN` it is the length of the parts, and the last one can
--   be shorter. With `BK_PIECES` it is how many parts there are. Their lengths differ by 1 at most, and
--   the longer ones come first
--
-- If `size` is a list and something is left, that becomes one more part. If it is a number below
-- 1, `source` is the only part.
--
-- Example:
-- ```
-- ? breakup("5545112133234454", 4)                      -- {"5545", "1121", "3323", "4454"}
-- ? breakup("12345", 2)                                 -- {"12", "34", "5"}
-- ? breakup({1, 2, 3, 4, 5, 6, 7}, 3, BK_PIECES)        -- {{1, 2, 3}, {4, 5}, {6, 7}}
-- ? breakup("20261231235959", {4, 2, 2})                -- {"2026", "12", "31", "235959"}
-- ```
--
-- See Also:
-- [`split`], [`join`]

public function breakup(sequence source, object size, integer style = BK_LEN)

	if atom(size) and not integer(size) then
		size = floor(size)
	end if

	-- Convert simple integer size into the 'customized' size format.
	if integer(size) then
		integer len
		integer rem
		if style = BK_LEN then
			if size < 1 or size >= length(source) then
				return {source}
			end if
			len = floor(length(source) / size)
			rem = remainder(length(source), size)
			size = repeat(size, len)
			if rem > 0 then
				size &= rem
			end if
		else
			if size > length(source) then
				size = length(source)
			end if
			if size < 1 then
				return {source}
			end if
			len = floor(length(source) / size)
			if len < 1 then
				len = 1
			end if
			rem = length(source) - (size * len)
			size = repeat(len, size)
			for i = 1 to length(size) do
				if rem = 0 then
					exit
				end if
				size[i] += 1
				rem -= 1
			end for
		end if
	end if


	-- Allocate the top level sequence.
	sequence ns = repeat(0, length(size))
	integer source_idx = 1

	-- Place each source element into its appropriate target sub-sequence.
	for i = 1 to length(size) do
		if source_idx <= length(source) then
			integer last = source_idx + size[i] - 1
			if last > length(source) then
				last = length(source)
			end if
			ns[i] = source[source_idx .. last]
			source_idx = last + 1
		else
			ns[i] = head(source, 0)
		end if
	end for

	--Handle any leftover data from source.
	if source_idx <= length(source) then
		ns = append(ns, source[source_idx .. $])
	end if

	return ns
end function

--**
-- Takes all elements out of the sequences that they are in, at every depth.
--
-- Parameters:
-- - `pSource`: the sequence
-- - `pDelim`: what to put after each sequence inside it, except the last one
--
-- Returns:
-- A sequence that has only atoms.
--
-- Example:
-- ```
-- ? flatten({18, {19, {45}}, {18.4, {}, 29.3}})      -- {18, 19, 45, 18.4, 29.3}
-- ? flatten({"abc", {"def", "ghi"}})                 -- "abcdefghi"
-- ? flatten({"abc", "def", "ghi"}, ", ")             -- "abc, def, ghi"
-- ```
--
-- See Also:
-- [`join`], [`combine`]


public function flatten(sequence pSource, object pDelim={})
	if seqops:is_string(pSource) then
		return pSource
	end if
	sequence lResult
	object lTemp
	
	lResult = {}
	-- Ensure that the delimiter is also flat.
	if sequence(pDelim) and length(pDelim) > 0 then
		pDelim = flatten(pDelim)
	end if
	
	for i = 1 to length(pSource) do
		-- Using temporary object for performance
		lTemp = pSource[i]
		if atom(lTemp) then
			lResult &= lTemp  -- Atoms are simply appended
		else
			lResult &= flatten(lTemp, pDelim) -- Append flattened sub-seq.
			-- Only add delimiter if this was not the last element.
			if i != length(pSource) then
				lResult &= pDelim
			end if
		end if
	end for
	return lResult
	
end function


--**
-- Divides a sequence into what is less than a value, what is equal to it, and what is greater.
--
-- Parameters:
-- - `data_p`: the sequence, or an atom
-- - `pivot_p`: the value
--
-- Returns:
-- A sequence of three sequences.
--
-- Example:
-- ```
-- ? pivot({7, 2, 8.5, 6, 6, -4.8, "text"}, 6)      -- {{2, -4.8}, {6, 6}, {7, 8.5, "text"}}
-- ? pivot({4, 1, -4, 0, -7})                       -- {{-4, -7}, {0}, {4, 1}}
-- ```
--
-- See Also:
-- [`filter`]

public function pivot(object data_p, object pivot_p = 0)
	sequence result_
	integer pos_

	result_ = {{}, {}, {}}

	if atom(data_p) then
		data_p = {data_p}
	end if

	for i = 1 to length(data_p) do
		pos_ = eu:compare(data_p[i], pivot_p) + 2
		result_[pos_] = append(result_[pos_], data_p[i])
	end for

	return result_
end function


--**
-- Makes a sequence from another with functions that can also leave an element out. If yours keeps
-- every element, [`apply`] is simpler. If it only says what stays, use [`filter`].
--
-- Parameters:
-- - `source`: the sequence
-- - `transformer`: a function, or a list of functions to try in turn. In a list, -1 copies the
--   element
-- - `singleton`: with 1, a result is one element. With 0, each of its elements is added
-- - `user_data`: anything that the functions need
--
-- A function has three parameters: the element, `{its position, the length of source}`, and
-- `user_data`. It returns one of these:
--
-- | Result | What happens |
-- | --- | --- |
-- | `{1, x}` | `x` is added |
-- | `{0}` | The next function of the list is tried. After the last one, nothing is added |
-- | `{-1}` | Nothing is added |
--
-- Example:
-- ```
-- -- the roots of the numbers that have one
-- function root(atom x, sequence at, object data)
-- 	if x < 0 then
-- 		return {0}
-- 	end if
-- 	return {1, sqrt(x)}
-- end function
--
-- ? build_list({4, -3, 0, 9}, root)            -- {2, 0, 3}
-- ? build_list({4, -3, 0, 9}, {root, -1})      -- {2, -3, 0, 3}
-- ```
--
-- See Also:
-- [`apply`], [`filter`], [`transform`]

public function build_list( sequence source, object transformer, integer singleton = 1, object user_data = {})
	sequence result = {}
	sequence x
	object new_x

	-- Special case where only one transformer is supplied.
	if not sequence(transformer) then
		transformer = {transformer}
	end if

	for i = 1 to length(source) do
		x = {source[i], {i, length(source)}, user_data}

		for j = 1 to length(transformer) do

			if not integer(transformer[j]) or transformer[j] >= 0 then
				new_x = call_func(transformer[j], x)
				if length(new_x) = 0 then
					-- This didn't return anything so go to the next transformer.
					continue
				end if
				if new_x[1] = 0 then
					-- This didn't return anything so go to the next transformer.
					continue
				end if
				if new_x[1] < 0 then
					-- This didn't return anything and skip other transformers.
					exit
				end if

				new_x = new_x[2]
			else
				-- Just copy the input.
				new_x = x[1]
			end if

			if singleton then
				result = append(result, new_x)
			else
				result &= new_x
			end if

			-- Stop calling any more transformers for this input item.
			exit

		end for


	end for

	return result
end function

--**
-- Calls several functions, each with the result of the one before.
--
-- Parameters:
-- - `source_data`: what the first function gets
-- - `transformer_rids`: a function, or a list of them. To give a function more than one argument,
--   write `{function, second argument, ...}`. A default value of a parameter is not used here: give
--   each argument
--
-- Example:
-- ```
-- include std/text.e
--
-- ? transform("  hello.  ", {{trim, " .", 0}, upper})      -- "HELLO"
-- ```
--
-- See Also:
-- [`apply`]

public function transform( sequence source_data, object transformer_rids)
	sequence lResult

	lResult = source_data
	if not sequence(transformer_rids) then
		transformer_rids = {transformer_rids}
	end if

	for i = 1 to length(transformer_rids) do
		if not sequence(transformer_rids[i]) then
			lResult = call_func(transformer_rids[i], {lResult})
		else
			lResult = call_func(transformer_rids[i][1], {lResult} & transformer_rids[i][2..$])
		end if
	end for
	return lResult

end function

function is_part_at(object part, sequence whole, integer at)
-- is part, an element or a slice, in whole at that place?
	if atom(part) then
		return equal(part, whole[at])
	end if
	at += length(part) - 1 -- to the end of it
	if at > length(whole) then
		return 0
	end if
	return equal(part, whole[at - length(part) + 1 .. at])
end function

--**
-- Replaces elements by others, or groups of elements by others, in one go.
--
-- Parameters:
-- - `source_data`: the text, or another sequence
-- - `current_items`: what to replace
-- - `new_items`: what comes in its place, in the same order
-- - `start`: where to begin
-- - `limit`: how many places to look at. What comes after them stays as it is
--
-- Each element of the two lists is one element of the text. If the first element of a list is
-- `{}`, the others can be groups: `{{}, "th", "sch"}`. At each place the first one that fits is
-- used.
--
-- Example:
-- ```
-- ? transmute("John Smith", "aeiou", "AEIOU")                                     -- "JOhn SmIth"
-- ? transmute("the school", {{}, "th", "sch"}, "12")                              -- "1e 2ool"
-- ? transmute("the school", {{}, "th", "sch"}, {{}, "TH", "SCH"})                 -- "THe SCHool"
-- ? transmute("the school", {{}, "th", "sch"}, {{}, "", ""})                      -- "e ool"
-- ```
--
-- See Also:
-- [`mapping`], [`match_replace`], [`find_replace`]

public function transmute(sequence source_data, sequence current_items, sequence new_items, integer start=1, integer limit = length(source_data))
	integer pos, len, i = start
	integer current_are_parts, new_are_parts
	sequence result

	if equal(current_items[1], {}) then
		current_are_parts = 1
		current_items = current_items[2 .. $]
	else
		current_are_parts = 0
	end if

	if equal(new_items[1], {}) then
		new_are_parts = 1
		new_items = new_items[2 .. $]
	else
		new_are_parts = 0
	end if

	result = head(source_data, start - 1)
	while i <= length(source_data) and limit > 0 do
		limit -= 1
		len = 1
		if current_are_parts then
			pos = 0
			for j = 1 to length(current_items) do
				if is_part_at(current_items[j], source_data, i) then
					pos = j
					len = length(current_items[j])
					exit
				end if
			end for
		else
			pos = find(source_data[i], current_items)
		end if

		if not pos then
			result = append(result, source_data[i])
		elsif new_are_parts then
			result &= new_items[pos]
		else
			result = append(result, new_items[pos])
		end if
		i += len
	end while
	return result & source_data[i .. $]
end function

--**
-- Says how much two sequences differ, such as two ways to write a word.
--
-- Parameters:
-- - `A`, `B`: the two sequences. `A` must not be empty
--
-- Returns:
-- 0 if they are the same, and a larger number the more they differ. A difference near the start
-- counts more than one near the end, and something that is only in `A` counts more than
-- something that is only in `B`.
--
-- Example:
-- ```
-- ? sim_index("sit", "sit")            -- 0
-- ? sim_index("sit", "sin")            -- 0.08784
-- ? sim_index("sit", "sat")            -- 0.32394
-- ? sim_index("sit", "kit")            -- 0.86603
-- ? sim_index("knitting", "kitten")    -- 0.35552
-- ```

public function sim_index(sequence A, sequence B)
	atom accum_score
	atom pos_factor
	integer indx_a
	integer indx_b
	sequence used_A
	sequence used_B

	-- First pass scores only matching runs of elements.
	accum_score = 0
	indx_a = 1
	used_A = repeat(0, length(A))
	used_B = repeat(0, length(B))
	while indx_a <= length(A) label "DoA" do
		pos_factor = power((1 + length(A) - indx_a) / length(A),2)
		indx_b = 1
		while indx_b <= length(B) do
			if equal(A[indx_a],B[indx_b]) then
				accum_score += power((indx_b - indx_a) * pos_factor,2)
				while indx_a <= length(A) and indx_b <= length(B) with entry do
					if not equal(A[indx_a], B[indx_b]) then
						exit
					end if
				entry
					used_B[indx_b] = 1
					used_A[indx_a] = 1
					indx_a += 1
					indx_b += 1
				end while
				continue "DoA"
			end if
			indx_b += 1
		end while
		indx_a += 1
	end while

	-- Now score the unused elements from A.
 	for i = 1 to length(A) do
 		if used_A[i] = 0 then
			pos_factor = power((1 + length(A) - i) / length(A),2)
 			accum_score += power((length(A) - i + 1) * pos_factor,2)
 		end if
 	end for

	-- Now score the unused elements from B.
 	integer total_elems = length(A)
 	for i = 1 to length(B) do
 		if used_B[i] = 0 then
			pos_factor = power((1 + length(B) - i) / length(B),2)
 			accum_score += (length(B) - i + 1) * pos_factor
 			total_elems += 1
 		end if
 	end for

	return power(accum_score / power(total_elems,2), 0.5)
end function

--**
-- The default of the second parameter of [`remove_subseq`]: nothing comes in the place of what is
-- removed.
public constant SEQ_NOALT = {{1.23456}}


--**
-- Removes the elements that are sequences, such as the texts from a list of numbers and texts.
--
-- Parameters:
-- - `source_list`: the sequence
-- - `alt_value`: what to put in the place of each. Without it they just go
--
-- Example:
-- ```
-- ? remove_subseq({4, 6, "Apple", 0.1, {1, 2, 3}, 4})          -- {4, 6, 0.1, 4}
-- ? remove_subseq({4, 6, "Apple", 0.1, {1, 2, 3}, 4}, -1)      -- {4, 6, -1, 0.1, -1, 4}
-- ```
--
-- See Also:
-- [`flatten`], [`filter`]

public function remove_subseq( sequence source_list, object alt_value = SEQ_NOALT)
	sequence lResult
	integer lCOW = 0

	for i = 1 to length(source_list) do
		if atom(source_list[i]) then
			if lCOW != 0 then
				if lCOW != i then
					lResult[lCOW] = source_list[i]
				end if
				lCOW += 1
			end if
			continue
		end if

		if lCOW = 0 then
			lResult = source_list
			lCOW = i
		end if
		if not equal(alt_value, SEQ_NOALT) then
			lResult[lCOW] = alt_value
			lCOW += 1
		end if

	end for

	if lCOW = 0 then
		return source_list
	end if
	return lResult[1.. lCOW - 1]
end function

public enum
	RD_INPLACE,
	RD_PRESORTED,
	RD_SORT

-- looking through this many takes about as long as sorting does
constant MANY_DIFFERENT = 100

-- the elements of source that are in set, or those that are not. The time does not depend
-- on the length of set.
function only_in(sequence source, sequence set, integer wanted)
	sequence places = seqops:first_places(source, set)
	integer kept = 0
	for i = 1 to length(places) do
		if (places[i] != 0) = wanted then
			kept += 1
			source[kept] = source[i]
		end if
	end for
	return source[1 .. kept]
end function

function first_ones(sequence source_data)
-- the elements that are not the same as one before them, in their order
	sequence places = seqops:first_places(source_data, source_data)
	integer kept = 0
	for i = 1 to length(places) do
		if places[i] = i then
			kept += 1
			source_data[kept] = source_data[i]
		end if
	end for
	return source_data[1 .. kept]
end function

--**
-- Removes elements that are there more than once, so that one of each is left.
--
-- Parameters:
-- - `source_data`: the sequence
-- - `proc_option`: how to do it
--
-- | `proc_option` | What happens |
-- | --- | --- |
-- | `RD_PRESORTED` | Only compares each element with the one before, which is the fastest. The sequence must be sorted, or equal ones must be next to each other. This is the default |
-- | `RD_SORT` | Sorts the sequence first |
-- | `RD_INPLACE` | Keeps the order. The first of each stays |
--
-- Example:
-- ```
-- sequence s = {4, 7, 9, 7, 2, 2, 4}
-- ? remove_dups(s, RD_INPLACE)      -- {4, 7, 9, 2}
-- ? remove_dups(s, RD_SORT)         -- {2, 4, 7, 9}
-- ? remove_dups(s)                  -- {4, 7, 9, 7, 2, 4}
-- ```
public function remove_dups(sequence source_data, integer proc_option = RD_PRESORTED)
	integer lTo
	integer lFrom

	if length(source_data) < 2 then
		return source_data
	end if

	if proc_option = RD_SORT then
		source_data = stdsort:sort(source_data)
		proc_option = RD_PRESORTED
	end if
	if proc_option = RD_PRESORTED then
		lTo = 1
		lFrom = 2

		while lFrom <= length(source_data) do
			if not equal(source_data[lFrom], source_data[lTo]) then
				lTo += 1
				if lTo != lFrom then
					source_data[lTo] = source_data[lFrom]
				end if
			end if
			lFrom += 1
		end while
		return source_data[1 .. lTo]
	end if

	sequence lResult
	lResult = head(source_data, 0)
	for i = 1 to length(source_data) do
		if not find(source_data[i], lResult) then
			lResult = append(lResult, source_data[i])
			if length(lResult) > MANY_DIFFERENT then
				return first_ones(source_data)
			end if
		end if
	end for
	return lResult
end function

public enum 
	COMBINE_UNSORTED = 0,
	COMBINE_SORTED,
	$
	
--**
-- Joins the sequences of a list into one, and sorts it.
--
-- Parameters:
-- - `source_data`: the list of sequences
-- - `proc_option`: `COMBINE_SORTED`, or `COMBINE_UNSORTED` to leave them in their order
--
-- Example:
-- ```
-- ? combine({{4, 7}, {5, 2}, {1}})                            -- {1, 2, 4, 5, 7}
-- ? combine({{4, 7}, {5, 2}, {1}}, COMBINE_UNSORTED)          -- {4, 7, 5, 2, 1}
-- ? combine({{"cat", "dog"}, {"ant"}})                        -- {"ant", "cat", "dog"}
-- ```
--
-- See Also:
-- [`flatten`], [`join`]

public function combine(sequence source_data, integer proc_option = COMBINE_SORTED)
	sequence lResult
	integer lTotalSize = 0
	integer lPos

	if length(source_data) = 0 then
		return {}
	end if

	if length(source_data) = 1 then
		return source_data[1]
	end if

	for i = 1 to length(source_data) do
		lTotalSize += length(source_data[i])
	end for

	-- strings together are a string
	integer all_strings = 1
	for i = 1 to length(source_data) do
		if not seqops:is_string(source_data[i]) then
			all_strings = 0
			exit
		end if
	end for

	lResult = repeat(0, lTotalSize)
	lPos = 1
	for i = 1 to length(source_data) do
		lResult[lPos .. length(source_data[i]) + lPos - 1] = source_data[i]
		lPos += length(source_data[i])
	end for
	
	if all_strings then
		lResult = seqops:to_string(lResult)
	end if

	if proc_option = COMBINE_SORTED then
		return stdsort:sort(lResult)
	else
		return lResult
	end if
end function

--**
-- Makes a sequence longer by adding an element at the end, as often as needed. [`pad_tail`] does
-- the same, with other defaults.
--
-- Parameters:
-- - `source_data`: the sequence
-- - `min_size`: the length that it should have at least. Without it, it becomes half as long again
-- - `new_data`: what to add
--
-- Example:
-- ```
-- ? minsize({4, 3, 6}, 5, -1)           -- {4, 3, 6, -1, -1}
-- ? minsize({4, 3, 6}, 2, -1)           -- {4, 3, 6}
-- ? minsize({1, 2, 3, 4})               -- {1, 2, 3, 4, 0, 0}
-- ```
public function minsize(object source_data, integer min_size = floor(length(source_data) * 1.5), object new_data = 0)

    if length(source_data) < min_size then
        source_data &= seqops:like(repeat(new_data, min_size - length(source_data)), source_data)
    end if
    
    return source_data
end function

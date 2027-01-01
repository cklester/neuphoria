--****
-- # Searching

namespace search

include std/types.e

--****
-- ## Comparing

--****
-- Built-in: function compare(object compared, object reference)
-- Says which of two values comes first.
--
-- Parameters:
-- - `compared`, `reference`: the two values, of any kind
--
-- Returns:
-- - -1 if `compared` comes before `reference`
-- - 0 if they are the same
-- - 1 if it comes after it
--
-- Numbers compare as you expect. An atom comes before any sequence. Two sequences are compared
-- element by element, until one differs or one of them ends. The shorter one then comes first.
--
-- Example:
-- ```
-- ? compare(5, 3)                   -- 1
-- ? compare("ABC", "ABCD")          -- -1
-- ? compare("apple", "pear")        -- -1
-- ? compare('a', "a")               -- -1
-- ? compare({1, {2}}, {1, {2}})     -- 0
-- ```
--
-- See Also:
-- [`equal`], [`sort`], [comparing](../language/expressions.md)

--****
-- Built-in: function equal(object left, object right)
-- Says whether two values are the same. `left == right` does the same.
--
-- Parameters:
-- - `left`, `right`: the two values, of any kind
--
-- Returns:
-- 1 or 0. With sequences, `left = right` is something else: it compares them element by element, and
-- gives a sequence.
--
-- Example:
-- ```
-- ? equal("George", "George")      -- 1
-- ? "George" == "GEORGE"           -- 0
-- ? equal({1, {2, 3}}, {1, 2, 3})  -- 0
-- ```
--
-- See Also:
-- [`compare`]

--****
-- ## Finding an element

--****
-- Built-in: function find(object needle, sequence haystack, integer start)
-- Finds an element in a sequence.
--
-- Parameters:
-- - `needle`: the element, of any kind
-- - `haystack`: the sequence
-- - `start`: the position at which to begin. It is 1 if you leave it out
--
-- Returns:
-- The position of the first one, or 0 if it is not there.
--
-- Example:
-- ```
-- ? find(11, {5, 8, 11, 2, 11})             -- 3
-- ? find(11, {5, 8, 11, 2, 11}, 4)          -- 5
-- ? find("mary", {"fred", "mary"})          -- 2
-- ? find('e', "hello")                      -- 2
-- ? find("ell", "hello")                    -- 0
-- ```
--
-- The last one looks for an element that is the text "ell". To find a part of a text, use [`match`].
--
-- See Also:
-- [`match`], [`rfind`], [`find_all`], [`find_any`]

--****
-- Built-in: function find_from(object needle, object haystack, integer start)
-- Deprecated:
-- Use [`find`], which has `start` too.

--**
-- Finds the first element that is one of several.
--
-- Parameters:
-- - `needles`: a sequence of what to look for
-- - `haystack`: the sequence to look in
-- - `start`: the position at which to begin
--
-- Returns:
-- The position, or 0 if none of them is there.
--
-- Example:
-- ```
-- ? find_any("aeiou", "John Smith")         -- 2
-- ? find_any("aeiou", "John Smith", 3)      -- 8
-- ```
--
-- See Also:
-- [`find`], [`find_each`], [`match_any`]

public function find_any(object needles, sequence haystack, integer start=1)
	if atom(needles) then
		needles = {needles}
	end if
	for i = start to length(haystack) do
		if find(haystack[i],needles) then
			return i
		end if
	end for

	return 0
end function

--**
-- Says whether at least one of several elements is in a sequence.
--
-- Parameters:
-- - `needles`: a sequence of what to look for
-- - `haystack`: the sequence to look in
-- - `start`: the position at which to begin
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- ? match_any("aeiou", "John Smith")      -- 1
-- ? match_any("xyz", "John Smith")        -- 0
-- ```
--
-- See Also:
-- [`find_any`]

public function match_any(sequence needles, sequence haystack, integer start=1)
	for i = start to length(haystack) do
		if find(haystack[i],needles) then
			return 1
		end if
	end for

	return 0
end function

--**
-- Finds every element that is one of several.
--
-- Parameters:
-- - `needles`: a sequence of what to look for
-- - `haystack`: the sequence to look in
-- - `start`: the position at which to begin
--
-- Returns:
-- A sequence of the positions. It is empty if none of them is there.
--
-- Example:
-- ```
-- ? find_each("aeiou", "John Doe")      -- {2, 7, 8}
-- ```
--
-- See Also:
-- [`find_any`], [`find_all`]

public function find_each(sequence needles, sequence haystack, integer start=1)
	integer kx = 0
		
	for i = start to length(haystack) do
		if find(haystack[i],needles) then
			kx += 1
			haystack[kx] = i
		end if
	end for
	
	haystack = remove( haystack, kx+1, length( haystack ) )
	return haystack
end function

--**
-- Finds every place where an element is in a sequence.
--
-- Parameters:
-- - `needle`: the element
-- - `haystack`: the sequence
-- - `start`: the position at which to begin
--
-- Returns:
-- A sequence of the positions. It is empty if it is not there.
--
-- Example:
-- ```
-- ? find_all('A', "ABCABAB")      -- {1, 4, 6}
-- ```
--
-- See Also:
-- [`find`], [`find_all_but`], [`match_all`]

public function find_all(object needle, sequence haystack, integer start=1)
	integer kx = 0
	while start with entry do
		kx += 1
		haystack[kx] = start
		start += 1
	entry
		start = find(needle, haystack, start)
	end while

	haystack = remove( haystack, kx+1, length( haystack ) )
	return haystack
end function

--**
-- Finds every place where something else than this element is in a sequence.
--
-- Parameters:
-- - `needle`: the element
-- - `haystack`: the sequence
-- - `start`: the position at which to begin
--
-- Returns:
-- A sequence of the positions.
--
-- Example:
-- ```
-- ? find_all_but('A', "ABCABAB")      -- {2, 3, 5, 7}
-- ```
--
-- See Also:
-- [`find_all`]

public function find_all_but( object needle, sequence haystack, integer start = 1 ) 
	integer ix = start 
	integer jx 
	integer kx = 0 
	
	while jx with entry do
		-- Collect all the indexes up to the next needle
		for i = ix to jx - 1 do 
			kx += 1 
			haystack[kx] = i 
		end for 
		-- Reset the next scan point.
		ix = jx + 1 
	entry 
		-- Scan for a needle.
		jx = find( needle, haystack, ix ) 
	end while 
	
	-- Collect any trailing non-needles.
	for i = ix to length(haystack) do 
		kx += 1 
		haystack[kx] = i 
	end for 
	
	-- send back what we collected.
	haystack = remove( haystack, kx+1, length( haystack ) )
	return haystack
end function 
 

public constant
    NESTED_ANY=1,
    NESTED_ALL=2,
    NESTED_INDEX=4,
    NESTED_BACKWARD=8


--**
-- Finds something in a sequence of sequences, however deep it is.
--
-- Parameters:
-- - `needle`: what to look for
-- - `haystack`: the sequence
-- - `flags`: 0, or some of the values below, added up
-- - `routine`: a function to compare with, in place of [`equal`], or of [`find`] with `NESTED_ANY`. It
--   gets an element and `needle`, and returns 0 if they do not match
--
-- | Flag | What it does |
-- | --- | --- |
-- | `NESTED_ANY` | `needle` is a sequence of things to look for |
-- | `NESTED_ALL` | Finds all of them, not only the first |
-- | `NESTED_INDEX` | Each result is `{place, number}`: the number says which one of `needle` it is |
-- | `NESTED_BACKWARD` | Begins at the end |
--
-- Returns:
-- The place of the first one: a sequence with a position for each level, as [`fetch`] takes it. With
-- `NESTED_ALL` it is a sequence of places. It is empty if there is none.
--
-- Example:
-- ```
-- constant DATA = {1, 3, {2, 3}}
-- ? find_nested(2, DATA)                                                -- {3, 1}
-- ? find_nested(3, DATA, NESTED_ALL)                                    -- {{2}, {3, 2}}
-- ? find_nested({3, 2}, DATA, NESTED_ANY + NESTED_ALL + NESTED_INDEX)
-- -- {{{2}, 1}, {{3, 1}, 2}, {{3, 2}, 1}}
-- ```
--
-- See Also:
-- [`find`], [`fetch`], [`store`]

public function find_nested(object needle, sequence haystack, integer flags=0, object rtn_id=types:NO_ROUTINE_ID)
	sequence occurrences = {} -- accumulated results
	integer depth = 0
	sequence branches = {}, indexes = {}, last_indexes = {} -- saved states
	integer last_idx = length(haystack), current_idx = 1, direction = 1 -- assume forward searches more frequent
	object x
	integer rc, any = and_bits(flags, NESTED_ANY)
	
	if and_bits(flags,NESTED_BACKWARD) then
	    current_idx = last_idx
	    last_idx = 1
	    direction = -1
	end if
	any = any and sequence(needle)

	while 1 do -- traverse the whole haystack tree
		while eu:compare(current_idx, last_idx) != direction do
	        x = haystack[current_idx]
	        
	        -- is x what we want?
			if equal(rtn_id, NO_ROUTINE_ID) then
	         	if any then
	         		rc = find(x, needle)
	         	else
					rc = equal(x, needle)
	         	end if
	        else
		        rc = call_func(rtn_id, {x, needle})
	        end if
	        
	        if rc then
	        -- yes, it is
	            sequence info

				-- inline head() from sequence.e
				if depth < length(indexes) then
					info = indexes[1..depth] & current_idx
				else
					info = indexes & current_idx
				end if
				
	            if and_bits(flags, NESTED_INDEX) then
	               info = {info, rc}
	            end if
	            if and_bits(flags, NESTED_ALL) then
	                occurrences = append(occurrences, info)
	            else
	                return info
	            end if
	        end if
	        
	        -- either it wasn't, or we keep going
	        if eu:compare(x, {})=1 then
	        -- this is a subtree, search inside
	            -- save state
				depth += 1
	            if length(indexes) < depth then
	                indexes &= current_idx
	                branches = append(branches, haystack)
	                last_indexes &= last_idx
	            else
	                indexes[depth] = current_idx
	                branches[depth] = haystack
	                last_indexes[depth] = last_idx
	            end if
	            
	            -- set new state
	            haystack = x
	            if direction = 1 then
	                current_idx = 1
	                last_idx = length(haystack)
	            else
	                last_idx = 1
	                current_idx = length(haystack)
	            end if
	        else
	            -- next item
				current_idx += direction
	        end if
	    end while
	
	    -- return or backtrack
	    if depth=0 then
	        return occurrences -- either accumulated results, or {} if none -> ok
	    end if
	
	    -- restore state
	    haystack = branches[depth]
	    last_idx = last_indexes[depth]
	    current_idx = indexes[depth] + direction
	    depth -= 1
	end while
end function

--**
-- Finds an element in a sequence, beginning at the end.
--
-- Parameters:
-- - `needle`: the element
-- - `haystack`: the sequence
-- - `start`: the position at which to begin. Below 0 it counts from the end: -1 is the last but one
--
-- Returns:
-- The position of the last one that is not after `start`, or 0 if there is none.
--
-- Example:
-- ```
-- ? rfind(11, {5, 8, 11, 2, 11, 3})         -- 5
-- ? rfind(11, {5, 8, 11, 2, 11, 3}, 4)      -- 3
-- ? rfind('.', "photo.old.png")             -- 10
-- ```
--
-- See Also:
-- [`find`], [`rmatch`]

public function rfind(object needle, sequence haystack, integer start=length(haystack))
	integer len = length(haystack)

	if start = 0 then start = len end if
	if (start > len) or (len + start < 1) then
		return 0
	end if

	if start < 1 then
		start = len + start
	end if

	for i = start to 1 by -1 do
		if equal(haystack[i], needle) then
			return i
		end if
	end for

	return 0
end function

--**
-- Puts another element in the place of one that it finds.
--
-- Parameters:
-- - `needle`: the element to look for
-- - `haystack`: the sequence
-- - `replacement`: what comes in its place
-- - `max`: how many to replace at most. With 0 it replaces all
--
-- Returns:
-- The new sequence.
--
-- Example:
-- ```
-- ? find_replace('b', "The batty book", 'c')             -- "The catty cook"
-- ? find_replace('/', "/demo/unix", '\\', 1)             -- "\\demo/unix"
-- ? find_replace("teh", {"teh", "cat"}, "the")           -- {"the", "cat"}
-- ```
--
-- See Also:
-- [`match_replace`], [`find`], [`replace`]

public function find_replace(object needle, sequence haystack, object replacement, 
			integer max=0)
	integer posn = 0

	while posn != 0 entry do 
		haystack[posn] = replacement
		max -= 1
		if max = 0 then
			exit
		end if
	entry
		posn = find(needle, haystack, posn + 1)
	end while

	return haystack
end function

--**
-- Puts another text in the place of one that it finds. It works for any sequence.
--
-- Parameters:
-- - `needle`: what to look for: a part of `haystack`, or one element
-- - `haystack`: the sequence
-- - `replacement`: what comes in its place. It can be longer, shorter or empty
-- - `max`: how many to replace at most. With 0 it replaces all
--
-- Returns:
-- The new sequence.
--
-- Errors:
-- The program stops if `needle` is empty.
--
-- Example:
-- ```
-- ? match_replace("the", "the cat ate the fish", "THE")         -- "THE cat ate THE fish"
-- ? match_replace("the", "the cat ate the fish", "THE", 1)      -- "THE cat ate the fish"
-- ? match_replace("a", "abracadabra", "aa")                     -- "aabraacaadaabraa"
-- ? match_replace('a', "abracadabra", "")                       -- "brcdbr"
-- ```
--
-- See Also:
-- [`find_replace`], [`match`], [`regex:find_replace`]

public function match_replace(object needle, sequence haystack, object replacement, 
			integer max=0)
	integer posn
	integer needle_len
	integer scan_from
	integer cnt
	
	
	if max < 0 then
		return haystack
	end if
	
	cnt = length(haystack)
	if max != 0 then
		cnt = max
	end if
	
	if atom(needle) then
		needle = {needle}
	end if

	needle_len = length(needle)

	posn = match(needle, haystack)
	if posn = 0 then
		return haystack
	end if

	-- put together anew: to move the rest of a long haystack each time takes far too long
	sequence result = head(haystack, posn - 1)
	while 1 do
		result &= replacement
		scan_from = posn + needle_len
		cnt -= 1
		if cnt = 0 then
			exit
		end if
		posn = match(needle, haystack, scan_from)
		if posn = 0 then
			exit
		end if
		result &= haystack[scan_from .. posn - 1]
	end while

	return result & haystack[scan_from .. $]
end function

--**
-- Finds an element in a sequence that is sorted. For a long one it is much faster than [`find`].
--
-- Parameters:
-- - `needle`: the element
-- - `haystack`: the sequence, with the smallest element first
-- - `start_point`: the position at which to begin
-- - `end_point`: the position at which to stop. With 0 that is the end, and below 0 it counts from
--   there
--
-- Returns:
-- The position. If the element is not there, it is the position at which it should come, with a minus
-- before it. If it is there more than once, you can get any of them.
--
-- Example:
-- ```
-- constant LIST = {10, 20, 30, 40}
-- ? binary_search(30, LIST)      -- 3
-- ? binary_search(25, LIST)      -- -3
-- ? binary_search(99, LIST)      -- -5
-- ```
--
-- Use this to keep a list sorted while you add to it:
-- ```
-- sequence names = {"Ann", "Carl"}
-- integer place = binary_search("Bob", names)
-- if place < 0 then
--     names = insert(names, "Bob", -place)
-- end if
-- ? names      -- {"Ann", "Bob", "Carl"}
-- ```
--
-- See Also:
-- [`find`], [`insert`], [`sort`]

public function binary_search(object needle, sequence haystack, integer start_point = 1, 
		integer end_point = 0)
	integer lo, hi, mid, c  -- works up to 1.07 billion records
	
	lo = start_point
	if end_point <= 0 then
		hi = length(haystack) + end_point
	else
		hi = end_point
	end if
	if lo<1 then
		lo=1
	end if
	if lo > hi and length(haystack) > 0 then
		hi = length(haystack)
	end if
	mid = start_point
	c = 0
	while lo <= hi do
		mid = floor((lo + hi) / 2)
		c = eu:compare(needle, haystack[mid])
		if c < 0 then
			hi = mid - 1
		elsif c > 0 then
			lo = mid + 1
		else
			return mid
		end if
	end while
	-- return the position it would have, if inserted now
	if c > 0 then
		mid += 1
	end if
	return -mid
end function

--****
-- ## Finding a part

--****
-- Built-in: function match(sequence needle, sequence haystack, integer start)
-- Finds a text in a longer one. It works for any sequence.
--
-- Parameters:
-- - `needle`: the part to look for
-- - `haystack`: the sequence
-- - `start`: the position at which to begin. It is 1 if you leave it out
--
-- Returns:
-- The position at which the first one begins, or 0 if it is not there.
--
-- Errors:
-- The program stops if `needle` is empty.
--
-- Example:
-- ```
-- ? match("pho", "Neuphoria")         -- 4
-- ? match("PHO", "Neuphoria")         -- 0
-- ? match({2, 3}, {1, 2, 3, 4})       -- 2
-- ```
--
-- See Also:
-- [`find`], [`rmatch`], [`match_all`], [`begins`], [`wildcard:is_match`]

--****
-- Built-in: function match_from(sequence needle, sequence haystack, integer start)
-- Deprecated:
-- Use [`match`], which has `start` too.

--**
-- Finds every place where a part is in a sequence.
--
-- Parameters:
-- - `needle`: the part to look for
-- - `haystack`: the sequence
-- - `start`: the position at which to begin
--
-- Returns:
-- A sequence of the positions. It is empty if it is not there. Parts that overlap do not count twice.
--
-- Errors:
-- The program stops if `needle` is empty.
--
-- Example:
-- ```
-- ? match_all("the", "the dog chased the cat")      -- {1, 16}
-- ? match_all("aa", "aaaa")                         -- {1, 3}
-- ```
--
-- See Also:
-- [`match`], [`find_all`], [`regex:find_all`]

public function match_all(sequence needle, sequence haystack, integer start=1)
	integer kx = 0

	while start > 0 with entry do
		kx += 1
		haystack[kx] = start
		start += length(needle)
	entry
		start = match(needle, haystack, start)
	end while

	haystack = remove( haystack, kx+1, length( haystack ) )
	return haystack
end function

--**
-- Finds a part in a sequence, beginning at the end.
--
-- Parameters:
-- - `needle`: the part to look for
-- - `haystack`: the sequence
-- - `start`: the position at which to begin. Below 0 it counts from the end: -1 is the last but one
--
-- Returns:
-- The position at which the last one begins, if that is not after `start`. It is 0 if there is none, or
-- if `needle` is empty.
--
-- Example:
-- ```
-- ? rmatch("the", "the dog ate the steak")          -- 13
-- ? rmatch("the", "the dog ate the steak", 12)      -- 1
-- ```
--
-- See Also:
-- [`match`], [`rfind`]

public function rmatch(sequence needle, sequence haystack, integer start=length(haystack))
	integer len, lenX

	len = length(haystack)
	lenX = length(needle)

	if lenX = 0 then
		return 0
	elsif (start > len) or  (len + start < 1) then
		return 0
	end if

	if start < 1 then
		start = len + start
	end if

	if start + lenX - 1 > len then
		start = len - lenX + 1
	end if

	lenX -= 1

	for i=start to 1 by -1 do
		if equal(needle, haystack[i..i + lenX]) then
			return i
		end if
	end for

	return 0
end function


--**
-- Says whether a sequence begins with this.
--
-- Parameters:
-- - `sub_text`: the beginning: a sequence, or one element
-- - `full_text`: the sequence to look in
--
-- Returns:
-- 1 or 0. An empty `full_text` always gives 0.
--
-- Example:
-- ```
-- ? begins("abc", "abcdef")      -- 1
-- ? begins('a', "abcdef")        -- 1
-- ? begins("bcd", "abcdef")      -- 0
-- ```
--
-- See Also:
-- [`ends`], [`match`], [`head`]

public function begins(object sub_text, sequence full_text)
	if length(full_text) = 0 then
		return 0
	end if
	
	if atom(sub_text) then
		if equal(sub_text, full_text[1]) then
			return 1
		else
			return 0
		end if
	end if
	
	if length(sub_text) > length(full_text) then
		return 0
	end if
	
	if equal(sub_text, full_text[1.. length(sub_text)]) then
		return 1
	else
		return 0
	end if
end function

--**
-- Says whether a sequence ends with this.
--
-- Parameters:
-- - `sub_text`: the end: a sequence, or one element
-- - `full_text`: the sequence to look in
--
-- Returns:
-- 1 or 0. An empty `full_text` always gives 0.
--
-- Example:
-- ```
-- ? ends(".txt", "notes.txt")      -- 1
-- ? ends(".png", "notes.txt")      -- 0
-- ```
--
-- See Also:
-- [`begins`], [`rmatch`], [`tail`]

public function ends(object sub_text, sequence full_text)
	if length(full_text) = 0 then
		return 0
	end if
	
	if atom(sub_text) then
		if equal(sub_text, full_text[$]) then
			return 1
		else
			return 0
		end if
	end if
	
	if length(sub_text) > length(full_text) then
		return 0
	end if
	
	if equal(sub_text, full_text[$ - length(sub_text) + 1 .. $]) then
		return 1
	else
		return 0
	end if
end function

--**
-- Says whether a value is between two limits.
--
-- Parameters:
-- - `item`: the value
-- - `range_limits`: `{lowest, highest}`
-- - `boundries`: whether the limits themselves count. A square bracket means yes, and a round one no:
--   `"[]"`, `"[)"`, `"(]"` or `"()"`
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- ? is_in_range(2, {2, 75})             -- 1
-- ? is_in_range(2, {2, 75}, "(]")       -- 0
-- ? is_in_range(75, {2, 75}, "(]")      -- 1
-- ```
--
-- See Also:
-- [`is_in_list`], [`ensure_in_range`]

public function is_in_range(object item, sequence range_limits, sequence boundries = "[]")
	if length(range_limits) < 2 then
		return 0
	end if
	
	switch boundries do
		case "()" then
			if eu:compare(item, range_limits[1]) <= 0 then
				return 0
			end if
			if eu:compare(item, range_limits[$]) >= 0 then
				return 0
			end if
		
		case "[)" then
			if eu:compare(item, range_limits[1]) < 0 then
				return 0
			end if
			if eu:compare(item, range_limits[$]) >= 0 then
				return 0
			end if
		
		case "(]" then
			if eu:compare(item, range_limits[1]) <= 0 then
				return 0
			end if
			if eu:compare(item, range_limits[$]) > 0 then
				return 0
			end if
		
		case else
			if eu:compare(item, range_limits[1]) < 0 then
				return 0
			end if
			if eu:compare(item, range_limits[$]) > 0 then
				return 0
			end if
	end switch
	
	return 1
end function

--**
-- Says whether a value is in a list.
--
-- Parameters:
-- - `item`: the value
-- - `list`: the list
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- ? is_in_list(45, {100, 45, 2})         -- 1
-- ? is_in_list("dog", {"cat", "cow"})    -- 0
-- ```
--
-- See Also:
-- [`find`], [`is_in_range`], [`ensure_in_list`]

public function is_in_list(object item, sequence list)
	return (find(item, list) != 0)
end function

--**
-- Finds a value in one list, and gives what is at the same place in another list. For many values, a
-- [map](map.md) is faster.
--
-- Parameters:
-- - `find_item`: the value
-- - `source_list`: the list to look in
-- - `target_list`: the list with the results. If it has more elements than `source_list`, its last one
--   is what you get for a value that is not there
-- - `def_value`: what you get otherwise for a value that is not there
--
-- Example:
-- ```
-- constant ANIMALS = {"ant", "bear", "cat"}
-- ? lookup("bear", ANIMALS, {"insect", "mammal", "mammal"})                   -- "mammal"
-- ? lookup("dog", ANIMALS, {"insect", "mammal", "mammal"})                    -- 0
-- ? lookup("dog", ANIMALS, {"insect", "mammal", "mammal"}, "?")               -- "?"
-- ? lookup("dog", ANIMALS, {"insect", "mammal", "mammal", "unknown"})         -- "unknown"
-- ```
--
-- See Also:
-- [`vlookup`], [`find`]
public function lookup(object find_item, sequence source_list, sequence target_list, object def_value = 0)
    integer lPosn

    lPosn = find(find_item, source_list)
    if lPosn then
        if lPosn <= length(target_list) then
            return target_list[lPosn]
        else
        	return def_value
        end if
        
    elsif length(target_list) > length(source_list) then
    	-- Return the default built into the target list
        return target_list[$]
        
    else
    	-- Return the supplied default
    	return def_value
    end if

end function

--**
-- Finds the row that has a value in one column, and gives what it has in another column.
--
-- Parameters:
-- - `find_item`: the value
-- - `grid_data`: a sequence of rows. It skips those that are an atom or too short
-- - `source_col`: the number of the column to look in
-- - `target_col`: the number of the column with the result
-- - `def_value`: what you get if there is no such row, or if the row has no such column
--
-- Example:
-- ```
-- constant STOCK = {
--     {"apple", 12, "red"},
--     {"pear", 7, "green"}
-- }
-- ? vlookup("pear", STOCK, 1, 2)           -- 7
-- ? vlookup("red", STOCK, 3, 1)            -- "apple"
-- ? vlookup("fig", STOCK, 1, 2, "?")       -- "?"
-- ```
--
-- See Also:
-- [`lookup`]
public function vlookup(object find_item, sequence grid_data, integer source_col, integer target_col, object def_value = 0)

    for i = 1 to length(grid_data) do
    	if atom(grid_data[i]) then
    		continue
    	end if
    	if length(grid_data[i]) < source_col then
    		continue
    	end if
    	
    	if equal(find_item, grid_data[i][source_col]) then
	    	if length(grid_data[i]) < target_col then
    			return def_value
    		end if
    		return grid_data[i][target_col]
    	end if
    end for
    
    return def_value

end function

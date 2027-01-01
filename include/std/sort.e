--****
-- # Sorting

namespace stdsort

include std/seqops.e

--****
-- ## Constants

public constant
	--**
	-- The smallest first.
	ASCENDING = 1,

	--** For [`custom_sort`]: the order that the function says.
	NORMAL_ORDER = ASCENDING,

	--**
	-- The largest first.
	DESCENDING = -1,

	--** For [`custom_sort`]: the other way round.
	REVERSE_ORDER = DESCENDING


--****
-- ## Routines

--**
-- Gives a sorted copy of a sequence.
--
-- Parameters:
-- - `x`: the sequence. It compares the elements as [`compare`] does, so they can be numbers, texts or
--   anything else
-- - `order`: [`ASCENDING`], the smallest first, or [`DESCENDING`], the largest first
--
-- Example:
-- ```
-- ? sort({18, 21, 16, 23})                 -- {16, 18, 21, 23}
-- ? sort({18, 21, 16, 23}, DESCENDING)     -- {23, 21, 18, 16}
-- ? sort({"pear", "apple", "fig"})         -- {"apple", "fig", "pear"}
-- ```
--
-- Capitals come before small letters. To sort texts without looking at that, use [`custom_sort`].
--
-- See Also:
-- [`custom_sort`], [`sort_columns`], [`compare`]

public function sort(sequence x, integer order = ASCENDING)
	return seqops:sort_elements(x, order)
end function

--**
-- Gives a sorted copy of a sequence, in an order that your own function decides.
--
-- Parameters:
-- - `custom_compare`: the function. It gets two elements, and returns a number below 0 if the first
--   one must come first, above 0 if the second one must, or 0 if it does not matter
-- - `x`: the sequence
-- - `data`: something to give to the function as well, in braces: `{value}`. The function then gets it
--   as a third argument
-- - `order`: [`NORMAL_ORDER`], or [`REVERSE_ORDER`] for the other way round
--
-- Elements for which the function returns 0 stay in the order that they were in.
--
-- With `data`, the function may also return `{number, value}`. The next call then gets that value.
--
-- Example:
-- ```
-- function by_age(sequence a, sequence b)
--     return compare(a[2], b[2])
-- end function
--
-- constant PEOPLE = {{"Anne", 18}, {"Bob", 21}, {"Chris", 16}}
-- ? custom_sort(by_age, PEOPLE)                        -- {{"Chris", 16}, {"Anne", 18}, {"Bob", 21}}
-- ? custom_sort(by_age, PEOPLE, {}, REVERSE_ORDER)     -- {{"Bob", 21}, {"Anne", 18}, {"Chris", 16}}
-- ```
--
-- With `data`:
-- ```
-- function by_column(sequence a, sequence b, integer column)
--     return compare(a[column], b[column])
-- end function
--
-- ? custom_sort(by_column, {{1, "b"}, {2, "a"}}, {2})      -- {{2, "a"}, {1, "b"}}
-- ```
--
-- See Also:
-- [`sort`], [`sort_columns`], [`compare`]

public function custom_sort(object custom_compare, sequence x, object data = {}, integer order = NORMAL_ORDER)
	-- A merge sort: pairs of sorted runs of x are merged into y, then the runs are
	-- twice as long and x and y change places.
	integer n = length(x), run = 1
	integer left, middle, right, last, take_right
	object result
	sequence y = x, other
	sequence args = {0, 0}

	if order >= 0 then
		order = -1
	else
		order = 1
	end if

	if atom(data) then
		args &= data
	elsif length(data) then
		args = append(args, data[1])
	end if

	while run < n do
		for first = 1 to n by 2 * run do
			left = first
			middle = first + run
			if middle > n + 1 then
				middle = n + 1
			end if
			right = middle
			last = middle + run - 1
			if last > n then
				last = n
			end if

			for k = first to last do
				if right > last then
					take_right = 0
				elsif left = middle then
					take_right = 1
				else
					-- the one from the right only if it must come first, so that equal
					-- elements stay in their order
					args[1] = x[right]
					args[2] = x[left]
					result = call_func(custom_compare, args)
					if sequence(result) then
						args[3] = result[2]
						result = result[1]
					end if
					take_right = eu:compare(result, 0) = order
				end if
				if take_right then
					y[k] = x[right]
					right += 1
				else
					y[k] = x[left]
					left += 1
				end if
			end for
		end for
		other = x
		x = y
		y = other
		run *= 2
	end while
	return x
end function


function column_compare(object a, object b, object cols)
-- Local function used by sort_columns()
	integer sign
	integer column

	for i = 1 to length(cols) do
		if cols[i] < 0 then
			sign = -1
			column = -cols[i]
		else
			sign = 1
			column = cols[i]
		end if
		if column <= length(a) then
			if column <= length(b) then
				if not equal(a[column], b[column]) then
					return sign * eu:compare(a[column], b[column])
				end if
			else
				return sign * -1
			end if
		else
			if column <= length(b) then
				return sign * 1
			end if
		end if
	end for
	return 0
end function

--**
-- Sorts rows by one or more of their columns.
--
-- Parameters:
-- - `x`: a sequence of rows
-- - `column_list`: the numbers of the columns. It uses the second one for rows in which the first is
--   the same, and so on. Put a minus before a number to have the largest first
--
-- A row that does not have the column counts as larger than those that do. Rows that are the same in
-- all these columns stay in the order that they were in.
--
-- Example:
-- ```
-- constant PEOPLE = {{"Bob", 21}, {"Chris", 16}, {"Anne", 21}}
-- ? sort_columns(PEOPLE, {2, 1})       -- {{"Chris", 16}, {"Anne", 21}, {"Bob", 21}}
-- ? sort_columns(PEOPLE, {-2, 1})      -- {{"Anne", 21}, {"Bob", 21}, {"Chris", 16}}
-- ```
--
-- See Also:
-- [`sort`], [`custom_sort`], [`dir`]

public function sort_columns(sequence x, sequence column_list)
	return custom_sort(routine_id("column_compare"), x, {column_list})
end function


--**
-- Puts two sorted sequences together into one that is sorted too. That is faster than sorting them
-- again.
--
-- Parameters:
-- - `a`, `b`: the sequences. Each must be sorted already
-- - `compfunc`: a function that decides the order, or -1 for the order of [`compare`]. It gets
--   `(x, y, userdata)`, and returns a number above 0 if `y` must come first
-- - `userdata`: what the function gets as its third argument
--
-- Example:
-- ```
-- ? merge({1, 5, 9}, {2, 6, 8, 10})      -- {1, 2, 5, 6, 8, 9, 10}
-- ```
--
-- See Also:
-- [`sort`], [`insertion_sort`]

public function merge(sequence a, sequence b, object compfunc = -1, object userdata = "")
	integer al,bl,n,r
	sequence s
	
	al = 1
	bl = 1
	n = 1
	s = repeat(0, length(a) + length(b))
	if not integer(compfunc) or compfunc >= 0 then
		while al <= length(a) and bl <= length(b) do
			r = call_func(compfunc,{a[al], b[bl], userdata})
			if r <= 0 then
				s[n] = a[al]
				al += 1
			else
				s[n] = b[bl]
				bl += 1
			end if
			n += 1
		end while
		
	else
		while al <= length(a) and bl <= length(b) do
			r = compare(a[al], b[bl])
			if r <= 0 then
				s[n] = a[al]
				al += 1
			else
				s[n] = b[bl]
				bl += 1
			end if
			n += 1
		end while
	end if
	
	if al > length(a) then
		s[n .. $] = b[bl .. $]
	elsif bl > length(b) then
		s[n .. $] = a[al .. $]
	end if
	
	return seqops:like(s, a)
end function

--**
-- Sorts a sequence, and adds something to it in the right place. It is fast if the sequence is
-- nearly sorted already, and slow for a long one that is not.
--
-- Parameters:
-- - `s`: the sequence
-- - `e`: what to add: an atom, or a sequence of elements
-- - `compfunc`: a function that decides the order, or -1 for the order of [`compare`]. It gets
--   `(x, y, userdata)`, and returns a number above 0 if `y` must come first
-- - `userdata`: what the function gets as its third argument
--
-- Example:
-- ```
-- sequence list = {2, 5, 9}
-- list = insertion_sort(list, 7)
-- ? list                                     -- {2, 5, 7, 9}
-- ? insertion_sort(list, {8, 1})             -- {1, 2, 5, 7, 8, 9}
-- ? insertion_sort({"b", "d"}, {"c"})        -- {"b", "c", "d"}
-- ```
--
-- See Also:
-- [`sort`], [`merge`]

public function insertion_sort(sequence s, object e = "",  object compfunc = -1, object userdata = "")
	object key
	integer a
	
	if atom(e) then
		s &= e
	elsif length(e) then
		return merge(insertion_sort(s,,compfunc, userdata), insertion_sort(e,,compfunc, userdata), compfunc, userdata)
	end if

	if equal(compfunc, -1) then
		
		for j = 2 to length(s) label "outer" do
			key = s[j]
			for i = j - 1 to 1 by -1 do
				if compare(s[i], key) <= 0 then
					a = i+1
					if a != j then
						s[a+1 .. j] = s[a .. j-1]
						s[a] = key
					end if
					continue "outer"
				end if
				a = i
			end for
			s[a+1 .. j] = s[a .. j-1]
			s[a] = key
		end for
	else
		for j = 2 to length(s) label "outer" do
			key = s[j]
			for i = j - 1 to 1 by -1 do
				if call_func(compfunc,{s[i], key, userdata}) <= 0 then
					a = i+1
					if a != j then
						s[a+1 .. j] = s[a .. j-1]
						s[a] = key
					end if
					continue "outer"
				end if
				a = i
			end for
			s[a+1 .. j] = s[a .. j-1]
			s[a] = key
		end for
	end if	
	return s
end function

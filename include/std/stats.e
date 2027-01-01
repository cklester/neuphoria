--****
-- # Statistics
--
-- Sums, averages, and how far numbers lie apart. Each routine takes a sequence of numbers.
--
-- ```
-- sequence marks = {7, 9, 6, 8, 7}
-- ? sum(marks)          -- 37
-- ? average(marks)      -- 7.4
-- ? median(marks)       -- 7
-- ? mode(marks)         -- {7}
-- ? largest(marks)      -- 9
-- ```
--
-- If there are texts among the numbers, see [Texts among the numbers](#texts-among-the-numbers).
--
-- ## Smallest and largest

namespace stats

include std/sequence.e
include std/mathcons.e
include std/sort.e


--**
-- Gives the smallest value of a sequence, or the second smallest, and so on.
--
-- Parameters:
-- - `data_set`: the values, in any order. They can be texts too
-- - `ordinal_idx`: which one: 1 for the smallest, 2 for the one after it
--
-- Returns:
-- `{value, its position in data_set}`, or `{}` if there are not that many.
--
-- Example:
-- ```
-- ? small({4, 5, 6, 8, 3}, 1)      -- {3, 5}
-- ? small({4, 5, 6, 8, 3}, 2)      -- {4, 1}
-- ? small({4, 5, 6, 8, 3}, 9)      -- {}
-- ```
--
-- See Also:
-- [`smallest`], [`sort`]

public function small(sequence data_set, integer ordinal_idx)
	sequence lSortedData

	if ordinal_idx < 1 or ordinal_idx > length(data_set) then
		return {}
	end if
	
	lSortedData = stdsort:sort(data_set)
	
	return {lSortedData[ordinal_idx], find(lSortedData[ordinal_idx], data_set)}
end function

--**
-- Gives the largest number of a sequence. It skips what is not a number.
--
-- Parameters:
-- - `data_set`: the numbers
--
-- Returns:
-- The number, or `{}` if there is none.
--
-- Example:
-- ```
-- ? largest({7, 2, 8, "text"})      -- 8
-- ```
--
-- See Also:
-- [`smallest`], [`range`], [`max`]
public function largest(object data_set)
	atom result_, temp_
	integer lFoundAny
	if atom(data_set) then
		return data_set
	end if
	lFoundAny = 0
	for i = 1 to length(data_set) do
		if atom(data_set[i]) then
			temp_ = data_set[i]
			if lFoundAny then
				if temp_ > result_ then
					result_ = temp_
				end if
			else
				result_ = temp_
				lFoundAny = 1
			end if
		end if
	end for
	if lFoundAny = 0 then
		return {}
	end if
	return result_
end function

--**
-- Gives the smallest number of a sequence. It skips what is not a number.
--
-- Parameters:
-- - `data_set`: the numbers
--
-- Returns:
-- The number, or `{}` if there is none.
--
-- Example:
-- ```
-- ? smallest({7, 2, 8, "text"})      -- 2
-- ```
--
-- See Also:
-- [`largest`], [`range`], [`small`], [`min`]
public function smallest(object data_set)
	atom result_, temp_
	integer lFoundAny
	if atom(data_set) then
			return data_set
	end if
	lFoundAny = 0
	for i = 1 to length(data_set) do
		if atom(data_set[i]) then
			temp_ = data_set[i]
			if lFoundAny then
				if temp_ < result_ then
					result_ = temp_
				end if
			else
				result_ = temp_
				lFoundAny = 1
			end if
		end if
	end for
	if lFoundAny = 0 then
		return {}
	end if
	return result_
end function

--**
-- Tells between which numbers the values lie. It skips what is not a number.
--
-- Parameters:
-- - `data_set`: the numbers
--
-- Returns:
-- `{smallest, largest, difference, middle between the two}`, or `{}` if there are no numbers.
--
-- Example:
-- ```
-- ? range({7, 2, 16, 5})      -- {2, 16, 14, 9}
-- ```
--
-- See Also:
-- [`smallest`], [`largest`]
public function range(object data_set)
	sequence result_
	atom temp_
	integer lFoundAny = 0
	
	if atom(data_set) then
		data_set = {data_set}
	end if
	
	for i = 1 to length(data_set) do
		if atom(data_set[i]) then
			temp_ = data_set[i]
			if lFoundAny then
				if temp_ < result_[1] then
					result_[1] = temp_
				elsif temp_ > result_[2] then
					result_[2] = temp_
				end if
			else
				result_ = {temp_, temp_, 0, 0}
				lFoundAny = 1
			end if
		end if
	end for
	if lFoundAny = 0 then
		return {}
	end if
	result_[3] = result_[2] - result_[1]
	result_[4] = (result_[1] + result_[2]) / 2
	return result_
end function

--****
-- ## Texts among the numbers
--
-- Many of the routines stop the program if there is a text, or another sequence, among the numbers.
-- To avoid that, give one of these as `subseq_opt`:
--
-- - `ST_IGNSTR` leaves them out
-- - `ST_ZEROSTR` takes them as 0
--
-- `ST_ALLNUM` is what they do if you say nothing.
--
-- ```
-- ? average({1, 2, "text"}, ST_IGNSTR)       -- 1.5
-- ? average({1, 2, "text"}, ST_ZEROSTR)      -- 1
-- ```

public enum
   --**
   -- The numbers are all there are: see [`stdev`].
   ST_FULLPOP,
   
   --**
   -- The numbers are a part of all there are.
   ST_SAMPLE

public enum 
   --**
   -- There are only numbers.
	ST_ALLNUM,
	
   --**
   -- Leaves texts out.
	ST_IGNSTR,
	
   --**
   -- Takes texts as 0.
	ST_ZEROSTR,
	
	$
   
function massage(sequence data_set, object subseq_opt)
	switch subseq_opt do
		case ST_IGNSTR then
			return stdseq:remove_subseq(data_set, stdseq:SEQ_NOALT)
			
		case ST_ZEROSTR then
			return stdseq:remove_subseq(data_set, 0)
			
		case else
			return data_set
	end switch
end function

--****
-- ## Sums, averages and distances

--**
-- Gives the standard deviation: how far the numbers usually lie from their average.
--
-- Parameters:
-- - `data_set`: the numbers
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
-- - `population_type`: `ST_SAMPLE` if the numbers are a part of all there are, such as the answers of
--   some of the people. `ST_FULLPOP` if they are all
--
-- Returns:
-- The number, or `{}` if there are no numbers. For one number it is 0.
--
-- It is the square root of the average of the squares of the differences. For a sample it divides by
-- one less than the count.
--
-- Example:
-- ```
-- ? stdev({4, 5, 6, 7, 5, 4, 3, 7})                      -- 1.457737974
-- ? stdev({4, 5, 6, 7, 5, 4, 3, 7}, , ST_FULLPOP)        -- 1.363589014
-- ```
--
-- See Also:
-- [`avedev`], [`average`]

public function stdev(sequence data_set, object subseq_opt = ST_ALLNUM, integer population_type = ST_SAMPLE)
	atom lSum
	atom lMean
	integer lCnt
	
	data_set = massage(data_set, subseq_opt)
	
	lCnt = length(data_set)
	
	if lCnt = 0 then
		return {}
	end if
	if lCnt = 1 then
		return 0
	end if
	
	lSum = 0
	for i = 1 to length(data_set) do
		lSum += data_set[i]
	end for
	
	lMean = lSum / lCnt
	lSum = 0
	for i = 1 to length(data_set) do
		lSum += power(data_set[i] - lMean, 2)
	end for
	
	if population_type = ST_SAMPLE then
		lCnt -= 1
	end if
	
	return power(lSum / lCnt, 0.5)
end function

--**
-- Gives the average distance of the numbers from their average.
--
-- Parameters:
-- - `data_set`: the numbers
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
-- - `population_type`: `ST_SAMPLE` or `ST_FULLPOP`, as for [`stdev`]
--
-- Returns:
-- The number, or `{}` if there are no numbers. For one number it is 0.
--
-- `ST_SAMPLE`, which it uses if you say nothing, divides by one less than the count. Use `ST_FULLPOP`
-- for the plain average.
--
-- Example:
-- ```
-- ? avedev({1, 2, 6}, , ST_FULLPOP)      -- 2
-- ? avedev({1, 2, 6})                    -- 3
-- ```
--
-- See Also:
-- [`stdev`], [`average`]

public function avedev(sequence data_set, object subseq_opt = ST_ALLNUM, integer population_type = ST_SAMPLE)
	atom lSum
	atom lMean
	integer lCnt
	
	data_set = massage(data_set, subseq_opt)
	
	lCnt = length(data_set)
	
	if lCnt = 0 then
		return {}
	end if
	if lCnt = 1 then
		return 0
	end if
	lSum = 0

	for i = 1 to length(data_set) do
		lSum += data_set[i]
	end for
	
	lMean = lSum / lCnt
	lSum = 0
	for i = 1 to length(data_set) do
		if data_set[i] > lMean then
			lSum += data_set[i] - lMean
		else
			lSum += lMean - data_set[i]
		end if
	end for
	
	if population_type = ST_SAMPLE then
		lCnt -= 1
	end if
	return lSum / lCnt
end function

--**
-- Adds up numbers.
--
-- Parameters:
-- - `data_set`: the numbers
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
--
-- Returns:
-- The sum. It is 0 if there are no numbers.
--
-- Example:
-- ```
-- ? sum({7, 2, 8.5})                     -- 17.5
-- ? sum({7, 2, "text"}, ST_IGNSTR)       -- 9
-- ```
--
-- See Also:
-- [`average`], [`count`]

public function sum(object data_set, object subseq_opt = ST_ALLNUM)
	atom result_
	if atom(data_set) then
		return data_set
	end if
	
	data_set = massage(data_set, subseq_opt)
	result_ = 0
	for i = 1 to length(data_set) do
		result_ += data_set[i]
	end for

	return result_
end function

--**
-- Gives how many elements a sequence has.
--
-- Parameters:
-- - `data_set`: the sequence. For an atom, the result is 1
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers). Only
--   with `ST_IGNSTR` does it leave them out
--
-- Example:
-- ```
-- ? count({7, 2, "text"})                  -- 3
-- ? count({7, 2, "text"}, ST_IGNSTR)       -- 2
-- ```
--
-- See Also:
-- [`length`], [`sum`]

public function count(object data_set, object subseq_opt = ST_ALLNUM)
	if atom(data_set) then
		return 1
	end if
	
	return length(massage(data_set, subseq_opt))

end function


--**
-- Gives the average: the sum, divided by the count.
--
-- Parameters:
-- - `data_set`: the numbers
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
--
-- Returns:
-- The average, or `{}` if there are no numbers.
--
-- Example:
-- ```
-- ? average({1, 2, 3, 4})                     -- 2.5
-- ? average({1, 2, "text"}, ST_IGNSTR)        -- 1.5
-- ```
--
-- See Also:
-- [`median`], [`mode`], [`geomean`], [`harmean`], [`movavg`]
public function average(object data_set, object subseq_opt = ST_ALLNUM)
	
	if atom(data_set) then
		return data_set
	end if
	
	data_set = massage(data_set, subseq_opt)
	
	if length(data_set) = 0 then
		return {}
	end if
	return sum(data_set) / length(data_set)
end function

-- A product is kept between these, so that it never gets out of an atom's range
constant LARGE_PRODUCT = 1e150, SMALL_PRODUCT = 1e-150

--**
-- Gives the geometric mean: the n-th root of the product of n numbers. Use it for numbers that are
-- multiplied, such as growth.
--
-- Parameters:
-- - `data_set`: the numbers. It leaves out the minus of those below 0
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
--
-- Returns:
-- The mean. It is 1 if there are no numbers, and for one number it is that number, with its minus.
--
-- Example:
-- ```
-- ? geomean({2, 8})      -- 4
-- ```
--
-- See Also:
-- [`average`], [`harmean`]

public function geomean(object data_set, object subseq_opt = ST_ALLNUM)
	atom product = 1
	atom logs = 0 -- of what is not in the product
	integer count

	if atom(data_set) then
		return data_set
	end if

	data_set = massage(data_set, subseq_opt)
	count = length(data_set)
	if count = 0 then
		return 1
	end if
	if count = 1 then
		return data_set[1]
	end if

	for i = 1 to count do
		atom x = data_set[i]
		if x = 0 then
			return 0
		elsif x < 0 then
			x = -x
		end if
		if x > LARGE_PRODUCT or x < SMALL_PRODUCT then
			logs += log(x)
		else
			product *= x
			if product > LARGE_PRODUCT or product < SMALL_PRODUCT then
				logs += log(product)
				product = 1
			end if
		end if
	end for

	if logs = 0 then
		return power(product, 1 / count)
	end if
	return power(mathcons:E, (logs + log(product)) / count)
end function

--**
-- Gives the harmonic mean: 1 divided by the average of `1 / x`. Use it for speeds over the same
-- distance.
--
-- Parameters:
-- - `data_set`: the numbers
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
--
-- Returns:
-- The mean. It is 0 if there are no numbers, or if one of them is 0.
--
-- Example:
-- ```
-- -- there with 60 km an hour, and back with 30
-- ? harmean({60, 30})      -- 40
-- ```
--
-- See Also:
-- [`average`], [`geomean`]

public function harmean(sequence data_set, object subseq_opt = ST_ALLNUM)
	integer count
	atom inverses = 0, size = 0

	data_set = massage(data_set, subseq_opt)
	count = length(data_set)
	if count = 1 then
		return data_set[1]
	end if

	for i = 1 to count do
		atom x = data_set[i]
		if x = 0 then
			return 0
		end if
		x = 1 / x
		inverses += x
		if x < 0 then
			size -= x
		else
			size += x
		end if
	end for

	-- inverses that cancel out leave nothing but the rounding of the sum
	if inverses <= size * 1e-15 and inverses >= -size * 1e-15 then
		return 0
	end if
	return count / inverses
end function
 
-- movavg() where all weights are 1. The data is seen as blocks as long as a period. A
-- period then is the end of one block and the start of the next, so its sum is put
-- together from two others, and the time does not depend on the period.
function plain_movavg(sequence data_set, integer period)
	if length(data_set) < period then
		data_set = repeat(0, period - length(data_set)) & data_set
	end if
	integer len = length(data_set), n = 0
	sequence averages = repeat(0, len - period + 1)
	sequence to_end = repeat(0, len) -- from here to the end of its block
	atom total = 0
	for i = len to 1 by -1 do
		if remainder(i, period) = 0 then
			total = 0
		end if
		if atom(data_set[i]) then
			total += data_set[i]
		end if
		to_end[i] = total
	end for

	total = 0 -- from the start of the block
	for i = 1 to len do
		if atom(data_set[i]) then
			total += data_set[i]
			n += 1
		end if
		if i >= period then
			integer first = i - period + 1
			atom period_sum = to_end[first]
			if remainder(i, period) then
				period_sum += total
			end if
			if n > 0 then
				averages[first] = period_sum / n
			end if
			if atom(data_set[first]) then
				n -= 1
			end if
		end if
		if remainder(i, period) = 0 then
			total = 0
		end if
	end for
	return averages
end function

--**
-- Gives the average of each group of neighbours: of 1 to 5, then of 2 to 6, and so on. This makes a
-- line that goes up and down a lot smoother.
--
-- Parameters:
-- - `data_set`: the numbers. It skips what is not a number
-- - `period_delta`: how many neighbours, or a sequence with a weight for each of them
--
-- Returns:
-- A sequence with an average for each group. It is `{}` if there are no numbers, or the group is
-- smaller than 1. If there are fewer numbers than a group needs, it puts zeros before them.
--
-- With weights, it multiplies each number by its weight, and divides the sum by the count, not by the
-- sum of the weights. So let the weights have an average of 1.
--
-- Example:
-- ```
-- ? movavg({7, 2, 8, 5, 6}, 2)                 -- {4.5, 5, 6.5, 5.5}
-- ? movavg({7, 2, 8, 5, 6}, {0.5, 1.5})        -- {3.25, 6.5, 5.75, 5.75}
-- ```
--
-- See Also:
-- [`emovavg`], [`average`]
public function movavg(object data_set, object period_delta)
	sequence result_ 
	integer lLow
	integer lHigh
	integer j
	integer n

	if atom(data_set) then
		data_set = {data_set}
		
	elsif count(data_set) = 0 then
		return data_set
	end if
	
	if atom(period_delta) then
		if floor(period_delta) < 1 then
			return {}
		end if
		return plain_movavg(data_set, floor(period_delta))
	end if
	
	if length(data_set) < length(period_delta) then
		data_set = repeat(0, length(period_delta) - length(data_set)) & data_set
	end if
	lLow = 1
	lHigh = length(period_delta)
	result_ = repeat(0, length(data_set) - length(period_delta) + 1)
	while lHigh <= length(data_set) do
		j = 1
		n = 0
		for i = lLow to lHigh do
			if atom(data_set[i]) then
				result_[lLow] += data_set[i] * period_delta[j]
				n += 1
			end if
			j += 1
		end for
		if n > 0 then
			result_[lLow] /= n
		else
			result_[lLow] = 0
		end if

		lLow += 1
		lHigh += 1
	end while
		
	return result_
end function

--**
-- Gives for each number an average of it and all before it, in which older ones count less and less.
--
-- Parameters:
-- - `data_set`: the numbers. What is not a number stays as it is
-- - `smoothing_factor`: from 0 to 1. With 1 the numbers stay the same, and with 0 they all become the
--   average. Anything else means `2 / (count + 1)`
--
-- Returns:
-- A sequence as long as `data_set`.
--
-- Each result is `previous + factor * (number - previous)`. It begins with the average of all.
--
-- Example:
-- ```
-- ? emovavg({7, 2, 8, 5, 6}, 0.75)
-- -- {6.65, 3.1625, 6.790625, 5.44765625, 5.861914063}
-- ```
--
-- See Also:
-- [`movavg`], [`average`]

public function emovavg(object data_set, atom smoothing_factor)
	atom lPrev
	if atom(data_set) then
		data_set = {data_set}
		
	elsif count(data_set, ST_IGNSTR) = 0 then
		return data_set
	end if
	
	if smoothing_factor < 0 or smoothing_factor > 1 then
		smoothing_factor = (2 / (count(data_set, ST_IGNSTR) + 1))
	end if
	
	lPrev = average(data_set, ST_IGNSTR)
	for i = 1 to length(data_set) do
		if atom(data_set[i]) then
			data_set[i] = (data_set[i] - lPrev) * smoothing_factor + lPrev
			lPrev = data_set[i]
		end if
	end for
	return data_set
end function

--**
-- Gives the number in the middle, once they are in order. A few very large or small numbers do not
-- change it much, as they do with the average.
--
-- Parameters:
-- - `data_set`: the numbers
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
--
-- Returns:
-- The number, or `{}` if there are none. If two are in the middle, it gives their average. Two texts
-- have no average: then it gives the first of them.
--
-- Example:
-- ```
-- ? median({1, 100, 3})       -- 3
-- ? median({1, 2, 3, 4})      -- 2.5
-- ```
--
-- See Also:
-- [`average`], [`mode`]

public function median(object data_set, object subseq_opt = ST_ALLNUM)
	if atom(data_set) then
		return data_set
	end if

	data_set = massage(data_set, subseq_opt)

	if length(data_set) = 0 then
		return data_set
	end if
	data_set = stdsort:sort(data_set)
	integer middle = floor((length(data_set) + 1) / 2)
	if remainder(length(data_set), 2) = 0
	and atom(data_set[middle]) and atom(data_set[middle + 1]) then
		return (data_set[middle] + data_set[middle + 1]) / 2
	end if
	return data_set[middle]

end function

--**
-- Counts how often each value occurs.
--
-- Parameters:
-- - `data_set`: the values. They can be texts
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
--
-- Returns:
-- A sequence of `{count, value}`, with the highest count first. For an empty sequence it is
-- `{{1, {}}}`.
--
-- Example:
-- ```
-- ? raw_frequency({"red", "blue", "red"})      -- {{2, "red"}, {1, "blue"}}
-- ```
--
-- See Also:
-- [`mode`]

public function raw_frequency(object data_set, object subseq_opt = ST_ALLNUM)
	sequence counts
	integer different = 0, first = 1

	if atom(data_set) then
		return {{1,data_set}}
	end if

	data_set = massage(data_set, subseq_opt)

	if length(data_set) = 0 then
		return {{1,data_set}}
	end if

	-- the same values are side by side once they are sorted
	data_set = stdsort:sort(data_set)
	counts = repeat(0, length(data_set))
	for i = 1 to length(data_set) do
		if i = length(data_set) or not equal(data_set[i], data_set[i + 1]) then
			different += 1
			counts[different] = {i - first + 1, data_set[i]}
			first = i + 1
		end if
	end for
	return stdsort:sort(counts[1 .. different], stdsort:DESCENDING)
end function

--**
-- Gives the value that occurs most.
--
-- Parameters:
-- - `data_set`: the values. They can be texts
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
--
-- Returns:
-- A sequence, because there can be more than one. It is `{}` for an empty sequence.
--
-- Example:
-- ```
-- ? mode({7, 2, 8, 8, 5})                  -- {8}
-- ? mode({7, 2, 8, 8, 7})                  -- {8, 7}
-- ? mode({"red", "blue", "red"})           -- {"red"}
-- ```
--
-- See Also:
-- [`raw_frequency`], [`median`], [`average`]

public function mode(sequence data_set, object subseq_opt = ST_ALLNUM)
	
	sequence lCounts
	sequence lRes
	
	data_set = massage(data_set, subseq_opt)
	
	if not length( data_set ) then
		return {}
	end if

	lCounts = raw_frequency(data_set, subseq_opt)
	
	lRes = {lCounts[1][2]}
	for i = 2 to length(lCounts) do
		if lCounts[i][1] < lCounts[1][1] then
			exit
		end if
		lRes = append(lRes, lCounts[i][2])
	end for
	
	return lRes
	
end function

--**
-- Gives the distance from the average, to a power.
--
-- Parameters:
-- - `data_set`: the numbers whose average counts
-- - `datum`: the number, or a sequence of them, whose distance you want
-- - `order_mag`: the power
-- - `subseq_opt`: what to do with texts in `data_set`: see
--   [Texts among the numbers](#texts-among-the-numbers)
--
-- Returns:
-- The result for `datum`: a number, or a sequence of them. It is 0 if `data_set` has no numbers.
--
-- Example:
-- ```
-- ? central_moment({1, 2, 6}, 6)                   -- 3
-- ? central_moment({1, 2, 6}, {1, 2, 6}, 2)        -- {4, 1, 9}
-- ```
--
-- See Also:
-- [`sum_central_moments`]
public function central_moment(sequence data_set, object datum, integer order_mag = 1, object subseq_opt = ST_ALLNUM)

	atom lMean
	
	data_set = massage(data_set, subseq_opt)

	if length(data_set) = 0 then
		return 0
	end if
	
	lMean = average(data_set)
	
	return power( datum - lMean, order_mag)

end function
 
--**
-- Adds up the distances from the average, each to a power.
--
-- Parameters:
-- - `data_set`: the numbers
-- - `order_mag`: the power
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
--
-- Example:
-- ```
-- ? sum_central_moments({1, 2, 6}, 2)      -- 14
-- ```
--
-- See Also:
-- [`central_moment`], [`stdev`]
public function sum_central_moments(object data_set, integer order_mag = 1, object subseq_opt = ST_ALLNUM)
	if atom(data_set) then
		data_set = {data_set}
	end if
	data_set = massage(data_set, subseq_opt)
	return sum( central_moment(data_set, data_set, order_mag) )
end function

--**
-- Tells on which side of the average the numbers reach further.
--
-- Parameters:
-- - `data_set`: the numbers
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
--
-- Returns:
-- A number above 0 if they reach further up, and below 0 if they reach further down. It is 0 if both
-- sides are alike. It is `{}` if there are no numbers.
--
-- Example:
-- ```
-- ? skewness({1, 1, 1, 10})          -- 1
-- ? skewness({10, 10, 10, 1})        -- -1
-- ? skewness({1, 2, 3})              -- 0
-- ```
--
-- See Also:
-- [`kurtosis`]
public function skewness(object data_set, object subseq_opt = ST_ALLNUM)

	if atom(data_set) then
		return data_set
	end if
	
	data_set = massage(data_set, subseq_opt)
	
	if length(data_set) = 0 then
		return data_set
	end if
	atom sd = stdev(data_set)
	if sd = 0 then
		return 0 -- all are the same
	end if
	return sum_central_moments(data_set, 3) / ((length(data_set) - 1) * power(sd, 3))
	
end function

--**
-- Tells whether there are numbers very far from the average, compared with a normal distribution.
--
-- Parameters:
-- - `data_set`: the numbers
-- - `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
--
-- Returns:
-- A number above 0 if there are more of these than in a normal distribution, and below 0 if there are
-- fewer. It is `{0}` if there are no numbers, and `{1}` if all are the same.
--
-- Example:
-- ```
-- ? kurtosis({1, 2, 6, 3, 3, 3, 20})      -- 1.004111083
-- ? kurtosis({5, 5})                      -- {1}
-- ```
--
-- See Also:
-- [`skewness`]
public function kurtosis(object data_set, object subseq_opt = ST_ALLNUM)
	atom sd
	
	if atom(data_set) then
		return data_set
	end if
	data_set = massage(data_set, subseq_opt)
	if length(data_set) = 0 then
		return {0}
	end if
	sd = stdev(data_set)
	if sd = 0 then
		return {1}
	end if
	
	return (sum_central_moments(data_set, 4) / ((length(data_set) - 1) * power(stdev(data_set), 4))) - 3

end function

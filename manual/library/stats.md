<!-- Made from include/std/stats.e by source/make_library.neu: change the comments there -->
# Statistics

```euphoria
include std/stats.e
```

Its namespace is `stats`.

Sums, averages, and how far numbers lie apart. Each routine takes a sequence of numbers.

```euphoria
sequence marks = {7, 9, 6, 8, 7}
? sum(marks)          -- 37
? average(marks)      -- 7.4
? median(marks)       -- 7
? mode(marks)         -- {7}
? largest(marks)      -- 9
```

If there are texts among the numbers, see [Texts among the numbers](#texts-among-the-numbers).

- [Smallest and largest](#smallest-and-largest): [`small`](#small), [`largest`](#largest), [`smallest`](#smallest), [`range`](#range)
- [Texts among the numbers](#texts-among-the-numbers)
- [Sums, averages and distances](#sums-averages-and-distances): [`stdev`](#stdev), [`avedev`](#avedev), [`sum`](#sum), [`count`](#count), [`average`](#average), [`geomean`](#geomean), [`harmean`](#harmean), [`movavg`](#movavg), [`emovavg`](#emovavg), [`median`](#median), [`raw_frequency`](#raw_frequency), [`mode`](#mode), [`central_moment`](#central_moment), [`sum_central_moments`](#sum_central_moments), [`skewness`](#skewness), [`kurtosis`](#kurtosis)

## Smallest and largest

### small

```euphoria
function small(sequence data_set, integer ordinal_idx)
```

Gives the smallest value of a sequence, or the second smallest, and so on.

**Parameters:**

- `data_set`: the values, in any order. They can be texts too
- `ordinal_idx`: which one: 1 for the smallest, 2 for the one after it

**Returns:** `{value, its position in data_set}`, or `{}` if there are not that many.

**Example:**

```euphoria
? small({4, 5, 6, 8, 3}, 1)      -- {3, 5}
? small({4, 5, 6, 8, 3}, 2)      -- {4, 1}
? small({4, 5, 6, 8, 3}, 9)      -- {}
```

**See also:** [`smallest`], [`sort`]

### largest

```euphoria
function largest(object data_set)
```

Gives the largest number of a sequence. It skips what is not a number.

**Parameters:**

- `data_set`: the numbers

**Returns:** The number, or `{}` if there is none.

**Example:**

```euphoria
? largest({7, 2, 8, "text"})      -- 8
```

**See also:** [`smallest`], [`range`], [`max`]

### smallest

```euphoria
function smallest(object data_set)
```

Gives the smallest number of a sequence. It skips what is not a number.

**Parameters:**

- `data_set`: the numbers

**Returns:** The number, or `{}` if there is none.

**Example:**

```euphoria
? smallest({7, 2, 8, "text"})      -- 2
```

**See also:** [`largest`], [`range`], [`small`], [`min`]

### range

```euphoria
function range(object data_set)
```

Tells between which numbers the values lie. It skips what is not a number.

**Parameters:**

- `data_set`: the numbers

**Returns:** `{smallest, largest, difference, middle between the two}`, or `{}` if there are no numbers.

**Example:**

```euphoria
? range({7, 2, 16, 5})      -- {2, 16, 14, 9}
```

**See also:** [`smallest`], [`largest`]

## Texts among the numbers

Many of the routines stop the program if there is a text, or another sequence, among the numbers.
To avoid that, give one of these as `subseq_opt`:

- `ST_IGNSTR` leaves them out
- `ST_ZEROSTR` takes them as 0

`ST_ALLNUM` is what they do if you say nothing.

```euphoria
? average({1, 2, "text"}, ST_IGNSTR)       -- 1.5
? average({1, 2, "text"}, ST_ZEROSTR)      -- 1
```

| Name | Meaning |
| --- | --- |
| `ST_FULLPOP` | The numbers are all there are: see [`stdev`]. |
| `ST_SAMPLE` | The numbers are a part of all there are. |

| Name | Meaning |
| --- | --- |
| `ST_ALLNUM` | There are only numbers. |
| `ST_IGNSTR` | Leaves texts out. |
| `ST_ZEROSTR` | Takes texts as 0. |

## Sums, averages and distances

### stdev

```euphoria
function stdev(sequence data_set, object subseq_opt = ST_ALLNUM, integer population_type = ST_SAMPLE)
```

Gives the standard deviation: how far the numbers usually lie from their average.

**Parameters:**

- `data_set`: the numbers
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
- `population_type`: `ST_SAMPLE` if the numbers are a part of all there are, such as the answers of
  some of the people. `ST_FULLPOP` if they are all

**Returns:** The number, or `{}` if there are no numbers. For one number it is 0.

It is the square root of the average of the squares of the differences. For a sample it divides by
one less than the count.

**Example:**

```euphoria
? stdev({4, 5, 6, 7, 5, 4, 3, 7})                      -- 1.457737974
? stdev({4, 5, 6, 7, 5, 4, 3, 7}, , ST_FULLPOP)        -- 1.363589014
```

**See also:** [`avedev`], [`average`]

### avedev

```euphoria
function avedev(sequence data_set, object subseq_opt = ST_ALLNUM, integer population_type = ST_SAMPLE)
```

Gives the average distance of the numbers from their average.

**Parameters:**

- `data_set`: the numbers
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)
- `population_type`: `ST_SAMPLE` or `ST_FULLPOP`, as for [`stdev`]

**Returns:** The number, or `{}` if there are no numbers. For one number it is 0.

`ST_SAMPLE`, which it uses if you say nothing, divides by one less than the count. Use `ST_FULLPOP`
for the plain average.

**Example:**

```euphoria
? avedev({1, 2, 6}, , ST_FULLPOP)      -- 2
? avedev({1, 2, 6})                    -- 3
```

**See also:** [`stdev`], [`average`]

### sum

```euphoria
function sum(object data_set, object subseq_opt = ST_ALLNUM)
```

Adds up numbers.

**Parameters:**

- `data_set`: the numbers
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)

**Returns:** The sum. It is 0 if there are no numbers.

**Example:**

```euphoria
? sum({7, 2, 8.5})                     -- 17.5
? sum({7, 2, "text"}, ST_IGNSTR)       -- 9
```

**See also:** [`average`], [`count`]

### count

```euphoria
function count(object data_set, object subseq_opt = ST_ALLNUM)
```

Gives how many elements a sequence has.

**Parameters:**

- `data_set`: the sequence. For an atom, the result is 1
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers). Only
  with `ST_IGNSTR` does it leave them out

**Example:**

```euphoria
? count({7, 2, "text"})                  -- 3
? count({7, 2, "text"}, ST_IGNSTR)       -- 2
```

**See also:** [`length`], [`sum`]

### average

```euphoria
function average(object data_set, object subseq_opt = ST_ALLNUM)
```

Gives the average: the sum, divided by the count.

**Parameters:**

- `data_set`: the numbers
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)

**Returns:** The average, or `{}` if there are no numbers.

**Example:**

```euphoria
? average({1, 2, 3, 4})                     -- 2.5
? average({1, 2, "text"}, ST_IGNSTR)        -- 1.5
```

**See also:** [`median`], [`mode`], [`geomean`], [`harmean`], [`movavg`]

### geomean

```euphoria
function geomean(object data_set, object subseq_opt = ST_ALLNUM)
```

Gives the geometric mean: the n-th root of the product of n numbers. Use it for numbers that are
multiplied, such as growth.

**Parameters:**

- `data_set`: the numbers. It leaves out the minus of those below 0
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)

**Returns:** The mean. It is 1 if there are no numbers, and for one number it is that number, with its minus.

**Example:**

```euphoria
? geomean({2, 8})      -- 4
```

**See also:** [`average`], [`harmean`]

### harmean

```euphoria
function harmean(sequence data_set, object subseq_opt = ST_ALLNUM)
```

Gives the harmonic mean: 1 divided by the average of `1 / x`. Use it for speeds over the same
distance.

**Parameters:**

- `data_set`: the numbers
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)

**Returns:** The mean. It is 0 if there are no numbers, or if one of them is 0.

**Example:**

```euphoria
-- there with 60 km an hour, and back with 30
? harmean({60, 30})      -- 40
```

**See also:** [`average`], [`geomean`]

### movavg

```euphoria
function movavg(object data_set, object period_delta)
```

Gives the average of each group of neighbours: of 1 to 5, then of 2 to 6, and so on. This makes a
line that goes up and down a lot smoother.

**Parameters:**

- `data_set`: the numbers. It skips what is not a number
- `period_delta`: how many neighbours, or a sequence with a weight for each of them

**Returns:** A sequence with an average for each group. It is `{}` if there are no numbers, or the group is
smaller than 1. If there are fewer numbers than a group needs, it puts zeros before them.

With weights, it multiplies each number by its weight, and divides the sum by the count, not by the
sum of the weights. So let the weights have an average of 1.

**Example:**

```euphoria
? movavg({7, 2, 8, 5, 6}, 2)                 -- {4.5, 5, 6.5, 5.5}
? movavg({7, 2, 8, 5, 6}, {0.5, 1.5})        -- {3.25, 6.5, 5.75, 5.75}
```

**See also:** [`emovavg`], [`average`]

### emovavg

```euphoria
function emovavg(object data_set, atom smoothing_factor)
```

Gives for each number an average of it and all before it, in which older ones count less and less.

**Parameters:**

- `data_set`: the numbers. What is not a number stays as it is
- `smoothing_factor`: from 0 to 1. With 1 the numbers stay the same, and with 0 they all become the
  average. Anything else means `2 / (count + 1)`

**Returns:** A sequence as long as `data_set`.

Each result is `previous + factor * (number - previous)`. It begins with the average of all.

**Example:**

```euphoria
? emovavg({7, 2, 8, 5, 6}, 0.75)
-- {6.65, 3.1625, 6.790625, 5.44765625, 5.861914063}
```

**See also:** [`movavg`], [`average`]

### median

```euphoria
function median(object data_set, object subseq_opt = ST_ALLNUM)
```

Gives the number in the middle, once they are in order. A few very large or small numbers do not
change it much, as they do with the average.

**Parameters:**

- `data_set`: the numbers
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)

**Returns:** The number, or `{}` if there are none. If two are in the middle, it gives their average. Two texts
have no average: then it gives the first of them.

**Example:**

```euphoria
? median({1, 100, 3})       -- 3
? median({1, 2, 3, 4})      -- 2.5
```

**See also:** [`average`], [`mode`]

### raw_frequency

```euphoria
function raw_frequency(object data_set, object subseq_opt = ST_ALLNUM)
```

Counts how often each value occurs.

**Parameters:**

- `data_set`: the values. They can be texts
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)

**Returns:** A sequence of `{count, value}`, with the highest count first. For an empty sequence it is
`{{1, {}}}`.

**Example:**

```euphoria
? raw_frequency({"red", "blue", "red"})      -- {{2, "red"}, {1, "blue"}}
```

**See also:** [`mode`]

### mode

```euphoria
function mode(sequence data_set, object subseq_opt = ST_ALLNUM)
```

Gives the value that occurs most.

**Parameters:**

- `data_set`: the values. They can be texts
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)

**Returns:** A sequence, because there can be more than one. It is `{}` for an empty sequence.

**Example:**

```euphoria
? mode({7, 2, 8, 8, 5})                  -- {8}
? mode({7, 2, 8, 8, 7})                  -- {8, 7}
? mode({"red", "blue", "red"})           -- {"red"}
```

**See also:** [`raw_frequency`], [`median`], [`average`]

### central_moment

```euphoria
function central_moment(sequence data_set, object datum, integer order_mag = 1, object subseq_opt = ST_ALLNUM)
```

Gives the distance from the average, to a power.

**Parameters:**

- `data_set`: the numbers whose average counts
- `datum`: the number, or a sequence of them, whose distance you want
- `order_mag`: the power
- `subseq_opt`: what to do with texts in `data_set`: see
  [Texts among the numbers](#texts-among-the-numbers)

**Returns:** The result for `datum`: a number, or a sequence of them. It is 0 if `data_set` has no numbers.

**Example:**

```euphoria
? central_moment({1, 2, 6}, 6)                   -- 3
? central_moment({1, 2, 6}, {1, 2, 6}, 2)        -- {4, 1, 9}
```

**See also:** [`sum_central_moments`]

### sum_central_moments

```euphoria
function sum_central_moments(object data_set, integer order_mag = 1, object subseq_opt = ST_ALLNUM)
```

Adds up the distances from the average, each to a power.

**Parameters:**

- `data_set`: the numbers
- `order_mag`: the power
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)

**Example:**

```euphoria
? sum_central_moments({1, 2, 6}, 2)      -- 14
```

**See also:** [`central_moment`], [`stdev`]

### skewness

```euphoria
function skewness(object data_set, object subseq_opt = ST_ALLNUM)
```

Tells on which side of the average the numbers reach further.

**Parameters:**

- `data_set`: the numbers
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)

**Returns:** A number above 0 if they reach further up, and below 0 if they reach further down. It is 0 if both
sides are alike. It is `{}` if there are no numbers.

**Example:**

```euphoria
? skewness({1, 1, 1, 10})          -- 1
? skewness({10, 10, 10, 1})        -- -1
? skewness({1, 2, 3})              -- 0
```

**See also:** [`kurtosis`]

### kurtosis

```euphoria
function kurtosis(object data_set, object subseq_opt = ST_ALLNUM)
```

Tells whether there are numbers very far from the average, compared with a normal distribution.

**Parameters:**

- `data_set`: the numbers
- `subseq_opt`: what to do with texts: see [Texts among the numbers](#texts-among-the-numbers)

**Returns:** A number above 0 if there are more of these than in a normal distribution, and below 0 if there are
fewer. It is `{0}` if there are no numbers, and `{1}` if all are the same.

**Example:**

```euphoria
? kurtosis({1, 2, 6, 3, 3, 3, 20})      -- 1.004111083
? kurtosis({5, 5})                      -- {1}
```

**See also:** [`skewness`]

[`avedev`]: #avedev
[`average`]: #average
[`central_moment`]: #central_moment
[`count`]: #count
[`emovavg`]: #emovavg
[`geomean`]: #geomean
[`harmean`]: #harmean
[`kurtosis`]: #kurtosis
[`largest`]: #largest
[`length`]: sequence.md#length
[`max`]: math.md#max
[`median`]: #median
[`min`]: math.md#min
[`mode`]: #mode
[`movavg`]: #movavg
[`range`]: #range
[`raw_frequency`]: #raw_frequency
[`skewness`]: #skewness
[`small`]: #small
[`smallest`]: #smallest
[`sort`]: sort.md#sort
[`stdev`]: #stdev
[`sum_central_moments`]: #sum_central_moments
[`sum`]: #sum

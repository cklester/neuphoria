<!-- Made from include/std/sequence.e by source/make_library.neu: change the comments there -->
# Working with sequences

```euphoria
include std/sequence.e
```

Its namespace is `stdseq`.

- [Constants](#constants)
- [Basics](#basics): [`binop_ok`](#binop_ok), [`fetch`](#fetch), [`store`](#store), [`valid_index`](#valid_index), [`rotate`](#rotate), [`columnize`](#columnize), [`apply`](#apply), [`mapping`](#mapping), [`length`](#length), [`reverse`](#reverse), [`shuffle`](#shuffle)
- [Making sequences](#making-sequences): [`series`](#series), [`repeat_pattern`](#repeat_pattern), [`repeat`](#repeat)
- [Adding](#adding): [`append`](#append), [`prepend`](#prepend), [`insert`](#insert), [`splice`](#splice), [`pad_head`](#pad_head), [`pad_tail`](#pad_tail), [`add_item`](#add_item), [`remove_item`](#remove_item)
- [Taking, removing and replacing](#taking-removing-and-replacing): [`head`](#head), [`tail`](#tail), [`mid`](#mid), [`slice`](#slice), [`vslice`](#vslice), [`remove`](#remove), [`patch`](#patch), [`remove_all`](#remove_all), [`retain_all`](#retain_all), [`filter`](#filter), [`STDFLTR_ALPHA`](#stdfltr_alpha), [`replace`](#replace), [`extract`](#extract), [`project`](#project)
- [Splitting, joining and other shapes](#splitting-joining-and-other-shapes): [`split`](#split), [`split_any`](#split_any), [`join`](#join), [`breakup`](#breakup), [`flatten`](#flatten), [`pivot`](#pivot), [`build_list`](#build_list), [`transform`](#transform), [`transmute`](#transmute), [`sim_index`](#sim_index), [`SEQ_NOALT`](#seq_noalt), [`remove_subseq`](#remove_subseq), [`remove_dups`](#remove_dups), [`combine`](#combine), [`minsize`](#minsize)

## Constants

`ADD_PREPEND`, `ADD_APPEND`, `ADD_SORT_UP`, `ADD_SORT_DOWN`

`ROTATE_LEFT`, `ROTATE_RIGHT`

## Basics

### binop_ok

```euphoria
function binop_ok(object a, object b)
```

Says whether two objects have shapes that go together, so that `a + b` and the like work on
them.

**Parameters:**

- `a`, `b`: the two objects

**Returns:** 1 or 0. An atom goes with everything. Two sequences must have the same length, and so must the
sequences inside them.

**Example:**

```euphoria
? binop_ok({1, 2, 3}, {4, 5})             -- 0
? binop_ok({1, 2, 3}, 4)                  -- 1
? binop_ok({1, 2, 3}, {4, {5, 6}, 7})     -- 1
```

**See also:** [`series`]

### fetch

```euphoria
function fetch(sequence source, sequence indexes)
```

Gets an element from deep inside a sequence.

**Parameters:**

- `source`: the sequence
- `indexes`: the way to the element: `{5, 2, 3}` is `source[5][2][3]`. The last one can be a
  pair, for a slice: `{5, 2, {1, 2}}` is `source[5][2][1 .. 2]`

**Errors:** The program stops if there is no such element. [`get_in`] gives a value of your choice instead,
and works with maps too.

**Example:**

```euphoria
sequence s = {0, 1, {"abc", "def"}, 6}
? fetch(s, {3, 2, 1})           -- 'd'
? fetch(s, {3, 2, {2, 3}})      -- "ef"
```

**See also:** [`store`], [`get_in`]

### store

```euphoria
function store(sequence target, sequence indexes, object x)
```

Changes an element deep inside a sequence.

**Parameters:**

- `target`: the sequence
- `indexes`: the way to the element, as for [`fetch`]. If the last one is a pair, a slice is
  changed
- `x`: what to put there

**Returns:** A changed copy. To change a variable, assign the result to it: `s = store(s, ...)`.

**Errors:** The program stops if there is no such element.

**Example:**

```euphoria
sequence s = {0, 1, {"abc", "def"}, 6}
? store(s, {3, 2, 1}, 'D')      -- {0, 1, {"abc", "Def"}, 6}
```

**See also:** [`fetch`], [`set_in`]

### valid_index

```euphoria
function valid_index(sequence st, object x)
```

Says whether a sequence has an element at a position.

**Parameters:**

- `st`: the sequence
- `x`: the position

**Returns:** 1 if `st[x]` works, or 0.

**Example:**

```euphoria
? valid_index({51, 27, 33}, 3)      -- 1
? valid_index({51, 27, 33}, 4)      -- 0
```

### rotate

```euphoria
function rotate(sequence source, integer shift, integer start=1, integer stop=length(source))
```

Moves the elements of a sequence to the left or to the right. Those that fall off at one end
come back at the other.

**Parameters:**

- `source`: the sequence
- `shift`: `ROTATE_LEFT` or `ROTATE_RIGHT`, for one place. For more, multiply it:
  `ROTATE_LEFT * 5`
- `start`, `stop`: to rotate only this part. Without them it is the whole sequence

**Errors:** The program stops if `start` is before `stop` and one of them is no position in `source`.

**Example:**

```euphoria
? rotate({1, 2, 3, 4, 5}, ROTATE_LEFT)            -- {2, 3, 4, 5, 1}
? rotate({1, 2, 3, 4, 5}, ROTATE_RIGHT * 2)       -- {4, 5, 1, 2, 3}
? rotate({1, 2, 3, 4, 5}, ROTATE_LEFT, 2, 4)      -- {1, 3, 4, 2, 5}
```

### columnize

```euphoria
function columnize(sequence source, object cols = {}, object defval = 0)
```

Turns rows into columns.

**Parameters:**

- `source`: the rows. An atom counts as a row with one element
- `cols`: the number of a column, or a list of them. Without it you get all
- `defval`: what to put where a row is too short

**Returns:** A sequence of columns, also if there is only one.

**Example:**

```euphoria
? columnize({{1, 2}, {3, 4}, {5, 6}})             -- {{1, 3, 5}, {2, 4, 6}}
? columnize({{1, 2}, {3, 4}, {5, 6, 7}})          -- {{1, 3, 5}, {2, 4, 6}, {0, 0, 7}}
? columnize({{1, 2}, {3, 4}, {5, 6, 7}}, 2)       -- {{2, 4, 6}}
? columnize({{1, 2}, {3, 4}}, {2, 1})             -- {{2, 4}, {1, 3}}
? columnize({{1, 2}, {3}}, {}, -1)                -- {{1, 3}, {2, -1}}
? columnize({"abc", "def", "ghi"})                -- {"adg", "beh", "cfi"}
```

**See also:** [`vslice`], [`project`]

### apply

```euphoria
function apply(sequence source, object rid, object userdata = {})
```

Calls a function for each element, and gives a sequence of the results.

**Parameters:**

- `source`: the sequence
- `rid`: the function: its name, without parentheses. It gets an element, and also `userdata`
  if it has a second parameter
- `userdata`: anything that the function needs besides the element

**Example:**

```euphoria
include std/text.e

function greet(sequence name, sequence mark)
	return "Hello, " & name & mark
end function

? apply({"ann", "bob"}, proper)          -- {"Ann", "Bob"}
? apply({"Ann", "Bob"}, greet, "!")      -- {"Hello, Ann!", "Hello, Bob!"}
```

**See also:** [`filter`], [`transform`], [`build_list`]

### mapping

```euphoria
function mapping(object source_arg, sequence from_set, sequence to_set, integer one_level = 0)
```

Replaces elements by others: what is in one list becomes what is at the same place in another.

**Parameters:**

- `source_arg`: the sequence, or an atom
- `from_set`: what to replace
- `to_set`: what to put in its place
- `one_level`: with 0, atoms are replaced at every depth. With 1, only the elements of
  `source_arg` itself are, and they can be sequences

**Example:**

```euphoria
? mapping("The Cat in the Hat", "aeiou", "AEIOU")                -- "ThE CAt In thE HAt"
? mapping({"one", "two"}, {"one", "two"}, {"uno", "dos"}, 1)     -- {"uno", "dos"}
```

**See also:** [`transmute`], [`match_replace`]

### length

```euphoria
function length(object target)
```

Gives the number of elements of a sequence, or the number of characters of a text. The length
of an atom is 1.

It is a fast operation, however long the sequence is.

**Example:**

```euphoria
? length({{1, 2}, {3, 4}, {5, 6}})      -- 3
? length("")                            -- 0
? length(3.14)                          -- 1
```

### reverse

```euphoria
function reverse(object target, integer pFrom = 1, integer pTo = 0)
```

Turns a sequence around.

**Parameters:**

- `target`: the sequence. An atom stays as it is
- `pFrom`, `pTo`: to turn only this part. 0 is the last element, -1 the one before it, and so on

Only the elements of `target` itself change places, not those of sequences inside it.

**Example:**

```euphoria
? reverse({1, 3, 5, 7})               -- {7, 5, 3, 1}
? reverse({1, 3, 5, 7, 9}, 2)         -- {1, 9, 7, 5, 3}
? reverse({1, 3, 5, 7, 9}, 2, -1)     -- {1, 7, 5, 3, 9}
? reverse({"abc", "def"})             -- {"def", "abc"}
```

### shuffle

```euphoria
function shuffle(object seq)
```

Puts the elements of a sequence in a random order.

**Example:**

```euphoria
? shuffle({1, 2, 3, 4})      -- such as {3, 1, 4, 2}
```

**See also:** [`rand`], [`set_rand`]

## Making sequences

### series

```euphoria
function series(object start, object increment, integer count = 2, integer op = '+')
```

Makes a sequence in which each element is the one before plus a number, or times a number.

**Parameters:**

- `start`: the first element
- `increment`: what to add, or to multiply by
- `count`: how many elements
- `op`: `'+'` or `'*'`

**Returns:** The sequence. It is 0 if `count` is negative, `op` is something else, or `start` and
`increment` do not go together: see [`binop_ok`].

**Example:**

```euphoria
? series(1, 4, 5)                     -- {1, 5, 9, 13, 17}
? series(1, 2, 6, '*')                -- {1, 2, 4, 8, 16, 32}
? series({1, 2, 3}, 4)                -- {{1, 2, 3}, {5, 6, 7}}
? series({1, 2, 3}, {4, -1, 10})      -- {{1, 2, 3}, {5, 1, 13}}
```

**See also:** [`repeat_pattern`]

### repeat_pattern

```euphoria
function repeat_pattern(object pattern, integer count)
```

Joins a sequence to itself a number of times.

**Parameters:**

- `pattern`: the sequence
- `count`: how many times. If it is less than 1, the result is empty

**Example:**

```euphoria
? repeat_pattern({1, 2, 5}, 3)      -- {1, 2, 5, 1, 2, 5, 1, 2, 5}
? repeat_pattern("ab", 2)           -- "abab"
```

**See also:** [`repeat`]

### repeat

```euphoria
function repeat(object item, atom count)
```

Makes a sequence that has the same element a number of times.

**Parameters:**

- `item`: the element
- `count`: how many times, 0 or more

If `item` is a sequence, it is in memory only once, however large `count` is. When one of the
elements is changed, only that one gets a copy of its own.

**Example:**

```euphoria
? repeat(0, 5)               -- {0, 0, 0, 0, 0}
? repeat('-', 3)             -- "---"
? repeat("ab", 3)            -- {"ab", "ab", "ab"}
? repeat(repeat(0, 3), 2)    -- {{0, 0, 0}, {0, 0, 0}}
```

**See also:** [`repeat_pattern`], [`series`]

## Adding

### append

```euphoria
function append(sequence target, object x)
```

Adds one element at the end of a sequence.

**Parameters:**

- `target`: the sequence
- `x`: the new element

The result is always one longer. That is the difference with [&](../language/expressions.md#joining),
which adds each element of `x` if that is a sequence.

It is fast to let a sequence grow in this way: `s = append(s, x)`.

**Example:**

```euphoria
? append({"ann"}, "bob")      -- {"ann", "bob"}
? {"ann"} & "bob"             -- {"ann", 'b', 'o', 'b'}
? append({1, 2}, 3)           -- {1, 2, 3}
```

**See also:** [`prepend`], [`insert`]

### prepend

```euphoria
function prepend(sequence target, object x)
```

Adds one element at the start of a sequence.

**Parameters:**

- `target`: the sequence
- `x`: the new element

The result is always one longer. That is the difference with [&](../language/expressions.md#joining),
which adds each element of `x` if that is a sequence.

It is fast to let a sequence grow in this way: `s = prepend(s, x)`.

**Example:**

```euphoria
? prepend({1, 2, 3}, {0, 0})      -- {{0, 0}, 1, 2, 3}
? {0, 0} & {1, 2, 3}              -- {0, 0, 1, 2, 3}
```

**See also:** [`append`], [`insert`]

### insert

```euphoria
function insert(sequence target, object what, integer index)
```

Puts one element into a sequence. What is there and after it moves up.

**Parameters:**

- `target`: the sequence
- `what`: the new element
- `index`: the position that it gets

The result is always one longer. To put in each element of `what`, such as a word into a text,
use [`splice`].

**Example:**

```euphoria
? insert({10, 30, 40}, 20, 2)         -- {10, 20, 30, 40}
? insert({"ann", "cas"}, "bob", 2)    -- {"ann", "bob", "cas"}
```

**See also:** [`splice`], [`remove`], [`append`], [`prepend`]

### splice

```euphoria
function splice(sequence target, object what, integer index)
```

Puts the elements of one sequence into another. What is there and after it moves up.

**Parameters:**

- `target`: the sequence
- `what`: the elements to put in, or an atom
- `index`: the position that the first one gets

**Example:**

```euphoria
? splice("John Doe", " Middle", 5)      -- "John Middle Doe"
? splice({10, 40}, {20, 30}, 2)         -- {10, 20, 30, 40}
```

**See also:** [`insert`], [`remove`], [`replace`]

### pad_head

```euphoria
function pad_head(object target, integer size, object ch=' ')
```

Makes a sequence longer by adding an element at the start, as often as needed.

**Parameters:**

- `target`: the sequence
- `size`: the length that it should have at least. If it is longer, it stays as it is
- `ch`: what to add

**Example:**

```euphoria
? pad_head("ABC", 6)           -- "   ABC"
? pad_head("7", 3, '0')        -- "007"
```

**See also:** [`pad_tail`], [`trim_head`]

### pad_tail

```euphoria
function pad_tail(object target, integer size, object ch=' ')
```

Makes a sequence longer by adding an element at the end, as often as needed.

**Parameters:**

- `target`: the sequence
- `size`: the length that it should have at least. If it is longer, it stays as it is
- `ch`: what to add

**Example:**

```euphoria
? pad_tail("ABC", 6)           -- "ABC   "
? pad_tail("ABC", 6, '.')      -- "ABC..."
```

**See also:** [`pad_head`], [`trim_tail`]

### add_item

```euphoria
function add_item(object needle, sequence haystack, integer pOrder = 1)
```

Adds an element to a sequence, unless it is already in it.

**Parameters:**

- `needle`: the element
- `haystack`: the sequence
- `pOrder`: where it goes

| `pOrder` | What happens |
| --- | --- |
| `ADD_PREPEND` | It comes first. This is the default |
| `ADD_APPEND` | It comes last |
| `ADD_SORT_UP` | It is added, and the whole is sorted |
| `ADD_SORT_DOWN` | The same, with the largest first |

**Errors:** The program stops for another `pOrder`.

**Example:**

```euphoria
? add_item(1, {3, 4, 2})                     -- {1, 3, 4, 2}
? add_item(1, {3, 4, 2}, ADD_APPEND)         -- {3, 4, 2, 1}
? add_item(1, {3, 4, 2}, ADD_SORT_UP)        -- {1, 2, 3, 4}
? add_item(1, {3, 4, 2}, ADD_SORT_DOWN)      -- {4, 3, 2, 1}
? add_item(3, {3, 4, 2})                     -- {3, 4, 2}
```

**See also:** [`remove_item`]

### remove_item

```euphoria
function remove_item(object needle, sequence haystack)
```

Removes an element from a sequence. If it is there more than once, only the first goes.

**Parameters:**

- `needle`: the element. If it is not there, nothing changes
- `haystack`: the sequence

**Example:**

```euphoria
? remove_item(1, {3, 1, 4, 1})      -- {3, 4, 1}
? remove_item(5, {3, 1, 4, 1})      -- {3, 1, 4, 1}
```

**See also:** [`remove_all`], [`remove`], [`add_item`]

## Taking, removing and replacing

### head

```euphoria
function head(sequence source, atom size=1)
```

Gives the first elements of a sequence.

**Parameters:**

- `source`: the sequence
- `size`: how many. If there are fewer, you get all

**Example:**

```euphoria
? head("John Doe", 4)               -- "John"
? head("John Doe", 50)              -- "John Doe"
? head({1, 5.4, "John", 30})        -- {1}
```

**See also:** [`tail`], [`mid`], [`slice`]

### tail

```euphoria
function tail(sequence source, atom size=length(source) - 1)
```

Gives the last elements of a sequence.

**Parameters:**

- `source`: the sequence
- `size`: how many. If there are fewer, you get all. Without it you get all but the first

**Example:**

```euphoria
? tail("John Doe", 3)               -- "Doe"
? tail("John Doe", 50)              -- "John Doe"
? tail({1, 5.4, "John", 30})        -- {5.4, "John", 30}
```

**See also:** [`head`], [`mid`], [`slice`]

### mid

```euphoria
function mid(sequence source, atom start, atom len)
```

Gives a part of a sequence, from a position and with a length. If you know where the part ends,
use `source[start .. stop]` or [`slice`].

**Parameters:**

- `source`: the sequence
- `start`: where the part starts. Below 1 it is 1
- `len`: how many elements. If there are fewer, you get those. If it is negative, the length of
  `source` is added to it

**Errors:** The program stops if `len` is negative and `source` is shorter than that.

**Example:**

```euphoria
? mid("John Middle Doe", 6, 6)            -- "Middle"
? mid("John Middle Doe", 6, 50)           -- "Middle Doe"
? mid({1, 5.4, "John", 30}, 2, 2)         -- {5.4, "John"}
```

**See also:** [`head`], [`tail`], [`slice`]

### slice

```euphoria
function slice(sequence source, atom start = 1, atom stop = 0)
```

Gives a part of a sequence, as `source[start .. stop]` does, but a position that is too small
or too large is no error.

**Parameters:**

- `source`: the sequence
- `start`: the first element. Below 1 it is 1
- `stop`: the last one. 0 is the end, -1 the one before it, and so on. Past the end it is the end

**Returns:** The part. It is empty if `start` comes after `stop`.

**Example:**

```euphoria
? slice("John Doe", 6, 50)             -- "Doe"
? slice({1, 2, 3, 4, 5}, 2, -1)        -- {2, 3, 4}
? slice({1, 2, 3, 4, 5}, 2)            -- {2, 3, 4, 5}
? slice({1, 2, 3, 4, 5}, , 4)          -- {1, 2, 3, 4}
```

**See also:** [`head`], [`tail`], [`mid`]

### vslice

```euphoria
function vslice(sequence source, atom colno, object error_control=0)
```

Gives one column of a list of rows.

**Parameters:**

- `source`: the rows
- `colno`: the number of the column
- `error_control`: what to do if a row is too short. With 0, the program stops. With another
  atom, the result ends before that row. If it is a sequence, its elements are used in turn for
  the missing ones

**Errors:** The program stops if `colno` is less than 1.

**Example:**

```euphoria
? vslice({{5, 1}, {6, 2}, {7, 3}}, 2)             -- {1, 2, 3}
? vslice({{5, 1}, {6}, {7, 3}}, 2, 1)             -- {1}
? vslice({{5, 1}, {6}, {7, 3}}, 2, {0})           -- {1, 0, 3}
```

**See also:** [`columnize`], [`project`]

### remove

```euphoria
function remove(sequence target, atom start, atom stop=start)
```

Removes an element, or all from one position to another.

**Parameters:**

- `target`: the sequence
- `start`: the position of the element, or of the first one
- `stop`: the position of the last one

**Example:**

```euphoria
? remove("Johnn Doe", 4)                -- "John Doe"
? remove("John Middle Doe", 6, 12)      -- "John Doe"
? remove({1, 2, 3, 3, 4}, 4)            -- {1, 2, 3, 4}
```

**See also:** [`remove_all`], [`remove_item`], [`replace`], [`insert`]

### patch

```euphoria
function patch(sequence target, sequence source, integer start, object filler = ' ')
```

Writes one sequence over another, from a position on. It can also stick out, or come before or
after it with a gap.

**Parameters:**

- `target`: the sequence to write over
- `source`: what to write
- `start`: the position in `target` where it starts. 0 is just before the first element
- `filler`: what to put in a gap

**Example:**

```euphoria
? patch("John Doe", "abc", 6)             -- "John abc"
? patch("John Doe", "abc", 7)             -- "John Dabc"
? patch("John Doe", "abc", 11, '.')       -- "John Doe..abc"
? patch("John Doe", "abc", -1)            -- "abcohn Doe"
? patch("John Doe", "abc", -4, '.')       -- "abc..John Doe"
```

**See also:** [`replace`], [`splice`]

### remove_all

```euphoria
function remove_all(object needle, sequence haystack)
```

Removes an element as often as it is in a sequence.

**Parameters:**

- `needle`: the element
- `haystack`: the sequence

It is for one element, so to remove a word from a text use [`match_replace`].

**Example:**

```euphoria
? remove_all(1, {1, 2, 4, 1, 3})              -- {2, 4, 3}
? remove_all('x', "I'm toox sexcretx")        -- "I'm too secret"
```

**See also:** [`remove_item`], [`retain_all`], [`filter`]

### retain_all

```euphoria
function retain_all(object needles, sequence haystack)
```

Keeps only the elements that are in a list.

**Parameters:**

- `needles`: what to keep
- `haystack`: the sequence

**Example:**

```euphoria
? retain_all({1, 3, 5}, {1, 2, 4, 1, 3})               -- {1, 1, 3}
? retain_all("0123456789", "+34 (04) 555-44392")       -- "340455544392"
```

**See also:** [`remove_all`], [`filter`]

### filter

```euphoria
function filter(sequence source, object rid, object userdata = {}, object rangetype = "")
```

Keeps only the elements that pass a test.

**Parameters:**

- `source`: the sequence
- `rid`: the test: the name of a function, without parentheses, or one of the texts below. The
  function gets an element, and also `userdata` if it has a second parameter. What it returns
  says whether the element stays: 0 is no
- `userdata`: what to compare with
- `rangetype`: for `"in"` and `"out"`, says that `userdata` is a range

| Test | What stays |
| --- | --- |
| `"<"` or `"lt"` | What is less than `userdata` |
| `"<="` or `"le"` | What is less or equal |
| `"="`, `"=="` or `"eq"` | What is equal |
| `"!="` or `"ne"` | What is not equal |
| `">"` or `"gt"` | What is greater |
| `">="` or `"ge"` | What is greater or equal |
| `"in"` | What is in the list `userdata` |
| `"out"` | What is not in it |

With a `rangetype`, `userdata` is `{lowest, highest}`. A square bracket says that the limit
itself belongs to the range, and a round one that it does not: `"[]"`, `"[)"`, `"(]"` or `"()"`.

**Example 1:**

```euphoria
function is_even(integer n)
	return n % 2 = 0
end function

function divides(integer n, integer d)
	return n % d = 0
end function

sequence data = {5, 8, 20, 19, 3, 2, 10}
? filter(data, is_even)                    -- {8, 20, 2, 10}
? filter(data, divides, 5)                 -- {5, 20, 10}
? filter(data, ">", 8)                     -- {20, 19, 10}
? filter(data, "in", {3, 4, 5, 6})         -- {5, 3}
? filter(data, "in", {3, 8}, "[]")         -- {5, 8, 3}
? filter(data, "in", {3, 8}, "()")         -- {5}
? filter(data, "out", {3, 8}, "[]")        -- {20, 19, 2, 10}
```

**Example 2:**

```euphoria
-- a short way to sort
function quicksort(sequence s)
	if length(s) < 2 then
		return s
	end if
	sequence others = tail(s)
	return quicksort(filter(others, "<=", s[1])) & s[1] & quicksort(filter(others, ">", s[1]))
end function

? quicksort({5, 4, 7, 2, 4})      -- {2, 4, 4, 5, 7}
```

**See also:** [`apply`], [`retain_all`], [`remove_all`]

### STDFLTR_ALPHA

```euphoria
constant STDFLTR_ALPHA
```

A test for [`filter`] that keeps only letters, of any alphabet.

**Example:**

```euphoria
? filter("Room 101, 2nd floor", STDFLTR_ALPHA)      -- "Roomndfloor"
```

### replace

```euphoria
function replace(sequence target, object replacement, integer start, integer stop=start)
```

Puts something in the place of an element, or of all from one position to another.

**Parameters:**

- `target`: the sequence
- `replacement`: what comes there. If it is a sequence, each of its elements does. To put in a
  sequence as one element, write braces around it
- `start`: the position of the element, or of the first one
- `stop`: the position of the last one

**Example:**

```euphoria
? replace("John Middle Doe", "Smith", 6, 11)        -- "John Smith Doe"
? replace({1, 2, 3, 4}, 0, 2, 3)                    -- {1, 0, 4}
? replace({"ann", "bob"}, {"cas"}, 2)               -- {"ann", "cas"}
```

**See also:** [`splice`], [`remove`], [`match_replace`]

### extract

```euphoria
function extract(sequence source, sequence indexes)
```

Gives the elements at a list of positions.

**Parameters:**

- `source`: the sequence
- `indexes`: the positions, in any order. One can be there more than once

**Errors:** The program stops for a position that `source` does not have.

**Example:**

```euphoria
? extract({11, 13, 15, 17}, {3, 1, 2, 1})      -- {15, 11, 13, 11}
? extract("abcd", {4, 1})                      -- "da"
```

**See also:** [`slice`], [`project`]

### project

```euphoria
function project(sequence source, sequence coords)
```

Takes the same elements from each row of a list, in groups.

**Parameters:**

- `source`: the rows
- `coords`: the groups: each is a list of positions, as for [`extract`]

**Returns:** A row for each row of `source`, with a sequence for each group.

**Example:**

```euphoria
? project({"ABCD", "789"}, {{1, 2}, {3, 1}, {2}})
-- {{"AB", "CA", "B"}, {"78", "97", "8"}}
```

**See also:** [`extract`], [`vslice`], [`columnize`]

## Splitting, joining and other shapes

### split

```euphoria
function split(sequence st, object delim=' ', integer no_empty = 0, integer limit=0)
```

Cuts a text, or another sequence, at each separator.

**Parameters:**

- `st`: the text
- `delim`: the separator, which can be longer than one character. If it is `""`, each character
  is a part
- `no_empty`: with 1, empty parts are left out
- `limit`: the largest number of cuts. 0 is no limit

**Returns:** A sequence of the parts, without the separators. It is `{}` if `st` is empty.

**Example:**

```euphoria
? split("John Middle Doe")                  -- {"John", "Middle", "Doe"}
? split("a, b, c", ", ")                    -- {"a", "b", "c"}
? split("name=a=b", "=", 0, 1)              -- {"name", "a=b"}
? split("a||b|", '|')                       -- {"a", "", "b", ""}
? split("a||b|", '|', 1)                    -- {"a", "b"}
? split("abc", "")                          -- {"a", "b", "c"}
```

**See also:** [`split_any`], [`join`], [`breakup`]

### split_any

```euphoria
function split_any(sequence source, object delim=", \t|", integer limit=0, integer no_empty=0)
```

Cuts a text, or another sequence, at each of several separators.

**Parameters:**

- `source`: the text
- `delim`: the separators: each element is one. Without it they are the comma, the space, the
  tab and `|`
- `limit`: the largest number of cuts. 0 is no limit
- `no_empty`: with 1, empty parts are left out

The last two are in another order than those of [`split`].

**Example:**

```euphoria
? split_any("One,Two|Three Four")                  -- {"One", "Two", "Three", "Four"}
? split_any("192.168.1.103:8080", ".:")            -- {"192", "168", "1", "103", "8080"}
? split_any("One,Two|Three Four", , 2)             -- {"One", "Two", "Three Four"}
? split_any(",One,,Two| Three", , , 1)             -- {"One", "Two", "Three"}
```

**See also:** [`split`], [`join`], [`breakup`]

### join

```euphoria
function join(sequence items, object delim=" ")
```

Joins texts, or other sequences, with a separator between them.

**Parameters:**

- `items`: the texts
- `delim`: the separator. For none, give `""`

**Example:**

```euphoria
? join({"John", "Middle", "Doe"})            -- "John Middle Doe"
? join({"one", "two", "three"}, ", ")        -- "one, two, three"
? join({"a", "b", "c"}, "")                  -- "abc"
```

**See also:** [`split`], [`split_any`], [`flatten`]

`BK_LEN`, `BK_PIECES`

### breakup

```euphoria
function breakup(sequence source, object size, integer style = BK_LEN)
```

Cuts a sequence into parts of a size, or into a number of parts.

**Parameters:**

- `source`: the sequence
- `size`: a number, or a list with the length of each part
- `style`: what a number is. With `BK_LEN` it is the length of the parts, and the last one can
  be shorter. With `BK_PIECES` it is how many parts there are. Their lengths differ by 1 at most, and
  the longer ones come first

If `size` is a list and something is left, that becomes one more part. If it is a number below
1, `source` is the only part.

**Example:**

```euphoria
? breakup("5545112133234454", 4)                      -- {"5545", "1121", "3323", "4454"}
? breakup("12345", 2)                                 -- {"12", "34", "5"}
? breakup({1, 2, 3, 4, 5, 6, 7}, 3, BK_PIECES)        -- {{1, 2, 3}, {4, 5}, {6, 7}}
? breakup("20261231235959", {4, 2, 2})                -- {"2026", "12", "31", "235959"}
```

**See also:** [`split`], [`join`]

### flatten

```euphoria
function flatten(sequence pSource, object pDelim={})
```

Takes all elements out of the sequences that they are in, at every depth.

**Parameters:**

- `pSource`: the sequence
- `pDelim`: what to put after each sequence inside it, except the last one

**Returns:** A sequence that has only atoms.

**Example:**

```euphoria
? flatten({18, {19, {45}}, {18.4, {}, 29.3}})      -- {18, 19, 45, 18.4, 29.3}
? flatten({"abc", {"def", "ghi"}})                 -- "abcdefghi"
? flatten({"abc", "def", "ghi"}, ", ")             -- "abc, def, ghi"
```

**See also:** [`join`], [`combine`]

### pivot

```euphoria
function pivot(object data_p, object pivot_p = 0)
```

Divides a sequence into what is less than a value, what is equal to it, and what is greater.

**Parameters:**

- `data_p`: the sequence, or an atom
- `pivot_p`: the value

**Returns:** A sequence of three sequences.

**Example:**

```euphoria
? pivot({7, 2, 8.5, 6, 6, -4.8, "text"}, 6)      -- {{2, -4.8}, {6, 6}, {7, 8.5, "text"}}
? pivot({4, 1, -4, 0, -7})                       -- {{-4, -7}, {0}, {4, 1}}
```

**See also:** [`filter`]

### build_list

```euphoria
function build_list(sequence source, object transformer, integer singleton = 1, object user_data = {})
```

Makes a sequence from another with functions that can also leave an element out. If yours keeps
every element, [`apply`] is simpler. If it only says what stays, use [`filter`].

**Parameters:**

- `source`: the sequence
- `transformer`: a function, or a list of functions to try in turn. In a list, -1 copies the
  element
- `singleton`: with 1, a result is one element. With 0, each of its elements is added
- `user_data`: anything that the functions need

A function has three parameters: the element, `{its position, the length of source}`, and
`user_data`. It returns one of these:

| Result | What happens |
| --- | --- |
| `{1, x}` | `x` is added |
| `{0}` | The next function of the list is tried. After the last one, nothing is added |
| `{-1}` | Nothing is added |

**Example:**

```euphoria
-- the roots of the numbers that have one
function root(atom x, sequence at, object data)
	if x < 0 then
		return {0}
	end if
	return {1, sqrt(x)}
end function

? build_list({4, -3, 0, 9}, root)            -- {2, 0, 3}
? build_list({4, -3, 0, 9}, {root, -1})      -- {2, -3, 0, 3}
```

**See also:** [`apply`], [`filter`], [`transform`]

### transform

```euphoria
function transform(sequence source_data, object transformer_rids)
```

Calls several functions, each with the result of the one before.

**Parameters:**

- `source_data`: what the first function gets
- `transformer_rids`: a function, or a list of them. To give a function more than one argument,
  write `{function, second argument, ...}`. A default value of a parameter is not used here: give
  each argument

**Example:**

```euphoria
include std/text.e

? transform("  hello.  ", {{trim, " .", 0}, upper})      -- "HELLO"
```

**See also:** [`apply`]

### transmute

```euphoria
function transmute(sequence source_data, sequence current_items, sequence new_items, integer start=1, integer limit = length(source_data))
```

Replaces elements by others, or groups of elements by others, in one go.

**Parameters:**

- `source_data`: the text, or another sequence
- `current_items`: what to replace
- `new_items`: what comes in its place, in the same order
- `start`: where to begin
- `limit`: how many places to look at. What comes after them stays as it is

Each element of the two lists is one element of the text. If the first element of a list is
`{}`, the others can be groups: `{{}, "th", "sch"}`. At each place the first one that fits is
used.

**Example:**

```euphoria
? transmute("John Smith", "aeiou", "AEIOU")                                     -- "JOhn SmIth"
? transmute("the school", {{}, "th", "sch"}, "12")                              -- "1e 2ool"
? transmute("the school", {{}, "th", "sch"}, {{}, "TH", "SCH"})                 -- "THe SCHool"
? transmute("the school", {{}, "th", "sch"}, {{}, "", ""})                      -- "e ool"
```

**See also:** [`mapping`], [`match_replace`], [`find_replace`]

### sim_index

```euphoria
function sim_index(sequence A, sequence B)
```

Says how much two sequences differ, such as two ways to write a word.

**Parameters:**

- `A`, `B`: the two sequences. `A` must not be empty

**Returns:** 0 if they are the same, and a larger number the more they differ. A difference near the start
counts more than one near the end, and something that is only in `A` counts more than
something that is only in `B`.

**Example:**

```euphoria
? sim_index("sit", "sit")            -- 0
? sim_index("sit", "sin")            -- 0.08784
? sim_index("sit", "sat")            -- 0.32394
? sim_index("sit", "kit")            -- 0.86603
? sim_index("knitting", "kitten")    -- 0.35552
```

### SEQ_NOALT

```euphoria
constant SEQ_NOALT
```

The default of the second parameter of [`remove_subseq`]: nothing comes in the place of what is
removed.

### remove_subseq

```euphoria
function remove_subseq(sequence source_list, object alt_value = SEQ_NOALT)
```

Removes the elements that are sequences, such as the texts from a list of numbers and texts.

**Parameters:**

- `source_list`: the sequence
- `alt_value`: what to put in the place of each. Without it they just go

**Example:**

```euphoria
? remove_subseq({4, 6, "Apple", 0.1, {1, 2, 3}, 4})          -- {4, 6, 0.1, 4}
? remove_subseq({4, 6, "Apple", 0.1, {1, 2, 3}, 4}, -1)      -- {4, 6, -1, 0.1, -1, 4}
```

**See also:** [`flatten`], [`filter`]

`RD_INPLACE`, `RD_PRESORTED`, `RD_SORT`

### remove_dups

```euphoria
function remove_dups(sequence source_data, integer proc_option = RD_PRESORTED)
```

Removes elements that are there more than once, so that one of each is left.

**Parameters:**

- `source_data`: the sequence
- `proc_option`: how to do it

| `proc_option` | What happens |
| --- | --- |
| `RD_PRESORTED` | Only compares each element with the one before, which is the fastest. The sequence must be sorted, or equal ones must be next to each other. This is the default |
| `RD_SORT` | Sorts the sequence first |
| `RD_INPLACE` | Keeps the order. The first of each stays |

**Example:**

```euphoria
sequence s = {4, 7, 9, 7, 2, 2, 4}
? remove_dups(s, RD_INPLACE)      -- {4, 7, 9, 2}
? remove_dups(s, RD_SORT)         -- {2, 4, 7, 9}
? remove_dups(s)                  -- {4, 7, 9, 7, 2, 4}
```

`COMBINE_UNSORTED`, `COMBINE_SORTED`

### combine

```euphoria
function combine(sequence source_data, integer proc_option = COMBINE_SORTED)
```

Joins the sequences of a list into one, and sorts it.

**Parameters:**

- `source_data`: the list of sequences
- `proc_option`: `COMBINE_SORTED`, or `COMBINE_UNSORTED` to leave them in their order

**Example:**

```euphoria
? combine({{4, 7}, {5, 2}, {1}})                            -- {1, 2, 4, 5, 7}
? combine({{4, 7}, {5, 2}, {1}}, COMBINE_UNSORTED)          -- {4, 7, 5, 2, 1}
? combine({{"cat", "dog"}, {"ant"}})                        -- {"ant", "cat", "dog"}
```

**See also:** [`flatten`], [`join`]

### minsize

```euphoria
function minsize(object source_data, integer min_size = floor(length(source_data) * 1.5), object new_data = 0)
```

Makes a sequence longer by adding an element at the end, as often as needed. [`pad_tail`] does
the same, with other defaults.

**Parameters:**

- `source_data`: the sequence
- `min_size`: the length that it should have at least. Without it, it becomes half as long again
- `new_data`: what to add

**Example:**

```euphoria
? minsize({4, 3, 6}, 5, -1)           -- {4, 3, 6, -1, -1}
? minsize({4, 3, 6}, 2, -1)           -- {4, 3, 6}
? minsize({1, 2, 3, 4})               -- {1, 2, 3, 4, 0, 0}
```

[`add_item`]: #add_item
[`append`]: #append
[`apply`]: #apply
[`binop_ok`]: #binop_ok
[`breakup`]: #breakup
[`build_list`]: #build_list
[`columnize`]: #columnize
[`combine`]: #combine
[`extract`]: #extract
[`fetch`]: #fetch
[`filter`]: #filter
[`find_replace`]: search.md#find_replace
[`flatten`]: #flatten
[`get_in`]: data.md#get_in
[`head`]: #head
[`insert`]: #insert
[`join`]: #join
[`mapping`]: #mapping
[`match_replace`]: search.md#match_replace
[`mid`]: #mid
[`pad_head`]: #pad_head
[`pad_tail`]: #pad_tail
[`prepend`]: #prepend
[`project`]: #project
[`rand`]: rand.md#rand
[`remove_all`]: #remove_all
[`remove_item`]: #remove_item
[`remove_subseq`]: #remove_subseq
[`remove`]: #remove
[`repeat_pattern`]: #repeat_pattern
[`repeat`]: #repeat
[`replace`]: #replace
[`retain_all`]: #retain_all
[`series`]: #series
[`set_in`]: data.md#set_in
[`set_rand`]: rand.md#set_rand
[`slice`]: #slice
[`splice`]: #splice
[`split_any`]: #split_any
[`split`]: #split
[`store`]: #store
[`tail`]: #tail
[`transform`]: #transform
[`transmute`]: #transmute
[`trim_head`]: text.md#trim_head
[`trim_tail`]: text.md#trim_tail
[`vslice`]: #vslice

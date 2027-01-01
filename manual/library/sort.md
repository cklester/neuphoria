<!-- Made from include/std/sort.e by source/make_library.neu: change the comments there -->
# Sorting

```euphoria
include std/sort.e
```

Its namespace is `stdsort`.

- [Constants](#constants)
- [Routines](#routines): [`sort`](#sort), [`custom_sort`](#custom_sort), [`sort_columns`](#sort_columns), [`merge`](#merge), [`insertion_sort`](#insertion_sort)

## Constants

| Name | Meaning |
| --- | --- |
| `ASCENDING` | The smallest first. |
| `NORMAL_ORDER` | For [`custom_sort`]: the order that the function says. |
| `DESCENDING` | The largest first. |
| `REVERSE_ORDER` | For [`custom_sort`]: the other way round. |

## Routines

### sort

```euphoria
function sort(sequence x, integer order = ASCENDING)
```

Gives a sorted copy of a sequence.

**Parameters:**

- `x`: the sequence. It compares the elements as [`compare`] does, so they can be numbers, texts or
  anything else
- `order`: [`ASCENDING`], the smallest first, or [`DESCENDING`], the largest first

**Example:**

```euphoria
? sort({18, 21, 16, 23})                 -- {16, 18, 21, 23}
? sort({18, 21, 16, 23}, DESCENDING)     -- {23, 21, 18, 16}
? sort({"pear", "apple", "fig"})         -- {"apple", "fig", "pear"}
```

Capitals come before small letters. To sort texts without looking at that, use [`custom_sort`].

**See also:** [`custom_sort`], [`sort_columns`], [`compare`]

### custom_sort

```euphoria
function custom_sort(object custom_compare, sequence x, object data = {}, integer order = NORMAL_ORDER)
```

Gives a sorted copy of a sequence, in an order that your own function decides.

**Parameters:**

- `custom_compare`: the function. It gets two elements, and returns a number below 0 if the first
  one must come first, above 0 if the second one must, or 0 if it does not matter
- `x`: the sequence
- `data`: something to give to the function as well, in braces: `{value}`. The function then gets it
  as a third argument
- `order`: [`NORMAL_ORDER`], or [`REVERSE_ORDER`] for the other way round

Elements for which the function returns 0 stay in the order that they were in.

With `data`, the function may also return `{number, value}`. The next call then gets that value.

**Example:**

```euphoria
function by_age(sequence a, sequence b)
    return compare(a[2], b[2])
end function

constant PEOPLE = {{"Anne", 18}, {"Bob", 21}, {"Chris", 16}}
? custom_sort(by_age, PEOPLE)                        -- {{"Chris", 16}, {"Anne", 18}, {"Bob", 21}}
? custom_sort(by_age, PEOPLE, {}, REVERSE_ORDER)     -- {{"Bob", 21}, {"Anne", 18}, {"Chris", 16}}
```

With `data`:
```euphoria
function by_column(sequence a, sequence b, integer column)
    return compare(a[column], b[column])
end function

? custom_sort(by_column, {{1, "b"}, {2, "a"}}, {2})      -- {{2, "a"}, {1, "b"}}
```

**See also:** [`sort`], [`sort_columns`], [`compare`]

### sort_columns

```euphoria
function sort_columns(sequence x, sequence column_list)
```

Sorts rows by one or more of their columns.

**Parameters:**

- `x`: a sequence of rows
- `column_list`: the numbers of the columns. It uses the second one for rows in which the first is
  the same, and so on. Put a minus before a number to have the largest first

A row that does not have the column counts as larger than those that do. Rows that are the same in
all these columns stay in the order that they were in.

**Example:**

```euphoria
constant PEOPLE = {{"Bob", 21}, {"Chris", 16}, {"Anne", 21}}
? sort_columns(PEOPLE, {2, 1})       -- {{"Chris", 16}, {"Anne", 21}, {"Bob", 21}}
? sort_columns(PEOPLE, {-2, 1})      -- {{"Anne", 21}, {"Bob", 21}, {"Chris", 16}}
```

**See also:** [`sort`], [`custom_sort`], [`dir`]

### merge

```euphoria
function merge(sequence a, sequence b, object compfunc = -1, object userdata = "")
```

Puts two sorted sequences together into one that is sorted too. That is faster than sorting them
again.

**Parameters:**

- `a`, `b`: the sequences. Each must be sorted already
- `compfunc`: a function that decides the order, or -1 for the order of [`compare`]. It gets
  `(x, y, userdata)`, and returns a number above 0 if `y` must come first
- `userdata`: what the function gets as its third argument

**Example:**

```euphoria
? merge({1, 5, 9}, {2, 6, 8, 10})      -- {1, 2, 5, 6, 8, 9, 10}
```

**See also:** [`sort`], [`insertion_sort`]

### insertion_sort

```euphoria
function insertion_sort(sequence s, object e = "",  object compfunc = -1, object userdata = "")
```

Sorts a sequence, and adds something to it in the right place. It is fast if the sequence is
nearly sorted already, and slow for a long one that is not.

**Parameters:**

- `s`: the sequence
- `e`: what to add: an atom, or a sequence of elements
- `compfunc`: a function that decides the order, or -1 for the order of [`compare`]. It gets
  `(x, y, userdata)`, and returns a number above 0 if `y` must come first
- `userdata`: what the function gets as its third argument

**Example:**

```euphoria
sequence list = {2, 5, 9}
list = insertion_sort(list, 7)
? list                                     -- {2, 5, 7, 9}
? insertion_sort(list, {8, 1})             -- {1, 2, 5, 7, 8, 9}
? insertion_sort({"b", "d"}, {"c"})        -- {"b", "c", "d"}
```

**See also:** [`sort`], [`merge`]

[`ASCENDING`]: #constants
[`DESCENDING`]: #constants
[`NORMAL_ORDER`]: #constants
[`REVERSE_ORDER`]: #constants
[`compare`]: search.md#compare
[`custom_sort`]: #custom_sort
[`dir`]: filesys.md#dir
[`insertion_sort`]: #insertion_sort
[`merge`]: #merge
[`sort_columns`]: #sort_columns
[`sort`]: #sort

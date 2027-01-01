<!-- Made from include/std/search.e by source/make_library.neu: change the comments there -->
# Searching

```euphoria
include std/search.e
```

Its namespace is `search`.

- [Comparing](#comparing): [`compare`](#compare), [`equal`](#equal)
- [Finding an element](#finding-an-element): [`find`](#find), [`find_from`](#find_from), [`find_any`](#find_any), [`match_any`](#match_any), [`find_each`](#find_each), [`find_all`](#find_all), [`find_all_but`](#find_all_but), [`find_nested`](#find_nested), [`rfind`](#rfind), [`find_replace`](#find_replace), [`match_replace`](#match_replace), [`binary_search`](#binary_search)
- [Finding a part](#finding-a-part): [`match`](#match), [`match_from`](#match_from), [`match_all`](#match_all), [`rmatch`](#rmatch), [`begins`](#begins), [`ends`](#ends), [`is_in_range`](#is_in_range), [`is_in_list`](#is_in_list), [`lookup`](#lookup), [`vlookup`](#vlookup)

## Comparing

### compare

```euphoria
function compare(object compared, object reference)
```

Says which of two values comes first.

**Parameters:**

- `compared`, `reference`: the two values, of any kind

**Returns:**

- -1 if `compared` comes before `reference`
- 0 if they are the same
- 1 if it comes after it

Numbers compare as you expect. An atom comes before any sequence. Two sequences are compared
element by element, until one differs or one of them ends. The shorter one then comes first.

**Example:**

```euphoria
? compare(5, 3)                   -- 1
? compare("ABC", "ABCD")          -- -1
? compare("apple", "pear")        -- -1
? compare('a', "a")               -- -1
? compare({1, {2}}, {1, {2}})     -- 0
```

**See also:** [`equal`], [`sort`], [comparing](../language/expressions.md)

### equal

```euphoria
function equal(object left, object right)
```

Says whether two values are the same. `left == right` does the same.

**Parameters:**

- `left`, `right`: the two values, of any kind

**Returns:** 1 or 0. With sequences, `left = right` is something else: it compares them element by element, and
gives a sequence.

**Example:**

```euphoria
? equal("George", "George")      -- 1
? "George" == "GEORGE"           -- 0
? equal({1, {2, 3}}, {1, 2, 3})  -- 0
```

**See also:** [`compare`]

## Finding an element

### find

```euphoria
function find(object needle, sequence haystack, integer start)
```

Finds an element in a sequence.

**Parameters:**

- `needle`: the element, of any kind
- `haystack`: the sequence
- `start`: the position at which to begin. It is 1 if you leave it out

**Returns:** The position of the first one, or 0 if it is not there.

**Example:**

```euphoria
? find(11, {5, 8, 11, 2, 11})             -- 3
? find(11, {5, 8, 11, 2, 11}, 4)          -- 5
? find("mary", {"fred", "mary"})          -- 2
? find('e', "hello")                      -- 2
? find("ell", "hello")                    -- 0
```

The last one looks for an element that is the text "ell". To find a part of a text, use [`match`].

**See also:** [`match`], [`rfind`], [`find_all`], [`find_any`]

### find_from

```euphoria
function find_from(object needle, object haystack, integer start)
```

**Deprecated:** Use [`find`], which has `start` too.

### find_any

```euphoria
function find_any(object needles, sequence haystack, integer start=1)
```

Finds the first element that is one of several.

**Parameters:**

- `needles`: a sequence of what to look for
- `haystack`: the sequence to look in
- `start`: the position at which to begin

**Returns:** The position, or 0 if none of them is there.

**Example:**

```euphoria
? find_any("aeiou", "John Smith")         -- 2
? find_any("aeiou", "John Smith", 3)      -- 8
```

**See also:** [`find`], [`find_each`], [`match_any`]

### match_any

```euphoria
function match_any(sequence needles, sequence haystack, integer start=1)
```

Says whether at least one of several elements is in a sequence.

**Parameters:**

- `needles`: a sequence of what to look for
- `haystack`: the sequence to look in
- `start`: the position at which to begin

**Returns:** 1 or 0.

**Example:**

```euphoria
? match_any("aeiou", "John Smith")      -- 1
? match_any("xyz", "John Smith")        -- 0
```

**See also:** [`find_any`]

### find_each

```euphoria
function find_each(sequence needles, sequence haystack, integer start=1)
```

Finds every element that is one of several.

**Parameters:**

- `needles`: a sequence of what to look for
- `haystack`: the sequence to look in
- `start`: the position at which to begin

**Returns:** A sequence of the positions. It is empty if none of them is there.

**Example:**

```euphoria
? find_each("aeiou", "John Doe")      -- {2, 7, 8}
```

**See also:** [`find_any`], [`find_all`]

### find_all

```euphoria
function find_all(object needle, sequence haystack, integer start=1)
```

Finds every place where an element is in a sequence.

**Parameters:**

- `needle`: the element
- `haystack`: the sequence
- `start`: the position at which to begin

**Returns:** A sequence of the positions. It is empty if it is not there.

**Example:**

```euphoria
? find_all('A', "ABCABAB")      -- {1, 4, 6}
```

**See also:** [`find`], [`find_all_but`], [`match_all`]

### find_all_but

```euphoria
function find_all_but(object needle, sequence haystack, integer start = 1)
```

Finds every place where something else than this element is in a sequence.

**Parameters:**

- `needle`: the element
- `haystack`: the sequence
- `start`: the position at which to begin

**Returns:** A sequence of the positions.

**Example:**

```euphoria
? find_all_but('A', "ABCABAB")      -- {2, 3, 5, 7}
```

**See also:** [`find_all`]

`NESTED_ANY`, `NESTED_ALL`, `NESTED_INDEX`, `NESTED_BACKWARD`

### find_nested

```euphoria
function find_nested(object needle, sequence haystack, integer flags=0, object rtn_id=types:NO_ROUTINE_ID)
```

Finds something in a sequence of sequences, however deep it is.

**Parameters:**

- `needle`: what to look for
- `haystack`: the sequence
- `flags`: 0, or some of the values below, added up
- `routine`: a function to compare with, in place of [`equal`], or of [`find`] with `NESTED_ANY`. It
  gets an element and `needle`, and returns 0 if they do not match

| Flag | What it does |
| --- | --- |
| `NESTED_ANY` | `needle` is a sequence of things to look for |
| `NESTED_ALL` | Finds all of them, not only the first |
| `NESTED_INDEX` | Each result is `{place, number}`: the number says which one of `needle` it is |
| `NESTED_BACKWARD` | Begins at the end |

**Returns:** The place of the first one: a sequence with a position for each level, as [`fetch`] takes it. With
`NESTED_ALL` it is a sequence of places. It is empty if there is none.

**Example:**

```euphoria
constant DATA = {1, 3, {2, 3}}
? find_nested(2, DATA)                                                -- {3, 1}
? find_nested(3, DATA, NESTED_ALL)                                    -- {{2}, {3, 2}}
? find_nested({3, 2}, DATA, NESTED_ANY + NESTED_ALL + NESTED_INDEX)
-- {{{2}, 1}, {{3, 1}, 2}, {{3, 2}, 1}}
```

**See also:** [`find`], [`fetch`], [`store`]

### rfind

```euphoria
function rfind(object needle, sequence haystack, integer start=length(haystack))
```

Finds an element in a sequence, beginning at the end.

**Parameters:**

- `needle`: the element
- `haystack`: the sequence
- `start`: the position at which to begin. Below 0 it counts from the end: -1 is the last but one

**Returns:** The position of the last one that is not after `start`, or 0 if there is none.

**Example:**

```euphoria
? rfind(11, {5, 8, 11, 2, 11, 3})         -- 5
? rfind(11, {5, 8, 11, 2, 11, 3}, 4)      -- 3
? rfind('.', "photo.old.png")             -- 10
```

**See also:** [`find`], [`rmatch`]

### find_replace

```euphoria
function find_replace(object needle, sequence haystack, object replacement, integer max=0)
```

Puts another element in the place of one that it finds.

**Parameters:**

- `needle`: the element to look for
- `haystack`: the sequence
- `replacement`: what comes in its place
- `max`: how many to replace at most. With 0 it replaces all

**Returns:** The new sequence.

**Example:**

```euphoria
? find_replace('b', "The batty book", 'c')             -- "The catty cook"
? find_replace('/', "/demo/unix", '\\', 1)             -- "\\demo/unix"
? find_replace("teh", {"teh", "cat"}, "the")           -- {"the", "cat"}
```

**See also:** [`match_replace`], [`find`], [`replace`]

### match_replace

```euphoria
function match_replace(object needle, sequence haystack, object replacement, integer max=0)
```

Puts another text in the place of one that it finds. It works for any sequence.

**Parameters:**

- `needle`: what to look for: a part of `haystack`, or one element
- `haystack`: the sequence
- `replacement`: what comes in its place. It can be longer, shorter or empty
- `max`: how many to replace at most. With 0 it replaces all

**Returns:** The new sequence.

**Errors:** The program stops if `needle` is empty.

**Example:**

```euphoria
? match_replace("the", "the cat ate the fish", "THE")         -- "THE cat ate THE fish"
? match_replace("the", "the cat ate the fish", "THE", 1)      -- "THE cat ate the fish"
? match_replace("a", "abracadabra", "aa")                     -- "aabraacaadaabraa"
? match_replace('a', "abracadabra", "")                       -- "brcdbr"
```

**See also:** [`find_replace`], [`match`], [`regex:find_replace`]

### binary_search

```euphoria
function binary_search(object needle, sequence haystack, integer start_point = 1, integer end_point = 0)
```

Finds an element in a sequence that is sorted. For a long one it is much faster than [`find`].

**Parameters:**

- `needle`: the element
- `haystack`: the sequence, with the smallest element first
- `start_point`: the position at which to begin
- `end_point`: the position at which to stop. With 0 that is the end, and below 0 it counts from
  there

**Returns:** The position. If the element is not there, it is the position at which it should come, with a minus
before it. If it is there more than once, you can get any of them.

**Example:**

```euphoria
constant LIST = {10, 20, 30, 40}
? binary_search(30, LIST)      -- 3
? binary_search(25, LIST)      -- -3
? binary_search(99, LIST)      -- -5
```

Use this to keep a list sorted while you add to it:
```euphoria
sequence names = {"Ann", "Carl"}
integer place = binary_search("Bob", names)
if place < 0 then
    names = insert(names, "Bob", -place)
end if
? names      -- {"Ann", "Bob", "Carl"}
```

**See also:** [`find`], [`insert`], [`sort`]

## Finding a part

### match

```euphoria
function match(sequence needle, sequence haystack, integer start)
```

Finds a text in a longer one. It works for any sequence.

**Parameters:**

- `needle`: the part to look for
- `haystack`: the sequence
- `start`: the position at which to begin. It is 1 if you leave it out

**Returns:** The position at which the first one begins, or 0 if it is not there.

**Errors:** The program stops if `needle` is empty.

**Example:**

```euphoria
? match("pho", "Neuphoria")         -- 4
? match("PHO", "Neuphoria")         -- 0
? match({2, 3}, {1, 2, 3, 4})       -- 2
```

**See also:** [`find`], [`rmatch`], [`match_all`], [`begins`], [`wildcard:is_match`]

### match_from

```euphoria
function match_from(sequence needle, sequence haystack, integer start)
```

**Deprecated:** Use [`match`], which has `start` too.

### match_all

```euphoria
function match_all(sequence needle, sequence haystack, integer start=1)
```

Finds every place where a part is in a sequence.

**Parameters:**

- `needle`: the part to look for
- `haystack`: the sequence
- `start`: the position at which to begin

**Returns:** A sequence of the positions. It is empty if it is not there. Parts that overlap do not count twice.

**Errors:** The program stops if `needle` is empty.

**Example:**

```euphoria
? match_all("the", "the dog chased the cat")      -- {1, 16}
? match_all("aa", "aaaa")                         -- {1, 3}
```

**See also:** [`match`], [`find_all`], [`regex:find_all`]

### rmatch

```euphoria
function rmatch(sequence needle, sequence haystack, integer start=length(haystack))
```

Finds a part in a sequence, beginning at the end.

**Parameters:**

- `needle`: the part to look for
- `haystack`: the sequence
- `start`: the position at which to begin. Below 0 it counts from the end: -1 is the last but one

**Returns:** The position at which the last one begins, if that is not after `start`. It is 0 if there is none, or
if `needle` is empty.

**Example:**

```euphoria
? rmatch("the", "the dog ate the steak")          -- 13
? rmatch("the", "the dog ate the steak", 12)      -- 1
```

**See also:** [`match`], [`rfind`]

### begins

```euphoria
function begins(object sub_text, sequence full_text)
```

Says whether a sequence begins with this.

**Parameters:**

- `sub_text`: the beginning: a sequence, or one element
- `full_text`: the sequence to look in

**Returns:** 1 or 0. An empty `full_text` always gives 0.

**Example:**

```euphoria
? begins("abc", "abcdef")      -- 1
? begins('a', "abcdef")        -- 1
? begins("bcd", "abcdef")      -- 0
```

**See also:** [`ends`], [`match`], [`head`]

### ends

```euphoria
function ends(object sub_text, sequence full_text)
```

Says whether a sequence ends with this.

**Parameters:**

- `sub_text`: the end: a sequence, or one element
- `full_text`: the sequence to look in

**Returns:** 1 or 0. An empty `full_text` always gives 0.

**Example:**

```euphoria
? ends(".txt", "notes.txt")      -- 1
? ends(".png", "notes.txt")      -- 0
```

**See also:** [`begins`], [`rmatch`], [`tail`]

### is_in_range

```euphoria
function is_in_range(object item, sequence range_limits, sequence boundries = "[]")
```

Says whether a value is between two limits.

**Parameters:**

- `item`: the value
- `range_limits`: `{lowest, highest}`
- `boundries`: whether the limits themselves count. A square bracket means yes, and a round one no:
  `"[]"`, `"[)"`, `"(]"` or `"()"`

**Returns:** 1 or 0.

**Example:**

```euphoria
? is_in_range(2, {2, 75})             -- 1
? is_in_range(2, {2, 75}, "(]")       -- 0
? is_in_range(75, {2, 75}, "(]")      -- 1
```

**See also:** [`is_in_list`], [`ensure_in_range`]

### is_in_list

```euphoria
function is_in_list(object item, sequence list)
```

Says whether a value is in a list.

**Parameters:**

- `item`: the value
- `list`: the list

**Returns:** 1 or 0.

**Example:**

```euphoria
? is_in_list(45, {100, 45, 2})         -- 1
? is_in_list("dog", {"cat", "cow"})    -- 0
```

**See also:** [`find`], [`is_in_range`], [`ensure_in_list`]

### lookup

```euphoria
function lookup(object find_item, sequence source_list, sequence target_list, object def_value = 0)
```

Finds a value in one list, and gives what is at the same place in another list. For many values, a
[map](map.md) is faster.

**Parameters:**

- `find_item`: the value
- `source_list`: the list to look in
- `target_list`: the list with the results. If it has more elements than `source_list`, its last one
  is what you get for a value that is not there
- `def_value`: what you get otherwise for a value that is not there

**Example:**

```euphoria
constant ANIMALS = {"ant", "bear", "cat"}
? lookup("bear", ANIMALS, {"insect", "mammal", "mammal"})                   -- "mammal"
? lookup("dog", ANIMALS, {"insect", "mammal", "mammal"})                    -- 0
? lookup("dog", ANIMALS, {"insect", "mammal", "mammal"}, "?")               -- "?"
? lookup("dog", ANIMALS, {"insect", "mammal", "mammal", "unknown"})         -- "unknown"
```

**See also:** [`vlookup`], [`find`]

### vlookup

```euphoria
function vlookup(object find_item, sequence grid_data, integer source_col, integer target_col, object def_value = 0)
```

Finds the row that has a value in one column, and gives what it has in another column.

**Parameters:**

- `find_item`: the value
- `grid_data`: a sequence of rows. It skips those that are an atom or too short
- `source_col`: the number of the column to look in
- `target_col`: the number of the column with the result
- `def_value`: what you get if there is no such row, or if the row has no such column

**Example:**

```euphoria
constant STOCK = {
    {"apple", 12, "red"},
    {"pear", 7, "green"}
}
? vlookup("pear", STOCK, 1, 2)           -- 7
? vlookup("red", STOCK, 3, 1)            -- "apple"
? vlookup("fig", STOCK, 1, 2, "?")       -- "?"
```

**See also:** [`lookup`]

[`begins`]: #begins
[`compare`]: #compare
[`ends`]: #ends
[`ensure_in_list`]: math.md#ensure_in_list
[`ensure_in_range`]: math.md#ensure_in_range
[`equal`]: #equal
[`fetch`]: sequence.md#fetch
[`find_all_but`]: #find_all_but
[`find_all`]: #find_all
[`find_any`]: #find_any
[`find_each`]: #find_each
[`find_replace`]: #find_replace
[`find`]: #find
[`head`]: sequence.md#head
[`insert`]: sequence.md#insert
[`is_in_list`]: #is_in_list
[`is_in_range`]: #is_in_range
[`lookup`]: #lookup
[`match_all`]: #match_all
[`match_any`]: #match_any
[`match_replace`]: #match_replace
[`match`]: #match
[`regex:find_all`]: regex.md#find_all
[`regex:find_replace`]: regex.md#find_replace
[`replace`]: sequence.md#replace
[`rfind`]: #rfind
[`rmatch`]: #rmatch
[`sort`]: sort.md#sort
[`store`]: sequence.md#store
[`tail`]: sequence.md#tail
[`vlookup`]: #vlookup
[`wildcard:is_match`]: wildcard.md#is_match

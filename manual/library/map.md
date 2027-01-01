<!-- Made from include/std/map.e by source/make_library.neu: change the comments there -->
# Maps that are changed in place

```euphoria
include std/map.e
```

Its namespace is `map`.

A map keeps values under keys. Keys and values can be anything: numbers, texts, or other
sequences.

The language has maps of its own, and for most programs they are the better choice: see
[the kinds of values](../language/values.md) and [`std/data.e`]. Those of this library differ in
one thing. After `b = a`, both variables have **the same map**, so a change to one is a change to
the other. That is also so for a map that you give to a routine. Use [`copy`] for a separate one.

```euphoria
map ages = new()
put(ages, "Ann", 31)
put(ages, "Bo", 27)
? get(ages, "Ann")      -- 31
? size(ages)            -- 2
```

A map keeps its keys in the order in which you added them.

`compare` and `remove` are also names of built-in routines. Write `map:compare` and `map:remove`
for those of this library.

- [What put can do](#what-put-can-do)
- [The type](#the-type): [`map`](#map)
- [Routines](#routines): [`calc_hash`](#calc_hash), [`threshold`](#threshold), [`type_of`](#type_of), [`rehash`](#rehash), [`new`](#new), [`new_extra`](#new_extra), [`compare`](#compare), [`has`](#has), [`get`](#get), [`nested_get`](#nested_get), [`put`](#put), [`nested_put`](#nested_put), [`remove`](#remove), [`clear`](#clear), [`size`](#size), [`statistics`](#statistics), [`keys`](#keys), [`values`](#values), [`pairs`](#pairs), [`optimize`](#optimize), [`load_map`](#load_map), [`save_map`](#save_map), [`copy`](#copy), [`new_from_kvpairs`](#new_from_kvpairs), [`new_from_string`](#new_from_string), [`for_each`](#for_each)

## What put can do

See the table of [`put`].

`PUT`, `ADD`, `SUBTRACT`, `MULTIPLY`, `DIVIDE`, `APPEND`, `CONCAT`, `LEAVE`

## The type

### map

```euphoria
type map(object m)
```

A variable of this type holds a map.

**Example:**

```euphoria
map ages = new()
? map(ages)      -- 1
? map({})        -- 0
```

**See also:** [`new`]

## Routines

### calc_hash

```euphoria
function calc_hash(object key_p, integer max_hash_p)
```

Makes a number from any value. The same value always gives the same number.

**Parameters:**

- `key_p`: the value
- `max_hash_p`: the largest number that you want

**Returns:** An integer from 1 to `max_hash_p`.

**See also:** [`hash`]

### threshold

```euphoria
function threshold(integer new_value_p = 0)
```

**Deprecated:** Does nothing, and gives 0.

### type_of

```euphoria
function type_of(map the_map_p)
```

**Deprecated:** Does nothing, and gives 0.

### rehash

```euphoria
procedure rehash(map the_map_p, integer requested_size_p = 0)
```

**Deprecated:** Does nothing: a map takes care of its own storage.

### new

```euphoria
function new(integer initial_size_p = 0)
```

Makes an empty map.

**Parameters:**

- `initial_size_p`: how many keys you expect. It makes filling a large map faster. The map can
  have more

**Example:**

```euphoria
map ages = new()
? size(ages)      -- 0
```

**See also:** [`new_from_kvpairs`], [`new_from_string`], [`copy`], [`load_map`]

### new_extra

```euphoria
function new_extra(object the_map_p, integer initial_size_p = 8)
```

Gives back a map, or makes an empty one if the value is not a map.

**Parameters:**

- `the_map_p`: a map, or anything else
- `initial_size_p`: how many keys you expect in a new one

**See also:** [`new`]

### compare

```euphoria
function compare(map map_1_p, map map_2_p, integer scope_p = 'd')
```

Compares two maps.

**Parameters:**

- `map_1_p`, `map_2_p`: the maps
- `scope_p`: what to compare: `'k'` for the keys, `'v'` for the values, or `'d'` for both

**Returns:**

- 0 if it is one and the same map
- 1 if they are two maps with the same content
- -1 if they differ

The order of the keys does not matter. Write `map:compare`, as [`compare`](search.md#compare) is
built in.

**Example:**

```euphoria
map a = new_from_kvpairs({{"x", 1}, {"y", 2}})
map b = new_from_kvpairs({{"y", 2}, {"x", 1}})
? map:compare(a, b)      -- 1
? map:compare(a, a)      -- 0
```

**See also:** [`copy`]

### has

```euphoria
function has(map the_map_p, object key)
```

Says whether a map has a key.

**Parameters:**

- `the_map_p`: the map
- `key`: the key

**Returns:** 1 or 0.

**Example:**

```euphoria
map ages = new_from_kvpairs({{"Ann", 31}})
? has(ages, "Ann")      -- 1
? has(ages, "Cy")       -- 0
```

**See also:** [`get`]

### get

```euphoria
function get(map the_map_p, object key, object default = 0)
```

Gives the value under a key.

**Parameters:**

- `the_map_p`: the map
- `key`: the key
- `default`: what you get if the map does not have it

**Example:**

```euphoria
map ages = new_from_kvpairs({{"Ann", 31}})
? get(ages, "Ann")         -- 31
? get(ages, "Cy")          -- 0
? get(ages, "Cy", -1)      -- -1
```

**See also:** [`has`], [`put`], [`nested_get`]

### nested_get

```euphoria
function nested_get(map the_map_p, sequence the_keys_p, object default_value_p = 0)
```

Gives a value from a map inside a map.

**Parameters:**

- `the_map_p`: the outer map
- `the_keys_p`: a sequence with the key for each level
- `default_value_p`: what you get if one of the keys is not there

**Example:**

```euphoria
map people = new()
nested_put(people, {"Canada", "Toronto"}, 2794356)
? nested_get(people, {"Canada", "Toronto"})         -- 2794356
? nested_get(people, {"Canada", "Ottawa"}, -1)      -- -1
```

**See also:** [`nested_put`], [`get`]

### put

```euphoria
procedure put(map the_map_p, object key, object val, object op = PUT, object deprecated = 0)
```

Puts a value under a key, or changes the one that is there.

**Parameters:**

- `the_map_p`: the map
- `key`: the key
- `val`: the value
- `op`: what to do. See the table
- `deprecated`: not used

| `op` | If the key is there | If it is not |
| --- | --- | --- |
| `PUT` | The new value takes the place of the old one | Adds it |
| `LEAVE` | Nothing changes | Adds it |
| `ADD` | Adds the number to the old one | Adds the key, with this number |
| `SUBTRACT` | Takes the number from the old one | Adds the key, with this number: 3, not -3 |
| `MULTIPLY`, `DIVIDE` | Multiplies or divides the old number | The program stops |
| `APPEND` | Adds one element to the old sequence | Adds the key, with `{val}` |
| `CONCAT` | Adds all elements to the old sequence, as `&` does | Adds the key, with this value |

**Example:**

```euphoria
map count = new()
for word in {"red", "blue", "red"} do
    put(count, word, 1, ADD)
end for
? pairs(count)                     -- {{"red", 2}, {"blue", 1}}

map lists = new()
put(lists, "odd", 1, APPEND)
put(lists, "odd", 3, APPEND)
? get(lists, "odd")                -- {1, 3}
```

**See also:** [`get`], [`nested_put`], [`remove`](#remove)

### nested_put

```euphoria
procedure nested_put(map the_map_p, sequence the_keys_p, object the_value_p, integer operation_p = PUT, object deprecated_trigger_p = 0)
```

Puts a value in a map inside a map. It makes the inner maps that are not there yet.

**Parameters:**

- `the_map_p`: the outer map
- `the_keys_p`: a sequence with the key for each level
- `the_value_p`: the value
- `operation_p`: what to do, as for [`put`]
- `deprecated_trigger_p`: not used

**Example:**

```euphoria
map people = new()
nested_put(people, {"Canada", "Toronto"}, 2794356)
nested_put(people, {"Canada", "Ottawa"}, 1017449)
? size(people)                                   -- 1
? keys(get(people, "Canada"))                    -- {"Toronto", "Ottawa"}
```

**See also:** [`nested_get`], [`put`]

### remove

```euphoria
procedure remove(map the_map_p, object key)
```

Takes a key and its value out of a map. Nothing happens if the key is not there.

**Parameters:**

- `the_map_p`: the map
- `key`: the key

Write `map:remove`, as [`remove`](sequence.md#remove) is built in.

**Example:**

```euphoria
map ages = new_from_kvpairs({{"Ann", 31}, {"Bo", 27}})
map:remove(ages, "Ann")
? keys(ages)      -- {"Bo"}
```

**See also:** [`clear`], [`put`]

### clear

```euphoria
procedure clear(map the_map_p)
```

Empties a map.

**Parameters:**

- `the_map_p`: the map

**Example:**

```euphoria
map ages = new_from_kvpairs({{"Ann", 31}, {"Bo", 27}})
clear(ages)
? size(ages)      -- 0
```

**See also:** [`remove`](#remove), [`new`]

### size

```euphoria
function size(map the_map_p)
```

Gives the number of keys in a map.

**Parameters:**

- `the_map_p`: the map

**Example:**

```euphoria
? size(new_from_kvpairs({{"Ann", 31}, {"Bo", 27}}))      -- 2
```

`NUM_ENTRIES`, `NUM_IN_USE`, `NUM_BUCKETS`, `LARGEST_BUCKET`, `SMALLEST_BUCKET`, `AVERAGE_BUCKET`, `STDEV_BUCKET`

### statistics

```euphoria
function statistics(map the_map_p)
```

**Deprecated:** Tells how a map was stored in Euphoria 4. Use [`size`] for the number of keys.

### keys

```euphoria
function keys(map the_map_p, integer sorted_result = 0)
```

Gives all keys of a map.

**Parameters:**

- `the_map_p`: the map
- `sorted_result`: 1 to sort them. With 0 they come in the order in which you added them

**Example:**

```euphoria
map ages = new_from_kvpairs({{"Bo", 27}, {"Ann", 31}})
? keys(ages)         -- {"Bo", "Ann"}
? keys(ages, 1)      -- {"Ann", "Bo"}
```

**See also:** [`values`], [`pairs`], [`has`]

### values

```euphoria
function values(map the_map, object keys=0, object default_values=0)
```

Gives all values of a map, or those under some of the keys.

**Parameters:**

- `the_map`: the map
- `keys`: a sequence of keys. Leave it out for all values, in the order in which you added the keys
- `default_values`: what you get for a key that is not there: a number for all of them, or a
  sequence with one for each. If that is too short, its last one counts for the rest

**Example:**

```euphoria
map ages = new_from_kvpairs({{"Bo", 27}, {"Ann", 31}})
? values(ages)                            -- {27, 31}
? values(ages, {"Ann", "Cy"})             -- {31, 0}
? values(ages, {"Ann", "Cy"}, -1)         -- {31, -1}
```

**See also:** [`get`], [`keys`], [`pairs`]

### pairs

```euphoria
function pairs(map the_map, integer sorted_result = 0)
```

Gives all keys of a map with their values.

**Parameters:**

- `the_map`: the map
- `sorted_result`: 1 to sort them by key. With 0 they come in the order in which you added them

**Returns:** A sequence of `{key, value}`.

**Example:**

```euphoria
map ages = new_from_kvpairs({{"Bo", 27}, {"Ann", 31}})
? pairs(ages)         -- {{"Bo", 27}, {"Ann", 31}}
? pairs(ages, 1)      -- {{"Ann", 31}, {"Bo", 27}}
```

**See also:** [`keys`], [`values`], [`new_from_kvpairs`], [`for_each`]

### optimize

```euphoria
procedure optimize(map the_map_p, integer deprecated_max_p = 0, atom deprecated_grow_p = 0)
```

**Deprecated:** Does nothing: a map takes care of its own storage.

### load_map

```euphoria
function load_map(object input_file_name)
```

Reads a map from a file.

**Parameters:**

- `input_file_name`: the name of the file, or the number of one that is open for reading. That one
  stays open

**Returns:** The map, or a number below 0: -1 if it cannot open the file, or -2 if the file is not right.

It reads both kinds that [`save_map`] writes. You can also write a text file yourself: see there.

**Example:**

```euphoria
object settings = load_map("settings.txt")
if not map(settings) then
    settings = new() -- no such file yet
end if
```

**See also:** [`save_map`], [`new_from_string`]

`SM_TEXT`, `SM_RAW`

### save_map

```euphoria
function save_map(map the_map_, object file_name_p, integer type_ = SM_TEXT)
```

Writes a map to a file, for [`load_map`].

**Parameters:**

- `the_map_`: the map
- `file_name_p`: the name of the file, or the number of one that is open for writing. That one stays
  open
- `type_`: `SM_TEXT` for a text that people can read and change, or `SM_RAW` for a file that is
  smaller and faster

**Returns:** The number of keys, or -1 if it failed.

`SM_TEXT` keeps 15 digits of a number, so 1/3 comes back a little different. `SM_RAW` keeps all
of it. Neither can save a map inside a map.

A text file has a line for each key. This is one that you could write yourself:

```text
-- a line can have a comment
name = "Ann"
colours = {"red",
    "green"}
size = 12
```

- A key that begins with a letter needs no quotation marks.
- A line that ends with a `,` or a `{` goes on in the next one.
- `",$` at the end of a line, and a `"` at the start of the next, make one long text.

**Example:**

```euphoria
map ages = new_from_kvpairs({{"Ann", 31}, {"Bo", 27}})
? save_map(ages, "ages.txt")             -- 2
map again = load_map("ages.txt")
? map:compare(ages, again)               -- 1
```

**See also:** [`load_map`], [`save_data`], [`serialize`]

### copy

```euphoria
function copy(map source_map, object dest_map=0, integer put_operation = PUT)
```

Makes a copy of a map, or adds what is in one map to another.

**Parameters:**

- `source_map`: the map to copy
- `dest_map`: a map to add it to. Leave it out for a new map
- `put_operation`: what to do with a key that is in both, as for [`put`]

**Returns:** The new map, or `dest_map`.

**Example:**

```euphoria
map a = new_from_kvpairs({{"x", 1}, {"y", 2}})
map b = copy(a)
put(b, "x", 100)
? get(a, "x")                  -- 1

copy(a, b, ADD)
? pairs(b)                     -- {{"x", 101}, {"y", 4}}
```

**See also:** [`new`], [`put`]

### new_from_kvpairs

```euphoria
function new_from_kvpairs(sequence kv_pairs)
```

Makes a map from a sequence of keys and values.

**Parameters:**

- `kv_pairs`: a sequence of `{key, value}`. It skips those with another length

**Example:**

```euphoria
map ages = new_from_kvpairs({{"Ann", 31}, {"Bo", 27}})
? get(ages, "Bo")      -- 27
```

**See also:** [`pairs`], [`new_from_string`]

### new_from_string

```euphoria
function new_from_string(sequence kv_string)
```

Makes a map from a text with lines such as `name = value`.

**Parameters:**

- `kv_string`: the text, as [`keyvalues`] takes it

The values are texts, numbers too.

**Example:**

```euphoria
map settings = new_from_string("name = Ann, size = 12\ncolour = \"dark red\"")
? get(settings, "size")        -- "12"
? get(settings, "colour")      -- "dark red"
```

**See also:** [`keyvalues`], [`new_from_kvpairs`], [`load_map`]

### for_each

```euphoria
function for_each(map source_map, routine user_rid, object user_data = 0, integer in_sorted_order = 0, integer signal_boundary = 0)
```

Calls a function of yours for each key in a map. A loop with [`pairs`] is often simpler.

**Parameters:**

- `source_map`: the map
- `user_rid`: the function. It gets the key, the value, `user_data` and a number, and returns 0 to go
  on. Anything else ends it
- `user_data`: something to give to the function
- `in_sorted_order`: 1 to go through the keys in order
- `signal_boundary`: 1 to let the number tell where it is. See below

**Returns:** 0, or what the function returned to end it.

The number is 1 for the first key, 2 for the second, and so on. With `signal_boundary`, it has a
minus for the last one. The function is then also called once for an empty map, with 0.

It goes through the map as it was at the start, so the function may change it.

**Example:**

```euphoria
function show(object key, object val, object data, integer nr)
    printf(1, "%d. %s is %d\n", {nr, key, val})
    return 0
end function

map ages = new_from_kvpairs({{"Bo", 27}, {"Ann", 31}})
for_each(ages, show, 0, 1)
```

**See also:** [`pairs`]

[`clear`]: #clear
[`copy`]: #copy
[`for_each`]: #for_each
[`get`]: #get
[`has`]: #has
[`hash`]: hash.md#hash
[`keys`]: #keys
[`keyvalues`]: text.md#keyvalues
[`load_map`]: #load_map
[`nested_get`]: #nested_get
[`nested_put`]: #nested_put
[`new_from_kvpairs`]: #new_from_kvpairs
[`new_from_string`]: #new_from_string
[`new`]: #new
[`pairs`]: #pairs
[`put`]: #put
[`save_data`]: savedata.md#save_data
[`save_map`]: #save_map
[`serialize`]: serialize.md#serialize
[`size`]: #size
[`std/data.e`]: data.md
[`values`]: #values

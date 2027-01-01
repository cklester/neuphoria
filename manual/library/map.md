<!-- Made from include/std/map.e by source/make_library.neu: change the comments there -->
# Maps that are changed in place

```euphoria
include std/map.e
```

Its namespace is `map`.

A map is a special array, often called an associative array or dictionary;
in a map the data **values** (any Neuphoria object) are indexed by **keys** (also any Neuphoria object).

When programming think in terms of *key:value* pairs.
For example we can code things like this:

```euphoria
custrec = new() -- Create a new map
put(custrec, "Name", "Joe Blow")
put(custrec, "Address", "555 High Street")
put(custrec, "Phone", 555675632)
```

This creates three elements in the map, and they are indexed by `"Name"`,
`"Address"` and `"Phone"`, meaning that to get the data associated with those
keys we can code:

```euphoria
object data = get(custrec, "Phone")
-- data now set to 555675632
```

Note that *only one instance of a given key* can exist in a given map, meaning
for example, we could not have two separate `"Name"` values in the above `custrec`
map.

Maps automatically grow to accommodate all the elements placed into it.

Associative arrays can be implemented in many different ways, depending
on what efficiency trade-offs have been made. This implementation keeps its
entries in the maps that are part of the language (see [`std/data.e`]), in the
order in which their keys were added.

A variable of this type refers to a map, so after `m2 = m1` a change to one is a
change to the other; use [`copy`] for a separate map. The language's own maps are
values: changing one variable never changes another.

- [Operation Codes for Put](#operation-codes-for-put)
- [Types](#types): [`map`](#map)
- [Routines](#routines): [`calc_hash`](#calc_hash), [`threshold`](#threshold), [`type_of`](#type_of), [`rehash`](#rehash), [`new`](#new), [`new_extra`](#new_extra), [`compare`](#compare), [`has`](#has), [`get`](#get), [`nested_get`](#nested_get), [`put`](#put), [`nested_put`](#nested_put), [`remove`](#remove), [`clear`](#clear), [`size`](#size), [`statistics`](#statistics), [`keys`](#keys), [`values`](#values), [`pairs`](#pairs), [`optimize`](#optimize), [`load_map`](#load_map), [`save_map`](#save_map), [`copy`](#copy), [`new_from_kvpairs`](#new_from_kvpairs), [`new_from_string`](#new_from_string), [`for_each`](#for_each)

## Operation Codes for Put

`PUT`, `ADD`, `SUBTRACT`, `MULTIPLY`, `DIVIDE`, `APPEND`, `CONCAT`, `LEAVE`

## Types

### map

```euphoria
type map(object m)
```

Defines the datatype 'map'.

Used when declaring a map variable.

**Example:**

```euphoria
map SymbolTable = new() -- Create a new map to hold the symbol table.
```

## Routines

### calc_hash

```euphoria
function calc_hash(object key_p, integer max_hash_p)
```

Calculates a Hashing value from the supplied data.

**Parameters:**

- `key_p`: The data for which you want a hash value calculated.
- `max_hash_p`: The returned value will be no larger than this value.

**Returns:** An integer, the value of which depends only on the supplied data.

This is used whenever you need a single number to represent the data you supply.
It can calculate the number based on all the data you give it, which can be
an atom or sequence of any value.

**Example:**

```euphoria
integer h1
-- calculate a hash value and ensure it will be a value from 1 to 4097.
h1 = calc_hash( symbol_name, 4097 )
```

### threshold

```euphoria
function threshold(integer new_value_p = 0)
```

deprecated.

**Parameters:**

- `new_value_p`: unused
  value.

**Returns:** Zero..

### type_of

```euphoria
function type_of(map the_map_p)
```

Deprecated

**Parameters:**

- `m`: A map

**Returns:** Zero.

### rehash

```euphoria
procedure rehash(map the_map_p, integer requested_size_p = 0)
```

deprecated. Maps now arrange their storage by themselves, so this does nothing.

**Parameters:**

- `m`: the map to resize
- `requested_size_p`: unused.

**See also:** [`statistics`], [`optimize`]

### new

```euphoria
function new(integer initial_size_p = 0)
```

Creates a new map data structure.

**Parameters:**

- `initial_size_p`: An estimate of how many elements will be stored in the
  map, which can grow beyond it. A good one makes filling a large map faster.

**Returns:** An empty map.

A new object of type map is created.  The resources allocated for the map will
be automatically cleaned up if the reference count of the returned value drops
to zero, or if passed in a call to [`delete`].

**Example:**

```euphoria
map m = new()  -- m is now an empty map
x = new()    -- the resources for the map previously stored in x are released automatically
delete( m )  -- the resources for the map are released
```

### new_extra

```euphoria
function new_extra(object the_map_p, integer initial_size_p = 8)
```

Returns either the supplied map or a new map.

**Parameters:**

- `the_map_p`: An object, that could be an existing map
- `initial_size_p`: An estimate of how many initial elements will be stored
  in a new map.

**Returns:** A map,
If `m` is an existing map then it is returned otherwise this
returns a new empty map.

This is used to return a new map if the supplied variable isn't already
a map.

**Example:**

```euphoria
map m = new_extra( foo() ) -- If foo() returns a map it is used, otherwise
                           --  a new map is created.
```

### compare

```euphoria
function compare(map map_1_p, map map_2_p, integer scope_p = 'd')
```

Compares two maps to test equality.

**Parameters:**

- `map_1_p`: A map
- `map_2_p`: A map
- `scope_p`: An integer that specifies what to compare.
  - 'k' or 'K' to only compare keys.
  - 'v' or 'V' to only compare values.
  - 'd' or 'D' to compare both keys and values. This is the default.

**Returns:** An integer,

- -1 if they are not equal.
- 0 if they are literally the same map.
- 1 if they contain the same keys and/or values.

**Example:**

```euphoria
map map_1_p = foo()
map map_2_p = bar()
if compare(map_1_p, map_2_p, 'k') >= 0 then
     ... -- two maps have the same keys
```

### has

```euphoria
function has(map the_map_p, object key)
```

Checks whether map has a given key.

**Parameters:**

- `the_map_p`: the map to inspect
- `the_key_p`: an object to be looked up

**Returns:** An integer, 0 if not present, 1 if present.

**Example:**

```euphoria
map the_map_p
the_map_p = new()
put(the_map_p, "name", "John")
? has(the_map_p, "name") -- 1
? has(the_map_p, "age")  -- 0
```

**See also:** [`get`]

### get

```euphoria
function get(map the_map_p, object key, object default = 0)
```

Retrieves the value associated to a key in a map.

**Parameters:**

- `the_map_p`: the map to inspect
- `the_key_p`: an object, the the_key_p being looked tp
- `default_value_p`: an object, a default value returned if `the_key_p` not found.
  The default is 0.

**Returns:** An object, the value that corresponds to `the_key_p` in `the_map_p`.
If `the_key_p` is not in `the_map_p`, `default_value_p` is returned instead.

**Example:**

```euphoria
map ages
ages = new()
put(ages, "Andy", 12)
put(ages, "Budi", 13)

integer age
age = get(ages, "Budi", -1)
if age = -1 then
    puts(1, "Age unknown")
else
    printf(1, "The age is %d", age)
end if
```

**See also:** [`has`]

### nested_get

```euphoria
function nested_get(map the_map_p, sequence the_keys_p, object default_value_p = 0)
```

Returns the value given a nested key.

Returns the value that corresponds to the object `the_keys_p` in the nested map
the_map_p.  `the_keys_p` is a sequence of keys.  If any key is not in the map, the
object default_value_p is returned instead.

### put

```euphoria
procedure put(map the_map_p, object key, object val, object op = PUT, object deprecated = 0)
```

Adds or updates an entry on a map.

**Parameters:**

- `the_map_p`: the map where an entry is being added or updated
- `the_key_p`: an object, the the_key_p to look up
- `the_value_p`: an object, the value to add, or to use for updating.
- `operation`: an integer, indicating what is to be done with `the_value_p`. Defaults to PUT.
- `trigger_p`: Deprecated. This parameter defaults to zero and is not used.

- The operation parameter can be used to modify the existing value.  Valid operations are:
  - `PUT`: This is the default, and it replaces any value in there already
  - `ADD`: Equivalent to using the += operator
  - `SUBTRACT`: Equivalent to using the -= operator
  - `MULTIPLY`: Equivalent to using the `*=` operator
  - `DIVIDE`: Equivalent to using the /= operator
  - `APPEND`: Appends the value to the existing data
  - `CONCAT`: Equivalent to using the &= operator
  - `LEAVE`: If it already exists, the current value is left unchanged
    otherwise the new value is added to the map.

**Example:**

```euphoria
map ages
ages = new()
put(ages, "Andy", 12)
put(ages, "Budi", 13)
put(ages, "Budi", 14)

-- ages now contains 2 entries: "Andy" => 12, "Budi" => 14
```

**See also:** [`remove`], [`has`],  [`nested_put`]

### nested_put

```euphoria
procedure nested_put(map the_map_p, sequence the_keys_p, object the_value_p, integer operation_p = PUT, object deprecated_trigger_p = 0)
```

Adds or updates an entry on a map.

**Parameters:**

- `the_map_p`: the map where an entry is being added or updated
- `the_keys_p`: a sequence of keys for the nested maps
- `the_value_p`: an object, the value to add, or to use for updating.
- `operation_p`: an integer, indicating what is to be done with `value`. Defaults to PUT.
- `deprecated_trigger_p`: Deprecated. This parameter defaults to zero and is not used.

Valid operations are:

- `PUT`: This is the default, and it replaces any value in there already
- `ADD`: Equivalent to using the += operator
- `SUBTRACT`: Equivalent to using the -= operator
- `MULTIPLY`: Equivalent to using the `*=` operator
- `DIVIDE`: Equivalent to using the /= operator
- `APPEND`: Appends the value to the existing data
- `CONCAT`: Equivalent to using the &= operator
- If existing entry with the same key is already in the map, the value of the entry is updated.

**Example:**

```euphoria
map city_population
city_population = new()
nested_put(city_population, {"United States", "California", "Los Angeles"},
    3819951 )
nested_put(city_population, {"Canada",        "Ontario",    "Toronto"},
    2503281 )
```

**See also:** [`put`]

### remove

```euphoria
procedure remove(map the_map_p, object key)
```

Removes an entry with given key from a map.

**Parameters:**

- `the_map_p`: the map to operate on
- `key`: an object, the key to remove.

- If `key` is not on `the_map_p`, the `the_map_p` is returned unchanged.
- If you need to remove all entries, see [`clear`]

**Example:**

```euphoria
map the_map_p
the_map_p = new()
put(the_map_p, "Amy", 66.9)
remove(the_map_p, "Amy")
-- the_map_p is now an empty map again
```

**See also:** [`clear`], [`has`]

### clear

```euphoria
procedure clear(map the_map_p)
```

Removes all entries in a map.

**Parameters:**

- `the_map_p`: the map to operate on

- This is much faster than removing each entry individually.
- If you need to remove just one entry, see [`remove`]

**Example:**

```euphoria
map the_map_p
the_map_p = new()
put(the_map_p, "Amy", 66.9)
put(the_map_p, "Betty", 67.8)
put(the_map_p, "Claire", 64.1)
...
clear(the_map_p)
-- the_map_p is now an empty map again
```

**See also:** [`remove`], [`has`]

### size

```euphoria
function size(map the_map_p)
```

Returns the number of entries in a map.

**Parameters:** `the_map_p` : the map being queried

**Returns:** An integer, the number of entries it has.

For an empty map, size will be zero

**Example:**

```euphoria
map the_map_p
put(the_map_p, 1, "a")
put(the_map_p, 2, "b")
? size(the_map_p) -- outputs 2
```

**See also:** [`statistics`]

`NUM_ENTRIES`, `NUM_IN_USE`, `NUM_BUCKETS`, `LARGEST_BUCKET`, `SMALLEST_BUCKET`, `AVERAGE_BUCKET`, `STDEV_BUCKET`

### statistics

```euphoria
function statistics(map the_map_p)
```

Retrieves characteristics of a map. Every entry now counts as a bucket of its own,
so only the number of entries tells anything.

**Parameters:**

- `the_map_p`: the map being queried

**Returns:** A  sequence, of 7 integers:

- `NUM_ENTRIES`: number of entries
- `NUM_IN_USE`: number of buckets in use
- `NUM_BUCKETS`: number of buckets
- `LARGEST_BUCKET`: size of largest bucket
- `SMALLEST_BUCKET`: size of smallest bucket
- `AVERAGE_BUCKET`: average size for a bucket
- `STDEV_BUCKET`: standard deviation for the bucket length series

**Example:**

```euphoria
sequence s = statistics(mymap)
printf(1, "The average size of the buckets is %d", s[AVERAGE_BUCKET])
```

### keys

```euphoria
function keys(map the_map_p, integer sorted_result = 0)
```

Returns all keys in a map.

**Parameters:**

- `the_map_p`: the map being queried
- `sorted_result`: optional integer. 0 [default] means do not sort the
  output and 1 means to sort the output before returning.

**Returns:** A sequence made of all the keys in the map.

If `sorted_result` is not used, the keys are in the order in which they were added.

**Example:**

```euphoria
map the_map_p
the_map_p = new()
put(the_map_p, 10, "ten")
put(the_map_p, 20, "twenty")
put(the_map_p, 30, "thirty")
put(the_map_p, 40, "forty")

sequence keys
keys = keys(the_map_p) -- keys might be {20,40,10,30} or some other order
keys = keys(the_map_p, 1) -- keys will be {10,20,30,40}
```

**See also:** [`has`], [`values`], [`pairs`]

### values

```euphoria
function values(map the_map, object keys=0, object default_values=0)
```

Returns values, without their keys, from a map.

**Parameters:**

- `the_map`: the map being queried
- `keys`: optional, key list of values to return.
- `default_values`: optional default values for keys list

**Returns:** A sequence, of all values stored in `the_map`.

- The order of the values returned may not be the same as the putting order.
- Duplicate values are not removed.
- You use the `keys` parameter to return a specific set of values from
  the map. They are returned in the same order as the `keys` parameter. If
  no `default_values` is given and one is needed, 0 will be used.
- If `default_values` is an atom, it represents the default value for all
  values in `keys`.
- If `default_values` is a sequence, and its length is less than `keys`,
  then the last item in `default_values` is used for the rest of the `keys`.

**Example 1:**

```euphoria
map the_map_p
the_map_p = new()
put(the_map_p, 10, "ten")
put(the_map_p, 20, "twenty")
put(the_map_p, 30, "thirty")
put(the_map_p, 40, "forty")

sequence values
values = values(the_map_p)
-- values might be {"twenty","forty","ten","thirty"}
-- or some other order
```

**Example 2:**

```euphoria
map the_map_p
the_map_p = new()
put(the_map_p, 10, "ten")
put(the_map_p, 20, "twenty")
put(the_map_p, 30, "thirty")
put(the_map_p, 40, "forty")

sequence values
values = values(the_map_p, { 10, 50, 30, 9000 })
-- values WILL be { "ten", 0, "thirty", 0 }
values = values(the_map_p, { 10, 50, 30, 9000 }, {-1,-2,-3,-4})
-- values WILL be { "ten", -2, "thirty", -4 }
```

**See also:** [`get`], [`keys`], [`pairs`]

### pairs

```euphoria
function pairs(map the_map, integer sorted_result = 0)
```

Returns all key:value pairs in a map.

**Parameters:**

- `the_map_p`: the map to get the data from
- `sorted_result`: optional integer. 0 [default] means do not sort the
  output and 1 means to sort the output before returning.

**Returns:** A sequence, of all key:value pairs stored in `the_map_p`. Each pair is a
sub-sequence in the form `{key, value}`

If `sorted_result` is not used, the order of the values returned is not predicable.

**Example:**

```euphoria
map the_map_p

the_map_p = new()
put(the_map_p, 10, "ten")
put(the_map_p, 20, "twenty")
put(the_map_p, 30, "thirty")
put(the_map_p, 40, "forty")

sequence keyvals
keyvals = pairs(the_map_p)
-- might be {{20,"twenty"},{40,"forty"},{10,"ten"},{30,"thirty"}}

keyvals = pairs(the_map_p, 1)
-- will be {{10,"ten"},{20,"twenty"},{30,"thirty"},{40,"forty"}}
```

**See also:** [`get`], [`keys`], [`values`]

### optimize

```euphoria
procedure optimize(map the_map_p, integer deprecated_max_p = 0, atom deprecated_grow_p = 0)
```

deprecated. Maps now arrange their storage by themselves, so this does nothing.

**Parameters:**

- `the_map_p`: the map being optimized
- `deprecated_max_p`: unused
- `deprecated_grow_p`: unused.

**See also:** [`statistics`], [`rehash`]

### load_map

```euphoria
function load_map(object input_file_name)
```

Loads a map from a file.

**Parameters:**

- `file_name_p`: The file to load from. This file may have been created
  by the [`save_map`] function. This can either be a
  name of a file or an already opened file handle.

**Returns:** Either a map, with all the entries found in `file_name_p`, or **-1**
if the file failed to open, or **-2** if the file is incorrectly formatted.

If `file_name_p` is an already opened file handle, this routine will read
from that file and not close it. Otherwise, the named file will be opened and
closed by this routine.

The input file can be either one created by the [`save_map`] function or
a manually created or edited text file. See [`save_map`] for details about
the required layout of the text file.

**Example:**

```euphoria
include std/error.e

object loaded
map AppOptions
sequence SavedMap = "c:\\myapp\\options.txt"

loaded = load_map(SavedMap)
if equal(loaded, -1) then
    crash("Map '%s' failed to open", SavedMap)
end iF

-- By now we know that it was loaded and a new map created,
-- so we can assign it to a 'map' variable.
AppOptions = loaded
if get(AppOptions, "verbose", 1) = 3 then
    ShowIntructions()
end if
```

**See also:** [`new`], [`save_map`]

`SM_TEXT`, `SM_RAW`

### save_map

```euphoria
function save_map(map the_map_, object file_name_p, integer type_ = SM_TEXT)
```

Saves a map to a file.

**Parameters:**

- `m`: a map.
- `file_name_p`: Either a sequence, the name of the file to save to,
  or an open file handle as returned by [`open`].
- `type`: an integer. SM_TEXT for a human-readable format (default),
  SM_RAW for a smaller and faster format, but not human-readable.

**Returns:** An integer, the number of keys saved to the file, or -1 if the
save failed.

If `file_name_p` is an already opened file handle, this routine will write
to that file and not close it. Otherwise, the named file will be created and
closed by this routine.

The SM_TEXT type saves the map keys and values in a text format which can
be read and edited by standard text editor. Each entry in the map is saved as
a KEY/VALUE pair in the form

```text
key = value
```

Note that if the 'key' value is a normal string value, it can be enclosed in
double quotes. If it is not thus quoted, the first character of the key
determines its Neuphoria value type. A dash or digit implies an atom, an left-brace
implies a sequence, an alphabetic character implies a text string that extends to the
next equal '=' symbol, and anything else is ignored.

Note that if a line contains a double-dash, then all text from the double-dash
to the end of the line will be ignored. This is so you can optionally add
comments to the saved map. Also, any blank lines are ignored too.

All text after the '=' symbol is assumed to be the map item's value data.

Because some map data can be rather long, it is possible to split the text into
multiple lines, which will be considered by [`load_map`] as a single *logical*
line. If an line ends with a comma (,) or a dollar sign ($), then the next actual
line is appended to the end of it. After all these physical lines have been
joined into one logical line, all combinations of `",$"` and `,$` are removed.

For example:

```text
one = {"first",
       "second",
       "third",
       $
      }
second = "A long text ",$
       "line that has been",$
       " split into three lines"
third = {"first",
       "second",
       "third"}
```

is equivalent to

```text
one = {"first","second","third"}
second = "A long text line that has been split into three lines"
third = {"first","second","third"}
```

The SM_RAW type saves the map in an efficient manner. It is generally smaller
than the text format and is faster to process, but it is not human readable and
standard text editors can not be used to edit it. In this format, the file will
contain three serialized sequences:

1. Header sequence: {integer:format version, string: date and time of save (YYMMDDhhmmss),
   sequence: euphoria version {major, minor, revision, patch}}
2. Keys. A list of all the keys
3. Values. A list of the corresponding values for the keys.

**Example:**

```euphoria
include std/error.e

map AppOptions
if save_map(AppOptions, "c:\myapp\options.txt") = -1
    crash("Failed to save application options")
end if

if save_map(AppOptions, "c:\myapp\options.dat", SM_RAW) = -1
    crash("Failed to save application options")
end if
```

**See also:** [`load_map`]

### copy

```euphoria
function copy(map source_map, object dest_map=0, integer put_operation = PUT)
```

Duplicates a map.

**Parameters:**

- `source_map`: map to copy from
- `dest_map`: optional, map to copy to
- `put_operation`: optional, operation to use when `dest_map` is used.
  The default is PUT.

**Returns:** If `dest_map`  was not provided, an exact duplicate of `source_map` otherwise
`dest_map`, which does not have to be empty, is returned with the
new values copied from `source_map`, according to the `put_operation` value.

**Example 1:**

```euphoria
map m1 = new()
put(m1, 1, "one")
put(m1, 2, "two")

map m2 = copy(m1)
printf(1, "%s, %s\n", { get(m2, 1), get(m2, 2) })
-- one, two

put(m1, 1, "one hundred")
printf(1, "%s, %s\n", { get(m1, 1), get(m1, 2) })
-- one hundred, two

printf(1, "%s, %s\n", { get(m2, 1), get(m2, 2) })
-- one, two
```

**Example 2:**

```euphoria
map m1 = new()
map m2 = new()

put(m1, 1, "one")
put(m1, 2, "two")
put(m2, 3, "three")

copy(m1, m2)

? keys(m2)
-- { 1, 2, 3 }
```

**Example 3:**

```euphoria
map m1 = new()
map m2 = new()

put(m1, "XY", 1)
put(m1, "AB", 2)
put(m2, "XY", 3)

pairs(m1) --> { {"AB", 2}, {"XY", 1} }
pairs(m2) --> { {"XY", 3} }

-- Add same keys' values.
copy(m1, m2, ADD)

pairs(m2) --> { {"AB", 2}, {"XY", 4} }
```

**See also:** [`put`]

### new_from_kvpairs

```euphoria
function new_from_kvpairs(sequence kv_pairs)
```

Converts a set of key:value pairs to a map.

**Parameters:**

- `kv_pairs`: A seqeuence containing any number of subsequences that
  have the format {KEY, VALUE}. These are loaded into a
  new map which is then returned by this function.

**Returns:** A map, containing the data from `kv_pairs`

**Example:**

```euphoria
map m1 = new_from_kvpairs( {
    { "application", "Euphoria" },
    { "version", "4.0" },
    { "genre", "programming language" },
    { "crc", 0x4F71AE10 }
})

v = map:get(m1, "application") --> "Euphoria"
```

### new_from_string

```euphoria
function new_from_string(sequence kv_string)
```

Converts a set of key:value pairs contained in a string to a map.

**Parameters:**

- `kv_string`: A string containing any number of lines that
  have the format KEY=VALUE. These are loaded into a
  new map which is then returned by this function.

**Returns:** A map, containing the data from `kv_string`

This function actually calls [`keyvalues`] to convert the string to
key-value pairs, which are then used to create the map.

**Example:** Given that a file called "xyz.config" contains the lines ...

```text
application = Euphoria,
version     = 4.0,
genre       = "programming language",
crc         = 4F71AE10
```

```euphoria
map m1 = new_from_string( read_file("xyz.config", TEXT_MODE))

printf(1, "%s\n", {map:get(m1, "application")}) --> "Euphoria"
printf(1, "%s\n", {map:get(m1, "genre")})       --> "programming language"
printf(1, "%s\n", {map:get(m1, "version")})     --> "4.0"
printf(1, "%s\n", {map:get(m1, "crc")})         --> "4F71AE10"
```

### for_each

```euphoria
function for_each(map source_map, routine user_rid, object user_data = 0, integer in_sorted_order = 0, integer signal_boundary = 0)
```

Calls a user-defined routine for each of the items in a map.

**Parameters:**

- `source_map`: The map containing the data to process
- `user_rid`: A user defined processing function
- `user_data`: An object. Optional. This is passed, unchanged to each call
  of the user defined routine. By default, zero (0) is used.
- `in_sorted_order`: An integer. Optional. If non-zero the items in the
  map are processed in ascending key sequence otherwise
  the order is undefined. By default they are not sorted.
- `signal_boundary`: A integer; 0 (the default) means that the user
  routine is not called if the map is empty and when the
  last item is passed to the user routine, the Progress Code
  is not negative.

**Returns:** An integer: 0 means that all the items were processed, and anything else is whatever
was returned by the user routine to abort the `for_each` process.

- The user defined routine is a function that must accept four parameters.
  1. Object: an Item Key
  2. Object: an Item Value
  3. Object: The `user_data` value. This is never used by `for_each` itself,
     merely passed to the user routine.
  4. Integer: Progress code.
    - The `abs` value of the progress code is the ordinal call number. That
      is 1 means the first call, 2 means the second call, etc ...
    - If the progress code is negative, it is also the last call to the routine.
    - If the progress code is zero, it means that the map is empty and thus the
      item key and value cannot be used.
    - **note** that if `signal_boundary` is zero, the Progress Code is never
      less than 1.
- The user routine must return 0 to get the next map item. Anything else will
  cause `for_each` to stop running, and is returned to whatever called
  `for_each`.
- Note that any changes that the user routine makes to the map do not affect the
  order or number of times the routine is called. `for_each` takes a copy of the
  map keys and data before the first call to the user routine and uses the copied
  data to call the user routine.

**Example:**

```euphoria
include std/map.e
include std/math.e
include std/io.e

function Process_A(object k, object v, object d, integer pc)
    writefln("[] = []", {k, v})
    return 0
end function

function Process_B(object k, object v, object d, integer pc)
    if pc = 0 then
      writefln("The map is empty")
    else
      integer c
      c = abs(pc)
      if c = 1 then
          writefln("---[]---", {d}) -- Write the report title.
      end if
      writefln("[]: [:15] = []", {c, k, v})
      if pc < 0 then
          writefln(repeat('-', length(d) + 6), {}) -- Write the report end.
      end if
    end if
    return 0
end function

map m1 = new()
map:put(m1, "application", "Euphoria")
map:put(m1, "version", "4.0")
map:put(m1, "genre", "programming language")
map:put(m1, "crc", "4F71AE10")

-- Unsorted
map:for_each(m1, Process_A)
-- Sorted
map:for_each(m1, Process_B, "List of Items", 1)
```

The output from the first call could be...

```text
application = Euphoria
version = 4.0
genre = programming language
crc = 4F71AE10
```

The output from the second call should be...

```text
---List of Items---
1: application     = Euphoria
2: crc             = 4F71AE10
3: genre           = programming language
4: version         = 4.0
-------------------
```

[`clear`]: #clear
[`copy`]: #copy
[`delete`]: machine.md#delete
[`get`]: #get
[`has`]: #has
[`keys`]: #keys
[`keyvalues`]: text.md#keyvalues
[`load_map`]: #load_map
[`nested_put`]: #nested_put
[`new`]: #new
[`open`]: io.md#open
[`optimize`]: #optimize
[`pairs`]: #pairs
[`put`]: #put
[`rehash`]: #rehash
[`remove`]: #remove
[`save_map`]: #save_map
[`statistics`]: #statistics
[`std/data.e`]: data.md
[`values`]: #values

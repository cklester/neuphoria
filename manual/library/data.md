<!-- Made from include/std/data.e by source/make_library.neu: change the comments there -->
# Maps and lists of them as data

```euphoria
include std/data.e
```

Its namespace is `data`.

A map holds values under keys. It is part of the language, a value like a
sequence or an atom, so it needs no include file:

```euphoria
map player = {"name" => "Ann", "hp" => 100}
map before = player
player["hp"] -= 10
player["level"] = 3
? player["hp"]       -- 90
? before["hp"]       -- 100
? length(player)     -- 3
player = remove(player, "level")
map empty = {=>}
```

- Any object can be a key. Keys are the same if `equal` says so.
- Reading a key that is not there is an error. Use [`has`] or [`get`] if it
  might not be.
- Entries stay in the order in which their keys were first added.
- Maps with the same keys and values are `equal`, whatever the order.
- `for key => value in m do ... end for` goes through the entries, in order. It is
  the fastest way to do that. The loop sees the map as it was at the start, even if
  the program changes it on the way.
- `map(x)` tells whether `x` is a map. A map is not an atom or a sequence.

The routines in this file do the rest. None of them changes the map it is given.

[`std/map.e`] has a type named `map` as well, an older one, whose maps are
shared rather than copied. In a file that includes it, `map` means that one,
and `neu:map` the one described here.

- [Routines](#routines): [`has`](#has), [`get`](#get), [`keys`](#keys), [`values`](#values), [`pairs`](#pairs), [`from_pairs`](#from_pairs), [`with_room`](#with_room)
- [Nested data](#nested-data): [`has_in`](#has_in), [`get_in`](#get_in), [`set_in`](#set_in), [`update_in`](#update_in), [`remove_in`](#remove_in), [`merge`](#merge), [`merge_deep`](#merge_deep), [`pick`](#pick), [`group_by`](#group_by), [`changes`](#changes), [`apply_changes`](#apply_changes)

## Routines

### has

```euphoria
function has(neu:map m, object key)
```

Tells whether a map has a key.

**Returns:** An **integer**, 1 if `key` is in `m`, else 0.

**See also:** [`get`]

### get

```euphoria
function get(neu:map m, object key, object otherwise)
```

Reads a value that might not be there.

**Returns:** An **object**, the value of `key` in `m`, or `otherwise` if `m` has no
such key.

**Example:**

```euphoria
include std/data.e

map count = {=>}
sequence words = {"to", "be", "or", "not", "to", "be"}
for i = 1 to length(words) do
    count[words[i]] = data:get(count, words[i], 0) + 1
end for
? count["be"] -- 2
```

**See also:** [`has`]

### keys

```euphoria
function keys(neu:map m)
```

Lists the keys of a map.

**Returns:** A **sequence**, the keys in the order in which they were added.

**See also:** [`values`], [`pairs`]

### values

```euphoria
function values(neu:map m)
```

Lists the values of a map.

**Returns:** A **sequence**, the values, each in the same place as its key in `keys(m)`.

**See also:** [`keys`], [`pairs`]

### pairs

```euphoria
function pairs(neu:map m)
```

Lists the entries of a map.

**Returns:** A **sequence** of `{key, value}` pairs, in the order in which the keys were
added.

**Example:**

```euphoria
? data:pairs({"x" => 1, "y" => 2}) -- {{"x", 1}, {"y", 2}}
```

**See also:** [`from_pairs`], [`keys`], [`values`]

### from_pairs

```euphoria
function from_pairs(sequence entries)
```

Makes a map from a list of its entries.

**Parameters:**

- `entries`: a sequence of `{key, value}` pairs. If a key comes twice, the
  later value counts.

**Returns:** A **map**.

**See also:** [`pairs`]

### with_room

```euphoria
function with_room(integer size)
```

Makes an empty map that has room for some number of entries.

**Parameters:**

- `size`: how many entries to make room for

**Returns:** A **map**, equal to `{=>}`.

A map grows by itself, so this is never needed. But filling a large map is about
twice as fast if there is room for all of it from the start.

**Example:**

```euphoria
map squares = data:with_room(100000)
for i = 1 to 100000 do
    squares[i] = i * i
end for
```

## Nested data

Programs often keep all they know in maps and sequences within one another:

```euphoria
map game = {
    "players" => {
        {"name" => "Ann", "hp" => 100},
        {"name" => "Bob", "hp" => 80}
    },
    "options" => {"sound" => {"volume" => 7}}
}
```

A *path* says where in such data something is. It is a sequence with a key for
each map on the way and an index for each sequence. `{"players", 2, "hp"}` is the
80 above. The path to something at the top has one element, as in `{"options"}`;
just `"options"` would be a path of seven characters.

Nothing here changes the data it is given. The result is new data, which shares all
that is the same with the old, so keeping old versions costs little.

### has_in

```euphoria
function has_in(object x, sequence path)
```

Tells whether there is anything at a path.

**Returns:** An **integer**, 1 if there is, else 0.

**Example:**

```euphoria
? data:has_in(game, {"players", 2}) -- 1
? data:has_in(game, {"players", 3}) -- 0
```

**See also:** [`get_in`]

### get_in

```euphoria
function get_in(object x, sequence path, object otherwise)
```

Reads what is at a path.

**Returns:** An **object**, what is there, or `otherwise` if there is nothing.

**Example:**

```euphoria
? data:get_in(game, {"options", "sound", "volume"}, 5) -- 7
? data:get_in(game, {"options", "music", "volume"}, 5) -- 5
```

**See also:** [`has_in`], [`set_in`]

### set_in

```euphoria
function set_in(object x, sequence path, object value)
```

Puts a value at a path.

**Returns:** An **object**, the data with `value` at `path`.

Maps that are missing on the way are made. An index must be one that the sequence
has already.

**Example:**

```euphoria
game = data:set_in(game, {"players", 1, "hp"}, 95)
game = data:set_in(game, {"options", "music", "volume"}, 3)
```

To change a variable of your own where the path is known, an assignment does it in
place, which is faster: `game["players"][1]["hp"] = 95`.

**See also:** [`get_in`], [`update_in`], [`remove_in`]

### update_in

```euphoria
function update_in(object x, sequence path, routine fn, object otherwise = 0)
```

Changes what is at a path with a function.

**Parameters:**

- `x`: the data
- `path`: where to change it
- `fn`: a function that takes the old value and returns the
  new one
- `otherwise`: the old value to give the function if there is nothing at the
  path. The default is 0.

**Returns:** An **object**, the data with the change.

**Example:**

```euphoria
function heal(atom hp)
    return hp + 10
end function
game = data:update_in(game, {"players", 2, "hp"}, heal)
```

**See also:** [`set_in`]

### remove_in

```euphoria
function remove_in(object x, sequence path)
```

Removes what is at a path: an entry of a map, or an element of a sequence.

**Returns:** An **object**, the data without it. If there is nothing at the path, that is the
data as it was.

**Example:**

```euphoria
game = data:remove_in(game, {"players", 1}) -- Bob is now the first player
```

**See also:** [`set_in`]

### merge

```euphoria
function merge(neu:map a, neu:map b)
```

Puts the entries of two maps in one.

**Returns:** A **map**, with the entries of `a` and `b`. If both have a key, the value is
from `b`.

**Example:**

```euphoria
constant defaults = {"width" => 80, "color" => 1}
map options = data:merge(defaults, {"color" => 0}) -- {"width" => 80, "color" => 0}
```

**See also:** [`merge_deep`]

### merge_deep

```euphoria
function merge_deep(neu:map a, neu:map b)
```

Puts the entries of two maps in one, and does the same with maps inside them.

**Returns:** A **map**, as from [`merge`], but where both `a` and `b` have a map under a
key, those two are merged as well.

**Example:**

```euphoria
? data:merge_deep({"sound" => {"on" => 1, "volume" => 7}}, {"sound" => {"volume" => 3}})
-- {"sound" => {"on" => 1, "volume" => 3}}
```

### pick

```euphoria
function pick(neu:map m, sequence wanted)
```

Takes only some of the entries of a map.

**Returns:** A **map**, with those of the keys in `wanted` that `m` has, in the order of
`wanted`.

**Example:**

```euphoria
? data:pick({"name" => "Ann", "hp" => 100, "level" => 3}, {"name", "level"})
-- {"name" => "Ann", "level" => 3}
```

### group_by

```euphoria
function group_by(sequence items, routine fn)
```

Sorts the elements of a sequence into groups.

**Parameters:**

- `items`: the sequence
- `fn`: a function that takes an element and returns the key
  of its group

**Returns:** A **map**, with a sequence of elements for each key.

**Example:**

```euphoria
function size(sequence word)
    return length(word)
end function
? data:group_by({"to", "the", "be"}, size)
-- {2 => {"to", "be"}, 3 => {"the"}}
```

### changes

```euphoria
function changes(object old, object new)
```

Finds what is different between two versions of some data.

**Returns:** A **map**, with an entry for each change. The key is the path to it. The value is a
map with what was there under `"from"` and what is there now under `"to"`. Only
`"to"` is there if it was added, and only `"from"` if it was removed.

A string or a list of numbers is one value: if it is different, all of it is one
change. So is a sequence that has a different length now.

**Example:**

```euphoria
map before = {"name" => "Ann", "at" => {"x" => 1, "y" => 2}}
map now = {"name" => "Ann", "at" => {"x" => 5}, "hp" => 9}
? data:changes(before, now)
-- {{"at", "x"} => {"from" => 1, "to" => 5}, {"at", "y"} => {"from" => 2}, {"hp"} => {"to" => 9}}
```

**See also:** [`apply_changes`]

### apply_changes

```euphoria
function apply_changes(object x, neu:map found)
```

Makes the changes that [`changes`] found.

**Returns:** An **object**, the data with the changes.

`apply_changes(old, changes(old, new))` equals `new`. The data can be another
version, too: that is a way to put together what two parts of a program did to the
same data.

**Example:**

```euphoria
-- mine and yours both began as start
map start = {"x" => 1, "y" => 1}
map mine = {"x" => 5, "y" => 1}, yours = {"x" => 1, "y" => 8}
? data:apply_changes(yours, data:changes(start, mine))     -- {"x" => 5, "y" => 8}
```

[`apply_changes`]: #apply_changes
[`changes`]: #changes
[`from_pairs`]: #from_pairs
[`get_in`]: #get_in
[`get`]: #get
[`has_in`]: #has_in
[`has`]: #has
[`keys`]: #keys
[`merge_deep`]: #merge_deep
[`merge`]: #merge
[`pairs`]: #pairs
[`remove_in`]: #remove_in
[`set_in`]: #set_in
[`std/map.e`]: map.md
[`update_in`]: #update_in
[`values`]: #values

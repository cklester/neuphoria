<!-- Made from include/std/serialize.e by source/make_library.neu: change the comments there -->
# Values as bytes

```euphoria
include std/serialize.e
```

Its namespace is `serialize`.

Turns any value into bytes and back, to keep it in a file or send it to another program.

```euphoria
include std/serialize.e

map game = {"player" => "Ann", "points" => {10, 25, 7}}
if dump(game, "game.dat") = 0 then
    puts(2, "The game cannot be saved\n")
end if

sequence saved = load("game.dat")
if saved[1] then
    game = saved[2]
end if
```

- Numbers, strings, sequences and maps come back as they were. A routine cannot be written.
- Only Neuphoria reads these bytes. For other programs, or to read the file yourself, use
  [JSON].
- For settings and scores, [Saved data] finds the right folder as well. To keep many values, use a
  store: see [Keeping values by name].

## Routines

### deserialize

```euphoria
function deserialize(object sdata, integer pos = 1)
```

Turns bytes back into a value.

**Parameters:**

- `sdata`: the bytes from [`serialize`], or the number of a file that was opened with `"rb"`
- `pos`: where the value starts in the bytes. The default is 1. For a file this is not used: the
  value is read from where the file is.

**Returns:**

- For a file, the **value**. The file is now just after it, ready for the next one.
- For bytes, a **sequence**: `{value, next}`, where `next` is the place after the value.

**Errors:** It is an error if the bytes are damaged or do not go on to the end, or if sequences are more than
1024 deep in each other. Use `try` for data from outside.

**Example:**

```euphoria
sequence bytes = serialize("Ann") & serialize({31, 45})
sequence first = deserialize(bytes)
? first[1]                          -- "Ann"
? deserialize(bytes, first[2])      -- {{31,45},15}
```

**Example:**

```euphoria
integer fn = open("friends.dat", "wb")
puts(fn, serialize("Ann"))
puts(fn, serialize({31, 45}))
close(fn)

fn = open("friends.dat", "rb")
? deserialize(fn)     -- "Ann"
? deserialize(fn)     -- {31,45}
close(fn)
```

**See also:** [`load`]

### serialize

```euphoria
function serialize(object x)
```

Turns a value into bytes.

**Parameters:**

- `x`: the value

**Returns:** A **sequence** of bytes, numbers from 0 to 255. Write them to a file that was opened with `"wb"`.

**Errors:** Sequences and maps can be 1024 deep in each other. Deeper is an error, and so is a routine.

**Example:**

```euphoria
? serialize({1, 2, 3})                     -- {254,3,10,11,12}

```

**See also:** [`deserialize`], [`dump`]

### dump

```euphoria
function dump(object data, sequence filename)
```

Writes a value to a file. If there is such a file, it is replaced.

**Parameters:**

- `data`: the value
- `filename`: the name of the file

**Returns:** An **integer**: how many bytes the file has, or 0 if it cannot be written.

**See also:** [`load`]

### load

```euphoria
function load(sequence filename)
```

Reads a value from a file that [`dump`] wrote.

**Parameters:**

- `filename`: the name of the file

**Returns:** A **sequence**: `{1, value}`, or `{0}` if there is no such file or it is damaged.

**Example:**

```euphoria
dump({"Ann", 31}, "ann.dat")
? load("ann.dat")         -- {1,{"Ann",31}}
? load("nobody.dat")      -- {0}
```

**See also:** [`dump`]

[JSON]: json.md#json
[Keeping values by name]: store.md#keeping-values-by-name
[Saved data]: savedata.md#saved-data
[`deserialize`]: #deserialize
[`dump`]: #dump
[`load`]: #load
[`serialize`]: #serialize

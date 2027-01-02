<!-- Made from include/std/get.e by source/make_library.neu: change the comments there -->
# Reading values from text and files

```euphoria
include std/get.e
```

Its namespace is `stdget`.

Turns text such as `{1, "two", 3.5}` into the value that it describes.

```euphoria
? value("12.5")                     -- {0, 12.5}
? value(`{1, "two", {3}}`)          -- {0, {1, "two", {3}}}
? defaulted_value("no number", 7)   -- 7
```

[`get`] does the same with a file. What [`print`] writes, `get` can read.

The text can have:

| | For example |
|---|---|
| numbers | `12`, `-3.5`, `1e6`, `1_000`, `#FF`, `0xFF`, `0b101` |
| characters | `'A'`, `'\n'` |
| texts | `"John"`, `` `C:\new` ``, and texts between `"""` |
| sequences | `{1, {2, 3}, "four"}` |
| comments | `-- up to the end of the line` |

It cannot have names, sums or maps. [`serialize`] can keep maps. For one number that a person
typed, [`to_number`] is better: it does not accept `36P`.

## How it went

The first element of what [`get`] and [`value`] return:

| Name | Meaning |
| --- | --- |
| `GET_SUCCESS` | 0: there is a value |
| `GET_EOF` |  |
| `GET_FAIL` | 1: there is something else than a value, or sequences are more than 1024 deep in each other |
| `GET_NOTHING` |  |

## Short and long answers

What [`get`] and [`value`] have to return:

| Name | Meaning |
| --- | --- |
| `GET_SHORT_ANSWER` | `{status, value}` |
| `GET_LONG_ANSWER` | `{status, value, characters read, blanks before the value}` |

## Routines

### get

```euphoria
function get(integer file, integer offset=0, integer answer=GET_SHORT_ANSWER)
```

Reads one value from a file.

**Parameters:**

- `file`: an open file, or 0 for what the user types
- `offset`: how many bytes to skip first
- `answer`: `GET_SHORT_ANSWER`, or `GET_LONG_ANSWER` to know also how much was read

**Returns:** `{status, value}`. The value only means something if the status is `GET_SUCCESS`.

A long answer is `{status, value, characters read, blanks before the value}`.

Each call goes on where the last one stopped. Between two values there must be a space or a new
line: write one after each [`print`].

**Example:**

```euphoria
integer f = open("values.txt", "w")
print(f, {1, "two", 3.5})
puts(f, "\n")
print(f, 99)
close(f)

f = open("values.txt", "r")
? get(f)      -- {0, {1, "two", 3.5}}
? get(f)      -- {0, 99}
? get(f)      -- {-1, 0}
close(f)
```

**See also:** [`value`], [`print`], [`serialize`]

### value

```euphoria
function value(sequence st, integer start_point=1, integer answer=GET_SHORT_ANSWER)
```

Reads one value from a text.

**Parameters:**

- `st`: the text
- `start_point`: where to start in it
- `answer`: `GET_SHORT_ANSWER`, or `GET_LONG_ANSWER` to know also how much was read

**Returns:** `{status, value}`. The value only means something if the status is `GET_SUCCESS`.

A long answer is `{status, value, characters read, blanks before the value}`.

It stops after the value, and does not look at what follows. So `36P` gives 36, and `1_000`
gives 1.

**Example:**

```euphoria
? value("{0, 1, -99.9}")                  -- {0, {0, 1, -99.9}}
? value("36P")                            -- {0, 36}
? value("price")                          -- {1, 0}
? value("")                               -- {-1, 0}
? value("  12 x", 1, GET_LONG_ANSWER)     -- {0, 12, 4, 2}
```

**See also:** [`defaulted_value`], [`get`], [`to_number`]

### defaulted_value

```euphoria
function defaulted_value(object st, object def, integer start_point=1)
```

Reads one value from a text, and gives another value if that fails.

**Parameters:**

- `st`: the text. For a number, the result is `def`
- `def`: what to return if there is no value to read
- `start_point`: where to start in the text

**Returns:** The value, or `def`.

**Example:**

```euphoria
? defaulted_value("10", 0)          -- 10
? defaulted_value("abc", 39)        -- 39
? defaulted_value(12, 42)           -- 42
? defaulted_value("{1, 2}", 42)     -- {1, 2}
```

**See also:** [`value`]

[`defaulted_value`]: #defaulted_value
[`get`]: #get
[`print`]: io.md#print
[`serialize`]: serialize.md#serialize
[`to_number`]: convert.md#to_number
[`value`]: #value

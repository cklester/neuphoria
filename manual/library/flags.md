<!-- Made from include/std/flags.e by source/make_library.neu: change the comments there -->
# Flags

```euphoria
include std/flags.e
```

Its namespace is `flags`.

Names for the bits in a number. C libraries often put several yes-or-no settings into one number, such
as 1 for reading and 2 for writing, so that 3 is both. [`or_bits`] puts them together, and [`and_bits`]
looks for one of them.

## Routines

## Routines

### which_bit

```euphoria
function which_bit(object theValue)
```

Tells which bit of a number is 1, if it is only one.

**Parameters:**

- `theValue`: any object

**Returns:** The place of the bit, from 1 for the lowest to 32. Or 0 if there are none or several, or if it is not
such a number.

**Example:**

```euphoria
? which_bit(1)              -- 1
? which_bit(4)              -- 3
? which_bit(#80000000)      -- 32
? which_bit(3)              -- 0
? which_bit("one")          -- 0
```

### flags_to_string

```euphoria
function flags_to_string(object flag_bits, sequence flag_names, integer expand_flags = 0)
```

Gives the names of the flags in a number.

**Parameters:**

- `flag_bits`: the number, or a sequence of several
- `flag_names`: a sequence of `{number, name}`
- `expand_flags`: 0 to look for a name for the whole number, or 1 for a name for each of its bits

**Returns:** A sequence of names. For a sequence of numbers, a sequence with the names of each.

If there is no name at all, you get `{"?"}`. With `expand_flags`, bits without a name are left out if
others have one.

**Example:**

```euphoria
constant RIGHTS = {{0, "none"}, {1, "read"}, {2, "write"}, {4, "run"}, {6, "change"}}

? flags_to_string(6, RIGHTS)            -- {"change"}
? flags_to_string(6, RIGHTS, 1)         -- {"write", "run"}
? flags_to_string(3, RIGHTS)            -- {"?"}
? flags_to_string({0, 1}, RIGHTS)       -- {{"none"}, {"read"}}
```

[`and_bits`]: math.md#and_bits
[`or_bits`]: math.md#or_bits

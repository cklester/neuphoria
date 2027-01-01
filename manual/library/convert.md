<!-- Made from include/std/convert.e by source/make_library.neu: change the comments there -->
# From one kind of value to another

```euphoria
include std/convert.e
```

Its namespace is `convert`.

## Text and numbers

### int_to_bytes

```euphoria
function int_to_bytes(atom x, integer size = 4)
```

Splits an integer into bytes, with the lowest one first.

**Parameters:**

- `x`: the number. What is after the decimal point does not count
- `size`: how many bytes: 1, 2, 4 or 8

**Returns:** A sequence of numbers from 0 to 255. If `size` is something else, it is empty.

**Example:**

```euphoria
? int_to_bytes(999)          -- {231, 3, 0, 0}
? int_to_bytes(-999)         -- {25, 252, 255, 255}
? int_to_bytes(999, 2)       -- {231, 3}
```

**See also:** [`bytes_to_int`], [`int_to_bits`], [`poke4`]

### bytes_to_int

```euphoria
function bytes_to_int(sequence s)
```

Makes an integer from bytes, with the lowest one first.

**Parameters:**

- `s`: the bytes, four at most. It does not look at any after that

**Returns:** The number. It is never below 0, so you do not get a negative number back that you gave to
[`int_to_bytes`].

**Example:**

```euphoria
? bytes_to_int({231, 3, 0, 0})      -- 999
? bytes_to_int({37, 1})             -- 293
```

**See also:** [`int_to_bytes`], [`bits_to_int`], [`peek4u`]

### int_to_bits

```euphoria
function int_to_bits(atom x, integer nbits = 32)
```

Splits an integer into bits, with the lowest one first.

**Parameters:**

- `x`: the number
- `nbits`: how many bits

**Returns:** A sequence of ones and zeros.

**Example:**

```euphoria
? int_to_bits(177, 8)      -- {1, 0, 0, 0, 1, 1, 0, 1}
? int_to_bits(-1, 4)       -- {1, 1, 1, 1}
```

**See also:** [`bits_to_int`], [`and_bits`]

### bits_to_int

```euphoria
function bits_to_int(sequence bits)
```

Makes an integer from bits, with the lowest one first.

**Parameters:**

- `bits`: the bits. Anything but 0 counts as 1

**Returns:** The number. It is never below 0, and exact up to 53 bits.

**Example:**

```euphoria
? bits_to_int({1, 1, 1, 0, 1})      -- 23
```

**See also:** [`int_to_bits`], [`bytes_to_int`]

### atom_to_float64

```euphoria
function atom_to_float64(atom a)
```

Gives the eight bytes of a number as C keeps it in a `double`. Nothing is lost.

**Parameters:**

- `a`: the number

**Example:**

```euphoria
sequence bytes = atom_to_float64(1.5)
? bytes                       -- {0, 0, 0, 0, 0, 0, 248, 63}
? float64_to_atom(bytes)      -- 1.5
```

**See also:** [`float64_to_atom`], [`atom_to_float32`]

### atom_to_float80

```euphoria
function atom_to_float80(atom a)
```

Gives the ten bytes of a number as C keeps it in a `long double`, on processors that have one of 80
bits.

**Parameters:**

- `a`: the number

**See also:** [`float80_to_atom`], [`atom_to_float64`]

### float80_to_atom

```euphoria
function float80_to_atom(sequence bytes)
```

Makes a number from the bytes that [`atom_to_float80`] gives.

**Parameters:**

- `bytes`: the ten bytes

**See also:** [`atom_to_float80`]

### atom_to_float32

```euphoria
function atom_to_float32(atom a)
```

Gives the four bytes of a number as C keeps it in a `float`. That has only about seven digits. A
number that is too large becomes [`PINF`] or [`MINF`].

**Parameters:**

- `a`: the number

**Example:**

```euphoria
sequence bytes = atom_to_float32(3.14)
? bytes                       -- {195, 245, 72, 64}
? float32_to_atom(bytes)      -- 3.140000105
```

**See also:** [`float32_to_atom`], [`atom_to_float64`]

### float64_to_atom

```euphoria
function float64_to_atom(sequence_8 ieee64)
```

Makes a number from the eight bytes of a `double` in C.

**Parameters:**

- `ieee64`: the bytes, such as [`atom_to_float64`] gives

**See also:** [`atom_to_float64`], [`float32_to_atom`]

### float32_to_atom

```euphoria
function float32_to_atom(sequence_4 ieee32)
```

Makes a number from the four bytes of a `float` in C.

**Parameters:**

- `ieee32`: the bytes, such as [`atom_to_float32`] gives

**See also:** [`atom_to_float32`], [`float64_to_atom`]

### hex_text

```euphoria
function hex_text(sequence text)
```

Makes a number from a hexadecimal text. It stops at the first character that does not belong in one.

**Parameters:**

- `text`: the text. It can have a `-` and a `#` before it, `_` between the digits, and a point

**Example:**

```euphoria
? hex_text("FF")              -- 255
? hex_text("#DEAD_BEEF")      -- 3735928559
? hex_text("-F.8")            -- -15.5
? hex_text("FF green")        -- 255
```

**See also:** [`to_number`]

### set_decimal_mark

```euphoria
function set_decimal_mark(integer new_mark)
```

Sets the sign that [`to_number`] and [`to_integer`] take as the decimal point. The other one is then
what can be between the digits.

**Parameters:**

- `new_mark`: `'.'` or `','`. Anything else changes nothing

**Returns:** The sign that it was until now. It is `'.'` when the program starts.

**Example:**

```euphoria
set_decimal_mark(',')
? to_number("12.345,95")      -- 12345.95
set_decimal_mark('.')
```

**See also:** [`to_number`]

### to_number

```euphoria
function to_number(sequence text_in, integer return_bad_pos = 0)
```

Makes a number from a text.

**Parameters:**

- `text_in`: the text. Spaces before and after the number do not matter
- `return_bad_pos`: what to do if the text is not a number. See the table

| `return_bad_pos` | For a number | If it is not one |
| --- | --- | --- |
| 0 | The number | 0 |
| -1 | The number | `{position}`: where it went wrong |
| 1 | `{number, 0}` | `{number up to there, position}` |

With -1, [`atom`] tells you whether it worked.

The text can have:

- a `+` or `-`, before or after the number
- `,` or `_` between the digits. They do not count
- an exponent, as in `"2.5e-3"`
- `#` before a hexadecimal number, `@` before an octal one, or `!` before a binary one
- one sign of a currency: `$`, `£`, `¤`, `¥` or `€`
- a `%` after it, which divides by 100. Each further `%` divides by 10

**Example:**

```euphoria
? to_number("12.34")             -- 12.34
? to_number("-1,234.5")          -- -1234.5
? to_number("#FF")               -- 255
? to_number("25%")               -- 0.25
? to_number("12 apples")         -- 0
? to_number("12 apples", -1)     -- {4}
? to_number("12 apples", 1)      -- {12, 4}
```

**See also:** [`to_integer`], [`to_string`], [`set_decimal_mark`], [`value`]

### to_integer

```euphoria
function to_integer(object data_in, integer def_value = 0)
```

Makes an integer from a number or a text. It rounds down.

**Parameters:**

- `data_in`: the number or the text. A text can be all that [`to_number`] takes
- `def_value`: what you get if that is not possible

**Example:**

```euphoria
? to_integer(12.9)          -- 12
? to_integer("12.9")        -- 12
? to_integer(-12.5)         -- -13
? to_integer("a12")         -- 0
? to_integer("a12", -1)     -- -1
```

**See also:** [`to_number`], [`floor`], [`trunc`]

### to_string

```euphoria
function to_string(object data_in, integer string_quote = 0, integer embed_string_quote = '"')
```

Makes a text from any value.

**Parameters:**

- `data_in`: the value
- `string_quote`: a quotation mark to put around it if it is a text, or 0 for none
- `embed_string_quote`: the same for texts inside a sequence

With quotation marks, a `\` comes before each `\` and before each such mark in the text.

A number gets 15 digits after the decimal point at most. A sequence of whole numbers that could all
be characters counts as a text, so you get `{65, 66}` back as `"AB"`. To write a value as it is,
use [`sprint`].

**Example:**

```euphoria
? to_string(12.5)                         -- "12.5"
? to_string("abc")                        -- "abc"
? to_string("abc", '"')                   -- `"abc"`
? to_string({12, "abc", {4.5, -99}})      -- `{12, "abc", {4.5, -99}}`
```

**See also:** [`to_number`], [`sprintf`], [`sprint`]

[`MINF`]: mathcons.md#constants
[`PINF`]: mathcons.md#constants
[`and_bits`]: math.md#and_bits
[`atom_to_float32`]: #atom_to_float32
[`atom_to_float64`]: #atom_to_float64
[`atom_to_float80`]: #atom_to_float80
[`atom`]: types.md#atom
[`bits_to_int`]: #bits_to_int
[`bytes_to_int`]: #bytes_to_int
[`float32_to_atom`]: #float32_to_atom
[`float64_to_atom`]: #float64_to_atom
[`float80_to_atom`]: #float80_to_atom
[`floor`]: math.md#floor
[`int_to_bits`]: #int_to_bits
[`int_to_bytes`]: #int_to_bytes
[`peek4u`]: machine.md#peek4u
[`poke4`]: machine.md#poke4
[`set_decimal_mark`]: #set_decimal_mark
[`sprint`]: text.md#sprint
[`sprintf`]: text.md#sprintf
[`to_integer`]: #to_integer
[`to_number`]: #to_number
[`to_string`]: #to_string
[`trunc`]: math.md#trunc
[`value`]: get.md#value

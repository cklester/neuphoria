<!-- Made from include/std/scinot.e by source/make_library.neu: change the comments there -->
# Numbers in scientific notation

```euphoria
include std/scinot.e
```

Turns a text such as `"6.02e23"` into a number. [`to_number`] does that too, and is easier. This file is
for the bytes of numbers with 80 bits, which some C libraries and files have, with all their digits.

An atom has 64 bits, which is 15 to 17 digits. A number with 80 bits has 18 to 21.

- [The kinds of numbers](#the-kinds-of-numbers)
- [Routines](#routines): [`bits_to_bytes`](#bits_to_bytes), [`bytes_to_bits`](#bytes_to_bits), [`scientific_to_float`](#scientific_to_float), [`scientific_to_atom`](#scientific_to_atom)

## The kinds of numbers

| Name | Meaning |
| --- | --- |
| `NATIVE` | `EXTENDED`, or `DOUBLE` in a Neuphoria of 32 bits |
| `DOUBLE` | 64 bits, as an atom |
| `EXTENDED` | 80 bits |

## Routines

### bits_to_bytes

```euphoria
function bits_to_bytes(sequence bits)
```

Puts bits together to bytes.

**Parameters:**

- `bits`: a sequence of zeros and ones, the lowest bit first. If the last byte is not full, it gets
  zeros.

**Returns:** A sequence of numbers from 0 to 255.

**Example:**

```euphoria
? bits_to_bytes({1, 0, 0, 0, 0, 0, 0, 0, 1})      -- {1, 1}
```

**See also:** [`bytes_to_bits`], [`bits_to_int`]

### bytes_to_bits

```euphoria
function bytes_to_bits(sequence bytes)
```

Takes bytes apart into bits.

**Parameters:**

- `bytes`: a sequence of numbers from 0 to 255

**Returns:** A sequence of zeros and ones, 8 for each byte, the lowest first.

**Example:**

```euphoria
? bytes_to_bits({5})      -- {1, 0, 1, 0, 0, 0, 0, 0}
```

**See also:** [`bits_to_bytes`], [`int_to_bits`]

### scientific_to_float

```euphoria
function scientific_to_float(sequence s, floating_point fp = NATIVE)
```

Gives the bytes of a number, as C has them in memory.

**Parameters:**

- `s`: the text, such as `"-1.23e4"`
- `fp`: `DOUBLE` for 64 bits, `EXTENDED` for 80. `NATIVE` is `EXTENDED`, or `DOUBLE` in a Neuphoria of
  32 bits.

**Returns:** A sequence of 8 or 10 bytes.

**Errors:** It is an error if the text is not a number. Spaces are not allowed.

**Example:**

```euphoria
? scientific_to_float("1.5", DOUBLE)      -- {0, 0, 0, 0, 0, 0, 248, 63}
```

**See also:** [`float64_to_atom`], [`float80_to_atom`]

### scientific_to_atom

```euphoria
function scientific_to_atom(sequence s, floating_point fp = NATIVE)
```

Gives the number in a text.

**Parameters:**

- `s`: the text, such as `"-1.23e4"`
- `fp`: makes no difference

**Returns:** An atom, the one nearest to the number in the text.

**Errors:** It is an error if the text is not a number. Spaces are not allowed.

**Example:**

```euphoria
? scientific_to_atom("-1.23e4")      -- -12300
```

**See also:** [`to_number`]

[`bits_to_bytes`]: #bits_to_bytes
[`bits_to_int`]: convert.md#bits_to_int
[`bytes_to_bits`]: #bytes_to_bits
[`float64_to_atom`]: convert.md#float64_to_atom
[`float80_to_atom`]: convert.md#float80_to_atom
[`int_to_bits`]: convert.md#int_to_bits
[`to_number`]: convert.md#to_number

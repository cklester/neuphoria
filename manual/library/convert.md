<!-- Made from include/std/convert.e by source/make_library.neu: change the comments there -->
# From one kind of value to another

```euphoria
include std/convert.e
```

Its namespace is `convert`.

## Routines

### int_to_bytes

```euphoria
function int_to_bytes(atom x, integer size = 4)
```

Converts an atom that represents an integer to a sequence of 4 bytes.

**Parameters:**

- `x`: an atom, the value to convert.

**Returns:** A sequence, of 4 bytes, lowest significant byte first.

If the atom does not fit into a 32-bit integer, things may still work right:

- If there is a fractional part, the first element in the returned value
  will carry it. If you poke the sequence to RAM, that fraction will be discarded anyway.
- If `x` is simply too big, the first three bytes will still be correct, and the 4th
  element will be  `floor(x/power(2,24))`. If this is not a byte sized integer, some
  truncation may occur, but usually no error.

The integer can be negative. Negative byte-values will be returned, but
after poking them into memory you will have the correct (two's complement)
representation for the 386+.

**Example 1:**

```euphoria
include std/convert.e
sequence s = int_to_bytes(999)
?s
```

Result:
{231, 3, 0, 0}

**Example 2:**

```euphoria
include std/convert.e
sequence s = int_to_bytes(-999)
?s
```

Result:
{-231, -4, -1, -1}

**See also:** [`bytes_to_int`], [`int_to_bits`], [`atom_to_float64`], [`poke4`]

### bytes_to_int

```euphoria
function bytes_to_int(sequence s)
```

Converts a sequence of at most 4 bytes into an atom.

**Parameters:**

- `s`: the sequence to convert

**Returns:** An atom, the value of the concatenated bytes of `s`.

This performs the reverse operation from [`int_to_bytes`]

An atom is being returned, because the converted value may be bigger
than what can fit in a Neuphoria integer.

**Example:**

```euphoria
atom int32

int32 = bytes_to_int({37,1,0,0})
-- int32 is 37 + 256*1 = 293
```

**See also:** [`bits_to_int`], [`float64_to_atom`], [`int_to_bytes`], [`peek`],
[`peek4s`], [`peek4u`], [`poke4`]

### int_to_bits

```euphoria
function int_to_bits(atom x, integer nbits = 32)
```

Extracts the lower bits from an integer.

**Parameters:**

- `x`: the atom to convert
- `nbits`: the number of bits requested. The default is 32.

**Returns:** A sequence, of length `nbits`, made of 1's and 0's.

`x` should have no fractional part. If it does, then the first "bit"
will be an atom between 0 and 2.

The bits are returned lowest first.

For negative numbers the two's complement bit pattern is returned.

You can use operators like subscripting/slicing/and/or/xor/not on entire sequences
to manipulate sequences of bits. Shifting of bits and rotating of bits are
easy to perform.

**Example:**

```euphoria
include std/convert.e
sequence s = int_to_bits(177, 8)
-- s is {1,0,0,0,1,1,0,1} -- "reverse" order
```

**See also:** [`bits_to_int`], [`int_to_bytes`], [Relational operators](../language/expressions.md),
[operations on sequences](../language/expressions.md#operators-on-sequences)

### bits_to_int

```euphoria
function bits_to_int(sequence bits)
```

Converts a sequence of bits to an atom that has no fractional part.

**Parameters:**

- `bits`: the sequence to convert.

**Returns:** A positive atom, whose machine representation was given by `bits`.

An element in `bits` can be any atom. If nonzero, it counts for 1, else
for 0.

The first elements in `bits` represent the bits with the least weight in
the returned value. Only the 52 last bits will matter, as the PC hardware
cannot hold an integer with more digits than this.

If you print s the bits will appear in "reverse" order, but it is
convenient to have increasing subscripts access bits of increasing
significance.

**Example:**

```euphoria
a = bits_to_int({1,1,1,0,1})
-- a is 23 (binary 10111)
```

**See also:** [`bytes_to_int`], [`int_to_bits`], [operations on sequences](../language/expressions.md#operators-on-sequences)

### atom_to_float64

```euphoria
function atom_to_float64(atom a)
```

Converts an atom to a sequence of 8 bytes in IEEE 64-bit format.

**Parameters:**

- `a`: the atom to convert:

**Returns:** A sequence, of 8 bytes, which can be poked in memory to represent `a`.

All Neuphoria atoms have values which can be represented as 64-bit IEEE
floating-point numbers, so you can convert any atom to 64-bit format
without losing any precision.

Integer values will also be converted to 64-bit floating-point format.

**Example:**

```euphoria
include std/convert.e
sequence bytes = atom_to_float64( 3.14159265359 )
? bytes
atom pi = float64_to_atom( bytes )
? pi

Result:

{234,46,68,84,251,33,9,64}
3.141592654
```

**See also:** [`float64_to_atom`], [`int_to_bytes`], [`atom_to_float32`]

### atom_to_float80

```euphoria
function atom_to_float80(atom a)
```

### float80_to_atom

```euphoria
function float80_to_atom(sequence bytes)
```

### atom_to_float32

```euphoria
function atom_to_float32(atom a)
```

Converts an atom to a sequence of 4 bytes in IEEE 32-bit format.

**Parameters:**

- `a`: the atom to convert:

**Returns:** A sequence, of 4 bytes, which can be poked in memory to represent `a`.

Neuphoria atoms can have values which are 64-bit IEEE floating-point
numbers, so you may lose precision when you convert to 32-bits
(16 significant digits versus 7). The range of exponents is much larger
in 64-bit format (10 to the 308, versus 10 to the 38), so some atoms may
be too large or too small to represent in 32-bit format. In this case you
will get one of the special 32-bit values: `inf` or `-inf` (infinity or
-infinity). To avoid this, you can use [`atom_to_float64`].

Integer values will also be converted to 32-bit floating-point format.

On modern computers, computations on 64 bit floats are no slower than
on 32 bit floats. Internally, the PC stores them in 80 bit registers
anyway. Neuphoria does not support these so called long doubles. Not all C compilers do.

**Example:**

```euphoria
include std/convert.e
sequence bytes = atom_to_float32( 3.14159265359 )
? bytes
atom pi = float32_to_atom( bytes )
? pi

Result:

{219,15,73,64}
3.141592741
```

**See also:** [`float32_to_atom`], [`int_to_bytes`], [`atom_to_float64`]

### float64_to_atom

```euphoria
function float64_to_atom(sequence_8 ieee64)
```

Converts a sequence of 8 bytes in IEEE 64-bit format to an atom.

**Parameters:**

- `ieee64`: the sequence to convert.

**Returns:** An atom, the same value as the FPU would see by peeking
`ieee64` from RAM.

Any 64-bit IEEE floating-point number can be converted to an atom.

**Example:** See [`atom_to_float64`] for example.

**See also:** [`float32_to_atom`], [`bytes_to_int`], [`atom_to_float64`]

### float32_to_atom

```euphoria
function float32_to_atom(sequence_4 ieee32)
```

Converts a sequence of 4 bytes in IEEE 32-bit format to an atom.

**Parameters:**

- `ieee32`: the sequence to convert.

**Returns:** An atom, the same value as the FPU would see by peeking
`ieee64` from RAM.

Any 32-bit IEEE floating-point number can be converted to an atom.

**Example:** See [`atom_to_float32`] for example

**See also:** [`float64_to_atom`], [`bytes_to_int`], [`atom_to_float32`]

### hex_text

```euphoria
function hex_text(sequence text)
```

Converts a text representation of a hexadecimal number to an atom.

**Parameters:**

- `text`: the text to convert.

**Returns:** An atom, the numeric equivalent to `text`

- The text can optionally begin with `'#'` which is ignored.
- The text can have any number of underscores, all of which are ignored.
- The text can have one leading `'-'`, indicating a negative number.
- The text can have any number of underscores, all of which are ignored.
- Any other characters in the text stops the parsing and returns the value thus far.

**Example:**

```euphoria
include std/convert.e
include std/console.e
atom h1 = hex_text("-#3_4FA.00E_1BD")
?h1
display("h1 is:[]",h1)
atom h2 = hex_text("DEAD_BEEF")
?h2
display("h2 is:[]",h2)

Results:

-13562.00344
H1 is:-13562.0034444928
3735928559
H2 is:3735928559
```

**See also:** [`value`]

### set_decimal_mark

```euphoria
function set_decimal_mark(integer new_mark)
```

Gets, and possibly sets, the decimal mark that [`to_number`] uses.

**Parameters:**

- `new_mark`: An integer: Either a comma (,), a period (.) or any other integer.

**Returns:** An integer, The current value, before `new_mark` changes it.

- When `new_mark` is a *period* it will cause `to_number` to interpret a dot `(.)`
  as the decimal point symbol. The pre-changed value is returned.
- When `new_mark` is a *comma* it will cause `to_number` to interpret a comma `(,)`
  as the decimal point symbol. The pre-changed value is returned.
- Any other value does not change the current setting. Instead it just returns the current value.
- The initial value of the decimal marker is a period.

**Example:**

```euphoria
include std/convert.e
atom n1 = to_number("12,345.95")
? n1
set_decimal_mark(',')
atom n2 = to_number("12.345,95")
? n2

Result:

12345.95
12345.95
```

### to_number

```euphoria
function to_number(sequence text_in, integer return_bad_pos = 0)
```

Converts the text into a number.

**Parameters:**

- `text_in`: A string containing the text representation of a number.
- `return_bad_pos`: An integer.
  - If 0 (the default) then this will return
    a number based on the supplied text and it will **not** return
    any position in `text_in` that caused an incomplete conversion.
  - If `return_bad_pos` is -1 then if the conversion of `text_in` was
    complete the resulting number is returned otherwise a single-element
    sequence containing the position within `text_in` where the conversion
    stopped.
  - If not 0 then this returns both the converted value up to the point of failure (if any) and the
    position in `text_in` that caused the failure. If that position is 0 then
    there was no failure.

**Returns:**

- an atom, If `return_bad_pos` is zero, the number represented by `text_in`.
  If `text_in` contains invalid characters, zero is returned.
- a sequence, If `return_bad_pos` is non-zero. If `return_bad_pos` is -1
  it returns a 1-element sequence containing the spot inside `text_in` where
  conversion stopped. Otherwise it returns a 2-element sequence
  containing the number represented by `text_in` and either 0 or the position in
  `text_in` where conversion stopped.

1. You can supply **Hexadecimal** values if the value is preceded by
   a '#' character, **Octal** values if the value is preceded by a '@' character,
   and **Binary** values if the value is preceded by a '!' character. With
   hexadecimal values, the case of the digits 'A' - 'F' is not important. Also,
   any decimal marker embedded in the number is used with the correct base.
2. Any underscore characters or thousands separators, that are embedded in the text
   number are ignored. These can be used to help visual clarity for long numbers. The thousands
   separator is a ',' when the decimal mark is '.' (the default), or '.' if the
   decimal mark is ','. You inspect and set it using [`set_decimal_mark`].
3. You can supply a single leading or trailing sign. Either a minus (-) or plus (+).
4. You can supply one or more trailing adjacent percentage signs. The first one
   causes the resulting value to be divided by 100, and each subsequent one divides
   the result by a further 10. Thus `3845%` gives a value of `(3845 / 100) ==> 38.45`,
   and `3845%%` gives a value of `(3845 / 1000) ==> 3.845`.
5. You can have single currency symbol before the first digit or after the last
   digit. A currency symbol is any character of the string: "$£¤¥".
6. A number with nothing but a sign, digits and a decimal mark can have an exponent,
   such as `"6.02e23"` or `"1E-9"`.
7. You can have any number of whitespace characters before the first digit and
   after the last digit.
8. The currency, sign and base symbols can appear in any order. Thus `"$ -21.10"` is
   the same as `" -$21.10 "`, which is also the same as `"21.10$-"`, and so on.
9. This function can optionally return information about invalid numbers. If `return_bad_pos`
   is not zero, a two-element sequence is returned. The first element is the converted
   number value , and the second is the position in the text where conversion stopped.
   If no errors were found then the second element is zero.
10. When converting floating point text numbers to atoms, you need to be aware that
    many numbers cannot be accurately converted to the exact value expected due to the
    limitations of the 64-bit IEEEE Floating point format.

**Example:**

```euphoria
include std/convert.e
object val
val = to_number("12.34")      ---> 12.34 -- No errors and no error return needed.
val = to_number("12.34", 1)   ---> {12.34, 0} -- No errors.
val = to_number("12.34", -1)  ---> 12.34 -- No errors.
val = to_number("12.34a", 1)  ---> {12.34, 6} -- Error at position 6
val = to_number("12.34a", -1) ---> {6} -- Error at position 6
val = to_number("12.34a")     ---> 0 because its not a valid number

val = to_number("2.5e-3")       --> 0.0025

val = to_number("#f80c")        --> 63500
val = to_number("#f80c.7aa")    --> 63500.47900390625
val = to_number("@1703")        --> 963
val = to_number("!101101")      --> 45
val = to_number("12_583_891")   --> 12583891
val = to_number("12_583_891%")  --> 125838.91
val = to_number("12,583,891%%") --> 12583.891
```

### to_integer

```euphoria
function to_integer(object data_in, integer def_value = 0)
```

Converts an object into a integer.

**Parameters:**

- `data_in`: Any Neuphoria object.
- `def_value`: An integer. This is returned if `data_in` cannot be converted
  into an integer. If omitted, zero is returned.

**Returns:** An integer, either the integer rendition of `data_in` or `def_value` if it has
no integer value.

The returned value is guaranteed to be a valid Neuphoria integer.

**Example:**

```euphoria
include std/convert.e
? to_integer(12)            --> 12
? to_integer(12.4)          --> 12
? to_integer("12")          --> 12
? to_integer("12.9")        --> 12

? to_integer("a12")         --> 0 (not a valid number)
? to_integer("a12",-1)      --> -1 (not a valid number)
? to_integer({"12"})        --> 0 (sub-sequence found)
? to_integer(#3FFFFFFF)     --> 1073741823
? to_integer(#3FFFFFFF + 1) --> 0 (too big for a Euphoria integer)
```

### to_string

```euphoria
function to_string(object data_in, integer string_quote = 0, integer embed_string_quote = '"')
```

Converts an object into a text string.

**Parameters:**

- `data_in`: Any Neuphoria object.
- `string_quote`: An integer. If not zero (the default) this will be used to
  enclose `data_in`, if it is already a string.
- `embed_string_quote`: An integer. This will be used to
  enclose any strings embedded inside `data_in`. The default is '"'

**Returns:** A sequence. This is the string repesentation of `data_in`.

- The returned value is guaranteed to be a displayable text string.
- `string_quote` is only used if `data_in` is already a string. In this case,
  all occurances of `string_quote` already in `data_in` are prefixed with
  the `\` escape character, as are any preexisting escape characters. Then
  `string_quote` is added to both ends of `data_in`, resulting in a quoted
  string.
- `embed_string_quote` is only used if `data_in` is a sequence that contains
  strings. In this case, it is used as the enclosing quote for embedded strings.

**Example:**

```euphoria
include std/convert.e
include std/console.e
display(to_string(12))           --> 12
display(to_string("abc"))        --> abc
display(to_string("abc",'"'))    --> "abc"
display(to_string(`abc\"`,'"'))  --> "abc\\\""
display(to_string({12,"abc",{4.5, -99}}))    --> {12, "abc", {4.5, -99}}
display(to_string({12,"abc",{4.5, -99}},,0)) --> {12, abc, {4.5, -99}}
```

[`atom_to_float32`]: #atom_to_float32
[`atom_to_float64`]: #atom_to_float64
[`bits_to_int`]: #bits_to_int
[`bytes_to_int`]: #bytes_to_int
[`float32_to_atom`]: #float32_to_atom
[`float64_to_atom`]: #float64_to_atom
[`int_to_bits`]: #int_to_bits
[`int_to_bytes`]: #int_to_bytes
[`peek4s`]: machine.md#peek4s
[`peek4u`]: machine.md#peek4u
[`peek`]: machine.md#peek
[`poke4`]: machine.md#poke4
[`set_decimal_mark`]: #set_decimal_mark
[`to_number`]: #to_number
[`value`]: get.md#value

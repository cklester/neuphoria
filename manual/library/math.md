<!-- Made from include/std/math.e by source/make_library.neu: change the comments there -->
# Math

```euphoria
include std/math.e
```

Its namespace is `math`.

With it you also have [`std/rand.e`], [`std/mathcons.e`].

- [Sign and size](#sign-and-size): [`abs`](#abs), [`sign`](#sign), [`larger_of`](#larger_of), [`smaller_of`](#smaller_of), [`max`](#max), [`min`](#min), [`ensure_in_range`](#ensure_in_range), [`ensure_in_list`](#ensure_in_list)
- [Rounding and dividing](#rounding-and-dividing): [`remainder`](#remainder), [`mod`](#mod), [`trunc`](#trunc), [`frac`](#frac), [`intdiv`](#intdiv), [`floor`](#floor), [`ceil`](#ceil), [`round`](#round)
- [Angles](#angles): [`arctan`](#arctan), [`tan`](#tan), [`cos`](#cos), [`sin`](#sin), [`arccos`](#arccos), [`arcsin`](#arcsin), [`atan2`](#atan2), [`rad2deg`](#rad2deg), [`deg2rad`](#deg2rad)
- [Powers and logarithms](#powers-and-logarithms): [`log`](#log), [`log10`](#log10), [`exp`](#exp), [`power`](#power), [`sqrt`](#sqrt), [`fib`](#fib)
- [Hyperbolic functions](#hyperbolic-functions): [`cosh`](#cosh), [`sinh`](#sinh), [`tanh`](#tanh), [`arcsinh`](#arcsinh), [`arccosh`](#arccosh), [`arctanh`](#arctanh)
- [Adding up](#adding-up): [`sum`](#sum), [`product`](#product), [`or_all`](#or_all)
- [Bits](#bits): [`and_bits`](#and_bits), [`xor_bits`](#xor_bits), [`or_bits`](#or_bits), [`not_bits`](#not_bits), [`shift_bits`](#shift_bits), [`rotate_bits`](#rotate_bits)
- [More functions](#more-functions): [`gcd`](#gcd), [`approx`](#approx), [`powof2`](#powof2), [`is_even`](#is_even), [`is_even_obj`](#is_even_obj)

## Sign and size

### abs

```euphoria
function abs(object a)
```

Gives a number without its sign.

**Parameters:**

- `a`: a number, or a sequence of numbers

**Example:**

```euphoria
? abs(-12.5)              -- 12.5
? abs({10, -12, {-3}})    -- {10, 12, {3}}
```

**See also:** [`sign`]

### sign

```euphoria
function sign(object a)
```

Says whether a number is above or below 0.

**Parameters:**

- `a`: a number, or a sequence of numbers

**Returns:** 1, 0 or -1, for each number.

**Example:**

```euphoria
? sign(5)               -- 1
? sign({-3, 0, 2.5})    -- {-1, 0, 1}
```

**See also:** [`abs`], [`compare`]

### larger_of

```euphoria
function larger_of(object objA, object objB)
```

Gives the larger of two values. It compares them as [`compare`] does, so they can also be texts.

**Parameters:**

- `objA`, `objB`: the two values

**Example:**

```euphoria
? larger_of(10, 15.4)          -- 15.4
? larger_of("cat", "dog")      -- "dog"
```

**See also:** [`smaller_of`], [`max`]

### smaller_of

```euphoria
function smaller_of(object objA, object objB)
```

Gives the smaller of two values. It compares them as [`compare`] does, so they can also be texts.

**Parameters:**

- `objA`, `objB`: the two values

**Example:**

```euphoria
? smaller_of(10, 15.4)          -- 10
? smaller_of("cat", "dog")      -- "cat"
```

**See also:** [`larger_of`], [`min`]

### max

```euphoria
function max(object a)
```

Gives the largest number in a sequence, at any depth.

**Parameters:**

- `a`: the sequence. If it is empty, the result is [`MINF`]

**Example:**

```euphoria
? max({10, {15.4, 2}, 3})      -- 15.4
```

**See also:** [`min`], [`larger_of`]

### min

```euphoria
function min(object a)
```

Gives the smallest number in a sequence, at any depth.

**Parameters:**

- `a`: the sequence. If it is empty, the result is [`PINF`]

**Example:**

```euphoria
? min({10, {15.4, 2}, 3})      -- 2
```

**See also:** [`max`], [`smaller_of`]

### ensure_in_range

```euphoria
function ensure_in_range(object item, sequence range_limits)
```

Keeps a value between two limits.

**Parameters:**

- `item`: the value
- `range_limits`: `{lowest, highest}`

**Returns:** The value, or the limit that it is past.

**Example:**

```euphoria
? ensure_in_range(50, {1, 100})       -- 50
? ensure_in_range(250, {1, 100})      -- 100
? ensure_in_range(-3, {1, 100})       -- 1
```

**See also:** [`ensure_in_list`]

### ensure_in_list

```euphoria
function ensure_in_list(object item, sequence list, integer default=1)
```

Keeps a value to those in a list.

**Parameters:**

- `item`: the value
- `list`: what it can be
- `default`: the position in the list of what you get if it is not there

**Example:**

```euphoria
? ensure_in_list("red", {"blue", "red"})            -- "red"
? ensure_in_list("pink", {"blue", "red"})           -- "blue"
? ensure_in_list("pink", {"blue", "red"}, 2)        -- "red"
```

**See also:** [`ensure_in_range`]

## Rounding and dividing

### remainder

```euphoria
function remainder(object dividend, object divisor)
```

Gives what is left after a division. `a % b` is a shorter way to write it.

**Parameters:**

- `dividend`: the number that is divided, or a sequence of numbers
- `divisor`: what it is divided by, or a sequence of numbers

**Returns:** What is left. It has the sign of `dividend`. With [`mod`] it has the sign of `divisor`. They are
the same if both numbers have the same sign.

**Errors:** The program stops if `divisor` is 0.

**Example:**

```euphoria
? remainder(9, 4)               -- 1
? 9 % 4                         -- 1
? remainder(-7, 3)              -- -1
? mod(-7, 3)                    -- 2
? remainder(5.5, 2)             -- 1.5
? remainder({17, 12}, 16)       -- {1, 12}
```

**See also:** [`mod`], [`floor`]

### mod

```euphoria
function mod(object x, object y)
```

Gives what is left after a division, so that it is never below 0 if `y` is above 0. You can use it
to go around: after the last hour of the day comes the first.

**Parameters:**

- `x`: the number that is divided, or a sequence of numbers
- `y`: what it is divided by, or a sequence of numbers

**Returns:** What is left. It has the sign of `y`.

**Errors:** The program stops if `y` is 0.

**Example:**

```euphoria
? mod(9, 4)            -- 1
? mod(-7, 3)           -- 2
? mod(22 + 5, 24)      -- 3
? mod(2 - 5, 24)       -- 21
```

**See also:** [`remainder`]

### trunc

```euphoria
function trunc(object x)
```

Leaves out what is after the decimal point.

**Parameters:**

- `x`: a number, or a sequence of numbers

**Example:**

```euphoria
? trunc(9.4)              -- 9
? trunc({-3.5, 5.5})      -- {-3, 5}
```

**See also:** [`floor`], [`round`], [`frac`]

### frac

```euphoria
function frac(object x)
```

Gives only what is after the decimal point.

**Parameters:**

- `x`: a number, or a sequence of numbers

**Example:**

```euphoria
? frac(9.4)              -- 0.4
? frac({-3.5, 7})        -- {-0.5, 0}
```

**See also:** [`trunc`]

### intdiv

```euphoria
function intdiv(object a, object b)
```

Says how many times you need `b` to hold `a`: a division, rounded up. For one that is rounded
down, use `floor(a / b)`.

**Parameters:**

- `a`: a number, or a sequence of numbers
- `b`: a number, or a sequence of numbers. Its sign does not count

**Returns:** The number, with the sign of `a`.

**Errors:** The program stops if `b` is 0.

**Example:**

```euphoria
-- how many envelopes for 101 cards, if 5 go in one?
? intdiv(101, 5)      -- 21
```

**See also:** [`ceil`], [`floor`]

### floor

```euphoria
function floor(object value)
```

Rounds down to a whole number.

**Parameters:**

- `value`: a number, or a sequence of numbers

**Example:**

```euphoria
? floor({0.5, 9.99, 100})      -- {0, 9, 100}
? floor(-1.6)                  -- -2
```

**See also:** [`ceil`], [`round`], [`trunc`]

### ceil

```euphoria
function ceil(object a)
```

Rounds up to a whole number.

**Parameters:**

- `a`: a number, or a sequence of numbers

**Example:**

```euphoria
? ceil({0.5, 9.01, 100})      -- {1, 10, 100}
? ceil(-1.6)                  -- -1
```

**See also:** [`floor`], [`round`]

### round

```euphoria
function round(object a, object precision=1)
```

Rounds to the nearest whole number, or to the nearest tenth, hundredth and so on.

**Parameters:**

- `a`: a number, or a sequence of numbers
- `precision`: 10 for one digit after the decimal point, 100 for two, and so on. With 1/10 it
  rounds to tens

**Example:**

```euphoria
? round(5.5)                     -- 6
? round(12.2512, 100)            -- 12.25
? round({4.12, -5.87}, 10)       -- {4.1, -5.9}
? round(1234, 1 / 100)           -- 1200
```

**See also:** [`floor`], [`ceil`], [`trunc`]

## Angles

All of these use radians: half a circle is [`PI`]. To write an angle in degrees, use
[`deg2rad`].

### arctan

```euphoria
function arctan(object tangent)
```

Gives the angle that has this tangent, between `-PI / 2` and `PI / 2`.

**Parameters:**

- `tangent`: a number, or a sequence of numbers

**Example:**

```euphoria
? arctan(1)               -- 0.785398
? rad2deg(arctan(1))      -- 45
```

**See also:** [`atan2`], [`tan`], [`arcsin`], [`arccos`]

### tan

```euphoria
function tan(object angle)
```

Gives the tangent of an angle.

**Parameters:**

- `angle`: an angle in radians, or a sequence of them

**Example:**

```euphoria
? tan(1)                 -- 1.557408
? tan(deg2rad(45))       -- 1
```

**See also:** [`arctan`], [`sin`], [`cos`]

### cos

```euphoria
function cos(object angle)
```

Gives the cosine of an angle.

**Parameters:**

- `angle`: an angle in radians, or a sequence of them

**Example:**

```euphoria
? cos({0, PI})           -- {1, -1}
? cos(deg2rad(60))       -- 0.5
```

**See also:** [`arccos`], [`sin`], [`tan`]

### sin

```euphoria
function sin(object angle)
```

Gives the sine of an angle.

**Parameters:**

- `angle`: an angle in radians, or a sequence of them

**Example:**

```euphoria
? sin({0, PI / 2})       -- {0, 1}
? sin(deg2rad(30))       -- 0.5
```

**See also:** [`arcsin`], [`cos`], [`tan`]

### arccos

```euphoria
function arccos(trig_range x)
```

Gives the angle that has this cosine, between 0 and `PI`.

**Parameters:**

- `x`: a number from -1 to 1, or a sequence of them

**Errors:** The program stops for another number.

**Example:**

```euphoria
? arccos({-1, 0, 1})      -- {3.141593, 1.570796, 0}
```

**See also:** [`cos`], [`arcsin`], [`arctan`]

### arcsin

```euphoria
function arcsin(trig_range x)
```

Gives the angle that has this sine, between `-PI / 2` and `PI / 2`.

**Parameters:**

- `x`: a number from -1 to 1, or a sequence of them

**Errors:** The program stops for another number.

**Example:**

```euphoria
? arcsin({-1, 0, 1})      -- {-1.570796, 0, 1.570796}
```

**See also:** [`sin`], [`arccos`], [`arctan`]

### atan2

```euphoria
function atan2(atom y, atom x)
```

Gives the direction from the point `{0, 0}` to another point, as an angle from `-PI` to `PI`.

**Parameters:**

- `y`, `x`: the point. Note that `y` comes first

**Example:**

```euphoria
? rad2deg(atan2(1, 1))        -- 45
? rad2deg(atan2(1, 0))        -- 90
? rad2deg(atan2(0, -1))       -- 180
? rad2deg(atan2(-1, -1))      -- -135
```

**See also:** [`arctan`]

### rad2deg

```euphoria
function rad2deg(object x)
```

Changes radians into degrees.

**Parameters:**

- `x`: an angle, or a sequence of them

**Example:**

```euphoria
? rad2deg(PI)      -- 180
```

**See also:** [`deg2rad`]

### deg2rad

```euphoria
function deg2rad(object x)
```

Changes degrees into radians.

**Parameters:**

- `x`: an angle, or a sequence of them

**Example:**

```euphoria
? deg2rad(180)      -- 3.141593
```

**See also:** [`rad2deg`]

## Powers and logarithms

### log

```euphoria
function log(object value)
```

Gives the natural logarithm: the power to which [`E`] must be raised to get this number.

**Parameters:**

- `value`: a number above 0, or a sequence of them

**Errors:** The program stops for a number that is not above 0.

**Example:**

```euphoria
? log(100)               -- 4.60517
? log(8) / log(2)        -- 3
```

**See also:** [`log10`], [`exp`]

### log10

```euphoria
function log10(object x1)
```

Gives the logarithm with base 10: the power to which 10 must be raised to get this number.

**Parameters:**

- `x1`: a number above 0, or a sequence of them

**Errors:** The program stops for a number that is not above 0.

**Example:**

```euphoria
? log10(1000)      -- 3
? log10(12)        -- 1.0791812
```

**See also:** [`log`]

### exp

```euphoria
function exp(object x)
```

Raises [`E`] to a power.

**Parameters:**

- `x`: the power, or a sequence of them. From 710 on, the result is too large for a number

**Example:**

```euphoria
? exp(1)           -- 2.718282
? exp({0, 2})      -- {1, 7.389056}
```

**See also:** [`log`], [`power`]

### power

```euphoria
function power(object base, object exponent)
```

Raises a number to a power.

**Parameters:**

- `base`: a number, or a sequence of numbers
- `exponent`: the power, or a sequence of powers

**Errors:** The program stops if `base` is 0 and `exponent` is 0 or less, or if `base` is below 0 and
`exponent` is not a whole number.

**Example:**

```euphoria
? power(5, 2)                -- 25
? power(9, 0.5)              -- 3
? power(2, {1, 2, 3, 4})     -- {2, 4, 8, 16}
? power({1, 2, 3}, 2)        -- {1, 4, 9}
```

**See also:** [`sqrt`], [`exp`], [`log`]

### sqrt

```euphoria
function sqrt(object value)
```

Gives the square root of a number.

**Parameters:**

- `value`: a number, or a sequence of numbers

**Errors:** The program stops for a number below 0.

**Example:**

```euphoria
? sqrt(16)           -- 4
? sqrt({2, 9})       -- {1.414214, 3}
```

**See also:** [`power`]

### fib

```euphoria
function fib(integer i)
```

Gives a number from the row of Fibonacci: 1, 1, 2, 3, 5, 8, in which each is the sum of the two
before it.

**Parameters:**

- `i`: which one. Up to 78 the result is exact

**Example:**

```euphoria
? fib(6)      -- 8
```

## Hyperbolic functions

### cosh

```euphoria
function cosh(object a)
```

Gives the hyperbolic cosine.

**Parameters:**

- `a`: a number, or a sequence of numbers

**Example:**

```euphoria
? cosh(LN2)      -- 1.25
```

**See also:** [`arccosh`], [`sinh`], [`tanh`]

### sinh

```euphoria
function sinh(object a)
```

Gives the hyperbolic sine.

**Parameters:**

- `a`: a number, or a sequence of numbers

**Example:**

```euphoria
? sinh(LN2)      -- 0.75
```

**See also:** [`arcsinh`], [`cosh`], [`tanh`]

### tanh

```euphoria
function tanh(object a)
```

Gives the hyperbolic tangent, a number between -1 and 1.

**Parameters:**

- `a`: a number, or a sequence of numbers

**Example:**

```euphoria
? tanh(LN2)      -- 0.6
```

**See also:** [`arctanh`], [`sinh`], [`cosh`]

### arcsinh

```euphoria
function arcsinh(object a)
```

Gives the number that has this hyperbolic sine.

**Parameters:**

- `a`: a number, or a sequence of numbers

**Example:**

```euphoria
? arcsinh(0.75)      -- 0.693147
```

**See also:** [`sinh`]

### arccosh

```euphoria
function arccosh(not_below_1 a)
```

Gives the number that has this hyperbolic cosine.

**Parameters:**

- `a`: a number, or a sequence of numbers

**Errors:** The program stops for a number below 1.

**Example:**

```euphoria
? arccosh(1.25)      -- 0.693147
```

**See also:** [`cosh`]

### arctanh

```euphoria
function arctanh(abs_below_1 a)
```

Gives the number that has this hyperbolic tangent.

**Parameters:**

- `a`: a number, or a sequence of numbers

**Errors:** The program stops for a number that is not between -1 and 1.

**Example:**

```euphoria
? arctanh(0.6)      -- 0.693147
```

**See also:** [`tanh`]

## Adding up

### sum

```euphoria
function sum(object a)
```

Adds up all numbers in a sequence, at any depth.

**Parameters:**

- `a`: the sequence. If it is empty, the result is 0

**Example:**

```euphoria
? sum({10, 20, 30})             -- 60
? sum({10.5, {11.2}, 8.1})      -- 29.8
```

**See also:** [`product`]

### product

```euphoria
function product(object a)
```

Multiplies all numbers in a sequence, at any depth.

**Parameters:**

- `a`: the sequence. If it is empty, the result is 1

**Example:**

```euphoria
? product({10, 20, 30})      -- 6000
```

**See also:** [`sum`]

### or_all

```euphoria
function or_all(object a)
```

Takes all numbers in a sequence together with [`or_bits`], at any depth.

**Parameters:**

- `a`: the sequence

**Example:**

```euphoria
? or_all({0b0001, 0b0100, 0b0101})      -- 0b0101
```

**See also:** [`or_bits`]

## Bits

These look at a number as a row of 64 bits. The number must be a whole one that fits in them. In
-1 all bits are 1. To see the bits of a number, use [`int_to_bits`], or `%x` in [`printf`].

### and_bits

```euphoria
function and_bits(object a, object b)
```

Keeps the bits that are 1 in both numbers.

**Parameters:**

- `a`, `b`: a number, or a sequence of numbers

**Example:**

```euphoria
? and_bits(0b1100, 0b1010)            -- 0b1000
? and_bits(#FF, {#1234, #5678})       -- {#34, #78}
```

**See also:** [`or_bits`], [`xor_bits`], [`not_bits`]

### xor_bits

```euphoria
function xor_bits(object a, object b)
```

Keeps the bits that are 1 in one of the numbers, and not in the other.

**Parameters:**

- `a`, `b`: a number, or a sequence of numbers

**Example:**

```euphoria
? xor_bits(0b1100, 0b1010)      -- 0b0110
```

**See also:** [`and_bits`], [`or_bits`], [`not_bits`]

### or_bits

```euphoria
function or_bits(object a, object b)
```

Keeps the bits that are 1 in at least one of the numbers.

**Parameters:**

- `a`, `b`: a number, or a sequence of numbers

**Example:**

```euphoria
? or_bits(0b1100, 0b1010)      -- 0b1110
```

**See also:** [`and_bits`], [`xor_bits`], [`not_bits`], [`or_all`]

### not_bits

```euphoria
function not_bits(object a)
```

Turns each bit around: 1 becomes 0, and 0 becomes 1. The result is the same as `-a - 1`.

**Parameters:**

- `a`: a number, or a sequence of numbers

**Example:**

```euphoria
? not_bits(7)                          -- -8
? and_bits(0b1111, not_bits(0b0100))   -- 0b1011
```

**See also:** [`and_bits`], [`or_bits`], [`xor_bits`]

### shift_bits

```euphoria
function shift_bits(object source_number, integer shift_distance)
```

Moves the bits of a number to the left or to the right. What falls off is lost, and zeros come in.
It works with the lowest 32 bits only.

**Parameters:**

- `source_number`: a number, or a sequence of numbers
- `shift_distance`: how many places. Below 0 it goes to the left, and above 0 to the right

**Returns:** A number from 0 to #FFFFFFFF, or a sequence of them.

**Example:**

```euphoria
? shift_bits(0b0111, -2)        -- 0b11100
? shift_bits(0b11100, 2)        -- 0b0111
? shift_bits({48, 121}, 2)      -- {12, 30}
```

**See also:** [`rotate_bits`]

### rotate_bits

```euphoria
function rotate_bits(object source_number, integer shift_distance)
```

Moves the bits of a number to the left or to the right. What falls off at one end comes back at
the other. It works with the lowest 32 bits only.

**Parameters:**

- `source_number`: a number, or a sequence of numbers
- `shift_distance`: how many places. Below 0 it goes to the left, and above 0 to the right

**Returns:** A number from 0 to #FFFFFFFF, or a sequence of them.

**Example:**

```euphoria
? rotate_bits(#12345678, -4)      -- #23456781
? rotate_bits(#12345678, 4)       -- #81234567
```

**See also:** [`shift_bits`]

## More functions

### gcd

```euphoria
function gcd(atom p, atom q)
```

Gives the largest whole number by which two numbers can both be divided.

**Parameters:**

- `p`, `q`: the two numbers. Their signs and what is after the decimal point do not count

**Returns:** The number. If one of the two is 0, it is the other one.

**Example:**

```euphoria
? gcd(12, 18)      -- 6
? gcd(-114, 0)     -- 114
```

### approx

```euphoria
function approx(object p, object q, atom epsilon = 0.005)
```

Compares two numbers, and takes them as equal if they are close enough. After a calculation, two
numbers that should be the same can differ a little.

**Parameters:**

- `p`, `q`: a number, or a sequence of numbers. Two sequences must have the same length
- `epsilon`: how much they can differ

**Returns:** 0 if they are close enough, 1 if `p` is larger, or -1 if it is smaller. For sequences it is a
sequence of these.

**Errors:** The program stops if two sequences have different lengths.

**Example:**

```euphoria
? 0.1 + 0.2 = 0.3                    -- 0
? approx(0.1 + 0.2, 0.3)             -- 0
? approx(10, {10.001, 9.9, 10.1})    -- {0, 1, -1}
? approx(23, 32, 10)                 -- 0
```

**See also:** [`compare`]

### powof2

```euphoria
function powof2(object p)
```

Says whether a number is a power of two: 1, 2, 4, 8, 16 and so on.

**Parameters:**

- `p`: a number, or a sequence of numbers

**Returns:** 1 or 0, for each number.

**Example:**

```euphoria
? powof2({1, 2, 3, 4, 5})      -- {1, 1, 0, 1, 0}
```

### is_even

```euphoria
function is_even(integer test_integer)
```

Says whether a whole number is even.

**Parameters:**

- `test_integer`: the number

**Returns:** 1 or 0.

**Example:**

```euphoria
? is_even(12)      -- 1
? is_even(7)       -- 0
```

**See also:** [`is_even_obj`]

### is_even_obj

```euphoria
function is_even_obj(object test_object)
```

Says whether a number is even, also for a sequence of numbers.

**Parameters:**

- `test_object`: a number, or a sequence of numbers

**Returns:** 1 or 0, for each number. It is 0 for one that is not whole.

**Example:**

```euphoria
? is_even_obj({1, 2, {3, 4.5, 6}})      -- {0, 1, {0, 0, 1}}
```

**See also:** [`is_even`]

[`E`]: mathcons.md#constants
[`MINF`]: mathcons.md#constants
[`PINF`]: mathcons.md#constants
[`PI`]: mathcons.md#constants
[`abs`]: #abs
[`and_bits`]: #and_bits
[`arccos`]: #arccos
[`arccosh`]: #arccosh
[`arcsin`]: #arcsin
[`arcsinh`]: #arcsinh
[`arctan`]: #arctan
[`arctanh`]: #arctanh
[`atan2`]: #atan2
[`ceil`]: #ceil
[`compare`]: search.md#compare
[`cos`]: #cos
[`cosh`]: #cosh
[`deg2rad`]: #deg2rad
[`ensure_in_list`]: #ensure_in_list
[`ensure_in_range`]: #ensure_in_range
[`exp`]: #exp
[`floor`]: #floor
[`frac`]: #frac
[`int_to_bits`]: convert.md#int_to_bits
[`is_even_obj`]: #is_even_obj
[`is_even`]: #is_even
[`larger_of`]: #larger_of
[`log10`]: #log10
[`log`]: #log
[`max`]: #max
[`min`]: #min
[`mod`]: #mod
[`not_bits`]: #not_bits
[`or_all`]: #or_all
[`or_bits`]: #or_bits
[`power`]: #power
[`printf`]: io.md#printf
[`product`]: #product
[`rad2deg`]: #rad2deg
[`remainder`]: #remainder
[`rotate_bits`]: #rotate_bits
[`round`]: #round
[`shift_bits`]: #shift_bits
[`sign`]: #sign
[`sin`]: #sin
[`sinh`]: #sinh
[`smaller_of`]: #smaller_of
[`sqrt`]: #sqrt
[`std/mathcons.e`]: mathcons.md
[`std/rand.e`]: rand.md
[`sum`]: #sum
[`tan`]: #tan
[`tanh`]: #tanh
[`trunc`]: #trunc
[`xor_bits`]: #xor_bits

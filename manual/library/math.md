<!-- Made from include/std/math.e by source/make_library.neu: change the comments there -->
# Math

```euphoria
include std/math.e
```

Its namespace is `math`.

With it you also have [`std/rand.e`], [`std/mathcons.e`].

- [Sign and Comparisons](#sign-and-comparisons): [`abs`](#abs), [`sign`](#sign), [`larger_of`](#larger_of), [`smaller_of`](#smaller_of), [`max`](#max), [`min`](#min), [`ensure_in_range`](#ensure_in_range), [`ensure_in_list`](#ensure_in_list)
- [Roundings and Remainders](#roundings-and-remainders): [`remainder`](#remainder), [`mod`](#mod), [`trunc`](#trunc), [`frac`](#frac), [`intdiv`](#intdiv), [`floor`](#floor), [`ceil`](#ceil), [`round`](#round)
- [Trigonometry](#trigonometry): [`arctan`](#arctan), [`tan`](#tan), [`cos`](#cos), [`sin`](#sin), [`arccos`](#arccos), [`arcsin`](#arcsin), [`atan2`](#atan2), [`rad2deg`](#rad2deg), [`deg2rad`](#deg2rad)
- [Logarithms and Powers](#logarithms-and-powers): [`log`](#log), [`log10`](#log10), [`exp`](#exp), [`power`](#power), [`sqrt`](#sqrt), [`fib`](#fib)
- [Hyperbolic Trigonometry](#hyperbolic-trigonometry): [`cosh`](#cosh), [`sinh`](#sinh), [`tanh`](#tanh), [`arcsinh`](#arcsinh), [`arccosh`](#arccosh), [`arctanh`](#arctanh)
- [Accumulation](#accumulation): [`sum`](#sum), [`product`](#product), [`or_all`](#or_all)
- [Bitwise Operations](#bitwise-operations): [`and_bits`](#and_bits), [`xor_bits`](#xor_bits), [`or_bits`](#or_bits), [`not_bits`](#not_bits), [`shift_bits`](#shift_bits), [`rotate_bits`](#rotate_bits), [`gcd`](#gcd), [`approx`](#approx), [`powof2`](#powof2), [`is_even`](#is_even), [`is_even_obj`](#is_even_obj)

## Sign and Comparisons

### abs

```euphoria
function abs(object a)
```

Returns the absolute value of numbers.

**Parameters:**

- `value`: an object, each atom is processed, no matter how deeply nested.

**Returns:** An object, the same shape as `value`. When `value` is an atom,
the result is the same if not less than zero, and the opposite value otherwise.

This function may be applied to an atom or to all elements of a sequence.

**Example:**

```euphoria
x = abs({10.5, -12, 3})
-- x is {10.5, 12, 3}

i = abs(-4)
-- i is 4
```

**See also:** [`sign`]

### sign

```euphoria
function sign(object a)
```

Returns -1, 0 or 1 for each element according to it being negative, zero or positive.

**Parameters:**

- `value`: an object, each atom of which will be acted upon, no matter how deeply nested.

**Returns:** An object, the same shape as `value`. When `value` is an atom, the result is -1 if `value` is less than zero, 1 if greater and 0 if equal.

This function may be applied to an atom or to all elements of a sequence.

For an atom, `sign(x)` is the same as `compare(x, 0)`.

**Example:**

```euphoria
i = sign(5)
i is 1

i = sign(0)
-- i is 0

i = sign(-2)
-- i is -1
```

**See also:** [`compare`]

### larger_of

```euphoria
function larger_of(object objA, object objB)
```

Returns the larger of two objects.

**Parameters:**

- `objA`: an object.
- `objB`: an object.

**Returns:** Whichever of `objA` and `objB` is the larger one.

Introduced in v4.0.3

**Example:**

```euphoria
? larger_of(10, 15.4) -- returns 15.4
? larger_of("cat", "dog") -- returns "dog"
? larger_of("apple", "apes") -- returns "apple"
? larger_of(10, 10) -- returns 10
```

**See also:** [`max`], [`compare`], [`smaller_of`]

### smaller_of

```euphoria
function smaller_of(object objA, object objB)
```

Returns the smaller of two objects.

**Parameters:**

- `objA`: an object.
- `objB`: an object.

**Returns:** Whichever of `objA` and `objB` is the smaller one.

Introduced in v4.0.3

**Example:**

```euphoria
? smaller_of(10, 15.4) -- returns 10
? smaller_of("cat", "dog") -- returns "cat"
? smaller_of("apple", "apes") -- returns "apes"
? smaller_of(10, 10) -- returns 10
```

**See also:** [`min`], [`compare`], [`larger_of`]

### max

```euphoria
function max(object a)
```

Computes the maximum value among all the argument's elements.

**Parameters:**

- `values`: an object, all atoms of which will be inspected, no matter how deeply nested.

**Returns:** An atom, the maximum of all atoms in `flatten(values)`.

This function may be applied to an atom or to a sequence of any shape.

**Example:**

```euphoria
a = max({10,15.4,3})
-- a is 15.4
```

**See also:** [`min`], [`compare`], [`flatten`]

### min

```euphoria
function min(object a)
```

Computes the minimum value among all the argument's elements.

**Parameters:**

- `values`: an object, all atoms of which will be inspected, no matter how deeply nested.

**Returns:** An atom, the minimum of all atoms in `flatten(values)`.

This function may be applied to an atom or to a sequence of any shape.

**Example:**

```euphoria
a = min({10,15.4,3})
-- a is 3
```

### ensure_in_range

```euphoria
function ensure_in_range(object item, sequence range_limits)
```

Ensures that the `item` is in a range of values supplied by inclusive `range_limits`.

**Parameters:**

- `item`: The object to test for.
- `range_limits`: A sequence of two or more elements. The first is assumed
  to be the smallest value and the last is assumed to be the highest value.

**Returns:** A object, If `item` is lower than the first item in the `range_limits`
it returns the first item.
If  `item` is higher than the last element in the `range_limits`
it returns the last item.
Otherwise it returns `item`.

**Example:**

```euphoria
object valid_data = ensure_in_range(user_data, {2, 75})
if not equal(valid_data, user_data) then
    errmsg("Invalid input supplied. Using %d instead.", valid_data)
end if
procA(valid_data)
```

### ensure_in_list

```euphoria
function ensure_in_list(object item, sequence list, integer default=1)
```

Ensures that the `item` is in a list of values supplied by `list`.

**Parameters:**

- `item`: The object to test for.
- `list`: A sequence of elements that `item` should be a member of.
- `default`: an integer, the index of the list item to return if `item` is not found. Defaults to 1.

**Returns:** An object, if `item` is not in the list, it returns the list item of index `default`,
otherwise it returns `item`.

If `default` is set to an invalid index, the first item on the list is returned instead
when `item` is not on the list.

**Example:**

```euphoria
object valid_data = ensure_in_list(user_data, {100, 45, 2, 75, 121})
if not equal(valid_data, user_data) then
    errmsg("Invalid input supplied. Using %d instead.", valid_data)
end if
procA(valid_data)
```

## Roundings and Remainders

### remainder

```euphoria
function remainder(object dividend, object divisor)
```

Computes the remainder of the division of two objects using truncated division.
`a % b` is a shorter way to write it.

**Parameters:**

- `dividend`: any Neuphoria object.
- `divisor`: any Neuphoria object.

**Returns:** An object, the shape of which depends on `dividend`'s and
`divisor`'s. For two atoms, this is the remainder of dividing
`dividend` by  `divisor`, with `dividend`'s sign.

**Errors:**

- If any atom in `divisor` is 0, this is an error condition as it
  amounts to an attempt to divide by zero.
- If both `dividend` and `divisor` are sequences, they must be the
  same length as each other.

- There is a integer `N` such that `dividend` = `N` * `divisor` + result.
- The result has the sign of `dividend` and lesser magnitude than `divisor`.
- The result has the same sign as the dividend.
- This differs from [`mod`] in that when the operands' signs are different
  this function rounds `dividend/divisior` towards zero whereas `mod` rounds
  away from zero.

The arguments to this function may be atoms or sequences. The rules for
[operations on sequences](../language/expressions.md#operators-on-sequences) apply, and determine the shape of the returned object.

**Example 1:**

```euphoria
a = remainder(9, 4)
-- a is 1
```

**Example 2:**

```euphoria
s = remainder({81, -3.5, -9, 5.5}, {8, -1.7, 2, -4})
-- s is {1, -0.1, -1, 1.5}
```

**Example 3:**

```euphoria
s = remainder({17, 12, 34}, 16)
-- s is {1, 12, 2}
```

**Example 4:**

```euphoria
s = remainder(16, {2, 3, 5})
-- s is {0, 1, 1}
```

**See also:** [`mod`], [Relational operators](../language/expressions.md), [Operations on sequences](../language/expressions.md#operators-on-sequences)

### mod

```euphoria
function mod(object x, object y)
```

Computes the remainder of the division of two objects using floored division.

**Parameters:**

- `dividend`: any Neuphoria object.
- `divisor`: any Neuphoria object.

**Returns:** An object, the shape of which depends on `dividend`'s and
`divisor`'s. For two atoms, this is the remainder of dividing `dividend`
by `divisor`, with `divisor`'s sign.

- There is a integer `N` such that `dividend` = N * `divisor` + result.
- The result is non-negative and has lesser magnitude than `divisor`.
  n needs not fit in a Neuphoria integer.
- The result has the same sign as the dividend.
- The arguments to this function may be atoms or sequences. The rules for
  [operations on sequences](../language/expressions.md#operators-on-sequences) apply, and determine the shape of the returned object.
- When both arguments have the same sign, mod() and [`remainder`]
  return the same result.
- This differs from [`remainder`] in that when the operands' signs are different
  this function rounds `dividend/divisior` away from zero whereas `remainder` rounds
  towards zero.

**Example 1:**

```euphoria
a = mod(9, 4)
-- a is 1
```

**Example 2:**

```euphoria
s = mod({81, -3.5, -9, 5.5}, {8, -1.7, 2, -4})
-- s is {1,-0.1,1,-2.5}
```

**Example 3:**

```euphoria
s = mod({17, 12, 34}, 16)
-- s is {1, 12, 2}
```

**Example 4:**

```euphoria
s = mod(16, {2, 3, 5})
-- s is {0, 1, 1}
```

**See also:** [`remainder`], [Relational operators](../language/expressions.md), [Operations on sequences](../language/expressions.md#operators-on-sequences)

### trunc

```euphoria
function trunc(object x)
```

Returns the integer portion of a number.

**Parameters:**

- `value`: any Neuphoria object.

**Returns:** An object, the shape of which depends on `values`'s. Each item in the
returned object will be an integer. These are the same corresponding items
in `value` except with any fractional portion removed.

- This is essentially done by always rounding towards zero. The [`floor`] function
  rounds towards negative infinity, which means it rounds towards zero for positive
  values and away from zero for negative values.
- Note that `trunc(x) + frac(x) = x`

**Example 1:**

```euphoria
a = trunc(9.4)
-- a is 9
```

**Example 2:**

```euphoria
s = trunc({81, -3.5, -9.999, 5.5})
-- s is {81,-3, -9, 5}
```

**See also:** [`floor`] [`frac`]

### frac

```euphoria
function frac(object x)
```

Returns the fractional portion of a number.

**Parameters:**

- `value`: any Neuphoria object.

**Returns:** An object, the shape of which depends on `values`'s. Each item in the
returned object will be the same corresponding items
in `value` except with the integer portion removed.

Note that `trunc(x) + frac(x) = x`

**Example 1:**

```euphoria
a = frac(9.4)
-- a is 0.4
```

**Example 2:**

```euphoria
s = frac({81, -3.5, -9.999, 5.5})
-- s is {0, -0.5, -0.999, 0.5}
```

**See also:** [`trunc`]

### intdiv

```euphoria
function intdiv(object a, object b)
```

Returns an integral division of two objects.

**Parameters:**

- `divided`: any Neuphoria object.
- `divisor`: any Neuphoria object.

**Returns:** An object, which will be a sequence if either `dividend` or `divisor`
is a sequence.

- This calculates how many non-empty sets when `dividend` is divided by `divisor`.
- The result's sign is the same as the `dividend`'s sign.

**Example:**

```euphoria
object Tokens = 101
object MaxPerEnvelope = 5
integer Envelopes = intdiv( Tokens, MaxPerEnvelope) --> 21
```

### floor

```euphoria
function floor(object value)
```

Rounds `value` down to the next integer less than or equal to `value`.

**Parameters:**

- `value`: any Neuphoria object; each atom in `value` will be acted upon.

It does not simply truncate the fractional part, but actually rounds towards
negative infinity.

**Returns:** An object, the same shape as `value` but with each item guarenteed to be
an integer less than or equal to the corresponding item in `value`.

**Example:**

```euphoria
y = floor({0.5, -1.6, 9.99, 100})
-- y is {0, -2, 9, 100}
```

**See also:** [`ceil`], [`round`]

### ceil

```euphoria
function ceil(object a)
```

Computes the next integer equal or greater than the argument.

**Parameters:**

- `value`: an object, each atom of which processed, no matter how deeply nested.

**Returns:** An object, the same shape as `value`. Each atom in `value`
is returned as an integer that is the smallest integer equal to or greater
than the corresponding atom in `value`.

This function may be applied to an atom or to all elements of a sequence.

`ceil(X)` is 1 more than `floor(X)` for non-integers. For integers, `X = floor(X) = ceil(X)`.

**Example:**

```euphoria
sequence nums
nums = {8, -5, 3.14, 4.89, -7.62, -4.3}
nums = ceil(nums) -- {8, -5, 4, 5, -7, -4}
```

**See also:** [`floor`], [`round`]

### round

```euphoria
function round(object a, object precision=1)
```

Returns the argument's elements rounded to some precision.

**Parameters:**

- `value`: an object, each atom of which will be acted upon, no matter how deeply nested.
- `precision`: an object, the rounding precision(s). If not passed, this defaults to 1.

**Returns:** An object, the same shape as `value`. When `value` is an atom, the result is that atom rounded to the nearest integer multiple of 1/`precision`.

This function may be applied to an atom or to all elements of a sequence.

**Example:**

```euphoria
round(5.2) -- 5
round({4.12, 4.67, -5.8, -5.21}, 10) -- {4.1, 4.7, -5.8, -5.2}
round(12.2512, 100) -- 12.25
```

**See also:** [`floor`], [`ceil`]

## Trigonometry

### arctan

```euphoria
function arctan(object tangent)
```

Returns an angle with given tangent.

**Parameters:**

- `tangent`: an object, each atom of which will be converted, no matter how deeply nested.

**Returns:** An object, of the same shape as `tangent`. For each atom in `flatten(tangent)`,
the angle with smallest magnitude that has this atom as tangent is computed.

All atoms in the returned value lie between `-PI/2` and `PI/2`, exclusive.

This function may be applied to an atom or to all elements of a sequence (of sequence (...)).

`arctan` is faster than [`arcsin`] or [`arccos`].

**Example:**

```euphoria
s = arctan({1,2,3})
-- s is {0.785398, 1.10715, 1.24905}
```

**See also:** [`arcsin`], [`arccos`], [`tan`], [`flatten`]

### tan

```euphoria
function tan(object angle)
```

Returns the tangent of an angle, or a sequence of angles.

**Parameters:**

- `angle`: an object, each atom of which will be converted, no matter how deeply nested.

**Returns:** An object, of the same shape as `angle`. Each atom in the flattened `angle` is
replaced by its tangent.

**Errors:** If any atom in `angle` is an odd multiple of PI/2, an error occurs, as its tangent
would be infinite.

This function may be applied to an atom or to all elements of a sequence of arbitrary
shape, recursively.

**Example:**

```euphoria
t = tan(1.0)
-- t is 1.55741
```

**See also:** [`sin`], [`cos`], [`arctan`]

### cos

```euphoria
function cos(object angle)
```

Returns the cosine of an angle expressed in radians.

**Parameters:**

- `angle`: an object, each atom of which will be converted, no matter how deeply nested.

**Returns:** An object, the same shape as `angle`. Each atom in `angle` is turned into its cosine.

This function may be applied to an atom or to all elements of a sequence.

The cosine of an angle is an atom between -1 and 1 inclusive. 0.0 is hit by odd multiples of `PI/2` only.

**Example:**

```euphoria
x = cos({.5, .6, .7})
-- x is {0.8775826, 0.8253356, 0.7648422}
```

**See also:** [`sin`], [`tan`], [`arccos`], [`PI`], [`deg2rad`]

### sin

```euphoria
function sin(object angle)
```

Returns the sine of an angle expressed in radians.

**Parameters:**

- `angle`: an object, each atom in which will be acted upon.

**Returns:** An object, the same shape as `angle`. When `angle` is an atom, the
result is the sine of `angle`.

This function may be applied to an atom or to all elements of a sequence.

The sine of an angle is an atom between -1 and 1 inclusive. 0.0 is hit by integer
multiples of `PI` only.

**Example:**

```euphoria
sin_x = sin({.5, .9, .11})
-- sin_x is {.479, .783, .110}
```

**See also:** [`cos`], [`arcsin`], [`PI`], [`deg2rad`]

### arccos

```euphoria
function arccos(trig_range x)
```

Returns an angle given its cosine.

**Parameters:**

- `value`: an object, each atom in which will be acted upon.

**Returns:** An object, the same shape as `value`. When `value` is an atom, the result is
an atom, an angle whose cosine is `value`.

**Errors:** If any atom in `value` is not in the -1..1 range, it cannot be the cosine of a real
number, and an error occurs.

A value between 0 and [`PI`] radians will be returned.

This function may be applied to an atom or to all elements of a sequence.

`arccos` is not as fast as [`arctan`].

**Example:**

```euphoria
s = arccos({-1,0,1})
-- s is {3.141592654, 1.570796327, 0}
```

**See also:** [`cos`], [`PI`], [`arctan`]

### arcsin

```euphoria
function arcsin(trig_range x)
```

Returns an angle given its sine.

**Parameters:**

- `value`: an object, each atom in which will be acted upon.

**Returns:** An object, the same shape as `value`. When `value` is an atom, the result is an atom, an angle whose sine is `value`.

**Errors:** If any atom in `value` is not in the -1..1 range, it cannot be the sine of a real number, and an error occurs.

A value between `-PI/2` and `+PI/2` (radians) inclusive will be returned.

This function may be applied to an atom or to all elements of a sequence.

`arcsin` is not as fast as [`arctan`].

**Example:**

```euphoria
s = arcsin({-1,0,1})
s is {-1.570796327, 0, 1.570796327}
```

**See also:** [`arccos`], [`arccos`], [`sin`]

### atan2

```euphoria
function atan2(atom y, atom x)
```

Calculate the arctangent of a ratio.

**Parameters:**

- `y`: an atom, the numerator of the ratio
- `x`: an atom, the denominator of the ratio

**Returns:** An atom, which is equal to `arctan(y / x)`, except that it can handle zero denominator and is more accurate.

**Example:**

```euphoria
a = atan2(10.5, 3.1)
-- a is 1.283713958
```

**See also:** [`arctan`]

### rad2deg

```euphoria
function rad2deg(object x)
```

Converts an angle measured in radians to an angle measured in degrees.

**Parameters:**

- `angle`: an object, all atoms of which will be converted, no matter how deeply nested.

**Returns:** An object, the same shape as `angle`, all atoms of which were multiplied by `180/PI`.

This function may be applied to an atom or sequence. A flat angle is `PI` radians and 180 degrees.

[`arcsin`], [`arccos`] and [`arctan`] return angles in radians.

**Example:**

```euphoria
x = rad2deg(3.385938749)
-- x is 194
```

**See also:** [`deg2rad`]

### deg2rad

```euphoria
function deg2rad(object x)
```

Converts an angle measured in degrees to an angle measured in radians.

**Parameters:**

- `angle`: an object, all atoms of which will be converted, no matter how deeply nested.

**Returns:** An object, the same shape as `angle`, all atoms of which were multiplied by `PI/180`.

This function may be applied to an atom or sequence. A flat angle is `PI` radians and 180 degrees.
[`sin`], [`cos`] and [`tan`] expect angles in radians.

**Example:**

```euphoria
x = deg2rad(194)
-- x is 3.385938749
```

**See also:** [`rad2deg`]

## Logarithms and Powers

### log

```euphoria
function log(object value)
```

Returns the natural logarithm of a positive number.

**Parameters:**

- `value`: an object, any atom of which `log` acts upon.

**Returns:** An object, the same shape as `value`. For an atom, the returned atom is its logarithm of base E.

**Errors:** If any atom in `value` is not greater than zero, an error occurs as its logarithm is not defined.

This function may be applied to an atom or to all elements
of a sequence.

To compute the inverse, you can use `power(E, x)`
where E is 2.7182818284590452, or equivalently `exp(x)`. Beware that the logarithm grows very slowly with x, so that [`exp`] grows very fast.

**Example:**

```euphoria
a = log(100)
-- a is 4.60517
```

**See also:** [`E`], [`exp`], [`log10`]

### log10

```euphoria
function log10(object x1)
```

Returns the base 10 logarithm of a number.

**Parameters:**

- `value`: an object, each atom of which will be converted, no matter how deeply nested.

**Returns:** An object, the same shape as `value`. When `value` is an atom, raising 10 to the returned atom yields `value` back.

**Errors:** If any atom in `value` is not greater than zero, its logarithm is not a real number and an error occurs.

This function may be applied to an atom or to all elements
of a sequence.

`log10` is proportional to `log` by a factor of `1/log(10)`,
which is about `0.435` .

**Example:**

```euphoria
a = log10(12)
-- a is 2.48490665
```

**See also:** [`log`]

### exp

```euphoria
function exp(atom x)
```

Computes some power of E.

**Parameters:**

- `value`: an object, all atoms of which will be acted upon, no matter how deeply nested.

**Returns:** An object, the same shape as `value`. When `value` is an atom, its exponential is being returned.

This function can be applied to a single atom or to a sequence of any shape.

Due to its rapid growth, the returned values start losing accuracy as soon as values are greater than 10.  Values above 710 will cause an overflow in hardware.

**Example:**

```euphoria
x = exp(5.4)
-- x is 221.4064162
```

**See also:** [`log`]

### power

```euphoria
function power(object base, object exponent)
```

Raises a base value to some power.

**Parameters:**

- `base`: an object, the value or values to raise to some power.
- `exponent`: an object, the exponent or exponents to apply to `base`.

**Returns:** An object, the shape of which depends on `base`'s and `exponent`'s. For two atoms, this will be `base` raised to the power `exponent`.

**Errors:** If some atom in `base` is negative and is raised to a non integer exponent, an error will occur, as the result is undefined.

If 0 is raised to any negative power, this is the same as a zero divide and causes an error.

`power(0,0)` is illegal, because there is not an unique value that can be assigned to that quantity.

The arguments to this function may be atoms or sequences. The rules for
[operations on sequences](../language/expressions.md#operators-on-sequences) apply.

Powers of 2 are calculated very efficiently.

Other languages have a `**` or `^` operator to perform the same action. But they do not have  sequences.

**Example 1:**

```euphoria
? power(5, 2)
-- 25 is printed
```

**Example 2:**

```euphoria
? power({5, 4, 3.5}, {2, 1, -0.5})
-- {25, 4, 0.534522} is printed
```

**Example 3:**

```euphoria
? power(2, {1, 2, 3, 4})
-- {2, 4, 8, 16}
```

**Example 4:**

```euphoria
? power({1, 2, 3, 4}, 2)
-- {1, 4, 9, 16}
```

**See also:** [`log`], [Operations on sequences](../language/expressions.md#operators-on-sequences)

### sqrt

```euphoria
function sqrt(object value)
```

Calculates the square root of a number.

**Parameters:**

- `value`: an object, each atom in which will be acted upon.

**Returns:** An object, the same shape as `value`. When `value` is an atom, the result is the positive atom whose square is `value`.

**Errors:** If any atom in `value` is less than zero, an error will occur, as no squared real can be less than zero.

This function may be applied to an atom or to all elements of a sequence.

**Example:**

```euphoria
r = sqrt(16)
-- r is 4
```

**See also:** [`power`], [Operations on sequences](../language/expressions.md#operators-on-sequences)

### fib

```euphoria
function fib(integer i)
```

Computes the nth Fibonacci Number.

**Parameters:**

- `value`: an integer. The starting value to compute a Fibonacci Number from.

**Returns:** An atom,

- The Fibonacci Number specified by value.

- Note that due to the limitations of the floating point implementation,
  only 'i' values less than 76 are accurate on Windows platforms, and
  69 on other platforms (due to rounding differences in the native C
  runtime libraries).

**Example:**

```euphoria
  ? fib(6)
-- output ...
-- 8
```

## Hyperbolic Trigonometry

### cosh

```euphoria
function cosh(object a)
```

Computes the hyperbolic cosine of an object.

**Parameters:**

- `x`: the object to process.

**Returns:** An object, the same shape as `x`, each atom of which was acted upon.

The hyperbolic cosine grows like the exponential function.

For all reals, `power(cosh(x), 2) - power(sinh(x), 2) = 1`. Compare
with ordinary trigonometry.

**Example:**

```euphoria
? cosh(LN2) -- prints out 1.25
```

**See also:** [`cos`], [`sinh`], [`arccosh`]

### sinh

```euphoria
function sinh(object a)
```

Computes the hyperbolic sine of an object.

**Parameters:**

- `x`: the object to process.

**Returns:** An object, the same shape as `x`, each atom of which was acted upon.

The hyperbolic sine grows like the exponential function.

For all reals, `power(cosh(x), 2) - power(sinh(x), 2) = 1`. Compare
with ordinary trigonometry.

**Example:**

```euphoria
? sinh(LN2) -- prints out 0.75
```

**See also:** [`cosh`], [`sin`], [`arcsinh`]

### tanh

```euphoria
function tanh(object a)
```

Computes the hyperbolic tangent of an object.

**Parameters:**

- `x`: the object to process.

**Returns:** An object, the same shape as `x`, each atom of which was acted upon.

The hyperbolic tangent takes values from -1 to +1.

`tanh` is the ratio `sinh / cosh`. Compare with ordinary trigonometry.

**Example:**

```euphoria
? tanh(LN2) -- prints out 0.6
```

**See also:** [`cosh`], [`sinh`], [`tan`], [`arctanh`]

### arcsinh

```euphoria
function arcsinh(object a)
```

Computes the reverse hyperbolic sine of an object.

**Parameters:**

- `x`: the object to process.

**Returns:** An object, the same shape as `x`, each atom of which was acted upon.

The hyperbolic sine grows like the logarithm function.

**Example:**

```euphoria
? arcsinh(1) -- prints out 0,4812118250596034
```

**See also:** [`arccosh`], [`arcsin`], [`sinh`]

### arccosh

```euphoria
function arccosh(not_below_1 a)
```

Computes the reverse hyperbolic cosine of an object.

**Parameters:**

- `x`: the object to process.

**Returns:** An object, the same shape as `x`, each atom of which was acted upon.

**Errors:** Since [`cosh`] only takes values not below 1, an argument below 1 causes an error.

The hyperbolic cosine grows like the logarithm function.

**Example:**

```euphoria
? arccosh(1) -- prints out 0
```

**See also:** [`arccos`], [`arcsinh`], [`cosh`]

### arctanh

```euphoria
function arctanh(abs_below_1 a)
```

Computes the reverse hyperbolic tangent of an object.

**Parameters:**

- `x`: the object to process.

**Returns:** An object, the same shape as `x`, each atom of which was acted upon.

**Errors:** Since [`tanh`] only takes values between -1 and +1 excluded, an out of range argument causes an error.

The hyperbolic cosine grows like the logarithm function.

**Example:**

```euphoria
? arctanh(1/2) -- prints out 0,5493061443340548456976
```

**See also:** [`arccos`], [`arcsinh`], [`cosh`]

## Accumulation

### sum

```euphoria
function sum(object a)
```

Computes the sum of all atoms in the argument, no matter how deeply nested.

**Parameters:**

- `values`: an object, all atoms of which will be added up, no matter how nested.

**Returns:** An atom, the sum of all atoms in `flatten(values)`.

This function may be applied to an atom or to all elements of a sequence.

**Example:**

```euphoria
a = sum({10, 20, 30})
-- a is 60

a = sum({10.5, {11.2} , 8.1})
-- a is 29.8
```

**See also:** [`product`], [`or_all`]

### product

```euphoria
function product(object a)
```

Computes the product of all the atom in the argument, no matter how deeply nested.

**Parameters:**

- `values`: an object, all atoms of which will be multiplied up, no matter how nested.

**Returns:** An atom, the product of all atoms in `flatten(values)`.

This function may be applied to an atom or to all elements of a sequence

**Example:**

```euphoria
a = product({10, 20, 30})
-- a is 6000

a = product({10.5, {11.2} , 8.1})
-- a is 952.56
```

**See also:** [`sum`], [`or_all`]

### or_all

```euphoria
function or_all(object a)
```

or's together all atoms in the argument, no matter how deeply nested.

**Parameters:**

- `values`: an object, all atoms of which will be added up, no matter how nested.

**Returns:** An atom, the result of bitwise or of all atoms in `flatten(values)`.

This function may be applied to an atom or to all elements of a sequence. It performs [`or_bits`] operations repeatedly.

**Example:**

```euphoria
a = or_all({10, 7, 35})
-- a is 47
-- To see why notice:
-- 10=0b1010, 7=0b111 and 35=0b100011.
-- combining these gives:
--               0b001010
--      (or_bits)0b000111
--               0b100011
--               --------
--               0b101111 = 47
```

**See also:** [`sum`], [`product`], [`or_bits`]

## Bitwise Operations

Arguments passed to bitwise operations are interpreted as sequences of bits and these sequences are operated on and the result is returned, which is another sequence of bits, is returned as a number.  The numbers passed when using ix86 and ARM archetecture must use no more than 32-bits and have no fraction part.  Numbers that use no more than 32-bits are numbers between -2_147_483_648 to 4_294_967_295.  Numbers that have a fraction part or are outside this range will not yield the results that a calculator that uses more bits would get.

### and_bits

```euphoria
function and_bits(object a, object b)
```

Performs the bitwise AND operation on corresponding bits in two objects. A bit in the
result will be 1 only if the corresponding bits in both arguments are 1.

**Parameters:**

- `a`: one of the objects involved
- `b`: the second object

**Returns:** An object, whose shape depends on the shape of both arguments. Each atom in this object
is obtained by bitwise AND between atoms on both objects.

The arguments to this function may be atoms or sequences. The rules for operations on sequences apply.
The atoms in the arguments must be representable as 32-bit numbers, either signed or unsigned.

If you intend to manipulate full 32-bit values, you should declare your variables as atom, rather than integer. Neuphoria's integer type is limited to 31-bits.

Results are treated as unsigned numbers. They will never be negative.

To understand the binary representation of a number you should display it in hexadecimal notation.
Use the %x format of [`printf`]. Using [`int_to_bits`] is an even more direct approach.

**Example 1:**

```euphoria
 a = and_bits(#0F0F0000, #12345678)
-- a is #02040000
```

**Example 2:**

```euphoria
 a = and_bits(#FF, {#123456, #876543, #2211})
-- a is {#56, #43, #11}
```

**Example 3:**

```euphoria
a = and_bits(#FFFFFFFF, #FFFFFFFF)
-- a is #FFFFFFFF
```

**See also:** [`or_bits`], [`xor_bits`], [`not_bits`], [`int_to_bits`]

### xor_bits

```euphoria
function xor_bits(object a, object b)
```

Performs the bitwise XOR operation on corresponding bits in two objects. A bit in the
result will be 1 only if the corresponding bits in both arguments are different.

**Parameters:**

- `a`: one of the objects involved
- `b`: the second object

**Returns:** An object, whose shape depends on the shape of both arguments. Each atom in this object
is obtained by bitwisel XOR between atoms on both objects.

The arguments must be representable as 32-bit numbers, either signed or unsigned.

If you intend to manipulate full 32-bit values, you should declare your variables as atom, rather than integer. Neuphoria's integer type is limited to 31-bits.

Results are treated as unsigned numbers. They will never be negative.

**Example:**

```euphoria
 a = xor_bits(#0110, #1010)
-- a is #1100
```

**See also:** [`and_bits`], [`or_bits`], [`not_bits`], [`int_to_bits`]

### or_bits

```euphoria
function or_bits(object a, object b)
```

Performs the bitwise OR operation on corresponding bits in two objects. A bit in the
result will be 1 only if the corresponding bits in both arguments are both 0.

**Parameters:**

- `a`: one of the objects involved
- `b`: the second object

**Returns:** An object, whose shape depends on the shape of both arguments. Each atom in this object
is obtained by bitwise OR between atoms on both objects.

The arguments must be representable as 32-bit numbers, either signed or unsigned.

If you intend to manipulate full 32-bit values, you should declare your variables as atom, rather than integer. Neuphoria's integer type is limited to 31-bits.

Results are treated as unsigned numbers. They will never be negative.

**Example 1:**

```euphoria
 a = or_bits(#0F0F0000, #12345678)
-- a is #1F3F5678
```

**Example 2:**

```euphoria
 a = or_bits(#FF, {#123456, #876543, #2211})
-- a is {#1234FF, #8765FF, #22FF}
```

**See also:** [`and_bits`], [`xor_bits`], [`not_bits`], [`int_to_bits`]

### not_bits

```euphoria
function not_bits(object a)
```

Performs the bitwise NOT operation on each bit in an object. A bit in the result will be 1
when the corresponding bit in x1 is 0, and will be 0 when the corresponding bit in x1 is 1.

**Parameters:**

- `a`: the object to invert the bits of.

**Returns:** An object, the same shape as `a`. Each bit in an atom of the result is the reverse of the corresponding bit inside `a`.

The argument to this function may be an atom or a sequence.

The argument must be representable as a 32-bit number, either signed or unsigned.

If you intend to manipulate full 32-bit values, you should declare your variables as atom, rather than integer. Neuphoria's integer type is limited to 31-bits.

On 32-bit Neuphoria, results are treated as unsigned numbers. They will never be negative,
and a simple equality holds for an atom `a`: `a + not_bits(a) + 1 = power(2,32)`.

On 64-bit Neuphoria, the 64 result bits are treated as a signed number, so that every result
is exact (atoms are doubles, which cannot hold every 64-bit unsigned value). The same
applies to [`and_bits`], [`or_bits`] and [`xor_bits`]. Here `not_bits(a) = -a - 1`.

**Example:**

```euphoria
 a = not_bits(#000000F7)
-- a is #FFFFFF08 (interpreted as a positive number)
```

**See also:** [`and_bits`], [`or_bits`], [`xor_bits`], [`int_to_bits`]

### shift_bits

```euphoria
function shift_bits(object source_number, integer shift_distance)
```

Moves the bits in the input value by the specified distance.

**Parameters:**

- `source_number`: object: The value or values whose bits will be be moved.
- `shift_distance`: integer: number of bits to be moved by.

- If `source_number` is a sequence, each element is shifted.
- The value or values in `source_number` are first truncated to a 32-bit integer.
- The output is truncated to a 32-bit integer.
- Vacated bits are replaced with zero.
- If `shift_distance` is negative, the bits in `source_number` are moved left.
- If `shift_distance` is positive, the bits in `source_number` are moved right.
- If `shift_distance` is zero, the bits in `source_number` are not moved.

**Returns:** Atom or atoms containing a 32-bit integer. A single atom in `source_number` is an atom, or
a sequence in the same form as `source_number` containing 32-bit integers.

**Example:**

```euphoria
? shift_bits(7, -3) --> shift_bits(0b111, -3) -> 0b111000 (which is 56)
? shift_bits(0, -9) --> shift_bits(0b0, -9) -> 0b0000000000 -> 0
? shift_bits(4, -7) --> shift_bits(0b100, -7) -> 0b1000000000 (which is 512)
? shift_bits(8, -4) --> shift_bits(0b1000, -4) -> 0b1000_0000 (which is 128)
? shift_bits(0xFE427AAC, -7) --> shift_bits(0b11111110010000100111101010101100, -7)
                             -->            0b00100001001111010101011000000000
                             --             (which is 557_667_840)
? shift_bits(-7, -3) -->
 -->  shift_bits(0b11111111111111111111111111111001, -3)
            -->  0b11111111111111111111111111001000 ( which is 4_294_967_240)
? shift_bits(131, 0) --> 131
? shift_bits(184.464, 0) --> 184
? shift_bits(999_999_999_999_999, 0) --> 0xA4C67FFF
? shift_bits(184, 3) -- 23
? shift_bits(48, 2) --> 12
? shift_bits(121, 3) --> 15
? shift_bits(0xFE427AAC, 7) -->  0x01FC84F5
? shift_bits(-7, 3) --> 0x1FFFFFFF (which is 536_870_911)
-->  shift_bits(0b11111111111111111111111111111001, 3)
           -->  0b00011111111111111111111111111111 ( which is 536_870_911)
? shift_bits({48, 121}, 2) --> {12, 30}
```

**See also:** [`rotate_bits`]

### rotate_bits

```euphoria
function rotate_bits(object source_number, integer shift_distance)
```

Rotates the bits in the input value by the specified distance.

**Parameters:**

- `source_number`: object: value or values whose bits will be be rotated.
- `shift_distance`: integer: number of bits to be moved by.

- If `source_number` is a sequence, each element is rotated.
- The value(s) in `source_number` are first truncated to a 32-bit integer.
- The output is truncated to a 32-bit integer.
- If `shift_distance` is negative, the bits in `source_number` are rotated left.
- If `shift_distance` is positive, the bits in `source_number` are rotated right.
- If `shift_distance` is zero, the bits in `source_number` are not rotated.

**Returns:** Atom or atoms containing a 32-bit integer. A single atom in `source_number` is an atom, or
a sequence in the same form as `source_number` containing 32-bit integers.

**Example:**

```euphoria
? rotate_bits(7, -3) --> 56
? rotate_bits(0, -9) --> 0
? rotate_bits(4, -7) --> 512
? rotate_bits(8, -4) --> 128
? rotate_bits(0xFE427AAC, -7) --> 0x213D567F
? rotate_bits(-7, -3) --> 4_294_967_247  which is 0xFFFFFFCF
? rotate_bits(131, 0) --> 131
? rotate_bits(184.464, 0) --> 184
? rotate_bits(999_999_999_999_999, 0) --> 2_764_472_319 which is 0xA4C67FFF
? rotate_bits(184, 3) -- 23
? rotate_bits(48, 2) --> 12
? rotate_bits(121, 3) --> 536_870_927
? rotate_bits(0xFE427AAC, 7) -->  0x59FC84F5
? rotate_bits(-7, 3) --> 0x3FFFFFFF
? rotate_bits({48, 121}, 2) --> {12, 1073741854}
```

**See also:** [`shift_bits`]

Arithmetic

### gcd

```euphoria
function gcd(atom p, atom q)
```

Returns the greater common divisor of two atoms

**Parameters:**

- `p`: one of the atoms to consider
- `q`: the other atom.

**Returns:** A positive integer, which is the largest value that evenly divides
into both parameters.

- Signs are ignored. Atoms are rounded down to integers.
- If both parameters are zero, 0 is returned.
- If one parameter is zero, the other parameter is returned.

Parameters and return value are atoms so as to take mathematical integers up to `power(2,53)`.

**Example:**

```euphoria
? gcd(76.3, -114) --> 38
? gcd(0, -114) --> 114
? gcd(0, 0) --> 0 (This is often regarded as an error condition)
```

Floating Point

### approx

```euphoria
function approx(object p, object q, atom epsilon = 0.005)
```

Compares two (sets of) numbers based on approximate equality.

**Parameters:**

- `p`: an object, one of the sets to consider
- `q`: an object, the other set.
- `epsilon`: an atom used to define the amount of inequality allowed.
  This must be a positive value. Default is 0.005

**Returns:** An integer,

- 1 when p > (q + epsilon) : P is definitely greater than q.
- -1 when p < (q - epsilon) : P is definitely less than q.
- 0 when p >= (q - epsilon) and p <= (q + epsilon) : p and q are approximately equal.

This can be used to see if two numbers are near enough to each other.

Also, because of the way floating point numbers are stored, it not always possible
express every real number exactly, especially after a series of arithmetic
operations. You can use `approx` to see if two floating point numbers
are almost the same value.

If `p` and `q` are both sequences, they must be the same length as each other.

If `p` or `q` is a sequence, but the other is not, then the result is a
sequence of results whose length is the same as the sequence argument.

**Example:**

```euphoria
? approx(10, 33.33 * 30.01 / 100)
          --> 0 because 10 and 10.002333 are within 0.005 of each other
? approx(10, 10.001)
          --> 0 because 10 and 10.001 are within 0.005 of each other
? approx(10, {10.001,9.999, 9.98, 10.04})
          --> {0,0,1,-1}
? approx({10.001,9.999, 9.98, 10.04}, 10)
          --> {0,0,-1,1}
? approx({10.001,{9.999, 10.01}, 9.98, 10.04}, {10.01,9.99, 9.8, 10.4})
          --> {-1,{1,1},1,-1}
? approx(23,32, 10)
          --> 0 because 23 and 32 are within 10 of each other.
```

### powof2

```euphoria
function powof2(object p)
```

Tests for power of 2.

**Parameters:**

- `p`: an object. The item to test. This can be an integer, atom or sequence.

**Returns:** An integer,

- 1 for each item in `p` that is a power of two (like  `2,4,8,16,32, ...`)
- 0 for each item in `p` that is **not** a power of two (like `0, 3, 54.322, -2`)

**Example:**

```euphoria
for i = 1 to 10 do
  ? {i, powof2(i)}
end for
-- output ...
-- {1,1}
-- {2,1}
-- {3,0}
-- {4,1}
-- {5,0}
-- {6,0}
-- {7,0}
-- {8,1}
-- {9,0}
-- {10,0}
```

### is_even

```euphoria
function is_even(integer test_integer)
```

Tests if the supplied integer is a even or odd number.

**Parameters:**

- `test_integer`: an integer. The item to test.

**Returns:** An integer,

- 1 if its even.
- 0 if its odd.

**Example:**

```euphoria
for i = 1 to 10 do
  ? {i, is_even(i)}
end for
-- output ...
-- {1,0}
-- {2,1}
-- {3,0}
-- {4,1}
-- {5,0}
-- {6,1}
-- {7,0}
-- {8,1}
-- {9,0}
-- {10,1}
```

### is_even_obj

```euphoria
function is_even_obj(object test_object)
```

Tests if the supplied Neuphoria object is even or odd.

**Parameters:**

- `test_object`: any Neuphoria object. The item to test.

**Returns:** An object,

- If `test_object` is an integer...
  - 1 if its even.
  - 0 if its odd.
- Otherwise if `test_object` is an atom this always returns 0
- otherwise if `test_object` is an sequence it tests each element recursively, returning a
  sequence of the same structure containing ones and zeros for each element. A
  1 means that the element at this position was even otherwise it was odd.

**Example 1:**

```euphoria
for i = 1 to 5 do
  ? {i, is_even_obj(i)}
end for
-- output ...
-- {1,0}
-- {2,1}
-- {3,0}
-- {4,1}
-- {5,0}
```

**Example 2:**

```euphoria
? is_even_obj(3.4) --> 0
```

**Example 3:**

```euphoria
? is_even_obj({{1,2,3}, {{4,5},6,{7,8}},9}) --> {{0,1,0},{{1,0},1,{0,1}},0}
```

[`E`]: mathcons.md#constants
[`PI`]: mathcons.md#constants
[`and_bits`]: #and_bits
[`arccos`]: #arccos
[`arccosh`]: #arccosh
[`arcsin`]: #arcsin
[`arcsinh`]: #arcsinh
[`arctan`]: #arctan
[`arctanh`]: #arctanh
[`ceil`]: #ceil
[`compare`]: search.md#compare
[`cos`]: #cos
[`cosh`]: #cosh
[`deg2rad`]: #deg2rad
[`exp`]: #exp
[`flatten`]: sequence.md#flatten
[`floor`]: #floor
[`frac`]: #frac
[`int_to_bits`]: convert.md#int_to_bits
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
[`std/mathcons.e`]: mathcons.md
[`std/rand.e`]: rand.md
[`sum`]: #sum
[`tan`]: #tan
[`tanh`]: #tanh
[`trunc`]: #trunc
[`xor_bits`]: #xor_bits

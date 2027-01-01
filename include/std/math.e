--****
-- # Math
namespace math

public include std/rand.e
public include std/mathcons.e
include std/error.e

type trig_range(object x)
--  values passed to arccos and arcsin must be [-1,+1]
	if atom(x) then
		return x >= -1 and x <= 1
	else
		for i = 1 to length(x) do
			if not trig_range(x[i]) then
				return 0
			end if
		end for
		return 1
	end if
end type


--****
-- ## Sign and size

--**
-- Gives a number without its sign.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? abs(-12.5)              -- 12.5
-- ? abs({10, -12, {-3}})    -- {10, 12, {3}}
-- ```
--
-- See Also:
-- [`sign`]

public function abs(object a)
	object t
	if atom(a) then
		if a >= 0 then
			return a
		else
			return - a
		end if
	end if
	for i = 1 to length(a) do
		t = a[i]
		if atom(t) then
			if t < 0 then
				a[i] = - t
			end if
		else
			a[i] = abs(t)
		end if
	end for
	return a
end function

--**
-- Says whether a number is above or below 0.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
--
-- Returns:
-- 1, 0 or -1, for each number.
--
-- Example:
-- ```
-- ? sign(5)               -- 1
-- ? sign({-3, 0, 2.5})    -- {-1, 0, 1}
-- ```
--
-- See Also:
-- [`abs`], [`compare`]

public function sign(object a)
	-- small so normally it will be inlined 
	return (a > 0) - (a < 0)
end function

--**
-- Gives the larger of two values. It compares them as [`compare`] does, so they can also be texts.
--
-- Parameters:
-- - `objA`, `objB`: the two values
--
-- Example:
-- ```
-- ? larger_of(10, 15.4)          -- 15.4
-- ? larger_of("cat", "dog")      -- "dog"
-- ```
--
-- See Also:
-- [`smaller_of`], [`max`]

public function larger_of(object objA, object objB)

	if compare(objA, objB) > 0 then
		return objA
	else
		return objB
	end if
end function

--**
-- Gives the smaller of two values. It compares them as [`compare`] does, so they can also be texts.
--
-- Parameters:
-- - `objA`, `objB`: the two values
--
-- Example:
-- ```
-- ? smaller_of(10, 15.4)          -- 10
-- ? smaller_of("cat", "dog")      -- "cat"
-- ```
--
-- See Also:
-- [`larger_of`], [`min`]

public function smaller_of(object objA, object objB)
	if compare(objA, objB) < 0 then
		return objA
	else
		return objB
	end if
end function

--**
-- Gives the largest number in a sequence, at any depth.
--
-- Parameters:
-- - `a`: the sequence. If it is empty, the result is [`MINF`]
--
-- Example:
-- ```
-- ? max({10, {15.4, 2}, 3})      -- 15.4
-- ```
--
-- See Also:
-- [`min`], [`larger_of`]

public function max(object a)
	atom b, c
	if atom(a) then
		return a
	end if
	b = mathcons:MINF
	for i = 1 to length(a) do
		c = max(a[i])
		if c > b then
			b = c
		end if
	end for
	return b
end function

--**
-- Gives the smallest number in a sequence, at any depth.
--
-- Parameters:
-- - `a`: the sequence. If it is empty, the result is [`PINF`]
--
-- Example:
-- ```
-- ? min({10, {15.4, 2}, 3})      -- 2
-- ```
--
-- See Also:
-- [`max`], [`smaller_of`]

public function min(object a)
	atom b, c
	if atom(a) then
			return a
	end if
	b = mathcons:PINF
	for i = 1 to length(a) do
		c = min(a[i])
			if c < b then
				b = c
		end if
	end for
	return b
end function

--**
-- Keeps a value between two limits.
--
-- Parameters:
-- - `item`: the value
-- - `range_limits`: `{lowest, highest}`
--
-- Returns:
-- The value, or the limit that it is past.
--
-- Example:
-- ```
-- ? ensure_in_range(50, {1, 100})       -- 50
-- ? ensure_in_range(250, {1, 100})      -- 100
-- ? ensure_in_range(-3, {1, 100})       -- 1
-- ```
--
-- See Also:
-- [`ensure_in_list`]

public function ensure_in_range(object item, sequence range_limits)
	if length(range_limits) < 2 then
		return item
	end if
	
	if eu:compare(item, range_limits[1]) < 0 then
		return range_limits[1]
	end if
	if eu:compare(item, range_limits[$]) > 0 then
		return range_limits[$]
	end if
	return item
end function

--**
-- Keeps a value to those in a list.
--
-- Parameters:
-- - `item`: the value
-- - `list`: what it can be
-- - `default`: the position in the list of what you get if it is not there
--
-- Example:
-- ```
-- ? ensure_in_list("red", {"blue", "red"})            -- "red"
-- ? ensure_in_list("pink", {"blue", "red"})           -- "blue"
-- ? ensure_in_list("pink", {"blue", "red"}, 2)        -- "red"
-- ```
--
-- See Also:
-- [`ensure_in_range`]

public function ensure_in_list(object item, sequence list, integer default=1)
	if length(list) = 0 then
		return item
	end if
	if find(item, list) = 0 then
		if default>=1 and default<=length(list) then
		    return list[default]
		else
			return list[1]
		end if
	end if
	return item
end function

--****
-- ## Rounding and dividing

--****
-- Built-in: function remainder(object dividend, object divisor)
-- Gives what is left after a division. `a % b` is a shorter way to write it.
--
-- Parameters:
-- - `dividend`: the number that is divided, or a sequence of numbers
-- - `divisor`: what it is divided by, or a sequence of numbers
--
-- Returns:
-- What is left. It has the sign of `dividend`. With [`mod`] it has the sign of `divisor`. They are
-- the same if both numbers have the same sign.
--
-- Errors:
-- The program stops if `divisor` is 0.
--
-- Example:
-- ```
-- ? remainder(9, 4)               -- 1
-- ? 9 % 4                         -- 1
-- ? remainder(-7, 3)              -- -1
-- ? mod(-7, 3)                    -- 2
-- ? remainder(5.5, 2)             -- 1.5
-- ? remainder({17, 12}, 16)       -- {1, 12}
-- ```
--
-- See Also:
-- [`mod`], [`floor`]


--**
-- Gives what is left after a division, so that it is never below 0 if `y` is above 0. You can use it
-- to go around: after the last hour of the day comes the first.
--
-- Parameters:
-- - `x`: the number that is divided, or a sequence of numbers
-- - `y`: what it is divided by, or a sequence of numbers
--
-- Returns:
-- What is left. It has the sign of `y`.
--
-- Errors:
-- The program stops if `y` is 0.
--
-- Example:
-- ```
-- ? mod(9, 4)            -- 1
-- ? mod(-7, 3)           -- 2
-- ? mod(22 + 5, 24)      -- 3
-- ? mod(2 - 5, 24)       -- 21
-- ```
--
-- See Also:
-- [`remainder`]

public function mod(object x, object y)
	if equal(sign(x), sign(y)) then
		return remainder(x,y)
	end if
	return x - y * floor(x / y)
end function

--**
-- Leaves out what is after the decimal point.
--
-- Parameters:
-- - `x`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? trunc(9.4)              -- 9
-- ? trunc({-3.5, 5.5})      -- {-3, 5}
-- ```
--
-- See Also:
-- [`floor`], [`round`], [`frac`]
public function trunc(object x)
	return sign(x) * floor(abs(x))
end function


--**
-- Gives only what is after the decimal point.
--
-- Parameters:
-- - `x`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? frac(9.4)              -- 0.4
-- ? frac({-3.5, 7})        -- {-0.5, 0}
-- ```
--
-- See Also:
-- [`trunc`]

public function frac(object x)
	object temp = abs(x)
	return sign(x) * (temp - floor(temp))
end function


--**
-- Says how many times you need `b` to hold `a`: a division, rounded up. For one that is rounded
-- down, use `floor(a / b)`.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
-- - `b`: a number, or a sequence of numbers. Its sign does not count
--
-- Returns:
-- The number, with the sign of `a`.
--
-- Errors:
-- The program stops if `b` is 0.
--
-- Example:
-- ```
-- -- how many envelopes for 101 cards, if 5 go in one?
-- ? intdiv(101, 5)      -- 21
-- ```
--
-- See Also:
-- [`ceil`], [`floor`]

public function intdiv(object a, object b)	
	return sign(a)*ceil(abs(a)/abs(b))
end function

--****
-- Built-in: function floor(object value)
-- Rounds down to a whole number.
--
-- Parameters:
-- - `value`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? floor({0.5, 9.99, 100})      -- {0, 9, 100}
-- ? floor(-1.6)                  -- -2
-- ```
--
-- See Also:
-- [`ceil`], [`round`], [`trunc`]

--**
-- Rounds up to a whole number.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? ceil({0.5, 9.01, 100})      -- {1, 10, 100}
-- ? ceil(-1.6)                  -- -1
-- ```
--
-- See Also:
-- [`floor`], [`round`]

public function ceil(object a)
	return -floor(-a)
end function

--**
-- Rounds to the nearest whole number, or to the nearest tenth, hundredth and so on.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
-- - `precision`: 10 for one digit after the decimal point, 100 for two, and so on. With 1/10 it
--   rounds to tens
--
-- Example:
-- ```
-- ? round(5.5)                     -- 6
-- ? round(12.2512, 100)            -- 12.25
-- ? round({4.12, -5.87}, 10)       -- {4.1, -5.9}
-- ? round(1234, 1 / 100)           -- 1200
-- ```
--
-- See Also:
-- [`floor`], [`ceil`], [`trunc`]

public function round(object a, object precision=1)
	integer len
	sequence s
	object t, u

	precision = abs(precision)
	if atom(a) then
		if atom(precision) then
			return floor(0.5 + (a * precision )) / precision
		end if
		len = length(precision)
		s = repeat(0, len)
		for i = 1 to len do
			t = precision[i]
			if atom (t) then
				s[i] = floor( 0.5 + (a * t)) / t
			else
				s[i] = round(a, t)
			end if
		end for
		return s
	elsif atom(precision) then
		len = length(a)
		s = repeat(0, len)
		for i = 1 to len do
			t = a[i]
			if atom(t) then
				s[i] = floor(0.5 + (t * precision)) / precision
			else
				s[i] = round(t, precision)
			end if
		end for
		return s
	end if
	len = length(a)
	if len != length(precision) then
		error:crash("The lengths of the two supplied sequences do not match.")
	end if
	s = repeat(0, len)
	for i = 1 to len do
		t = precision[i]
		if atom(t) then
			u = a[i]
			if atom(u) then
				s[i] = floor(0.5 + (u * t)) / t
			else
				s[i] = round(u, t)
			end if
		else
			s[i] = round(a[i], t)
		end if
	end for
	return s
end function

--****
-- ## Angles
--
-- All of these use radians: half a circle is [`PI`]. To write an angle in degrees, use
-- [`deg2rad`].

--****
-- Built-in: function arctan(object tangent)
-- Gives the angle that has this tangent, between `-PI / 2` and `PI / 2`.
--
-- Parameters:
-- - `tangent`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? arctan(1)               -- 0.785398
-- ? rad2deg(arctan(1))      -- 45
-- ```
--
-- See Also:
-- [`atan2`], [`tan`], [`arcsin`], [`arccos`]

--****
-- Built-in: function tan(object angle)
-- Gives the tangent of an angle.
--
-- Parameters:
-- - `angle`: an angle in radians, or a sequence of them
--
-- Example:
-- ```
-- ? tan(1)                 -- 1.557408
-- ? tan(deg2rad(45))       -- 1
-- ```
--
-- See Also:
-- [`arctan`], [`sin`], [`cos`]

--****
-- Built-in: function cos(object angle)
-- Gives the cosine of an angle.
--
-- Parameters:
-- - `angle`: an angle in radians, or a sequence of them
--
-- Example:
-- ```
-- ? cos({0, PI})           -- {1, -1}
-- ? cos(deg2rad(60))       -- 0.5
-- ```
--
-- See Also:
-- [`arccos`], [`sin`], [`tan`]

--****
-- Built-in: function sin(object angle)
-- Gives the sine of an angle.
--
-- Parameters:
-- - `angle`: an angle in radians, or a sequence of them
--
-- Example:
-- ```
-- ? sin({0, PI / 2})       -- {0, 1}
-- ? sin(deg2rad(30))       -- 0.5
-- ```
--
-- See Also:
-- [`arcsin`], [`cos`], [`tan`]

--**
-- Gives the angle that has this cosine, between 0 and `PI`.
--
-- Parameters:
-- - `x`: a number from -1 to 1, or a sequence of them
--
-- Errors:
-- The program stops for another number.
--
-- Example:
-- ```
-- ? arccos({-1, 0, 1})      -- {3.141593, 1.570796, 0}
-- ```
--
-- See Also:
-- [`cos`], [`arcsin`], [`arctan`]

public function arccos(trig_range x)
--  returns angle in radians
	return mathcons:HALFPI - 2 * arctan(x / (1.0 + sqrt(1.0 - x * x)))
end function

--**
-- Gives the angle that has this sine, between `-PI / 2` and `PI / 2`.
--
-- Parameters:
-- - `x`: a number from -1 to 1, or a sequence of them
--
-- Errors:
-- The program stops for another number.
--
-- Example:
-- ```
-- ? arcsin({-1, 0, 1})      -- {-1.570796, 0, 1.570796}
-- ```
--
-- See Also:
-- [`sin`], [`arccos`], [`arctan`]

public function arcsin(trig_range x)
--  returns angle in radians
	return 2 * arctan(x / (1.0 + sqrt(1.0 - x * x)))
end function

--**
-- Gives the direction from the point `{0, 0}` to another point, as an angle from `-PI` to `PI`.
--
-- Parameters:
-- - `y`, `x`: the point. Note that `y` comes first
--
-- Example:
-- ```
-- ? rad2deg(atan2(1, 1))        -- 45
-- ? rad2deg(atan2(1, 0))        -- 90
-- ? rad2deg(atan2(0, -1))       -- 180
-- ? rad2deg(atan2(-1, -1))      -- -135
-- ```
--
-- See Also:
-- [`arctan`]

public function atan2(atom y, atom x)
	if x > 0 then
		return arctan(y/x)
	elsif x < 0 then
		if y < 0 then
			return arctan(y/x) - mathcons:PI
		else
			return arctan(y/x) + mathcons:PI
		end if
	elsif y > 0 then
		return mathcons:HALFPI
	elsif y < 0 then
		return -(mathcons:HALFPI)
	else
		return 0
	end if
end function

--**
-- Changes radians into degrees.
--
-- Parameters:
-- - `x`: an angle, or a sequence of them
--
-- Example:
-- ```
-- ? rad2deg(PI)      -- 180
-- ```
--
-- See Also:
-- [`deg2rad`]

public function rad2deg (object x)
   return x * mathcons:RADIANS_TO_DEGREES
end function

--**
-- Changes degrees into radians.
--
-- Parameters:
-- - `x`: an angle, or a sequence of them
--
-- Example:
-- ```
-- ? deg2rad(180)      -- 3.141593
-- ```
--
-- See Also:
-- [`rad2deg`]

public function deg2rad (object x)
   return x * mathcons:DEGREES_TO_RADIANS
end function

--****
-- ## Powers and logarithms

--****
-- Built-in: function log(object value)
-- Gives the natural logarithm: the power to which [`E`] must be raised to get this number.
--
-- Parameters:
-- - `value`: a number above 0, or a sequence of them
--
-- Errors:
-- The program stops for a number that is not above 0.
--
-- Example:
-- ```
-- ? log(100)               -- 4.60517
-- ? log(8) / log(2)        -- 3
-- ```
--
-- See Also:
-- [`log10`], [`exp`]

--**
-- Gives the logarithm with base 10: the power to which 10 must be raised to get this number.
--
-- Parameters:
-- - `x1`: a number above 0, or a sequence of them
--
-- Errors:
-- The program stops for a number that is not above 0.
--
-- Example:
-- ```
-- ? log10(1000)      -- 3
-- ? log10(12)        -- 1.0791812
-- ```
--
-- See Also:
-- [`log`]

public function log10(object x1)
	return log(x1) * mathcons:INVLN10
end function

--**
-- Raises [`E`] to a power.
--
-- Parameters:
-- - `x`: the power, or a sequence of them. From 710 on, the result is too large for a number
--
-- Example:
-- ```
-- ? exp(1)           -- 2.718282
-- ? exp({0, 2})      -- {1, 7.389056}
-- ```
--
-- See Also:
-- [`log`], [`power`]

public function exp(object x)
	return power( mathcons:E, x)
end function

--****
-- Built-in: function power(object base, object exponent)
-- Raises a number to a power.
--
-- Parameters:
-- - `base`: a number, or a sequence of numbers
-- - `exponent`: the power, or a sequence of powers
--
-- Errors:
-- The program stops if `base` is 0 and `exponent` is 0 or less, or if `base` is below 0 and
-- `exponent` is not a whole number.
--
-- Example:
-- ```
-- ? power(5, 2)                -- 25
-- ? power(9, 0.5)              -- 3
-- ? power(2, {1, 2, 3, 4})     -- {2, 4, 8, 16}
-- ? power({1, 2, 3}, 2)        -- {1, 4, 9}
-- ```
--
-- See Also:
-- [`sqrt`], [`exp`], [`log`]

--****
-- Built-in: function sqrt(object value)
-- Gives the square root of a number.
--
-- Parameters:
-- - `value`: a number, or a sequence of numbers
--
-- Errors:
-- The program stops for a number below 0.
--
-- Example:
-- ```
-- ? sqrt(16)           -- 4
-- ? sqrt({2, 9})       -- {1.414214, 3}
-- ```
--
-- See Also:
-- [`power`]

-- the number of steps after which a Fibonacci number is infinite, with room to spare for
-- the largest atoms (80 bits)
constant ALL_INFINITE = 30_000

--**
-- Gives a number from the row of Fibonacci: 1, 1, 2, 3, 5, 8, in which each is the sum of the two
-- before it.
--
-- Parameters:
-- - `i`: which one. Up to 78 the result is exact
--
-- Example:
-- ```
-- ? fib(6)      -- 8
-- ```
public function fib(integer i)
	atom number = 0, following = 1, sum
	if i > ALL_INFINITE then
		i = ALL_INFINITE
	end if
	for n = 1 to i do
		sum = number + following
		number = following
		following = sum
	end for
	return number
end function

--****
-- ## Hyperbolic functions

--**
-- Gives the hyperbolic cosine.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? cosh(LN2)      -- 1.25
-- ```
--
-- See Also:
-- [`arccosh`], [`sinh`], [`tanh`]

public function cosh(object a)
    return (exp(a)+exp(-a))/2
end function

--**
-- Gives the hyperbolic sine.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? sinh(LN2)      -- 0.75
-- ```
--
-- See Also:
-- [`arcsinh`], [`cosh`], [`tanh`]

public function sinh(object a)
    return (exp(a)-exp(-a))/2
end function

--**
-- Gives the hyperbolic tangent, a number between -1 and 1.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? tanh(LN2)      -- 0.6
-- ```
--
-- See Also:
-- [`arctanh`], [`sinh`], [`cosh`]

public function tanh(object a)
    return sinh(a)/cosh(a)
end function

--**
-- Gives the number that has this hyperbolic sine.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? arcsinh(0.75)      -- 0.693147
-- ```
--
-- See Also:
-- [`sinh`]

public function arcsinh(object a)
    return log(a+sqrt(1+a*a))
end function

type not_below_1(object x)
    if atom(x) then
        return x>=1.0
    end if
    for i=1 to length(x) do
        if not not_below_1(x[i]) then
            return 0
        end if
    end for
    return 1
end type

--**
-- Gives the number that has this hyperbolic cosine.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
--
-- Errors:
-- The program stops for a number below 1.
--
-- Example:
-- ```
-- ? arccosh(1.25)      -- 0.693147
-- ```
--
-- See Also:
-- [`cosh`]

public function arccosh(not_below_1 a)
    return log(a+sqrt(a*a-1))
end function

type abs_below_1(object x)
    if atom(x) then
        return x>-1.0 and x<1.0
    end if
    for i=1 to length(x) do
        if not abs_below_1(x[i]) then
            return 0
        end if
    end for
    return 1
end type

--**
-- Gives the number that has this hyperbolic tangent.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
--
-- Errors:
-- The program stops for a number that is not between -1 and 1.
--
-- Example:
-- ```
-- ? arctanh(0.6)      -- 0.693147
-- ```
--
-- See Also:
-- [`tanh`]

public function arctanh(abs_below_1 a)
    return log((1+a)/(1-a))/2
end function

--****
-- ## Adding up

--**
-- Adds up all numbers in a sequence, at any depth.
--
-- Parameters:
-- - `a`: the sequence. If it is empty, the result is 0
--
-- Example:
-- ```
-- ? sum({10, 20, 30})             -- 60
-- ? sum({10.5, {11.2}, 8.1})      -- 29.8
-- ```
--
-- See Also:
-- [`product`]

public function sum(object a)
	atom b
	if atom(a) then
		return a
	end if
	b = 0
	for i = 1 to length(a) do
		if atom(a[i]) then
			b += a[i]
		else
			b += sum(a[i])
		end if
	end for
	return b
end function

--**
-- Multiplies all numbers in a sequence, at any depth.
--
-- Parameters:
-- - `a`: the sequence. If it is empty, the result is 1
--
-- Example:
-- ```
-- ? product({10, 20, 30})      -- 6000
-- ```
--
-- See Also:
-- [`sum`]

public function product(object a)
	atom b
	if atom(a) then
		return a
	end if
	b = 1
	for i = 1 to length(a) do
		if atom(a[i]) then
			b *= a[i]
		else
			b *= product(a[i])
		end if
	end for
	return b
end function


--**
-- Takes all numbers in a sequence together with [`or_bits`], at any depth.
--
-- Parameters:
-- - `a`: the sequence
--
-- Example:
-- ```
-- ? or_all({0b0001, 0b0100, 0b0101})      -- 0b0101
-- ```
--
-- See Also:
-- [`or_bits`]

public function or_all	(object a)
	atom b
	if atom(a) then
		return a
	end if
	b = 0
	for i = 1 to length(a) do
		if atom(a[i]) then
			b = or_bits(b, a[i])
		else
			b = or_bits(b, or_all(a[i]))
		end if
	end for
	return b
end function

--****
-- ## Bits
--
-- These look at a number as a row of 64 bits. The number must be a whole one that fits in them. In
-- -1 all bits are 1. To see the bits of a number, use [`int_to_bits`], or `%x` in [`printf`].

--****
-- Built-in: function and_bits(object a, object b)
-- Keeps the bits that are 1 in both numbers.
--
-- Parameters:
-- - `a`, `b`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? and_bits(0b1100, 0b1010)            -- 0b1000
-- ? and_bits(#FF, {#1234, #5678})       -- {#34, #78}
-- ```
--
-- See Also:
-- [`or_bits`], [`xor_bits`], [`not_bits`]

--****
-- Built-in: function xor_bits(object a, object b)
-- Keeps the bits that are 1 in one of the numbers, and not in the other.
--
-- Parameters:
-- - `a`, `b`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? xor_bits(0b1100, 0b1010)      -- 0b0110
-- ```
--
-- See Also:
-- [`and_bits`], [`or_bits`], [`not_bits`]

--****
-- Built-in: function or_bits(object a, object b)
-- Keeps the bits that are 1 in at least one of the numbers.
--
-- Parameters:
-- - `a`, `b`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? or_bits(0b1100, 0b1010)      -- 0b1110
-- ```
--
-- See Also:
-- [`and_bits`], [`xor_bits`], [`not_bits`], [`or_all`]

--****
-- Built-in: function not_bits(object a)
-- Turns each bit around: 1 becomes 0, and 0 becomes 1. The result is the same as `-a - 1`.
--
-- Parameters:
-- - `a`: a number, or a sequence of numbers
--
-- Example:
-- ```
-- ? not_bits(7)                          -- -8
-- ? and_bits(0b1111, not_bits(0b0100))   -- 0b1011
-- ```
--
-- See Also:
-- [`and_bits`], [`or_bits`], [`xor_bits`]

--**
-- Moves the bits of a number to the left or to the right. What falls off is lost, and zeros come in.
-- It works with the lowest 32 bits only.
--
-- Parameters:
-- - `source_number`: a number, or a sequence of numbers
-- - `shift_distance`: how many places. Below 0 it goes to the left, and above 0 to the right
--
-- Returns:
-- A number from 0 to #FFFFFFFF, or a sequence of them.
--
-- Example:
-- ```
-- ? shift_bits(0b0111, -2)        -- 0b11100
-- ? shift_bits(0b11100, 2)        -- 0b0111
-- ? shift_bits({48, 121}, 2)      -- {12, 30}
-- ```
--
-- See Also:
-- [`rotate_bits`]

public function shift_bits(object source_number, integer shift_distance)

	if sequence(source_number) then
		for i = 1 to length(source_number) do
			source_number[i] = shift_bits(source_number[i], shift_distance)
		end for
		return source_number
	end if
	source_number = and_bits(source_number, 0xFFFFFFFF)
	if shift_distance = 0 then
		return source_number
	end if
	
	if shift_distance < 0 then
		source_number *= power(2, -shift_distance)
	else
		integer lSigned = 0
		-- Check for the sign bit so we don't propagate it.
		if and_bits(source_number, 0x80000000) then
			lSigned = 1
			source_number = and_bits(source_number, 0x7FFFFFFF)
		end if
		source_number /= power(2, shift_distance)
		if lSigned and shift_distance < 32 then
			-- Put back the sign bit now shifted
			source_number = or_bits(source_number, power(2, 31-shift_distance))
		end if
	end if
	
	return and_bits(source_number, 0xFFFFFFFF)
end function

--**
-- Moves the bits of a number to the left or to the right. What falls off at one end comes back at
-- the other. It works with the lowest 32 bits only.
--
-- Parameters:
-- - `source_number`: a number, or a sequence of numbers
-- - `shift_distance`: how many places. Below 0 it goes to the left, and above 0 to the right
--
-- Returns:
-- A number from 0 to #FFFFFFFF, or a sequence of them.
--
-- Example:
-- ```
-- ? rotate_bits(#12345678, -4)      -- #23456781
-- ? rotate_bits(#12345678, 4)       -- #81234567
-- ```
--
-- See Also:
-- [`shift_bits`]

public function rotate_bits(object source_number, integer shift_distance)
	atom lTemp
	atom lSave
	integer lRest
	
	if sequence(source_number) then
		for i = 1 to length(source_number) do
			source_number[i] = rotate_bits(source_number[i], shift_distance)
		end for
		return source_number
	end if
	
	source_number = and_bits(source_number, 0xFFFFFFFF)
	if shift_distance = 0 then
		return source_number
	end if

	if shift_distance < 0 then
		lSave = not_bits(power(2, 32 + shift_distance) - 1) 	
		lRest = 32 + shift_distance
	else
		lSave = power(2, shift_distance) - 1
		lRest = shift_distance - 32
	end if
	
	lTemp = shift_bits(and_bits(source_number, lSave), lRest)
	source_number = shift_bits(source_number, shift_distance)
	return or_bits(source_number, lTemp)
end function

--****
-- ## More functions

--**
-- Gives the largest whole number by which two numbers can both be divided.
--
-- Parameters:
-- - `p`, `q`: the two numbers. Their signs and what is after the decimal point do not count
--
-- Returns:
-- The number. If one of the two is 0, it is the other one.
--
-- Example:
-- ```
-- ? gcd(12, 18)      -- 6
-- ? gcd(-114, 0)     -- 114
-- ```

public function gcd(atom p, atom q)
	atom r

	-- Both arguments must be positive.	
	if p < 0 then
		p = -p
	end if
	if q < 0 then
		q = -q
	end if
	
	-- Strip off any fractional part.
	p = floor(p)
	q = floor(q)
	
	-- Ensure that 'p' is not smaller than 'q'
	if p < q then
		r = p
		p = q
		q = r
	end if
	
	-- Special case.
	if q = 0 then
		return p
	end if

	-- repeat until I get a remainder less than 2.
    while r > 1 with entry do
    	-- set up next cycle using denominator and remainder from previous cycle.
		p = q
		q = r
	entry
		-- get remainder after dividing p by q
		r = remainder(p, q)
    end while
    
	if r = 1 then
		return 1
	else
		return q
	end if
end function



--**
-- Compares two numbers, and takes them as equal if they are close enough. After a calculation, two
-- numbers that should be the same can differ a little.
--
-- Parameters:
-- - `p`, `q`: a number, or a sequence of numbers. Two sequences must have the same length
-- - `epsilon`: how much they can differ
--
-- Returns:
-- 0 if they are close enough, 1 if `p` is larger, or -1 if it is smaller. For sequences it is a
-- sequence of these.
--
-- Errors:
-- The program stops if two sequences have different lengths.
--
-- Example:
-- ```
-- ? 0.1 + 0.2 = 0.3                    -- 0
-- ? approx(0.1 + 0.2, 0.3)             -- 0
-- ? approx(10, {10.001, 9.9, 10.1})    -- {0, 1, -1}
-- ? approx(23, 32, 10)                 -- 0
-- ```
--
-- See Also:
-- [`compare`]
public function approx(object p, object q, atom epsilon = 0.005)

	if sequence(p) then
		if sequence(q) then
			if length(p) != length(q) then
				error:crash("approx(): Sequence arguments must be the same length")
			end if
			for i = 1 to length(p) do
				p[i] = approx(p[i], q[i], epsilon)
			end for
			return p
		else
			for i = 1 to length(p) do
				p[i] = approx(p[i], q, epsilon)
			end for
			return p
		end if
	elsif sequence(q) then
			for i = 1 to length(q) do
				q[i] = approx(p, q[i], epsilon)
			end for
			return q
	else
		if p > (q + epsilon) then
			return 1
		end if
		
		if p < (q - epsilon) then
			return -1
		end if
	
		return 0
	end if
end function

-- a power of two
constant MANY_BITS = #40000000

--**
-- Says whether a number is a power of two: 1, 2, 4, 8, 16 and so on.
--
-- Parameters:
-- - `p`: a number, or a sequence of numbers
--
-- Returns:
-- 1 or 0, for each number.
--
-- Example:
-- ```
-- ? powof2({1, 2, 3, 4, 5})      -- {1, 1, 0, 1, 0}
-- ```

public function powof2(object p)
	if sequence(p) then
		for i = 1 to length(p) do
			p[i] = powof2(p[i])
		end for
		return p
	end if
	if p < 1 or p != floor(p) then
		return 0
	end if
	-- too large for an integer: a smaller one with the same digits in binary
	while not integer(p) do
		p /= MANY_BITS
		if p != floor(p) then
			return 0
		end if
	end while
	integer whole = p -- so that taking one from it is exact
	return and_bits(whole, whole - 1) = 0
end function


--**
-- Says whether a whole number is even.
--
-- Parameters:
-- - `test_integer`: the number
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- ? is_even(12)      -- 1
-- ? is_even(7)       -- 0
-- ```
--
-- See Also:
-- [`is_even_obj`]
public function is_even(integer test_integer)
	return (and_bits(test_integer, 1) = 0)
end function

--**
-- Says whether a number is even, also for a sequence of numbers.
--
-- Parameters:
-- - `test_object`: a number, or a sequence of numbers
--
-- Returns:
-- 1 or 0, for each number. It is 0 for one that is not whole.
--
-- Example:
-- ```
-- ? is_even_obj({1, 2, {3, 4.5, 6}})      -- {0, 1, {0, 0, 1}}
-- ```
--
-- See Also:
-- [`is_even`]
public function is_even_obj(object test_object)
	if atom(test_object) then
		if integer(test_object) then
			return (and_bits(test_object, 1) = 0)
		end if
		return 0
	end if
	for i = 1 to length(test_object) do
		test_object[i] = is_even_obj(test_object[i])
	end for
	
	return test_object
end function


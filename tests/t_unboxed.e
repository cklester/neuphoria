-- Atoms inside a routine. neuc keeps many of them out of memory (see
-- source/unbox.e): the results must be those of the interpreter, and an
-- integer must stay an integer for as long as it fits.
include std/unittest.e
include std/math.e
include std/dll.e

constant BIG = 4611686018427387903 -- the largest 64-bit integer: 2^62 - 1
constant SMALLEST = -4611686018427387904
constant WIDE = sizeof(C_POINTER) = 8

function id(atom x)
	return x
end function

-- a routine that keeps x and y out of memory, and gives everything back in a sequence
function sums(atom a, atom b)
	atom x = a, y = b, total = 0
	for i = 1 to 3 do
		total = total + x * y - x / 2
		x = x + 0.5
		y = y - x * 0.25
	end for
	return {total, x, y}
end function
test_equal("sums of integers", {-10.5625, 4.5, -2.5}, sums(3, 0.5))
test_equal("sums of decimals", {-6.390625, 1.75, -2.9375}, sums(0.25, -2))

function grow(atom start, integer times)
	atom x = start
	for i = 1 to times do
		x = x + x
	end for
	return x
end function
test_equal("doubling an integer", 1024, grow(1, 10))
test_true("still an integer", integer(grow(1, 10)))
test_equal("doubling past the integers", power(2, 100), grow(1, 100))
test_false("no longer an integer", integer(grow(1, 100)))
test_equal("doubling below the integers", -power(2, 100), grow(-1, 100))

function multiply_up(atom f, integer times)
	atom x = 1, y = 0
	for i = 1 to times do
		x = x * f
		y = y + x / 4
	end for
	return {x, y}
end function
test_equal("powers of 3", {3486784401, 1307544150}, multiply_up(3, 20))
test_equal("powers of 1.5", {7.59375, 4.9453125}, multiply_up(1.5, 5))
test_equal("powers of -2.5", {1525.87890625, 272.2998046875}, multiply_up(-2.5, 8))

function edges(atom a, atom b)
	atom plus = a + b, minus = a - b, times = a * b, neg = -a, next = a + 1, half = a / 2
	atom p = plus * 1, m = minus * 1, t = times * 1, n = neg * 1, x = next * 1, h = half * 1
	return {p, m, t, n, x, h}
end function

function product_of(atom a, atom b)
	atom p = a * b, q = p + 0
	return q
end function

if WIDE then
	test_equal("edges 1", {BIG + 1, BIG - 1, BIG, -BIG, power(2, 62), power(2, 61)}, edges(BIG, 1))
	test_equal("edges 2", {SMALLEST - 1, SMALLEST + 1, SMALLEST, power(2, 62), SMALLEST + 1, -power(2, 61)},
		edges(SMALLEST, 1))
	-- exact, where a double would have to round: (2^52 + 1) * 1023
	test_equal("exact product", "4607182418800018431", sprintf("%d", product_of(4503599627370497, 1023)))
	test_equal("exact sum", "4611686018427387903", sprintf("%d", product_of(1, BIG)))
end if

-- 2^62 is one more than fits an integer
function square_twice(atom a)
	atom s = a * a
	atom r = s + s
	return r
end function
test_equal("2^62 + 2^62", power(2, 63), square_twice(2147483648))
test_equal("2^30 * 2^32 + itself", power(2, 63), product_of(1073741824, 4294967296) * 2)
object product = id(2147483648) * id(2147483648)
test_equal("a product of 2^62", power(2, 63), product + product)
test_equal("a product of -2^62", -power(2, 63), (-product) + (-product))

function compare_all(atom a, atom b)
	atom x = a * 1.0, y = b * 1.0
	sequence s = {}
	x = x + 0
	y = y + 0
	if x < y then s &= 1 else s &= 0 end if
	if x > y then s &= 1 else s &= 0 end if
	if x = y then s &= 1 else s &= 0 end if
	if x != y then s &= 1 else s &= 0 end if
	if x <= y then s &= 1 else s &= 0 end if
	if x >= y then s &= 1 else s &= 0 end if
	integer l = x < y, g = x > y, e = x = y, n = x != y, le = x <= y, ge = x >= y
	return {s, {l, g, e, n, le, ge}}
end function
test_equal("less", {{1, 0, 0, 1, 1, 0}, {1, 0, 0, 1, 1, 0}}, compare_all(1.5, 2))
test_equal("greater", {{0, 1, 0, 1, 0, 1}, {0, 1, 0, 1, 0, 1}}, compare_all(3, 2.5))
test_equal("equal", {{0, 0, 1, 0, 1, 1}, {0, 0, 1, 0, 1, 1}}, compare_all(2, 2.0))

function functions(atom a)
	atom x = a + 0.0, r = sqrt(x)
	r = r + sin(x) * cos(x) - tan(x) + arctan(x) + log(x)
	return r - (sqrt(a) + sin(a) * cos(a) - tan(a) + arctan(a) + log(a))
end function
test_equal("functions of an integer", 0, functions(2))
test_equal("functions of a decimal", 0, functions(0.7))

-- values that go in and out of sequences, calls and globals
atom outside = 1.5
sequence kept = {}
function in_and_out(sequence s)
	atom x = 0, sum = 0
	for i = 1 to length(s) do
		x = s[i]
		sum = sum + x * 2
		kept = append(kept, sum)
		s[i] = x * x + 1
		outside = sum + 0.25
		sum = sum + id(x) - id(x + 0.5)
	end for
	return {s, sum, x, {x, sum, x}, floor(sum), power(sum, 2), outside}
end function
test_equal("in and out",
	{{2, 3.25, 10}, 9.5, 3, {3, 9.5, 3}, 9, 90.25, 10.25},
	in_and_out({1, 1.5, 3}))
test_equal("kept", {2, 4.5, 10}, kept)

-- one variable, integer and decimal by turns, over a goto-like flow
function by_turns(integer n)
	atom x = 0
	integer ints = 0
	while x < n do
		if integer(x) then
			ints += 1
			x = x + 0.5
		elsif x > 3 then
			x = x * 2
			exit
		else
			x = x + 0.5
		end if
	end while
	return {x, ints}
end function
test_equal("by turns", {7, 4}, by_turns(100))

function early(atom a)
	atom x = a * 1.5
	for i = 1 to 10 do
		x = x * 1.5
		if x > 10 then
			return x
		end if
		atom y = x + 1
		x = y - 0.5
	end for
	return -x
end function
test_equal("early return 1", 14.53125, early(2.5))
test_equal("early return 2", 15.5859375, early(0))
test_equal("late return", 635.3154296875, early(-8))

function recursive(atom x, integer depth)
	atom y = x * 1.25 + 1
	if depth = 0 then
		return y
	end if
	atom z = recursive(y, depth - 1)
	return z + y * 0.5
end function
test_equal("recursion", 8.796875, recursive(1, 2))

function not_a_number()
	atom inf = 1e300
	inf = inf * inf
	atom nan = inf - inf
	integer same = nan = nan, less = nan < 1
	atom low = 1e-30 * 1e30
	return {inf > 1e308, same, less, low > 0.999}
end function
test_equal("infinity and nan", {1, 0, 0, 1}, not_a_number())

constant TINY = 1.5e-30
test_equal("a tiny constant", 1.5, round(TINY * 1e30, 1e6))

-- a number with a delete routine goes when nothing refers to it
integer deleted = 0
procedure gone(object x)
	deleted += 1
end procedure
function with_delete()
	atom x = delete_routine(5.5, routine_id("gone"))
	atom y = x * 2 + 1
	integer before = deleted
	x = y * 1.5
	return {before, deleted, x}
end function
test_equal("delete routine", {0, 1, 18}, with_delete())

-- ... also when all that is done with it is arithmetic, as with a pointer
-- from allocate(8, 1), whose memory must still be there
function made(atom x)
	return delete_routine(x + 0.5, routine_id("gone"))
end function
function used_in_sums(integer again)
	deleted = 0
	atom p = made(1), total = 0
	sequence seen = {}
	for i = 1 to 3 do
		total = total + p * i
		seen &= deleted
	end for
	atom q = p
	p = total * 2
	total = total + q * 1
	seen &= deleted
	q = 0.25 * total
	seen &= deleted
	if again then
		p = made(3)
		total = total + p * 2
		p = made(4)
		total = total + p * 2
		seen &= deleted
	end if
	return {seen, total + p + q}
end function
test_equal("kept while in use", {{0, 0, 0, 0, 1}, 31.125}, used_in_sums(0))
test_equal("replaced", {{0, 0, 0, 0, 1, 2}, 33.625}, used_in_sums(1))
test_equal("gone at the end", 3, deleted)

function given_back()
	atom p = made(7), twice = p * 2
	twice = twice + p * 0.5
	return {p, twice}
end function
deleted = 0
object back = given_back()
test_equal("given back alive", {{7.5, 18.75}, 0}, {back, deleted})
back = 0
test_equal("then gone", 1, deleted)

function plus_one(sequence s)
	atom d = 3, e = 0
	for i = 1 to length(s) do
		d = 3 + i
		e = e + d
		d = 1 + s[i]
		e = e + d * 2
	end for
	return {d, e}
end function
test_equal("one more than an element", {0.75, 27.5}, plus_one({1, 2.5, -0.25}))

-- floor gives whole numbers, exact ones when they are small enough
function floors(atom x, atom y)
	atom f = floor(x), g = floor(x / y), h = floor(x / 2)
	return {f, g, h, integer(f), f + 0.5, floor(x) + floor(y)}
end function
test_equal("floor", {7, 2, 3, 1, 7.5, 10}, floors(7.75, 3.5))
test_equal("floor below zero", {-8, -3, -4, 1, -7.5, -5}, floors(-7.75, 3.5))
test_equal("floor of whole numbers", {-7, -3, -4, 1, -6.5, -4}, floors(-7, 3))
test_equal("floor of a large number", {1e300, 2e299, 5e299}, head(floors(1e300, 5), 3))

function floor_of_dates(integer year)
	integer j = 10
	j += 365 * year + floor(year / 4) + (year > 0) * (-floor(year / 100) + floor(year / 400 + .25))
	return j
end function
test_equal("floor in a sum", 739626, floor_of_dates(2025))

-- s[i] op= x where s[i] is known only at run time
function each_plus(sequence s, atom x)
	for i = 1 to length(s) do
		s[i] += x * 0.5
		s[i] *= 2
		s[i] -= x
		s[i] /= 4
	end for
	return s
end function
test_equal("elements", {0.5, 0.75, {0.5, {1.25}}, {}},
	each_plus({1, 1.5, {1, {2.5}}, {}}, 3))
sequence originals = {1.5, 2.5, {3.5}}
sequence other = originals
test_equal("a changed copy", {0.75, 1.25, {1.75}}, each_plus(originals, 0.25))
test_equal("the original", {1.5, 2.5, {3.5}}, other)

function shared_number(atom x)
	atom y = x * 1.5
	sequence s = repeat(y, 3)
	object before = s[2]
	s[2] = y * 2
	s[3] += y
	return {before, s, y}
end function
test_equal("a number in many places", {1.5, {1.5, 3, 3}, 1.5}, shared_number(1))

function nested(sequence s, atom x)
	for i = 1 to length(s) do
		s[i][2] += x * 0.5
		s[i][1] = x * s[i][2]
	end for
	return s
end function
test_equal("nested elements", {{3, 1.5}, {5, 2.5}}, nested({{0, 0.5}, {0.5, 1.5}}, 2))

function lengths(sequence s)
	atom total = 0
	for i = 1 to length(s) do
		atom dx = s[i][1] - s[1][1], dy = s[i][2] - s[1][2]
		if dx * dx + dy * dy > 1 and s[i][1] then
			total += sqrt(dx * dx + dy * dy)
		end if
	end for
	return total
end function
test_equal("distances", 7.5, lengths({{0.5, 1}, {3.5, 5}, {2, 3}, {0.5, 1.5}}))

function in_map(atom x)
	eu:map m = {"a" => 1.5}
	object o = m
	for i = 1 to 3 do
		o["a"] = x * i
		o["b"] = x + o["a"]
	end for
	return {o["a"], o["b"]}
end function
test_equal("in a map", {0.75, 1}, in_map(0.25))

test_report()

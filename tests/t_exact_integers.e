include std/unittest.e
-- Integers that are too long for a double, and doubles that become integers.

function id(object x)
	return x
end function

-- floor(a / b) went through a double when a or b was negative
constant
	TOPS = {9007199254740993, 9007199254740995, 4611686018427387903, 1234567890123456789, 7, 1, 0},
	UNDERS = {1, 2, 3, 7, 10, 1000003}
integer wrong = 0
for i = 1 to length(TOPS) do
	for j = 1 to length(UNDERS) do
		integer a = id(TOPS[i]), b = id(UNDERS[j])
		integer q = floor(a / b), low = -q, na = -a, nb = -b
		if remainder(a, b) != 0 then
			low -= 1
		end if
		wrong += not equal({low, low, q}, {floor(na / b), floor(a / nb), floor(na / nb)})
		-- the same with atoms
		atom x = na, y = b
		wrong += not equal(low, floor(x / y))
	end for
end for
test_equal("floor of a quotient of long integers", 0, wrong)
integer lowest = id(-4611686018427387904), minus = id(-1)
test_equal("the lowest integer / -1", 4611686018427387904, floor(lowest / minus))
test_equal("the lowest integer / 1", lowest, floor(lowest / id(1)))
integer nothing = id(0), caught = 0
try
	? floor(minus / nothing)
catch e
	caught = 1
end try
test_equal("floor of a division by 0", 1, caught)

-- A translated program crashed when an integer that came from a double was used
procedure from_double(atom v)
	integer a = sqrt(v)
	object x = a
	sequence s = {a, a}
	test_equal("an integer from sqrt()", {5, 5, 5}, x & s)
end procedure
from_double(25)
atom sixteen = 16
integer four = sqrt(sixteen)
object also = four
test_equal("an integer from sqrt(), at the top level", 4, also)

-- 2 to the power of 62 is one more than an integer can be, also when translated
caught = 0
try
	integer too_high = id(4611686018427387904)
	also = too_high
catch e
	caught = 1
end try
test_equal("one more than the highest integer", 1, caught)

-- s &= s with some room behind s, but not enough, read memory that was given back
sequence s = repeat(7, 4000000)
s = s[1..2100000]
s &= s
test_equal("a long sequence joined to itself", {4200000, 7, 7}, {length(s), s[2100001], s[$]})
test_equal("nothing else in it", 0, find(0, s = 7))

-- for loops whose variable may be more than an integer
function steps(object from, object upto, object step)
	integer n = 0
	for k = from to upto by step do
		n += 1
	end for
	return n
end function
test_equal("steps", {5, 5, 0, 0, 4, 3},
	{steps(1, 5, 1), steps(5, 1, -1), steps(5, 1, 1), steps(1, 5, -1), steps(0.5, 3.5, 1), steps(1, 2, 0.5)})
test_equal("steps past the highest integer", 4,
	steps(4611686018427387904 - 2048, 4611686018427387904 + 1024, 1024))

test_report()

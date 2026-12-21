-- Sequence arithmetic, whether into a new sequence (y = c + d) or over the old
-- value of a variable (c = c + d, when nothing else refers to c), must give the
-- same result as working element by element, and must never change a value
-- that something else still holds.
include std/unittest.e
include std/rand.e

constant NAMES = {
	"c = c + d",
	"c = d + c",
	"c = c + a",
	"c = a + c",
	"c = c + c",
	"c = c - d",
	"c = d - c",
	"c = c - a",
	"c = a - c",
	"c = c - c",
	"c = c * d",
	"c = d * c",
	"c = c * a",
	"c = a * c",
	"c = c * c",
	"c = c < d",
	"c = d < c",
	"c = c < a",
	"c = a < c",
	"c = c < c",
	"c = c > d",
	"c = d > c",
	"c = c > a",
	"c = a > c",
	"c = c > c",
	"c = c <= d",
	"c = d <= c",
	"c = c <= a",
	"c = a <= c",
	"c = c <= c",
	"c = c >= d",
	"c = d >= c",
	"c = c >= a",
	"c = a >= c",
	"c = c >= c",
	"c = c = d",
	"c = d = c",
	"c = c = a",
	"c = a = c",
	"c = c = c",
	"c = c != d",
	"c = d != c",
	"c = c != a",
	"c = a != c",
	"c = c != c",
	"c += a",
	"c -= a",
	"c *= a",
	"c = c + 1"}
constant KINDS = {"seq", "seq", "atom", "atom", "none", "seq", "seq", "atom", "atom", "none", "seq", "seq", "atom", "atom", "none", "seq", "seq", "atom", "atom", "none", "seq", "seq", "atom", "atom", "none", "seq", "seq", "atom", "atom", "none", "seq", "seq", "atom", "atom", "none", "seq", "seq", "atom", "atom", "none", "seq", "seq", "atom", "atom", "none", "atom", "atom", "atom", "none"}

ifdef BITS64 then
	constant BIG = 0x3FFFFFFFFFFFFFFF
elsedef
	constant BIG = 1073741823
end ifdef

-- a copy that shares nothing with s
function fresh(object s)
	if atom(s) then
		return s + 0
	end if
	sequence r = repeat(0, length(s))
	for i = 1 to length(s) do
		r[i] = fresh(s[i])
	end for
	return r
end function

function element(integer with_nested)
	switch rand(10) do
		case 1 then return BIG - rand(3) + 1
		case 2 then return -BIG + rand(3) - 2
		case 3 then return rand(100000) * 37
		case 4, 5 then return rand(2000) / 8 - 125
		case 6 then return rand(1000) / 3
		case 7 then
			if with_nested and rand(20) = 1 then
				return {rand(9), 0.5}
			end if
			return 0
		case else return rand(200) - 100
	end switch
end function

function make(integer n, integer with_nested)
	sequence s = repeat(0, n)
	for i = 1 to n do
		s[i] = element(with_nested)
	end for
	return s
end function

sequence c, d, before_c, before_d, keep
object a, x, y, kept_elem, before_elem

-- x op y one number at a time, without sequence arithmetic
function apply(integer op, object x, object y)
	if atom(x) and atom(y) then
		switch op do
			case 1 then return x + y
			case 2 then return x - y
			case 3 then return x * y
			case 4 then return x < y
			case 5 then return x > y
			case 6 then return x <= y
			case 7 then return x >= y
			case 8 then return x = y
			case else return x != y
		end switch
	end if
	integer n = length(x)
	if atom(x) then
		n = length(y)
	end if
	sequence r = repeat(0, n)
	for i = 1 to n do
		if atom(x) then
			r[i] = apply(op, x, y[i])
		elsif atom(y) then
			r[i] = apply(op, x[i], y)
		else
			r[i] = apply(op, x[i], y[i])
		end if
	end for
	return r
end function
integer share, failures = 0, ran = 0

procedure save()
	before_c = fresh(c)
	before_d = fresh(d)
	keep = {}
	kept_elem = 0
	before_elem = 0
	if share = 1 then
		keep = c
	elsif share = 2 and length(c) then
		integer k = rand(length(c))
		kept_elem = c[k]
		before_elem = fresh(kept_elem)
	end if
end procedure

procedure one(integer form, integer n)
	c = make(n, 1)
	d = make(n, 1)
	if rand(4) = 1 then
		d = make(n, 0)
	end if
	a = element(0)
	share = rand(3) - 1
	x = 0
	y = 0
	switch form do
		case 1 then
			x = apply(1, c, d)
			save()
			y = c + d
			c = c + d
		case 2 then
			x = apply(1, d, c)
			save()
			y = d + c
			c = d + c
		case 3 then
			x = apply(1, c, a)
			save()
			y = c + a
			c = c + a
		case 4 then
			x = apply(1, a, c)
			save()
			y = a + c
			c = a + c
		case 5 then
			x = apply(1, c, c)
			save()
			y = c + c
			c = c + c
		case 6 then
			x = apply(2, c, d)
			save()
			y = c - d
			c = c - d
		case 7 then
			x = apply(2, d, c)
			save()
			y = d - c
			c = d - c
		case 8 then
			x = apply(2, c, a)
			save()
			y = c - a
			c = c - a
		case 9 then
			x = apply(2, a, c)
			save()
			y = a - c
			c = a - c
		case 10 then
			x = apply(2, c, c)
			save()
			y = c - c
			c = c - c
		case 11 then
			x = apply(3, c, d)
			save()
			y = c * d
			c = c * d
		case 12 then
			x = apply(3, d, c)
			save()
			y = d * c
			c = d * c
		case 13 then
			x = apply(3, c, a)
			save()
			y = c * a
			c = c * a
		case 14 then
			x = apply(3, a, c)
			save()
			y = a * c
			c = a * c
		case 15 then
			x = apply(3, c, c)
			save()
			y = c * c
			c = c * c
		case 16 then
			x = apply(4, c, d)
			save()
			y = c < d
			c = c < d
		case 17 then
			x = apply(4, d, c)
			save()
			y = d < c
			c = d < c
		case 18 then
			x = apply(4, c, a)
			save()
			y = c < a
			c = c < a
		case 19 then
			x = apply(4, a, c)
			save()
			y = a < c
			c = a < c
		case 20 then
			x = apply(4, c, c)
			save()
			y = c < c
			c = c < c
		case 21 then
			x = apply(5, c, d)
			save()
			y = c > d
			c = c > d
		case 22 then
			x = apply(5, d, c)
			save()
			y = d > c
			c = d > c
		case 23 then
			x = apply(5, c, a)
			save()
			y = c > a
			c = c > a
		case 24 then
			x = apply(5, a, c)
			save()
			y = a > c
			c = a > c
		case 25 then
			x = apply(5, c, c)
			save()
			y = c > c
			c = c > c
		case 26 then
			x = apply(6, c, d)
			save()
			y = c <= d
			c = c <= d
		case 27 then
			x = apply(6, d, c)
			save()
			y = d <= c
			c = d <= c
		case 28 then
			x = apply(6, c, a)
			save()
			y = c <= a
			c = c <= a
		case 29 then
			x = apply(6, a, c)
			save()
			y = a <= c
			c = a <= c
		case 30 then
			x = apply(6, c, c)
			save()
			y = c <= c
			c = c <= c
		case 31 then
			x = apply(7, c, d)
			save()
			y = c >= d
			c = c >= d
		case 32 then
			x = apply(7, d, c)
			save()
			y = d >= c
			c = d >= c
		case 33 then
			x = apply(7, c, a)
			save()
			y = c >= a
			c = c >= a
		case 34 then
			x = apply(7, a, c)
			save()
			y = a >= c
			c = a >= c
		case 35 then
			x = apply(7, c, c)
			save()
			y = c >= c
			c = c >= c
		case 36 then
			x = apply(8, c, d)
			save()
			y = c = d
			c = c = d
		case 37 then
			x = apply(8, d, c)
			save()
			y = d = c
			c = d = c
		case 38 then
			x = apply(8, c, a)
			save()
			y = c = a
			c = c = a
		case 39 then
			x = apply(8, a, c)
			save()
			y = a = c
			c = a = c
		case 40 then
			x = apply(8, c, c)
			save()
			y = c = c
			c = c = c
		case 41 then
			x = apply(9, c, d)
			save()
			y = c != d
			c = c != d
		case 42 then
			x = apply(9, d, c)
			save()
			y = d != c
			c = d != c
		case 43 then
			x = apply(9, c, a)
			save()
			y = c != a
			c = c != a
		case 44 then
			x = apply(9, a, c)
			save()
			y = a != c
			c = a != c
		case 45 then
			x = apply(9, c, c)
			save()
			y = c != c
			c = c != c
		case 46 then
			x = apply(1, c, a)
			save()
			y = c + a
			c += a
		case 47 then
			x = apply(2, c, a)
			save()
			y = c - a
			c -= a
		case 48 then
			x = apply(3, c, a)
			save()
			y = c * a
			c *= a
		case 49 then
			x = apply(1, c, 1)
			save()
			y = c + 1
			c = c + 1
	end switch
	ran += 1
	if not equal(c, x) or not equal(y, x) or not equal(d, before_d) or (share = 1 and not equal(keep, before_c))
	   or (share = 2 and not equal(kept_elem, before_elem)) then
		failures += 1
		if failures <= 5 then
			printf(1, "%s at length %d gives a wrong result\n", {NAMES[form], n})
		end if
	end if
end procedure

set_rand(20261221)
for round = 1 to 60 do
	for form = 1 to length(NAMES) do
		for n = 0 to 40 do
			one(form, n)
		end for
		one(form, 1000 + rand(100))
	end for
end for
test_equal("sequence arithmetic agrees with working element by element", 0, failures)
test_true("every case ran", ran > 100000)

-- a sequence with a delete_routine is cleaned up exactly once
integer cleaned = 0
procedure clean(object s)
	cleaned += 1
end procedure
-- (read in a procedure of its own: the translator does not know that letting
-- go of c can call clean(), and would otherwise use the value it last saw)
procedure check_cleaned(sequence name, integer times)
	test_equal(name, times, cleaned)
end procedure
c = delete_routine(repeat(1.5, 20), routine_id("clean"))
c = c + 1
check_cleaned("cleanup after c = c + 1", 1)
test_equal("value after c = c + 1", repeat(2.5, 20), c)
c = delete_routine(c, routine_id("clean"))
c = c * 2
check_cleaned("cleanup after c = c * 2", 2)
test_equal("value after c = c * 2", repeat(5, 20), c)
c = {}
check_cleaned("no further cleanup", 2)

-- a value that a map holds does not change
map m = {1 => {1, 2.5, 3}}
for k => v in m do
	sequence w = v
	w = w + 1
	test_equal("the loop's copy changes", {2, 3.5, 4}, w)
end for
for k => v in m do
	test_equal("the map's value does not", {1, 2.5, 3}, v)
end for

-- a parameter is shared with the caller
function add_one(sequence p)
	p = p + 1
	return p
end function
sequence orig = {1, 2.25, 3}
test_equal("result from a parameter", {2, 3.25, 4}, add_one(orig))
test_equal("the caller's value does not change", {1, 2.25, 3}, orig)

-- a constant is never changed
constant K = {10, 20.5, 30}
c = K
c = c * 2
test_equal("a constant does not change", {10, 20.5, 30}, K)
test_equal("its copy does", {20, 41, 60}, c)

-- overflow to fractions in the middle of a group of 16
c = repeat(1, 40)
c[23] = BIG
c = c + 1
test_equal("an integer that overflows becomes a fraction", BIG + 1, c[23])
test_equal("the others stay whole", 2, c[40])
c = repeat(3, 40)
c[17] = BIG
c = c * 2
test_equal("a large product", BIG * 2, c[17])

test_report()

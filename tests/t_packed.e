-- Operations on sequences of fractions, which may be stored packed: as plain
-- doubles, with no object for each. Every result must be what the same work
-- gives one element at a time, down to which numbers are integers.
--
-- The interpreter packs the results of arithmetic on 16 or more numbers when all
-- are fractions. One built with PACK_TEST=1 packs all it can when the environment
-- variable NEU_PACK_TEST is 1, and nothing when it is 0.
include std/unittest.e

-- 2^53 + 1. Adding 3 to it is exact, and adding 3.0 held as a double is not.
constant BIG = 9007199254740993

-- x with a mark for each number that is held as an integer
function kinds(object x)
	if atom(x) then
		return {x, (x + BIG) - BIG = x}
	end if
	sequence r = {}
	for i = 1 to length(x) do
		r = append(r, kinds(x[i]))
	end for
	return r
end function

procedure same(sequence name, object expected, object got)
	test_equal(name, kinds(expected), kinds(got))
end procedure

atom half = 0.5, whole = half + half -- whole is 1, but held as a double

-- n numbers: all fractions, fractions and integers, or fractions of which some
-- have a whole value
function numbers(integer n, integer kind, atom k)
	sequence s = {}
	for i = 1 to n do
		if kind = 2 and remainder(i, 3) = 0 then
			s = append(s, i)
		elsif kind = 3 and remainder(i, 2) then
			s = append(s, whole * i)
		else
			s = append(s, i * k + 0.25)
		end if
	end for
	return s
end function

-- s, made by an operation, so that it is packed when it can be
function made(sequence s, integer kind)
	if kind = 2 then
		return s & {} -- arithmetic would make fractions of its integers
	end if
	return s * whole
end function

constant NAMES = {"+", "-", "*", "/", "<", ">=", "=", "!=", "<=", ">"}
function op(integer f, object a, object b)
	switch f do
		case 1 then return a + b
		case 2 then return a - b
		case 3 then return a * b
		case 4 then return a / b
		case 5 then return a < b
		case 6 then return a >= b
		case 7 then return a = b
		case 8 then return a != b
		case 9 then return a <= b
		case else return a > b
	end switch
end function

-- around the block of 256 that the fast loops work in
constant SIZES = {1, 2, 7, 255, 256, 257, 600}
for size = 1 to length(SIZES) do
	integer n = SIZES[size]
	for ka = 1 to 3 do
		for kb = 1 to 3 do
			sequence a = numbers(n, ka, 0.7), b = numbers(n, kb, 1.3)
			for f = 1 to length(NAMES) do
				sequence both = {}, right = {}, left = {}, whole_right = {}
				for i = 1 to n do
					both = append(both, op(f, a[i], b[i]))
					right = append(right, op(f, a[i], 1.7))
					left = append(left, op(f, 1.7, a[i]))
					whole_right = append(whole_right, op(f, a[i], 3))
				end for
				sequence what = sprintf(" %s, %d of kinds %d and %d", {NAMES[f], n, ka, kb})
				same("both" & what, both, op(f, made(a, ka), made(b, kb)))
				if kb = 1 then
					same("a fraction right" & what, right, op(f, made(a, ka), 1.7))
					same("a fraction left" & what, left, op(f, 1.7, made(a, ka)))
					same("an integer right" & what, whole_right, op(f, made(a, ka), 3))
				end if
			end for
		end for
	end for
end for

constant N = 40
for kind = 1 to 3 do
	sequence plain = numbers(N, kind, 0.7), s = made(plain, kind), t
	sequence what = sprintf(" (kind %d)", kind)

	-- written over itself
	t = s
	s += 1.5
	s *= s
	sequence want = {}
	for i = 1 to N do
		want = append(want, (plain[i] + 1.5) * (plain[i] + 1.5))
	end for
	same("written over itself" & what, want, s)
	same("another holder does not see that" & what, plain, t)

	-- elements
	s = made(plain, kind)
	t = s
	s[2] = 7.125
	s[$] += 0.5
	s[1.9] *= 1.5
	want = plain[1 .. 1] * 1.5 & 7.125 & plain[3 .. N - 1] & plain[N] + 0.5
	same("elements assigned" & what, want, s)
	same("not in the other" & what, plain, t)
	s[3] = 5
	s[4] = whole
	s[5] = "text"
	want[3] = 5
	want[4] = whole
	want[5] = "text"
	same("elements of other kinds assigned" & what, want, s)
	s = made(plain, kind)
	atom total = 0
	for i = 1 to length(s) do
		total += s[i]
	end for
	atom x = s[4]
	x += 1
	same("reading leaves it alone" & what, plain, s)
	same("so does changing what was read" & what, plain[4] + 1, x)
	atom first = s[1], second = s[2]
	same("one element read after another" & what, {plain[1], plain[2]}, {first, second})

	-- parts and joins
	same("a slice" & what, {plain[3], plain[4], plain[5]}, s[3 .. 5])
	same("an empty slice" & what, {}, s[1 .. 0])
	same("an empty slice at the end" & what, {}, s[N + 1 .. N])
	same("length" & what, N, length(s))
	t = s
	t &= 2.5
	t = append(t, 3)
	t &= whole
	same("appended" & what, plain & {2.5, 3, whole}, t)
	t = s
	for i = 1 to 50 do
		t &= i + 0.5
	end for
	same("appended many" & what, N + 50, length(t))
	same("the last of them" & what, {plain[N], 1.5, 2.5}, t[N .. N + 2])
	same("joined to itself" & what, plain & plain, s & s)
	same("joined to others" & what, plain & {0.5, 1.5} & plain, s & {0.5, 1.5} & s)
	same("joined to text" & what, plain & "text", s & "text")
	t = "ab"
	t &= s
	same("text joined to it" & what, "ab" & plain, t)

	-- comparing
	test_equal("equal" & what, 1, equal(s, made(plain, kind)))
	test_equal("not equal" & what, 0, equal(s, s & 0.5))
	test_equal("shorter is less" & what, -1, compare(s, s & 0.5))
	test_equal("greater" & what, 1, compare(s & 0.75, s & 0.5))

	-- one number at a time
	want = repeat(0, N)
	sequence negative = want, rounded = want, root = want
	for i = 1 to N do
		negative[i] = -plain[i]
		rounded[i] = floor(plain[i])
		root[i] = sqrt(plain[i])
	end for
	same("negative" & what, negative, -s)
	same("floor" & what, rounded, floor(s))
	same("sqrt" & what, root, sqrt(s))
end for

-- read again and again, so that it is unpacked, and made so again each time
sequence base = numbers(N, 1, 0.7), many
for times = 1 to 5 do
	many = base * 2.5
	atom total = 0
	for i = 1 to N * 3 do
		total += many[remainder(i, N) + 1]
	end for
	atom want_total = 0
	for i = 1 to N do
		want_total += base[i] * 2.5 * 3
	end for
	test_true("read again and again", total > want_total - 1e-6 and total < want_total + 1e-6)
	same("and the same afterwards", base[N] * 2.5, many[N])
end for

integer k = 0
sequence w = made({1.5, 2 * whole}, 1)
k = w[2]
test_equal("a whole value read into an integer", 2, k)

-- whole numbers kept as fractions, read into integer variables
sequence halves = repeat(0.5, N)
for i = 1 to N do
	halves[i] = i - 0.5
end for
sequence wholes = halves + 0.5 -- 1, 2, 3 ... each a double
integer whole_at, sum_of = 0, last = 0
for i = 1 to N do
	whole_at = wholes[i]
	sum_of += whole_at
	last = wholes[i]
	whole_at = whole_at + 1
	if whole_at != i + 1 or last != i then
		test_fail("a whole number read into an integer variable")
	end if
end for
test_equal("the sum of whole numbers read as integers", N * (N + 1) / 2, sum_of)
sum_of = 0
for times = 1 to 3 do -- enough reads to unpack it
	for i = N to 1 by -1 do
		whole_at = wholes[i]
		sum_of += whole_at
	end for
end for
test_equal("the same, once unpacked", 3 * N * (N + 1) / 2, sum_of)
test_equal("the sequence is unchanged", halves + 0.5, wholes)

test_report()

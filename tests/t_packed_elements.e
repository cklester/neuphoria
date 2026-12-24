-- Single elements of packed sequences (see IS_PACKED_S1 in source/execute.h):
-- every way that a value can come out of one and go on. In a translated program
-- some are numbers on the stack, which must never be stored or passed on.
-- Each routine gets the result of arithmetic, which is packed, and an ordinary
-- sequence with the same elements, and must do the same with both.
include std/unittest.e
include std/sequence.e

atom rnd = 1
function rn(integer n)
	rnd = remainder(rnd * 16807, 2147483647)
	return remainder(rnd, n) + 1
end function
function lst(integer n)
	sequence s = repeat(0, n)
	for i = 1 to n do s[i] = rn(1000) / 7 end for
	return s
end function
function show(object x)
	if atom(x) then return sprintf("%.17g ", x) end if
	sequence r = "{"
	for i = 1 to length(x) do r &= show(x[i]) end for
	return r & "}"
end function
function sums(sequence a, integer n)
	atom t = 0, lo = 1e9, hi, x, y
	hi = -1e9
	for i = 1 to n do
		x = a[i]
		t += x
		if x < lo then lo = x end if
		if a[i] > hi then hi = a[i] end if
		y = x
		x = a[n + 1 - i]
		t += y * x - x / 3
		x += 1
		t -= x
	end for
	return {t, lo, hi, x, y}
end function
function fill(sequence a, integer n)
	atom d = 0.25
	object o
	for i = 1 to n do
		a[i] = a[i] * 2 + d
		a[i] += 0.5
		o = a[i]
		if remainder(i, 5) = 0 then a[i] = i end if
		if remainder(i, 7) = 0 then a[i] = {o, a[i]} end if
		d = d * 1.5
		if d > 100 then d = 0.25 end if
	end for
	return {a, o}
end function
function swaps(sequence a, integer n)
	for i = 1 to n - 1 do
		for j = i + 1 to n do
			if a[i] > a[j] then
				object t = a[i]
				a[i] = a[j]
				a[j] = t
			end if
		end for
	end for
	return a
end function
function keep(sequence a, integer n)
	sequence all = {}
	atom last = 0
	for i = 1 to n do
		last = a[i]
		all = append(all, last)
		all &= a[i]
	end for
	return {all, last, a[1], a[$], length(a), a[2..4], a[2..$] }
end function
function pick(sequence a, atom at) return a[at] end function
function fsub(sequence a, integer n)
	atom z = 0, w = 1.5
	while w < n do z += a[w] w += 0.75 end while
	return z
end function
function mid(sequence a, integer n)
	-- shared: the other owner must not see the change
	sequence b = a
	atom v = 3.5
	for i = 1 to n by 3 do b[i] = v * i  v += a[i] end for
	return {a, b}
end function
function deep(sequence m, integer n)
	atom v = 0.125, t = 0
	for i = 1 to length(m) do
		for j = 1 to n do
			m[i][j] = v * j
			m[i][j] += 0.0625
			t += m[i][j]
			v += t / 1000
		end for
	end for
	return {m, t}
end function
function ints(sequence a, integer n)
	integer k = 0
	for i = 1 to n do k += floor(a[i]) if a[i] then k += 1 end if end for
	return k
end function
function default(sequence a, atom p = a[3], object q = a[4]) return p * 2 + q end function
function changed_while_read(sequence a, integer n)
	-- the value read must stay when its element changes
	atom x = 0, t = 0
	for i = 1 to n do
		x = a[i]
		a[i] = 0.5
		t += x * i
		a[i] = x + 0.25
	end for
	return {a, t, x}
end function
function one_sub(sequence a, integer n) return a[2] end function

function ordinary(sequence s)
	sequence r = {}
	for i = 1 to length(s) do
		if sequence(s[i]) then
			r = append(r, ordinary(s[i]))
		else
			r = append(r, s[i] + 0)
		end if
	end for
	return r
end function

procedure both(sequence name, integer id, sequence packed, integer n)
	sequence plain = ordinary(packed)
	object expected = call_func(id, {plain, n})
	object got = call_func(id, {packed, n})
	if not equal(show(expected), show(got)) or not equal(show(plain), show(packed)) then
		test_equal(name & ": " & show(packed), show(expected), show(got))
	end if
end procedure

constant names = {"sums", "fill", "swaps", "keep", "fsub", "mid", "ints", "changed_while_read", "one_sub"}
constant ids = {routine_id("sums"), routine_id("fill"), routine_id("swaps"), routine_id("keep"),
	routine_id("fsub"), routine_id("mid"), routine_id("ints"), routine_id("changed_while_read"),
	routine_id("one_sub")}
for i = 1 to length(names) do
	for r = 1 to 12 do
		integer n = 16 + rn(30)
		sequence a = lst(n), b = lst(n)
		both(names[i], ids[i], a * b, n)
		both(names[i], ids[i], a - b * 1.5, n)
		both(names[i], ids[i], sqrt(a) / b, n)
		both(names[i], ids[i], append(-a, 7), n)
	end for
	test_pass(names[i] & "()")
end for
for r = 1 to 12 do
	integer n = 16 + rn(30)
	sequence a = lst(n), b = lst(n)
	both("deep()", routine_id("deep"), {a, b, a} * 0.5, n)
	both("deep()", routine_id("deep"), {a * b, a / 2, b + 0.1}, n)
end for
test_pass("sequences of sequences")
sequence sq = lst(20) * 1.5
test_equal("a double as subscript", show(sq[2]), show(pick(sq * 1, 2.5)))
sequence so = ordinary(sq)
sequence sp = sq * 1
test_equal("default parameters", show(so[3] * 2 + so[4]), show(default(sp)))

-- A variable that is known to be 0 when it gets an element: neuc wrote its value where
-- the name of its number on the stack belongs, and the C compiler refused that.
function known_zero(sequence list, sequence from)
	atom total = 0
	for i = 1 to length(from) do
		integer p = from[i]
		atom x = 0, y = 0
		if p then
			x = list[p]
			y = list[p + 0.5]
		end if
		total += x * 2 + y
	end for
	return total
end function
test_equal("a variable that was 0", 13.5, known_zero({1, 2, 3} * 0.5 + 0.5, {0, 1, 0, 2, 3}))

test_report()

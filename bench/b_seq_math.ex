-- Element-wise sequence arithmetic: sequence op sequence, sequence op atom,
-- and comparisons, on integer sequences (the binary_op path in the back end).
include common.e

constant N = 10000

function work(sequence a, sequence b)
	sequence c = a + b
	c = c - a
	c = c * 3
	c = c + 7
	sequence lt = a < b
	sequence eq = c = b
	c = and_bits(c, 1023)
	c = remainder(c, 97)
	return c[N] + lt[N] + eq[1] + length(c)
end function

sequence a = repeat(0, N), b = repeat(0, N)
for i = 1 to N do
	a[i] = i
	b[i] = N - i + 1
end for

constant ITERATIONS = 10000
integer chk = work(a, b) -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	chk = work(a, b)
end for
bench:report("seq_math", ITERATIONS, bench:now() - t0, sprintf("%d", chk))

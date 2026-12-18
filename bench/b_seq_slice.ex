-- Sequence work: appending, concatenation, slicing and nested subscripts.
include common.e

function work()
	sequence a = {}
	for i = 1 to 2000 do
		a &= i
	end for
	sequence b = {}
	for i = 1 to 2000 by 10 do
		b = append(b, a[i .. i + 9])
	end for
	integer total = 0
	for i = 1 to length(b) do
		total += b[i][5]
	end for
	sequence grid = repeat(repeat(0, 60), 60)
	for i = 1 to 60 do
		for j = 1 to 60 do
			grid[i][j] = i * j
		end for
	end for
	for i = 1 to 60 do
		total += grid[i][61 - i]
	end for
	sequence c = a[1 .. 1000] & a[1001 .. 2000]
	c = prepend(c, total)
	return c[1] + length(c)
end function

constant ITERATIONS = 28000
integer chk = work() -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	chk = work()
end for
bench:report("seq_slice", ITERATIONS, bench:now() - t0, sprintf("%d", chk))

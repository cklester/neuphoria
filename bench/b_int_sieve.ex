-- Integer loops and subscripting: a scaled-up version of demo/bench/sieve8k.ex.
include common.e

function sieve(integer n)
	sequence flags = repeat(1, n)
	integer count = 0
	for i = 2 to n do
		if flags[i] then
			for k = i + i to n by i do
				flags[k] = 0
			end for
			count += 1
		end if
	end for
	return count
end function

constant ITERATIONS = 1400
integer primes = sieve(1000) -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	primes = sieve(81920)
end for
bench:report("int_sieve", ITERATIONS, bench:now() - t0, sprintf("%d", primes))

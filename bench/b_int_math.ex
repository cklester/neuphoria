-- Integer arithmetic, including values that cross the integer/atom boundary.
include common.e

function churn(integer n)
	integer acc = 7
	for i = 1 to n do
		acc = remainder(acc * 31 + i, 1000003)
		acc = xor_bits(acc, and_bits(i, 255))
	end for
	return acc
end function

-- Products that overflow the 62-bit (or 30-bit) integer range become atoms.
function boundary(integer n)
	atom big = 0
	integer k = 1073741823
	for i = 1 to n do
		big = k * k
		big = floor(big / 3)
		k = remainder(k + i, 1073741824)
	end for
	return remainder(big, 1000)
end function

constant ITERATIONS = 120
object chk = churn(1000) + boundary(1000) -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	chk = churn(1000000) + boundary(200000)
end for
bench:report("int_math", ITERATIONS, bench:now() - t0, sprintf("%d", chk))

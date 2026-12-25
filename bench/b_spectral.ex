-- Spectral norm, a problem from the Benchmarks Game: the largest stretch that an endless
-- matrix gives, from its first SIZE rows and columns. Floating point and calls.
include common.e

constant SIZE = 300

function cell(integer row, integer column)
	return 1 / ((row + column) * (row + column + 1) / 2 + row + 1)
end function

function times(sequence v)
	sequence result = repeat(0, SIZE)
	for row = 0 to SIZE - 1 do
		atom total = 0
		for column = 0 to SIZE - 1 do
			total += cell(row, column) * v[column + 1]
		end for
		result[row + 1] = total
	end for
	return result
end function

-- The same with rows and columns swapped.
function times_swapped(sequence v)
	sequence result = repeat(0, SIZE)
	for row = 0 to SIZE - 1 do
		atom total = 0
		for column = 0 to SIZE - 1 do
			total += cell(column, row) * v[column + 1]
		end for
		result[row + 1] = total
	end for
	return result
end function

function spectral_norm(integer rounds)
	sequence u = repeat(1, SIZE), v = {}
	for i = 1 to rounds do
		v = times_swapped(times(u))
		u = times_swapped(times(v))
	end for
	atom uv = 0, vv = 0
	for i = 1 to SIZE do
		uv += u[i] * v[i]
		vv += v[i] * v[i]
	end for
	return sqrt(uv / vv)
end function

atom norm = spectral_norm(1) -- warm-up
atom t0 = bench:now()
norm = spectral_norm(10)
bench:report("spectral", SIZE, bench:now() - t0, norm)

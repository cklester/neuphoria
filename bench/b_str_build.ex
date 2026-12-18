-- Text building: sprintf, repeated &= into a long string, split, join, case change.
include common.e
include std/sequence.e
include std/text.e

function work()
	sequence s = ""
	for i = 1 to 3000 do
		s &= sprintf("item%d,", i)
	end for
	sequence parts = split(s, ',')
	sequence joined = join(parts, ";")
	joined = upper(joined)
	return length(joined) + length(parts)
end function

constant ITERATIONS = 1000
integer chk = work() -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	chk = work()
end for
bench:report("str_build", ITERATIONS, bench:now() - t0, sprintf("%d", chk))

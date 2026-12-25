-- Binary trees, a problem from the Benchmarks Game: many small trees are made, counted
-- and thrown away while a big one stays. Making and freeing small sequences.
include common.e

constant DEEPEST = 14

function make(integer depth)
	if depth = 0 then
		return {}
	end if
	return {make(depth - 1), make(depth - 1)}
end function

function count(sequence tree)
	if length(tree) = 0 then
		return 1
	end if
	return 1 + count(tree[1]) + count(tree[2])
end function

function work(integer deepest)
	atom total = count(make(deepest + 1))
	sequence stays = make(deepest)
	for depth = 4 to deepest by 2 do
		for i = 1 to power(2, deepest - depth + 4) do
			total += count(make(depth))
		end for
	end for
	return total + count(stays)
end function

atom total = work(8) -- warm-up
atom t0 = bench:now()
total = work(DEEPEST)
bench:report("trees", DEEPEST, bench:now() - t0, total)

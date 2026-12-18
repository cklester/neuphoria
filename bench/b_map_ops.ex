-- std/map: put, get and remove with integer and string keys.
include common.e
include std/map.e

function work(integer n)
	map:map m = map:new()
	for i = 1 to n do
		map:put(m, i, i * 2)
	end for
	integer total = 0
	for i = 1 to n do
		total += map:get(m, i, 0)
	end for
	for i = 1 to n by 2 do
		map:remove(m, i)
	end for
	map:map s = map:new()
	for i = 1 to n by 4 do
		map:put(s, sprintf("key%d", i), i)
	end for
	for i = 1 to n by 4 do
		total += map:get(s, sprintf("key%d", i), 0)
	end for
	return total + map:size(m) + map:size(s)
end function

constant ITERATIONS = 10
integer chk = work(1000) -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	chk = work(100000)
end for
bench:report("map_ops", ITERATIONS, bench:now() - t0, sprintf("%d", chk))

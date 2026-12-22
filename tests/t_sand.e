-- the rules of demo/raylib/sand.neu, which are in sand_world.neu, with no window
include std/math.e
include std/rand.e
include std/search.e
include std/unittest.e
include ../demo/raylib/sand_world.neu

set_rand(5)

procedure run(integer steps)
	for n = 1 to steps do
		step()
	end for
end procedure

function count(integer m)
	return length(find_all(m, cell))
end function

-- how many cells of material m in column x
function column(integer x, integer m)
	integer n = 0
	for y = 1 to height do
		n += at(x, y) = m
	end for
	return n
end function

-- sand falls to the floor
new_world(5, 10)
put(3, 1, SAND)
run(20)
test_equal("a grain falls to the floor", SAND, at(3, 10))
test_equal("and leaves nothing behind", 1, count(SAND))

-- a heap: no grain is left with nothing under it, and it spreads out
new_world(11, 10)
for y = 1 to 9 do
	put(6, y, SAND)
end for
run(200)
integer floating = 0
for y = 1 to 9 do
	for x = 1 to 11 do
		floating += at(x, y) = SAND and at(x, y + 1) = EMPTY
	end for
end for
test_equal("no grain hangs in the air", 0, floating)
test_true("the heap spreads out", column(6, SAND) < 9)
test_equal("no grain is lost", 9, count(SAND))

-- water levels out
new_world(20, 10)
for y = 1 to 10 do
	for x = 1 to 4 do
		put(x, y, WATER)
	end for
end for
run(400)
sequence levels = {}
for x = 1 to 20 do
	levels &= column(x, WATER)
end for
test_true("water levels out", max(levels) - min(levels) <= 1)
test_equal("no water is lost", 40, count(WATER))

-- sand sinks through water, and oil floats on it
new_world(8, 12)
for x = 1 to 8 do
	for y = 1 to 3 do
		put(x, y, SAND)
	end for
	for y = 4 to 6 do
		put(x, y, WATER)
	end for
	for y = 7 to 9 do
		put(x, y, OIL)
	end for
end for
run(1500)
integer order_ok = 1
for x = 1 to 8 do
	-- a grain or a drop may stay caught, but the layers are in order
	order_ok = order_ok and at(x, 12) = SAND and at(x, 11) = SAND and at(x, 4) = OIL
end for
test_true("sand sinks to the bottom, oil floats to the top", order_ok)
test_equal("nothing is lost", {24, 24, 24}, {count(SAND), count(WATER), count(OIL)})

-- fire spreads through wood and burns it away
new_world(12, 12)
for y = 6 to 12 do
	for x = 3 to 9 do
		put(x, y, WOOD)
	end for
end for
paint(6, 5, 1, FIRE) -- a small brush of it, as a person would paint it
run(3000)
test_true("fire burns most of the wood", count(WOOD) < 49 / 4)
test_equal("and burns out", 0, count(FIRE))

-- water puts fire out
new_world(5, 5)
put(3, 5, WATER)
put(3, 4, FIRE)
put(2, 5, STONE)
put(4, 5, STONE)
run(1)
test_equal("water puts fire out", 0, count(FIRE))

-- a tap pours
new_world(5, 20)
put(3, 1, TAP)
run(40)
test_true("a tap pours water", count(WATER) > 10)

-- a world where nothing moves costs nothing
new_world(30, 20)
for x = 1 to 30 do
	put(x, 20, STONE)
	put(x, 15, SAND)
end for
run(100)
step()
test_equal("a settled world looks at no cell", 0, looked_at)
put(15, 1, SAND)
step()
test_equal("but wakes where something new is put", 1, looked_at)

test_report()

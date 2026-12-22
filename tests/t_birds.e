-- the rules of demo/raylib/birds.neu, which are in birds_world.neu, with no window
include std/math.e
include std/unittest.e
include ../demo/raylib/birds_world.neu

-- two birds alone in the middle of a wide sky
procedure two(sequence a, sequence b)
	new_birds(2, 1000, 1000)
	x = {a[1], b[1]}
	y = {a[2], b[2]}
	vx = {a[3], b[3]}
	vy = {a[4], b[4]}
end procedure

two({500, 500, 2, 0}, {800, 500, 0, 2})
birds:step()
test_equal("birds that see no other fly straight on", {{2, 0}, {0, 2}}, {vx, vy})
test_equal("by their speed", {{502, 800}, {500, 502}}, {x, y})

two({500, 500, 2, 0}, {505, 500, 2, 0})
birds:step()
test_true("birds too near move apart", vx[1] < vx[2])

two({500, 500, 2.5, 0}, {500, 520, 0, 2.5})
birds:step()
test_true("each turns the way its neighbour flies", vy[1] > 0 and vx[2] > 0)

two({500, 500, 2, 0}, {530, 510, 2, 0})
birds:step()
test_true("and drifts towards it", vy[1] > 0 and vy[2] < 0)

two({500, 500, 2, 0}, {800, 500, 2, 0})
birds:step(1, {550, 500})
test_true("a bird turns from a danger, one far away does not", vx[1] < 2 and vx[2] = 2)

two({10, 500, -2, 0}, {990, 500, 2, 0})
for i = 1 to 60 do
	birds:step()
end for
test_true("birds come back from the edge", vx[1] > 0 and vx[2] < 0)

set_rand(1) -- the same flock each time

-- the grid finds the same neighbours as asking every bird: the squares hold all birds once
new_birds(120, 400, 230)
for i = 1 to 120 do
	birds:step()
end for
sequence speed = sqrt(vx * vx + vy * vy)
test_true("never too fast", max(speed) < 3.61)
test_true("and still in sight", min(x) > -60 and max(x) < 460 and min(y) > -60 and max(y) < 290)

-- how much neighbours fly the same way: 0 for any way at all, 1 for all alike
function agreement()
	atom total = 0
	integer pairs = 0
	for i = 1 to length(x) do
		for j = 1 to i - 1 do
			atom dx = x[i] - x[j], dy = y[i] - y[j]
			if dx * dx + dy * dy < SEES * SEES then
				pairs += 1
				total += (vx[i] * vx[j] + vy[i] * vy[j]) /
					sqrt((vx[i] * vx[i] + vy[i] * vy[i]) * (vx[j] * vx[j] + vy[j] * vy[j]))
			end if
		end for
	end for
	return total / pairs
end function
new_birds(120, 400, 230)
test_true("at first they fly every way", agreement() < 0.3)
for i = 1 to 120 do
	birds:step(3)
end for
test_true("soon neighbours fly together", agreement() > 0.5)

test_report()

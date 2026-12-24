-- The land of demo/raylib/flight.neu.
include std/unittest.e
include std/math.e
include ../demo/raylib/flight_world.neu

new_land(3)
test_equal("noise is 0 on the corners of its grid", {0, 0, 0}, {noise(0, 0), noise(5, -7), noise(-300, 12)})
atom low = 9, high = -9, step = 0
for i = 0 to 4000 do
	atom x = i * 0.0731 - 100, z = i * 0.0517 - 70, n = noise(x, z)
	low = min({low, n})
	high = max({high, n})
	step = max({step, abs(noise(x + 0.001, z) - n)})
end for
test_true("noise goes up and down", low < -0.4 and high > 0.4)
test_true("but not too far", low > -1 and high < 1)
test_true("and has no jumps", step < 0.01)

sequence one = make_piece(0, 0), east = make_piece(1, 0), south = make_piece(0, 1), west = make_piece(-1, 0)
integer points = (CELLS + 1) * (CELLS + 1)
test_equal("points and colours", {points * 3, points * 4}, {length(one[1]), length(one[2])})

function edge(sequence piece, integer column, integer row) -- one side of a piece
	sequence result = {}
	for i = 0 to CELLS do
		integer c = column, r = row
		if c < 0 then
			c = i
		else
			r = i
		end if
		integer at = r * (CELLS + 1) + c
		result = append(result, piece[1][at * 3 + 2] & piece[2][at * 4 + 1 .. at * 4 + 4])
	end for
	return result
end function
test_equal("pieces fit together, to the east", edge(one, CELLS, 0), edge(east, 0, 0))
test_equal("to the west", edge(one, 0, 0), edge(west, CELLS, 0))
test_equal("and to the south", edge(one, -1, CELLS), edge(south, -1, 0))
test_equal("a piece is the same when you come back", one, make_piece(0, 0))
test_true("colours are bytes", min(one[2]) >= 0 and max(one[2]) <= 255)
new_land(4)
test_false("another land is different", equal(one, make_piece(0, 0)))
new_land(3)
test_equal("and the first can be made again", one, make_piece(0, 0))

integer wet = 0, tall = 0
for x = -3000 to 3000 by 60 do
	for z = -3000 to 3000 by 60 do
		atom h = height(x, z)
		wet += h < SEA
		tall += h > 50
	end for
end for
test_true("there is water, but not only water", wet > 800 and wet < 8000)
test_true("and there are mountains", tall > 100)

test_equal("snow on the top", {242, 246, 252}, colour_of(90, 1))
test_equal("rock where it is steep", {122, 112, 102}, colour_of(90, 0.4))
test_equal("deep water", {24, 72, 125}, colour_of(-50, 1))

sequence t = triangles()
test_equal("two triangles for each square", CELLS * CELLS * 6, length(t))
test_equal("every point is used", {0, points - 1}, {min(t), max(t)})
test_report()

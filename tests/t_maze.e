-- demo/raylib/maze_world.neu, the maze of maze.neu
include std/unittest.e
include ../demo/raylib/maze_world.neu

procedure check(sequence name, integer wide, integer high)
	maze_begin(wide, high)
	integer steps = 0
	while maze_dig() do
		steps += 1
	end while
	-- each room but the first is dug once, and left once
	test_equal(name & ": steps", 2 * wide * high - 1, steps)
	test_equal(name & ": the digger is gone", 0, maze_digger())
	integer floors = 0, edge = 0
	for i = 1 to length(squares) do
		if squares[i] = FLOOR then
			floors += 1
			integer column = remainder(i - 1, maze_w), row = floor((i - 1) / maze_w)
			edge += column = 0 or column = maze_w - 1 or row = 0 or row = maze_h - 1
		end if
	end for
	-- all rooms, and one opening for each but the first: so there is one way only
	test_equal(name & ": floors", 2 * wide * high - 1, floors)
	test_equal(name & ": the wall around it is whole", 0, edge)

	integer start = maze_room(1, 1), goal = maze_room(wide, high)
	maze_search(start)
	while maze_spread() do
	end while
	integer missed = 0
	for i = 1 to length(squares) do
		missed += (squares[i] = FLOOR) != (reached[i] > 0)
	end for
	test_equal(name & ": every floor is reached, and no wall", 0, missed)
	integer before = reached[goal]
	sequence way = maze_way(goal)
	test_equal(name & ": the way", {goal, start, before}, {way[1], way[$], length(way)})
	integer jumps = 0
	for i = 2 to length(way) do
		jumps += not find(way[i] - way[i - 1], {1, -1, maze_w, -maze_w})
	end for
	test_equal(name & ": step by step", 0, jumps)

	maze_open(5)
	maze_search(start)
	while maze_spread() do
	end while
	test_true(name & ": more openings never make it longer", reached[goal] <= before)
end procedure

check("small", 2, 2)
check("one row", 6, 1)
check("large", 30, 20)

test_report()

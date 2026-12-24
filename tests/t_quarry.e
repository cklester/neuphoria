-- The rules of demo/raylib/quarry.neu.
include std/rand.e
include std/unittest.e
include ../demo/raylib/quarry_world.neu

-- a slab turned four times is the same; no slab has four stones
for i = 1 to length(SLABS) do
	sequence s = turned(SLABS[i], 1)
	s = turned(s, 3)
	test_equal(sprintf("slab %d turned around", i), SLABS[i], s)
	test_not_equal("not four", 4, length(s))
end for
test_equal("a pair stands", {{0, 0}, {0, 1}}, turned(SLABS[1]))
test_equal("joins", {JOIN_DOWN, JOIN_UP + JOIN_RIGHT, JOIN_LEFT},
	{joins(SLABS[3], 1), joins(SLABS[3], 2), joins(SLABS[3], 3)})

function kinds(sequence events)
	sequence list = {}
	for i = 1 to length(events) do
		list = append(list, events[i][1])
	end for
	return list
end function
function stones()
	integer n = 0
	for y = 1 to PIT_H do
		for x = 1 to PIT_W do
			n += pit[y][x] != 0
		end for
	end for
	return n
end function
procedure take_slab(integer which, integer x)
	kind = which
	slab = SLABS[which]
	slab_x = x
	slab_y = 1
end procedure
-- until the next slab comes, or the end
function wait_for_slab()
	sequence events = {}
	for i = 1 to 1000 do
		events &= step_quarry(0.05)
		if state = PLAYING or state = OVER then
			exit
		end if
	end for
	return events
end function

start_quarry()
test_equal("the start", {PLAYING, 0, 0, 1, 3, 0}, {state, score, rows, level, length(coming), stones()})
take_slab(2, 1)
test_equal("a wall", 0, move_slab(-1))
test_equal("to the right", 1, move_slab(1))
test_equal("moved", 2, slab_x)
test_equal("it falls", {}, step_quarry(pace() + 0.001))
test_equal("by one row", 2, slab_y)
test_equal("where it will lie", PIT_H, landing())
test_equal("turning", 1, turn_slab())
test_equal("three high", {{0, 0}, {0, 1}, {0, 2}}, slab)
test_equal("dropped", {E_LANDED}, kinds(drop_slab()))
test_equal("in the pit", {3, 2 * 16 + JOIN_DOWN, 2 * 16 + JOIN_UP + JOIN_DOWN, 2 * 16 + JOIN_UP},
	{stones(), pit[PIT_H - 2][3], pit[PIT_H - 1][3], pit[PIT_H][3]})

-- turning back and forth, or all the way around, leaves a slab where it was
for i = 1 to length(SLABS) do
	take_slab(i, 5)
	slab_y = 8
	integer turns = turn_slab() + turn_slab(3) + turn_slab(3) + turn_slab()
	test_equal(sprintf("slab %d back and forth", i), {4, 5, 8, SLABS[i]}, {turns, slab_x, slab_y, slab})
	turns = turn_slab() + turn_slab() + turn_slab() + turn_slab()
	test_equal(sprintf("slab %d around", i), {4, 5, 8, SLABS[i]}, {turns, slab_x, slab_y, slab})
end for

-- turning beside a wall
take_slab(2, 1)
integer ignored = turn_slab()
while move_slab(-1) do
end while
test_equal("at the wall", 1, slab_x)
test_equal("it steps aside", {1, 3, 1}, {turn_slab(), wide(slab), slab_x})

-- a row
start_quarry()
pit[PIT_H] = repeat(16, PIT_W)
pit[PIT_H][1] = 0
pit[PIT_H][2] = 0
take_slab(1, 1)
test_equal("a full row", {E_LANDED, E_ROWS}, kinds(drop_slab()))
test_equal("it waits", {CLEARING, {PIT_H}}, {state, full_rows})
test_equal("nothing moves then", {0, 0, {}}, {move_slab(1), turn_slab(), drop_slab()})
sequence events = wait_for_slab()
test_equal("it is gone", {{}, 0, 1, 120}, {events, stones(), rows, score})

-- what hangs loose falls, and fills another row
start_quarry()
pit[PIT_H - 1] = repeat(16, PIT_W)
pit[PIT_H - 1][1] = 0
pit[PIT_H - 1][2] = 0
pit[PIT_H] = repeat(16, PIT_W)
pit[PIT_H][8] = 0
pit[PIT_H - 2][8] = 32
take_slab(1, 1)
events = drop_slab()
events &= wait_for_slab()
test_equal("a chain", {E_LANDED, E_ROWS, E_ROWS, E_CHAIN}, kinds(events))
test_equal("both rows are gone", {0, 2}, {stones(), rows})
test_true("a chain counts more", score > 300)

-- a slab that is cut in two is no longer joined
start_quarry()
pit[PIT_H] = repeat(16, PIT_W)
pit[PIT_H][1] = 0
take_slab(3, 1)
events = drop_slab()
events &= wait_for_slab()
test_equal("a corner covers two", 0, find(E_ROWS, kinds(events)))
start_quarry()
pit[PIT_H] = repeat(16, PIT_W)
pit[PIT_H][1] = 0
take_slab(2, 1)
ignored = turn_slab()
while move_slab(-1) do
end while
events = drop_slab()
events &= wait_for_slab()
test_equal("two are left, one lower", {2, 32 + JOIN_DOWN, 32 + JOIN_UP},
	{stones(), pit[PIT_H - 1][1], pit[PIT_H][1]})

-- eight rows make a level, and it gets faster
atom slow = pace()
rows = 7
pit[PIT_H] = repeat(16, PIT_W)
take_slab(1, 4)
events = drop_slab()
events &= wait_for_slab()
test_true("the next level", find(E_LEVEL, kinds(events)) and level = 2 and pace() < slow)

-- the end
start_quarry()
for y = 1 to PIT_H do
	pit[y] = repeat(16, PIT_W)
	pit[y][1 + remainder(y, 2)] = 0
end for
pit[1] = repeat(0, PIT_W)
pit[2] = repeat(0, PIT_W)
take_slab(2, 4)
ignored = turn_slab()
slab_y = 0
events = drop_slab()
test_equal("the pit is full", {{E_LANDED, E_OVER}, OVER}, {kinds(events), state})
test_equal("then nothing happens", {}, step_quarry(1))

-- a slab can be pushed while it lies, but not for ever
start_quarry()
take_slab(1, 5)
slab_y = PIT_H
integer pushes = 0
while state = PLAYING and slab_y = PIT_H and pushes < 100 do
	pushes += 1
	ignored = move_slab(1 - 2 * remainder(pushes, 2))
	events = step_quarry(0.2)
end while
test_true("at last it lies", pushes > 10 and pushes < 30)

-- the computer plays: 250 slabs in each of three pits
integer sound_ = 1
for game = 1 to 3 do
	set_rand(game)
	start_quarry()
	for i = 1 to 250 do
		if state = OVER then
			exit
		end if
		sequence place = best_place()
		slab = turned(slab, place[1])
		slab_x = place[2]
		events = drop_slab()
		events = wait_for_slab()
		-- every join has its other half
		for y = 1 to PIT_H do
			for x = 1 to PIT_W do
				if and_bits(pit[y][x], JOIN_RIGHT) and (x = PIT_W or not and_bits(pit[y][x + 1], JOIN_LEFT)) then
					sound_ = 0
				end if
				if and_bits(pit[y][x], JOIN_DOWN) and (y = PIT_H or not and_bits(pit[y + 1][x], JOIN_UP)) then
					sound_ = 0
				end if
			end for
		end for
	end for
	test_true(sprintf("the computer lasts in game %d", game), state != OVER)
	test_true("and digs", rows > 40)
end for
test_true("slabs stay whole", sound_)
test_report()

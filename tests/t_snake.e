-- The rules of demo/raylib/snake.neu.
include std/rand.e
include std/unittest.e
include std/math.e
include ../demo/raylib/snake_world.neu

function c(integer x, integer y)
	return x + y * WIDE
end function

test_equal("beside", {c(5, 4), c(6, 5), c(5, 6), c(4, 5)},
	{beside(c(5, 5), UPWARDS), beside(c(5, 5), TO_RIGHT), beside(c(5, 5), DOWNWARDS), beside(c(5, 5), TO_LEFT)})
test_equal("the field goes round", {c(0, HIGH - 1), c(WIDE - 1, 0), c(0, 5), c(7, 0)},
	{beside(0, UPWARDS), beside(0, TO_LEFT), beside(c(WIDE - 1, 5), TO_RIGHT), beside(c(7, HIGH - 1), DOWNWARDS)})

test_equal("the first player", 1, join_snakes(5, "Ann"))
test_equal("the second", 2, join_snakes(6, "Bob"))
test_equal("another name, the same colour", 1, join_snakes(5, "Anna"))
snake s = snake_of(5)
test_equal("the name", "Anna", s.name)
test_equal("nobody", 0, snake_of(99))
test_equal("apples", 5, length(food()))

procedure at(atom id, sequence body, integer way)
	place_snake(id, body, way)
end procedure
function body(atom id)
	snake one = snake_of(id)
	return one.body
end function
function score(atom id)
	snake one = snake_of(id)
	return one.score
end function

-- far from each other
at(5, {c(10, 5), c(9, 5), c(8, 5)}, TO_RIGHT)
at(6, {c(10, 20), c(9, 20), c(8, 20)}, TO_RIGHT)
place_food({c(12, 5), c(0, 0), c(1, 0), c(2, 0), c(3, 0)})
sequence events = step_snakes()
test_equal("nothing happens", {}, events)
test_equal("a step", {c(11, 5), c(10, 5), c(9, 5)}, body(5))
events = step_snakes()
test_equal("an apple", {event(what => EATEN, id => 5, cell => c(12, 5))}, events)
test_equal("it counts", {1, 0}, {score(5), score(6)})
test_equal("and the snake grows", 4, length(body(5)))
test_equal("there is a new apple", 5, length(food()))
place_food({c(0, 0), c(1, 0), c(2, 0), c(3, 0), c(4, 0)})

turn_snake(5, TO_LEFT)
events = step_snakes()
test_equal("it cannot turn back", c(13, 5), max(body(5)))
turn_snake(5, DOWNWARDS)
turn_snake(5, TO_LEFT)
turn_snake(5, UPWARDS) -- a third does not wait
turn_snake(5, 7)
turn_snake(5, -1)
turn_snake(77, 1)
events = step_snakes() & step_snakes() & step_snakes()
test_equal("two turns", {c(11, 6), c(12, 6), c(13, 6), c(13, 5)}, body(5))

-- its own tail
at(5, {c(20, 10), c(20, 11), c(21, 11), c(21, 10)}, UPWARDS)
turn_snake(5, TO_RIGHT)
events = step_snakes()
test_equal("where the tail just was is free", {}, events)
at(5, {c(20, 10), c(20, 11), c(21, 11), c(21, 10), c(21, 9), c(20, 9)}, UPWARDS)
turn_snake(5, TO_RIGHT)
events = step_snakes()
test_equal("but not where the body is", {event(what => CRASHED, id => 5, cell => c(21, 10))}, events)
s = snake_of(5)
test_equal("half is lost", {0, 0}, {s.alive, s.score})
integer steps = 0
while steps < 100 do
	events = step_snakes()
	s = snake_of(5)
	steps += 1
	if s.alive then
		exit
	end if
end while
test_true("it comes back", steps > 5 and steps < 30)

-- two heads
at(5, {c(30, 10), c(29, 10)}, TO_RIGHT)
at(6, {c(32, 10), c(33, 10)}, TO_LEFT)
events = step_snakes()
test_equal("both crash in the same cell", {event(what => CRASHED, id => 5, cell => c(31, 10)), event(what => CRASHED, id => 6, cell => c(31, 10))}, events)
at(5, {c(30, 10), c(29, 10)}, TO_RIGHT)
at(6, {c(31, 10), c(32, 10)}, TO_LEFT)
events = step_snakes()
test_equal("and when they pass through each other", 2, length(events))
at(5, {c(30, 10), c(29, 10)}, TO_RIGHT)
at(6, {c(31, 8), c(31, 9), c(31, 10), c(31, 11), c(31, 12)}, UPWARDS)
events = step_snakes()
test_equal("only who runs into the other", {event(what => CRASHED, id => 5, cell => c(31, 10))}, events)

-- how many can play
for i = 1 to 6 do
	test_equal("player", i + 2, join_snakes(100 + i, "x"))
end for
test_equal("eight are the most", 0, join_snakes(200, "x"))
leave_snakes(102)
leave_snakes(999)
test_equal("who comes gets the free colour", 4, join_snakes(200, "x"))

-- the computer plays: it should do well, and somebody wins in the end
for i = 1 to 6 do
	leave_snakes(100 + i)
end for
leave_snakes(200)
leave_snakes(5)
leave_snakes(6)
set_rand(8)
for i = 1 to 4 do
	integer ignored = join_snakes(-i, sprintf("C%d", i), 1)
end for
steps = 0
integer eaten = 0, crashes = 0, good = 1
while steps < 20000 and length(won_by()) = 0 do
	steps += 1
	events = step_snakes()
	for i = 1 to length(events) do
		eaten += events[i].what = EATEN
		crashes += events[i].what = CRASHED
	end for
	sequence all = snakes(), apples = food()
	for i = 1 to length(all) do
		if all[i].alive then
			sequence b = all[i].body
			for k = 2 to length(b) do
				-- each piece is beside the one before it
				if not find(b[k], {beside(b[k - 1], 0), beside(b[k - 1], 1), beside(b[k - 1], 2), beside(b[k - 1], 3)}) then
					good = 0
				end if
			end for
			good = good and not find(b[1], apples)
		end if
	end for
end while
test_true("the snakes stay whole", good)
sequence who = won_by() & " "
test_equal("somebody wins", 'C', who[1])
test_true("with few crashes", crashes * 5 < eaten)
events = step_snakes()
test_equal("then everything stands still", {}, events)
new_game()
test_equal("a new game", {"", 0}, {won_by(), score(-1)})
test_report()

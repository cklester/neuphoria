-- The rules of demo/raylib/meteors.neu.
include std/rand.e
include std/unittest.e
include std/math.e
include ../demo/raylib/meteors_world.neu

function near(atom a, atom b)
	return abs(a - b) < 0.001
end function
function kinds(sequence events)
	sequence list = {}
	for i = 1 to length(events) do
		list = append(list, events[i][1])
	end for
	return list
end function

test_equal("the shortest way leads over the edge", {-20, 30}, way_to(10, SPACE_H - 10, SPACE_W - 10, 20))
test_equal("or not", {100, -50}, way_to(300, 300, 400, 250))
test_equal("around", {0, 5, 95}, {around(100, 100), around(105, 100), around(-5, 100)})

set_rand(5)
start_meteors()
test_equal("the start", {3, 0, 1, 0, 4}, {lives, score, wave, is_over, length(rocks)})
integer far = 1
for i = 1 to length(rocks) do
	sequence d = way_to(ship[S_X], ship[S_Y], rocks[i][R_X], rocks[i][R_Y])
	far = far and sqrt(sum(d * d)) >= 220
end for
test_true("no rock is near the ship", far)

-- one large rock, and a shot at it
procedure only(sequence rock)
	rocks = {rock}
	shots = {}
	gifts = {}
end procedure
sequence events = {}
only(new_rock(SPACE_W / 2, 100, 0, 0, 3))
events = step_meteors(0.01, 0, 0, 1)
test_equal("a shot", {{E_SHOT}, 1}, {kinds(events), length(shots)})
events = step_meteors(0.01, 0, 0, 1)
test_equal("the gun has to load", {{}, 1}, {kinds(events), length(shots)})
for i = 1 to 100 do
	events = step_meteors(0.01)
	if length(events) then
		exit
	end if
end for
test_equal("it hits", {{E_ROCK}, 0, 20}, {kinds(events), length(shots), score})
test_equal("two smaller rocks", {2, 2, 2}, {length(rocks), rocks[1][R_SIZE], rocks[2][R_SIZE]})
only(new_rock(100, 100, 0, 0, 1))
shots = {{100, 130, 0, -600, 1}}
events = step_meteors(0.02)
test_equal("a small one is gone", {{E_ROCK}, 0, 120}, {kinds(events), length(rocks), score})
only(new_rock(100, 100, 0, 0, 1))
shots = {{300, 300, 0, 0, 0.05}}
events = step_meteors(0.03) & step_meteors(0.03)
test_equal("a shot does not fly for ever", {{}, 0}, {events, length(shots)})
shots = {{100, 2, 0, -600, 1}}
rocks = {new_rock(100, SPACE_H - 30, 0, 0, 1)}
events = step_meteors(0.03)
test_equal("a shot hits over the edge", {E_ROCK}, kinds(events))

-- the ship
start_meteors()
only(new_rock(100, 100, 0, 0, 1))
atom angle = ship[S_ANGLE]
events = step_meteors(0.1, 1)
test_true("it turns right", ship[S_ANGLE] > angle)
events = step_meteors(0.1, -1)
test_true("and back", near(ship[S_ANGLE], angle))
events = step_meteors(0.1, 0, 1)
test_true("it flies up", ship[S_VY] < -30 and abs(ship[S_VX]) < 0.001 and ship[S_Y] < SPACE_H / 2)
only(new_rock(ship[S_X], ship[S_Y], 0, 0, 2))
events = step_meteors(0.01)
test_equal("a new ship is safe", {{}, 3}, {events, lives})
ship[S_SAFE] = 0
events = step_meteors(0.01)
test_equal("then it is not", {{E_SHIP, E_ROCK}, 2, 0, 0}, {kinds(events), lives, length(ship), is_over})
rocks = {new_rock(100, 100, 0, 0, 1)}
for i = 1 to 100 do
	events = step_meteors(0.02, 1, 1, 1)
	if length(ship) then
		exit
	end if
end for
test_true("another ship comes", i_between(length(ship), 1, 99) and ship[S_SAFE] > 1)
function i_between(integer x, integer low, integer high)
	return x >= low and x <= high
end function

for kind = G_GUNS to G_LIFE do
	gifts = {{ship[S_X], ship[S_Y], kind, 9}}
	ship[S_SAFE] = 1
	events = step_meteors(0.01)
	test_equal("collect", {{E_GIFT}, 0}, {kinds(events), length(gifts)})
end for
test_true("three guns and a shield", ship[S_TRIPLE] > 9 and ship[S_SAFE] > 0.9)
test_equal("a ship more", 3, lives)
events = step_meteors(0.2, 0, 0, 1)
test_equal("three shots", 3, length(shots))
gifts = {{10, 10, G_LIFE, 0.05}}
events = step_meteors(0.06)
test_equal("a gift does not wait for ever", 0, length(gifts))

lives = 1
ship[S_SAFE] = 0
only(new_rock(ship[S_X], ship[S_Y], 0, 0, 1))
events = step_meteors(0.01)
test_equal("the last ship", {0, 1}, {lives, is_over})
events = {}
for i = 1 to 100 do
	events &= step_meteors(0.05, 1, 1, 1)
end for
test_equal("then nothing comes", {{}, 0}, {events, length(ship)})

-- the computer plays: it clears some waves, and nothing leaves space
integer waves = 0, inside = 1
for game = 1 to 5 do
	set_rand(game)
	start_meteors()
	for i = 1 to 12000 do -- two minutes
		sequence wish = autopilot()
		events = step_meteors(0.01, wish[1], wish[2], wish[3])
		if is_over then
			exit
		end if
		for k = 1 to length(rocks) do
			sequence r = rocks[k]
			if r[R_X] < 0 or r[R_X] > SPACE_W or r[R_Y] < 0 or r[R_Y] > SPACE_H then
				inside = 0
			end if
		end for
	end for
	waves += wave
end for
test_true("everything stays in space", inside)
test_true("the computer plays well", waves >= 10)
if waves < 10 then
	printf(1, "waves in five games: %d\n", waves)
end if
test_report()

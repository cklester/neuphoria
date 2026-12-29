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
		list = append(list, events[i].what)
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
	sequence d = way_to(player.x, player.y, rocks[i].x, rocks[i].y)
	far = far and sqrt(sum(d * d)) >= 220
end for
test_true("no rock is near the ship", far)

-- one large rock, and a shot at it
procedure only(rock r)
	rocks = {r}
	shots = {}
	gifts = {}
end procedure
sequence events = {}
only(new_rock(SPACE_W / 2, 100, 0, 0, 3))
events = step_meteors(0.01, controls(trigger => 1))
test_equal("a shot", {{E_SHOT}, 1}, {kinds(events), length(shots)})
events = step_meteors(0.01, controls(trigger => 1))
test_equal("the gun has to load", {{}, 1}, {kinds(events), length(shots)})
for i = 1 to 100 do
	events = step_meteors(0.01)
	if length(events) then
		exit
	end if
end for
test_equal("it hits", {{E_ROCK}, 0, 20}, {kinds(events), length(shots), score})
test_equal("two smaller rocks", {2, 2, 2}, {length(rocks), rocks[1].size, rocks[2].size})
only(new_rock(100, 100, 0, 0, 1))
shots = {shot(x => 100, y => 130, vx => 0, vy => -600, left => 1)}
events = step_meteors(0.02)
test_equal("a small one is gone", {{E_ROCK}, 0, 120}, {kinds(events), length(rocks), score})
only(new_rock(100, 100, 0, 0, 1))
shots = {shot(x => 300, y => 300, vx => 0, vy => 0, left => 0.05)}
events = step_meteors(0.03) & step_meteors(0.03)
test_equal("a shot does not fly for ever", {{}, 0}, {events, length(shots)})
shots = {shot(x => 100, y => 2, vx => 0, vy => -600, left => 1)}
rocks = {new_rock(100, SPACE_H - 30, 0, 0, 1)}
events = step_meteors(0.03)
test_equal("a shot hits over the edge", {E_ROCK}, kinds(events))

-- the ship
start_meteors()
only(new_rock(100, 100, 0, 0, 1))
atom angle = player.angle
events = step_meteors(0.1, controls(turn => 1))
test_true("it turns right", player.angle > angle)
events = step_meteors(0.1, controls(turn => -1))
test_true("and back", near(player.angle, angle))
events = step_meteors(0.1, controls(thrust => 1))
test_true("it flies up", player.vy < -30 and abs(player.vx) < 0.001 and player.y < SPACE_H / 2)
only(new_rock(player.x, player.y, 0, 0, 2))
events = step_meteors(0.01)
test_equal("a new ship is safe", {{}, 3}, {events, lives})
player.safe = 0
events = step_meteors(0.01)
test_equal("then it is not", {{E_SHIP, E_ROCK}, 2, 0, 0}, {kinds(events), lives, player.here, is_over})
rocks = {new_rock(100, 100, 0, 0, 1)}
for i = 1 to 100 do
	events = step_meteors(0.02, controls(turn => 1, thrust => 1, trigger => 1))
	if player.here then
		exit
	end if
end for
test_true("another ship comes", player.here and player.safe > 1)

for kind = G_GUNS to G_LIFE do
	gifts = {gift(x => player.x, y => player.y, kind => kind)}
	player.safe = 1
	events = step_meteors(0.01)
	test_equal("collect", {{E_GIFT}, 0}, {kinds(events), length(gifts)})
end for
test_true("three guns and a shield", player.triple > 9 and player.safe > 0.9)
test_equal("a ship more", 3, lives)
events = step_meteors(0.2, controls(trigger => 1))
test_equal("three shots", 3, length(shots))
gifts = {gift(x => 10, y => 10, kind => G_LIFE, left => 0.05)}
events = step_meteors(0.06)
test_equal("a gift does not wait for ever", 0, length(gifts))

lives = 1
player.safe = 0
only(new_rock(player.x, player.y, 0, 0, 1))
events = step_meteors(0.01)
test_equal("the last ship", {0, 1}, {lives, is_over})
events = {}
for i = 1 to 100 do
	events &= step_meteors(0.05, controls(turn => 1, thrust => 1, trigger => 1))
end for
test_equal("then nothing comes", {{}, 0}, {events, player.here})

-- the computer plays: it clears some waves, and nothing leaves space
integer waves = 0, inside = 1
for game = 1 to 5 do
	set_rand(game)
	start_meteors()
	for i = 1 to 12000 do -- two minutes
		events = step_meteors(0.01, autopilot())
		if is_over then
			exit
		end if
		for k = 1 to length(rocks) do
			rock r = rocks[k]
			if r.x < 0 or r.x > SPACE_W or r.y < 0 or r.y > SPACE_H then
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

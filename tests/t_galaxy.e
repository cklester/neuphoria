-- the stars of demo/raylib/galaxy.neu, which are in galaxy_world.neu, with no window
include std/math.e
include std/unittest.e
include ../demo/raylib/galaxy_world.neu

-- a light star goes round a heavy one and comes back to where it was
constant HEAVY = 1000000, FAR = 100
clear()
add_star(0, 0, 0, 0, HEAVY)
atom d2 = FAR * FAR + 150
atom speed = sqrt(HEAVY * FAR * FAR / (d2 * sqrt(d2)))
add_star(FAR, 0, 0, speed, 0.001)
integer round = floor(2 * PI * FAR / speed / 0.001 + 0.5)
integer kept = 1
for i = 1 to round do
	galaxy:step(0.001)
	if abs(sqrt(x[2] * x[2] + y[2] * y[2]) - FAR) > 1 then
		kept = 0
	end if
end for
test_true("a star keeps to its circle", kept)
test_true("and comes round again", abs(x[2] - FAR) < 1 and abs(y[2]) < 1)

-- grouping far stars gives nearly the same pull as adding every pair
set_seed(1)
two_galaxies(400)
sequence vx0 = vx, vy0 = vy
near = 0
cut_sky()
pull(1)
integer every_pair = sums
sequence ax = vx - vx0, ay = vy - vy0
test_equal("near 0 adds every pair", 400 * 400, every_pair)
vx = vx0
vy = vy0
near = 0.8
cut_sky()
pull(1)
sequence off = sqrt(power(vx - vx0 - ax, 2) + power(vy - vy0 - ay, 2))
sequence whole = sqrt(power(ax, 2) + power(ay, 2))
test_true("on average within 2%", sum(off / whole) / 400 < 0.02)
test_true("with far fewer sums", sums < every_pair / 3)

-- pulls between pairs cancel out, so all together keep their momentum
set_seed(1)
two_galaxies(300)
near = 0
atom before = sum(vx * mass)
for i = 1 to 20 do
	galaxy:step(1/60)
end for
test_true("momentum is kept", abs(sum(vx * mass) - before) < 1e-6 * sum(abs(vx * mass)))

-- with shares, each star has its turn
near = 0.8
sequence was = vx
galaxy:step(1/60, 3)
integer first_share = sum(vx != was)
galaxy:step(1/60, 3)
galaxy:step(1/60, 3)
test_equal("a third of the stars in one step", 100, first_share)
test_equal("all of them in three", 300, sum(vx != was))

-- stars on one spot do not cut the sky for ever
clear()
for i = 1 to 5 do
	add_star(10, 10, 0, 0, 1)
end for
galaxy:step(1/60)
test_equal("stars on one spot stay there", {repeat(10, 5), repeat(10, 5)}, {x, y})
test_equal("and are not pulled", repeat(0, 5), vx)
clear()
add_star(5, 5, 60, 0, 1)
galaxy:step(1/60)
test_equal("one star alone goes straight on", {{6}, {5}}, {x, y})

test_report()

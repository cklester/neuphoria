-- the ray tracer of demo/raylib/raytrace.neu, which is in raytrace_world.neu, with no window
include std/math.e
include std/unittest.e
include ../demo/raylib/raytrace_world.neu

constant DULL = {0.5, 0.5, 0.5}

function close_to(object a, object b)
	return max(abs(a - b)) < 1e-9
end function

-- what a ray meets first
set_balls({{0, 1, 5, 1, DULL, 0}, {0, 1, 9, 1, DULL, 0}})
test_equal("the nearer of two balls", 1, first_hit(0, 1, 0, 0, 0, 1))
test_true("at its near side", close_to(hit_at, 4))
test_equal("the far one from the other side", 2, first_hit(0, 1, 14, 0, 0, -1))
test_equal("a ball behind is not met", -1, first_hit(0, 1, 20, 0, 0, 1))
test_equal("nor one beside the ray", -1, first_hit(1.5, 1, 0, 0, 0, 1))
test_equal("straight down is the floor", 0, first_hit(3, 2, 0, 0, -1, 0))
test_true("as far as the eye is high", close_to(hit_at, 2))

-- the sun is up and to the front left, so the shadow falls behind on the right
set_balls({{0, 1, 0, 1, DULL, 0}})
test_true("behind the ball is shadow", in_shadow(0.6, 0, 0.5))
test_false("in front of it is sun", in_shadow(-2, 0, -2))

-- the same floor, darker in the shadow
sequence dark = follow(1.2, 0.05, 0.9, 0, -1, 0, 0)
set_balls({})
sequence lit = follow(1.2, 0.05, 0.9, 0, -1, 0, 0)
test_true("the shadow is darker", sum(dark) < sum(lit) * 0.6)

-- a perfect mirror shows just what the mirrored ray sees
set_balls({{0, 3, 5, 1, DULL, 1}})
sequence seen = follow(0, 3, 0, 0, 0, 1, 1)
set_balls({})
test_true("a mirror shows the sky behind the eye", max(abs(seen - follow(0, 3, 4, 0, 0, -1, 0))) < 0.01)

-- the picture
set_balls(SCENE)
look({0, 1, -8}, {0, 1, 0}, 32, 18)
sequence line = row(0)
test_equal("a row has a pixel for each column", 32, length(line))
test_equal("in blocks too", 32, length(row(0, 5)))
test_equal("smoothed too", 32, length(smooth_row(0)))
test_equal("pixels are opaque", #FF, floor(line[1] / #1000000))
test_equal("black", #FF000000, pixel({0, 0, 0}))
test_equal("colours brighter than white stay in range", #FFFFFFFF, pixel({4, 4, 4}))
test_equal("red is the lowest byte", #FF0000FF, pixel({1, 0, 0}))

-- looking straight ahead at one ball, left and right are the same height
set_balls({{0, 1, 0, 1, DULL, 0}})
look({0, 1, -8}, {0, 1, 0}, 33, 33)
test_true("the middle of the picture is the ball",
	close_to(look_at(16.5, 16.5), follow(0, 1, -8, 0, 0, 1, BOUNCES)))

test_report()

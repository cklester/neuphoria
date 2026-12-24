-- How the plants of demo/raylib/plants.neu grow.
include std/unittest.e
include std/math.e
include ../demo/raylib/plants_world.neu

for kind = 1 to length(KIND_NAMES) do
	set_rand(kind)
	sequence it = plant(kind), name = KIND_NAMES[kind]
	integer count = length(it[PARENT]), good = 1
	test_true(name & ": has branches", count > 10 and count < 5000)
	for i = 1 to count do
		integer p = it[PARENT][i]
		if p >= i then
			good = 0
		elsif p and it[BORN][i] < it[BORN][p] then
			good = 0
		end if
	end for
	test_true(name & ": a branch comes after the one it grows from", good)

	sequence s = shape(it, 0, 0, 0)
	test_equal(name & ": nothing at first", 0, max(s[PART]))
	atom age = grown_up(it)
	s = shape(it, age / 2, 0, 0)
	test_true(name & ": half way", max(s[PART]) = 1 and min(s[PART]) = 0)
	s = shape(it, age + 0.001, 0, 0)
	test_equal(name & ": full grown", 1, min(s[PART]))
	test_true(name & ": it grows upwards", max(s[UP]) > 60)
	-- each branch is as long as it should be
	good = 1
	for i = 1 to count do
		integer p = it[PARENT][i]
		atom dx = s[RIGHT][i], dy = s[UP][i]
		if p then
			dx -= s[RIGHT][p]
			dy -= s[UP][p]
		end if
		if abs(sqrt(dx * dx + dy * dy) - it[LONG][i]) > 1e-6 then
			good = 0
		end if
	end for
	test_true(name & ": the length of each branch", good)
	sequence w = shape(it, age + 0.001, 2, 1)
	test_true(name & ": the wind moves it to the right", sum(w[RIGHT]) > sum(s[RIGHT]))
	test_equal(name & ": the same time, the same shape", w, shape(it, age + 0.001, 2, 1))
end for
test_report()

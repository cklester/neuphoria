-- the sums of demo/raylib/mandelbrot.neu, which are in mandelbrot_world.neu, with no window
include std/math.e
include std/unittest.e
include ../demo/raylib/mandelbrot_world.neu

test_equal("0 is in the set", 500, turns(0, 0, 500))
test_equal("-1 too", 500, turns(-1, 0, 500))
test_equal("and i, which no shortcut catches", 500, turns(0, 1, 500))
test_equal("-2 is its tip", 500, turns(-2, 0, 500))
test_equal("10 runs away at once", 1, turns(10, 0, 500))
-- 1, 2, 5, 26: past 8 on the fourth
test_equal("1 on the fourth turn", 4, turns(1, 0, 500))
test_equal("from 26", 26 * 26, end_size)
test_equal("above and below are alike", turns(-0.75, 0.1, 500), turns(-0.75, -0.1, 500))
-- known: near -0.75, turns times the distance comes to pi
test_true("pi in the valley", abs(turns(-0.75, 0.001, 5000) * 0.001 - PI) < 0.01)

test_equal("the set is black", #FF000000, colour(0, 0, 100))
test_not_equal("the outside is not", #FF000000, colour(0.3, 0.6, 200))
test_true("deeper views count further", enough(1000) > enough(1))

sequence line = row(-2.2, 0.3, 0.05, 60, 100)
test_equal("a row has a pixel for each column", 60, length(line))
test_equal("each the colour of its point", colour(-2.2 + 10 * 0.05, 0.3, 100), line[11])
sequence blocks = row(-2.2, 0.3, 0.05, 60, 100, 8)
test_equal("in blocks as many", 60, length(blocks))
test_equal("eight alike", repeat(line[9], 8), blocks[9..16])

test_report()

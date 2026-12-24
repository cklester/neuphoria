-- The filters of demo/raylib/filters.neu.
include std/unittest.e
include std/math.e
include ../demo/raylib/filters_world.neu

function plain(integer w, integer h, sequence colour)
	return {w, h, repeat(colour[1], w * h), repeat(colour[2], w * h), repeat(colour[3], w * h)}
end function

function near(object a, object b)
	return max(abs(a - b)) < 1e-9
end function

function first_of(sequence picture)
	return picture[REDS]
end function

sequence flat = plain(7, 5, {40, 120, 200}), x
test_true("a plain picture stays as it is: blur", near(flat[REDS], first_of(blur(flat, 3))))
x = sharpen(flat, 5)
test_true("sharpen", near(flat[BLUES], x[BLUES]))
x = mosaic(flat, 2)
test_equal("mosaic", flat[GREENS], x[GREENS])
x = edges(flat, 9)
test_true("it has no edges", near(repeat(0, 35), x[REDS]))
x = pencil(flat, 9)
test_true("so the pencil leaves the paper white", near(repeat(255, 35), x[REDS]))
x = emboss(flat, 9)
test_true("and the clay is level", near(repeat(128, 35), x[REDS]))
x = grey(flat)
test_true("grey is the same in all colours", equal(x[REDS], x[GREENS]) and equal(x[REDS], x[BLUES]))
test_true("and as bright", near(brightness(flat), x[REDS]))

-- one white point in the middle of a black picture
sequence dot = plain(9, 9, {0, 0, 0})
for c = REDS to BLUES do
	dot[c][41] = 81
end for
x = blur(dot, 1)
test_true("a blur spreads it", x[REDS][41] > x[REDS][42] and x[REDS][42] > 0)
test_true("the same to every side", near({x[REDS][40], x[REDS][32], x[REDS][50]}, x[REDS][42]))
test_true("and loses no light", abs(sum(x[REDS]) - 81) < 1e-9)
test_equal("far away it stays black", 0, floor(x[REDS][1] + 1e-9))
x = blur(dot, 20)
test_true("a blur wider than the picture", max(x[REDS]) < 81 and min(x[REDS]) > 0)

-- the left half black, the right half white
sequence halves = plain(8, 6, {0, 0, 0})
for i = 1 to 48 do
	if remainder(i - 1, 8) >= 4 then
		halves[REDS][i] = 255
	end if
end for
halves[GREENS] = halves[REDS]
halves[BLUES] = halves[REDS]
x = steepness(halves)
test_true("the edge is found", min(x[20 .. 21]) > 900)
test_true("only there", max(x[17 .. 18]) < 1e-9 and max(x[23 .. 24]) < 1e-9)
test_true("on every row", near(x[4], x[44]))

sequence small = blocks(halves, 4, 3)
test_equal("blocks", {2, 2}, small[WIDTH .. HEIGHT])
test_equal("their colours", {0, 255, 0, 255}, small[REDS])
x = blocks(halves, 3, 5)
test_equal("a rest at the edge is a block too", {3, 2}, x[WIDTH .. HEIGHT])
test_equal("text art goes from empty to full", {" @", " @"}, letters(small))
test_equal("text art of a plain picture", 5, length(letters(flat)))

-- every filter gives a picture of the same size, with colours from 0 to 255
sequence noisy = plain(23, 17, {0, 0, 0})
for c = REDS to BLUES do
	noisy[c] = rand(repeat(256, 23 * 17)) - 1
end for
sequence names = {"blur", "grey", "sharpen", "edges", "pencil", "emboss", "cartoon", "old_photo", "mosaic"}
integer good = 1
for i = 1 to length(names) do
	for strength = 1 to 9 by 4 do
		x = call_func(routine_id(names[i]), {noisy, strength})
		for c = REDS to BLUES do
			if length(x[c]) != 23 * 17 or min(x[c]) < -1e-9 or max(x[c]) > 255 + 1e-9 then
				good = 0
			end if
		end for
	end for
end for
test_true("all filters keep the size and the range", good)
x = cartoon(plain(1, 1, {9, 9, 9}), 4)
test_equal("a picture of one point", 1, length(x[REDS]))
test_report()

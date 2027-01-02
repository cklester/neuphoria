include std/unittest.e
include std/graphics.e
include std/graphcst.e
include std/filesys.e

test_true("a color", color(YELLOW) and color(255) and not color(256) and not color("red"))
test_true("a mixture", mixture({63, 0, 20}) and not mixture({64, 0, 0}) and not mixture({1, 2}))

-- two names for one color, or a name that loses its color with BLINKING
sequence colors = console_colors()
for i = 1 to 16 do
	test_true(sprintf("color %d is used once", i - 1), find(i - 1, colors[FGSET]) and find(i - 1, colors[BGSET]))
end for
for c = BLACK to BRIGHT_WHITE do
	test_equal(sprintf("color %d with BLINKING", c), colors[FGSET][c + 1] + BLINKING, true_fgcolor[c + BLINKING + 1])
	test_equal(sprintf("background %d with BLINKING", c), colors[BGSET][c + 1] + BLINKING, true_bgcolor[c + BLINKING + 1])
end for

sequence other = colors[FGSET]
other[RED + 1] = colors[FGSET][BLUE + 1]
test_equal("console_colors gives what was set before", colors, console_colors(other))
test_equal("one list is for both", {other, other}, console_colors({1, 2}))
test_equal("a wrong list changes nothing", {other, other}, console_colors(colors))
test_equal("as at the start", colors, console_colors())

ifdef UNIX then
	-- there the program keeps a picture of the screen, also without a terminal
	integer rows = video_config()[VC_SCRNLINES]
	put_screen_char(3, 1, {'A', colors_to_attr(YELLOW, BLUE)})
	scroll(1, 2, rows + 5000) -- only as far as there are rows
	test_equal("scroll up", {'A', YELLOW, BLUE}, get_screen_char(2, 1, 1))
	scroll(-2, 2, 6)
	test_equal("scroll down", {'A', YELLOW, BLUE}, get_screen_char(4, 1, 1))
	test_equal("the row that came free", ' ', get_screen_char(2, 1)[1])
	put_screen_char(rows + 5000, 1, {'B', WHITE}) -- is not in the picture
	position(rows + 5000, 1)
	puts(1, " ")
	position(1, 1)
	test_equal("the rest is as it was", {'A', YELLOW, BLUE}, get_screen_char(4, 1, 1))
	test_false("no debug.log", file_exists("debug.log"))
end ifdef

test_report()

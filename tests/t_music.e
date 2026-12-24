-- The tune and the sums of demo/raylib/music.neu.
include std/unittest.e
include std/math.e
include ../demo/raylib/music_world.neu

function tone(atom number, atom loud)
	sequence s = repeat(0, PART)
	for i = 1 to PART do
		s[i] = loud * sin(2 * PI * number * (i - 1) / PART)
	end for
	return s
end function

sequence found = strengths(tone(100, 1))
test_equal("half as many tones as samples", PART / 2, length(found))
test_true("one tone is found", abs(found[101] - 1) < 1e-9)
found[100 .. 102] = 0
test_true("and nothing else", max(found) < 1e-9)
found = strengths(tone(100, 0.5) + tone(300, 0.25))
test_true("two tones, the first", abs(found[101] - 0.5) < 1e-9)
test_true("two tones, the second", abs(found[301] - 0.25) < 1e-9)
test_equal("silence", 0, max(strengths(repeat(0, PART))))

sequence bands = to_bands(repeat(0, PART / 2), 24, 44100)
test_equal("no sound, no bars", repeat(0, 24), bands)
integer last = 0, rising = 1
for number = 20 to 400 by 60 do
	bands = to_bands(strengths(tone(number, 1)), 24, 44100)
	integer top = find(max(bands), bands)
	rising = rising and top > last
	last = top
end for
test_true("a higher tone is further to the right", rising)
bands = to_bands(strengths(tone(100, 1)), 64, 8000)
test_true("a sound with few samples a second", max(bands) <= 1 and min(bands) >= 0)

sequence tune = make_tune()
test_equal("how long the tune is", TUNE_LENGTH, length(tune))
test_true("not too loud", max(tune) <= 1 and min(tune) >= -1)
test_true("but not silent", max(tune) > 0.3)
-- the end runs on into the beginning: no click there. The brush is noise, and
-- can begin at 0.12; with the notes the step is never over 0.142.
test_true("it can go round", abs(tune[1] - tune[$]) < 0.15)
test_report()

-- The double word squares of demo/squares.neu: a tree of words is built, then all the
-- squares of five letters are found for some of the words, with common words only.
include common.e
include std/io.e
include ../demo/squaring.neu

sequence lines = read_lines("../demo/words_enable.txt")
atom t0 = bench:now()
sequence tops = use_words(lines, 5)
tops = use_words(tops[3], 5)
integer tried = 0, found = 0, letters = 0
for i = 1 to length(tops[1]) by 60 do
	sequence some = squares(tops[1][i])
	tried += 1
	found += length(some)
	for square in some do
		letters += square[5][5]
	end for
end for
bench:report("squares", tried, bench:now() - t0, found + letters / 1_000_000)

-- demo/raylib/patchword_world.neu, the puzzles of patchword.neu
include std/io.e
include std/rand.e
include std/sequence.e
include std/sort.e
include std/unittest.e
include ../demo/raylib/patchword_world.neu

-- FEW_ROUNDS, for the coverage run: the whole list and the puzzles take minutes there
ifdef FEW_ROUNDS then
test_equal("the common words", 2, patch_words({"*cat", "+aals", "*word", "*seven"}))
elsedef
object lines = read_lines("../demo/words_enable.txt")
test_true("the list", sequence(lines))
test_true("enough words", patch_words(lines) > 2000)
end ifdef
test_true("words that exist, common or not", is_real("cat") and is_real("aals") and not is_real("abc"))

sequence list = word_squares({3, 4, 3, 4, 3, 4, 3}, {4, 3, 4, 3, 4, 3, 4})
test_equal("how many words", 28, length(list))
test_equal("the first row", {{1, 2, 3}, {4, 5, 6, 7}}, list[1 .. 2])
test_equal("the last column", {{7, 14, 21, 28}, {35, 42, 49}}, list[27 .. 28])
test_equal("every square is in two words", sort(series(1, 1, 49) & series(1, 1, 49)), sort(flatten(list)))

ifdef not FEW_ROUNDS then
set_rand(12345)
for level in LEVELS do
	for i = 1 to 3 do
		sequence name = level[1] & sprintf(" %d: ", i)
		sequence puzzle = make_puzzle(level[2]), solution = puzzle[SOLUTION], given = puzzle[GIVEN]
		sequence words = {}
		integer count = 0
		for squares in puzzle[WORDS] do
			words = append(words, extract(solution, squares))
			test_true(name & words[$], is_real(words[$]))
		end for
		for k = 1 to SQUARES do
			count += given[k] != 0
		end for
		test_equal(name & "all different", 28, length(remove_dups(words, RD_SORT)))
		test_equal(name & "the letters are the solution's", given, solution * (given != 0))
		test_equal(name & "the first word is given", words[1], given[1 .. length(words[1])])
		test_true(name & "how many letters", count >= level[2] and count < 32)
		test_equal(name & "one solution", 1, only_solution(puzzle))
		test_equal(name & "no mistakes", {}, mistakes(solution, puzzle[WORDS]))
	end for
end for

-- with nothing given but the first word there are more solutions
sequence puzzle = make_puzzle(49)
puzzle[GIVEN][8 .. 49] = 0
test_equal("too few letters", 0, only_solution(puzzle))
end ifdef

-- mistakes: a word that does not exist, and one that is there twice
sequence filled = repeat(0, 49)
filled[1 .. 3] = "xqz"
test_equal("no word", {1, 2, 3}, mistakes(filled, list))
filled[1 .. 3] = "cat"
test_equal("a word", {}, mistakes(filled, list))
filled[15 .. 17] = "cat"
test_equal("twice", {1, 2, 3, 15, 16, 17}, sort(mistakes(filled, list)))

test_report()

-- demo/raylib/sudoku_world.neu, the solver of sudoku.neu
include std/unittest.e
include ../demo/raylib/sudoku_world.neu

-- is every digit once in each row, column and box?
function is_right(sequence grid)
	return not find(0, grid) and length(sudoku_clashes(grid)) = 0
end function

for i = 1 to length(PUZZLES) do
	sequence name = PUZZLES[i][1], puzzle = sudoku_read(PUZZLES[i][2])
	test_equal(name & ": 81 squares", 81, length(PUZZLES[i][2]))
	test_true(name & ": it begins", sudoku_start(puzzle))
	test_equal(name & ": solved", SOLVED, sudoku_finish())
	sequence solved = sudoku_digits()
	test_true(name & ": rightly", is_right(solved))
	test_equal(name & ": the puzzle is still in it", puzzle, solved * (puzzle != 0))
	test_equal(name & ": one solution", 1, sudoku_solutions(puzzle))
end for

sequence easy = sudoku_read(PUZZLES[1][2])
test_true("start", sudoku_start(easy))
test_equal("no guess is needed", {SOLVED, 0, 0}, {sudoku_finish(), guesses, returns})
sequence origins = sudoku_origins()
test_equal("where the digits come from", {GIVEN, FORCED}, {origins[1], origins[3]})
test_true("start again", sudoku_start(easy))
test_equal("what can go in a square", {1, 2, 4}, sudoku_possible(3))
test_equal("in a full one", {}, sudoku_possible(1))

sequence clash = easy
clash[3] = 5
test_equal("clashes", {1, 3}, sudoku_clashes(clash))
test_equal("they do not begin", 0, sudoku_start(clash))
test_equal("so there is no solution", 0, sudoku_solutions(clash))

-- the last square of the first row can only be 9, which its column has already
sequence none = sudoku_read("12345678.")
none[18] = 9
none[17] = 0
test_equal("no clash, but no solution", {{}, 0}, {sudoku_clashes(none), sudoku_solutions(none)})
test_equal("an empty one has many", 2, sudoku_solutions(repeat(0, 81)))
test_equal("text that is too short", repeat(0, 81), sudoku_read("x."))

test_report()

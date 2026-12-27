-- The rules of demo/raylib/wordfall.neu.
include std/math.e
include std/rand.e
include std/unittest.e
include ../demo/raylib/wordfall_world.neu

test_true("the words", read_words("../demo/words_enable.txt") > 50000)
test_true("a word", is_word("falling"))
test_true("a word of three", is_word("cat"))
test_false("no word", is_word("fallingg"))
test_false("only a beginning", is_word("fallin"))
test_false("too short", is_word("at"))
test_false("nothing", is_word(""))
test_equal("how rare words are", {COMMON, UNCOMMON, EXPERT, 0},
	{how_rare("falling"), how_rare("repartee"), how_rare("rufiyaa"), how_rare("fallingg")})

constant NAMES = {"touching", "any order", "in order"}

-- Every grid can be cleared: play the solution of many, by the same rules as a player.
set_rand(1)
for which = TOUCHING to IN_ORDER do
	integer cleared = 0, full = 0, tries = 0
	sequence hidden = repeat({0, 0, 0}, 3)  -- hidden[level][how rare]: how many words
	for high = 4 to 20 by 4 do
		for i = 1 to 12 do
			start_wordfall(which, high, 1 + remainder(i, 3)) -- each level in turn
			tries += 1
			full += letters_left() = GRID_W * high
			for k = 1 to length(solution) do
				hidden[level][how_rare(solution[k][1])] += 1
			end for
			for k = 1 to length(solution) do
				if not take(solution[k][2]) then
					exit
				end if
			end for
			cleared += state = CLEARED and letters_left() = 0
		end for
	end for
	test_equal(NAMES[which] & ": every grid is full", tries, full)
	test_equal(NAMES[which] & ": only common words at the first level", {0, 0}, hidden[COMMON][2 .. 3])
	test_true(NAMES[which] & ": some less common at the second", hidden[UNCOMMON][UNCOMMON] > 0)
	test_equal(NAMES[which] & ": and no rare ones", 0, hidden[UNCOMMON][EXPERT])
	test_true(NAMES[which] & ": rare ones for experts", hidden[EXPERT][EXPERT] > 0)
	test_equal(NAMES[which] & ": every grid can be cleared", tries, cleared)
end for

-- a small grid of our own; the first row is the one at the bottom
procedure lay(integer which, sequence lines)
	start_wordfall(which, 4)
	cols = repeat("", GRID_W)
	for r = 1 to length(lines) do
		for c = 1 to length(lines[r]) do
			if lines[r][c] != ' ' then
				cols[c] &= lines[r][c]
			end if
		end for
	end for
end procedure
function names(sequence list)
	sequence result = {}
	for i = 1 to length(list) do
		result = append(result, list[i][1])
	end for
	return result
end function

lay(TOUCHING, {"cxz", "atq"})
test_equal("a word round a corner", {{1, 1}, {1, 2}, {2, 2}}, cells_for("cat"))
test_equal("not across", {}, cells_for("cta"))
test_false("cells that do not touch", take({{1, 1}, {2, 2}, {1, 2}}))
test_equal("nothing went", 6, letters_left())
test_true("take it", take({{1, 1}, {1, 2}, {2, 2}}))
test_equal("they went", {"", "x", "zq"}, cols[1 .. 3])
test_equal("no word is left", STUCK, state)
test_equal("points", 9, score())
test_true("take it back", undo())
test_equal("as before", {{"ca", "xt", "zq"}, PLAYING, 0}, {cols[1 .. 3], state, score()})
test_false("no more to take back", undo())

lay(TOUCHING, {"cat", "xyz"})
test_true("take the bottom", take({{1, 1}, {2, 1}, {3, 1}}))
test_equal("what was above fell", {"x", "y", "z"}, cols[1 .. 3])

lay(IN_ORDER, {"cxazt", "ooooo"})
test_equal("columns may be skipped", {{1, 1}, {3, 1}, {5, 1}}, cells_for("cat"))
test_equal("not backwards", {}, cells_for("tax"))
test_true("found", find("cat", names(find_words())))
test_false("only the bottom row", take({{1, 1}, {2, 2}, {5, 1}}))

lay(ANY_ORDER, {"cxazt", "ooooo"})
test_equal("backwards", {{5, 1}, {3, 1}, {2, 1}}, cells_for("tax"))
test_false("no letter twice", take({{5, 1}, {3, 1}, {5, 1}}))
test_true("take tax", take(cells_for("tax")))
test_equal("they fell", {"co", "o", "o", "zo", "o"}, cols[1 .. 5])

lay(ANY_ORDER, {"atca", " o"})
cols[4] = "aoo"
test_equal("from the highest column", {{3, 1}, {4, 1}, {2, 1}}, cells_for("cat"))

lay(ANY_ORDER, {"tac"})
hints = 2
test_true("the last word", take(cells_for("cat")))
test_equal("cleared, less two hints", {CLEARED, 9 + 200 - 20}, {state, score()})

-- what is found is right, and a word given as a hint can be taken
for which = TOUCHING to IN_ORDER do
	start_wordfall(which, 8)
	integer wrong = 0
	sequence list = find_words()
	for i = 1 to length(list) do
		wrong += not equal(list[i][1], spelled(list[i][2])) or length(cells_for(list[i][1])) = 0
	end for
	test_equal(NAMES[which] & ": found words are right", 0, wrong)
	test_true(NAMES[which] & ": some are found", length(list) > 0)
	while state = PLAYING do
		sequence hint = good_word(1)
		integer easiest = EXPERT
		list = find_words()
		for i = 1 to length(list) do
			easiest = min({easiest, list[i][3]})
		end for
		if how_rare(hint[1]) > easiest then
			test_fail(NAMES[which] & ": a hint that is too rare")
		end if
		if not take(hint[2]) then
			test_fail(NAMES[which] & ": a hint")
			exit
		end if
	end while
	test_true(NAMES[which] & ": hints to the end", state != PLAYING)
end for

test_report()

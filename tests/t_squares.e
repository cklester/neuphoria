-- demo/squares.neu, and the search in demo/squaring.neu
include std/cmdline.e
include std/data.e
include std/filesys.e
include std/io.e
include std/sequence.e
include std/sort.e
include std/text.e
include std/unittest.e
include ../demo/squaring.neu

constant SMALL = {"# a comment", "*bit", "ice", "*ten", "+BIN", "ice cream", "it's", "a-b", "ice", "", "*", "cet"}
test_equal("the words of one length", {{"bit", "ice", "ten", "bin", "ice", "cet"}, {"bit", "ten", "bin"}, {"bit", "ten"}}, use_words(SMALL, 3))
test_equal("columns as the rows are not different words", {}, squares("bit"))
test_equal("too long", {}, squares("bite"))
test_equal("not only letters", {}, squares("b1t"))
test_equal("no word starts with it", {}, squares("zit"))

-- every way to put three words under each other, against the search
constant WORDS = {"ace", "ado", "age", "ago", "aid", "ate", "aye", "bad", "bag", "bed",
	"bee", "beg", "bet", "bid", "bow", "cab", "cod", "cog", "cop", "dab", "den", "die", "doe",
	"dog", "don", "dye", "ego", "fad", "fed", "fib", "gab", "gem", "god", "icy", "lab", "log",
	"mew", "ode", "pod", "rye", "tab", "tie", "toe", "try", "yet"}
map known = {=>}
for word in WORDS do
	known[word] = 1
end for

function all_words(sequence list)
	for word in list do
		if not has(known, word) then
			return 0
		end if
	end for
	return 1
end function

-- FEW_ROUNDS, for the coverage run: all the words, and the real list below, take minutes there
ifdef FEW_ROUNDS then
constant TOPS = {"bad", "bed", "cab"}
elsedef
constant TOPS = WORDS
end ifdef

sequence by_trying = {}, by_search = {}, taken = use_words(WORDS, 3)
for a in TOPS do
	for b in WORDS do
		for c in WORDS do
			sequence columns = columnize({a, b, c})
			if all_words(columns) and length(remove_dups({a, b, c} & columns, RD_SORT)) = 6 then
				by_trying = append(by_trying, {a, b, c})
			end if
		end for
	end for
	by_search &= squares(a)
end for
test_true("there are some", length(by_trying) > 0)
ifdef not FEW_ROUNDS then
test_true("there are many", length(by_trying) > 10)
end ifdef
test_equal("the same as by trying everything", sort(by_trying), sort(by_search))
test_equal("no more than asked for", by_search[1 .. 1], squares(by_search[1][1], 1))
test_equal("capitals", squares(by_search[1][1]), squares(upper(by_search[1][1])))

ifdef not FEW_ROUNDS then
-- the real list: every row and column is in it, and all are different
object lines = read_lines("../demo/words_enable.txt")
test_true("the list", sequence(lines))
known = {=>}
taken = use_words(lines, 6)
for word in taken[1] do
	known[word] = 1
end for
sequence six = squares("mocked", 5)
integer wrong = 0
for square in six do
	sequence words = square & columnize(square)
	wrong += not all_words(words) or length(remove_dups(words, RD_SORT)) != 12 or not equal(square[1], "mocked")
end for
test_equal("squares of six letters", {5, 0}, {length(six), wrong})

end ifdef

ifdef EUI and not FEW_ROUNDS then
constant cmd = command_line(), OUTPUT = "squares_demo.out"

function output_of(sequence options)
	system(build_commandline({cmd[1]} & option_switches() & {"../demo/squares.neu"} & options) &
		" > " & OUTPUT & " 2>&1", 2)
	object text = read_file(OUTPUT, TEXT_MODE)
	integer ignored = delete_file(OUTPUT)
	if atom(text) then
		return ""
	end if
	return text
end function

sequence text = output_of({"bore"})
test_true("a word", match(" squares with bore at the top, in ", text) and match("\n    b o r e    b o r e", text))
text = output_of({"4"})
test_true("a size", match("\n6 squares, after trying ", text))
test_true("too big", match("Give a word", output_of({"12"})))
test_true("no word", match("Give a word", output_of({"a-b"})))
test_true("no squares", match("\n0 squares with qqqq ", output_of({"qqqq"})))
end ifdef

test_report()

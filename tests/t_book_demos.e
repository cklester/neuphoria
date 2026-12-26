-- demo/words.neu and demo/markov.neu, which read a book
include std/cmdline.e
include std/filesys.e
include std/io.e
include std/search.e
include std/sequence.e
include std/unittest.e

ifdef EUI then

constant cmd = command_line(), OUTPUT = "book_demo.out", BOOK = "book_demo.txt"

function output_of(sequence program, sequence options = {})
	sequence line = build_commandline({cmd[1]} & option_switches() & {program} & options)
	system(line & " > " & OUTPUT, 2)
	object text = read_file(OUTPUT, TEXT_MODE)
	integer ignored = delete_file(OUTPUT)
	if atom(text) then
		return ""
	end if
	return text
end function

-- words: a small file, where the numbers are known
integer ignored = write_file(BOOK, "The cat, the dog and THE bird.\nDon't! 'Don't,' said the dog.\n")
sequence text = output_of("../demo/words.neu", {BOOK})
test_true("how many words", match("book_demo.txt: 12 words, 7 of them different", text))
test_true("the first", match("   1. the               4 " & repeat('#', 40), text))
test_true("the same number goes by the alphabet", match(". dog ", text) < match(". don't ", text))
test_true("an apostrophe in a word stays", match(". don't             2 " & repeat('#', 20), text))

text = output_of("../demo/words.neu")
test_true("the book", match("alice.txt: 26", text))
test_true("Alice is in it", match(". alice ", text))

-- markov: any three words of the nonsense follow each other in the book too
sequence story = output_of("../demo/markov.neu")
object alice = read_file("../demo/alice.txt")
sequence breaks = " \t\r\n\"()[]*_"
sequence book = ' ' & join(split_any(alice, breaks, , 1), " ") & ' '
sequence words = split_any(story, " \r\n", , 1)
-- nothing follows the last two words of the book, so a story that gets there is over
sequence last = split_any(alice, breaks, , 1)
test_true("long enough", length(words) >= 150 or equal(words[$-1..$], last[$-1..$]))
integer strange = 0
for i = 1 to length(words) - 2 do
	strange += match(' ' & words[i] & ' ' & words[i + 1] & ' ' & words[i + 2] & ' ', book) = 0
end for
test_equal("in the style of the book", 0, strange)
test_true("each time something else", not equal(story, output_of("../demo/markov.neu")))
words = split_any(output_of("../demo/markov.neu", {"../demo/alice.txt", "20"}), " \r\n", , 1)
test_true("a shorter one",
	(length(words) >= 20 or equal(words[$-1..$], last[$-1..$])) and length(words) <= 221)

ignored = delete_file(BOOK)

end ifdef

test_report()

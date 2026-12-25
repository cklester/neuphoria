-- demo/spell.neu, and the corrector in demo/spelling.neu
include std/cmdline.e
include std/filesys.e
include std/io.e
include std/unittest.e
include ../demo/spelling.neu

test_equal("pieces", {"", "Don't", " ", "say", " '", "yes", "', ", "Ann", "!"}, pieces("Don't say 'yes', Ann!"))
test_equal("no words", {""}, pieces(""))
test_equal("only a word", {"", "a"}, pieces("a"))
test_equal("no letters", {"12 "}, pieces("12 "))

-- 27 letters: n lost, n - 1 swapped, 27 n wrong, 27 (n + 1) too many
test_equal("how many slips", 3 + 2 + 27 * 3 + 27 * 4, length(slips("cat")))
sequence near = slips("cat")
test_true("lost", find("ct", near))
test_true("swapped", find("cta", near))
test_true("wrong", find("cap", near))
test_true("too many", find("cart", near) and find("cats", near) and find("scat", near))
test_equal("not two slips", 0, find("dog", near))
test_equal("nothing", 27, length(slips("")))

test_equal("learn", 7, learn("The cat and the dog. The cart! Don't stop."))
test_equal("a word it knows", "cart", correct("cart"))
test_equal("one slip", "dog", correct("dgo"))
test_equal("two slips", "stop", correct("sotpp"))
test_equal("one slip before two, however common", "and", correct("andd"))
test_equal("an apostrophe", "don't", correct("dont"))
test_equal("nothing is like it", "elephant", correct("elephant"))
test_equal("as common as each other: by the alphabet", "cart", correct("carp"))
test_equal("learn more", 8, learn("cat cat cat car"))
test_equal("the most common", "cat", correct("caf"))
test_equal("a text", "The cat, and THE dog; 42 Don't!", correct_text("Teh catt, adn THE dgo; 42 Dont!"))
test_equal("an empty text", "", correct_text(""))

ifdef EUI then
constant cmd = command_line(), INPUT = "spell_demo.txt", OUTPUT = "spell_demo.out"
integer ignored = write_file(INPUT, "I beleive teh rabbit\n\nnot this\n")
sequence line = build_commandline({cmd[1]} & option_switches() & {"../demo/spell.neu"})
system(line & " < " & INPUT & " > " & OUTPUT, 2)
object text = read_file(OUTPUT)
test_true("the program", sequence(text) and match("The Queen was in a furious passion.", text))
test_true("a line", sequence(text) and match("I believe the rabbit   (", text))
test_equal("an empty line stops it", 0, match("not", text))
ignored = delete_file(INPUT)
ignored = delete_file(OUTPUT)
end ifdef

test_report()

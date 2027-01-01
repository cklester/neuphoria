-- "with warning = {list}" gives only the warnings in the list, and
-- "without warning = {list}" all but those. And the message for a file that
-- cannot be included lists folders, not the program itself.
include std/filesys.e
include std/io.e
include std/search.e
include std/unittest.e

constant PROGRAM = "warning_lists.ex", RESULT = "warning_lists.txt"

-- what neu says about a program
function said(sequence first_line)
	write_file(PROGRAM, first_line & """

procedure p(integer z)
	integer unused
	switch z do
		case 1 then
			puts(1, "")
	end switch
end procedure
p(1)
""")
	sequence cmd = command_line()
	system(cmd[1] & " -wf " & RESULT & " -batch " & PROGRAM & " > " & RESULT & "2 2>&1", 2)
	sequence text = ""
	if file_exists(RESULT) then
		text = read_file(RESULT)
	end if
	text &= read_file(RESULT & "2")
	delete_file(PROGRAM)
	delete_file(RESULT)
	delete_file(RESULT & "2")
	delete_file("ex.err")
	return text
end function

-- {not_used, default_case}
function given(sequence first_line)
	sequence text = said(first_line)
	return {match("{ not_used }", text) != 0, match("{ default_case }", text) != 0}
end function

ifdef EUI then
	test_equal("normal", {0, 0}, given(""))
	test_equal("with", {1, 1}, given("with warning"))
	test_equal("with = list", {1, 0}, given("with warning = {not_used}"))
	test_equal("with list", {0, 1}, given("with warning {default_case}"))
	test_equal("with = none", {0, 0}, given("with warning = {none}"))
	test_equal("with = all", {1, 1}, given("with warning = {all}"))
	test_equal("with += list", {1, 0}, given("with warning += {not_used}"))
	test_equal("without", {0, 0}, given("with warning without warning"))
	test_equal("without = list", {0, 1}, given("without warning = {not_used}"))
	test_equal("without += list", {1, 0}, given("with warning without warning += {default_case}"))

	sequence text = said("include no_such_file.e")
	test_true("the file is named", match("no_such_file.e", text))
	test_equal("the program is not a folder", 1, length(match_all(PROGRAM, text)))
end ifdef

test_report()

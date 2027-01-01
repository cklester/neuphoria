-- The switch -p: files with some ending go through another program first. It is run
-- by the interpreter itself, also if none is in the PATH.
include std/filesys.e
include std/io.e
include std/os.e
include std/search.e
include std/unittest.e

sequence cmd = command_line()

constant FOLDER = "preprocessor files"
constant HERE = canonical_path(FOLDER)

function run(sequence switches)
	sequence path = getenv("PATH")
	setenv("PATH", "nowhere")
	chdir(HERE)
	system(sprintf(`%s -batch -pf %s main.neu > out.txt 2>&1`, {cmd[1], switches}), 2)
	chdir("..")
	setenv("PATH", path)
	return read_file(FOLDER & "/out.txt")
end function

-- a program made by neuc has no interpreter to try
integer has_interpreter = 1
ifdef EUC then
	has_interpreter = 0
end ifdef

if has_interpreter then
	remove_directory(FOLDER, 1)
	create_directory(FOLDER)

	-- it puts its own option, or "none", in the place of @WORD@
	write_file(FOLDER & "/words.neu", `
include std/io.e
include std/search.e
sequence words = command_line()
integer at = find("-w", words)
sequence word = "none"
if at then
	word = words[at + 1]
end if
write_file(words[find("-o", words) + 1],
	match_replace("@WORD@", read_file(words[find("-i", words) + 1]), word))
`)
	write_file(FOLDER & "/main.neu", "include part.dat\nsay()\n")
	write_file(FOLDER & "/part.dat", "public procedure say()\n\tputs(1, \"<@WORD@>\")\nend procedure\n")
	write_file(FOLDER & "/broken.neu", "abort(3)\n")

	-- what a run prints, without any neu in the PATH

	test_equal("run by the interpreter itself", "<none>", run("-p dat:words.neu"))
	test_equal("an option", "<one>", run(`-p "dat:words.neu:-w one"`))
	test_equal("an option with colons", "<1:2:3>", run(`-p "dat:words.neu:-w 1:2:3"`))
	test_equal("several endings", "<none>", run("-p txt,dat:words.neu"))
	test_equal("a full path", "<none>", run(sprintf(`-p "dat:%s"`, {HERE & SLASH & "words.neu"})))
	test_equal("a full path and an option", "<two>",
		run(sprintf(`-p "dat:%s:-w two"`, {HERE & SLASH & "words.neu"})))
	test_true("it fails", match("Preprocessor command failed (3)", run("-p dat:broken.neu")))
	test_true("no command", match("-p needs an ending and a command", run("-p dat")))

	remove_directory(FOLDER, 1)
end if

test_report()

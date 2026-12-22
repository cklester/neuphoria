-- Neuphoria's own file extension, .neu, next to the ones from Euphoria. Runs the
-- interpreter that runs this test, in a folder of its own.

include std/cmdline.e
include std/eds.e
include std/filesys.e
include std/io.e
include std/search.e
include std/unittest.e

ifdef EUI then

constant
	cl = command_line(),
	neu = canonical_path(cl[1]),
	start_dir = current_dir(),
	work = start_dir & SLASH & "neu_test_dir"

integer runs = 0
-- run a program; returns its exit status and what it wrote
function run(sequence arguments)
	runs += 1
	sequence out = sprintf("out%d.txt", runs),
		cmd = `"` & neu & `" -batch ` & arguments & " > " & out & " 2>&1"
	ifdef WINDOWS then
		-- system_exec does not use a shell here
		write_file("run.bat", "@" & cmd & "\r\n")
		cmd = `cmd /c .\run.bat`
	end ifdef
	integer status = system_exec(cmd, 2)
	return {status, read_file(out, TEXT_MODE)}
end function

procedure write_program(sequence name, sequence says)
	write_file(name, sprintf("puts(1, \"%s\\n\")\n", {says}))
end procedure

if file_exists(work) then
	remove_directory(work, 1)
end if
create_directory(work)
chdir(work)

write_program("prog.neu", "neu")
test_equal("the whole name", {0, "neu\n"}, run("prog.neu"))
test_equal("without its extension", {0, "neu\n"}, run("prog"))

-- on Unix this is what neuc calls the program it makes
write_program("prog", "no extension")
test_equal(".neu comes before no extension", {0, "neu\n"}, run("prog"))

-- a program can have a version for Neuphoria and one for Euphoria
write_program("prog.ex", "ex")
write_program("prog.exw", "exw")
test_equal(".neu comes first", {0, "neu\n"}, run("prog"))
test_equal("and .ex still runs", {0, "ex\n"}, run("prog.ex"))

-- the older extensions are found as before
write_program("old.exw", "exw")
write_program("old", "no extension")
test_equal(".exw", {0, "exw\n"}, run("old"))
write_program("old.ex", "ex")
test_equal(".ex comes before .exw", {0, "ex\n"}, run("old"))
write_program("plain", "plain")
test_equal("no extension at all", {0, "plain\n"}, run("plain"))

-- a folder with the name of the program
create_directory("game")
write_program("game.neu", "a game")
test_equal("next to a folder of that name", {0, "a game\n"}, run("game"))

-- include files of both kinds
write_file("one.neu", "public function one()\n\treturn 1\nend function\n")
write_file("two.e", "public include one.neu\npublic function two()\n\treturn one() + 1\nend function\n")
write_file("both.neu", "include two.e\nprintf(1, \"%d %d\\n\", {one(), two()})\n")
test_equal("includes", {0, "1 2\n"}, run("both"))

-- an error names the file
write_file("wrong.neu", "puts(1, no_such_thing)\n")
object r = run("missing")
test_equal("nothing to run", 1, r[1])
test_true("and it says what it looked for", match("missing.neu", r[2]))
r = run("wrong")
test_equal("an error stops it", 1, r[1])
test_true("and names the file", match("wrong.neu:1", r[2]))

-- coverage looks at .neu files in a folder
create_directory("covered")
write_program("covered" & SLASH & "main.neu", "covered")
r = run("-coverage-db cover.edb -coverage covered covered" & SLASH & "main.neu")
test_equal("with coverage", {0, "covered\n"}, r)
test_equal("its database", DB_OK, db_open("cover.edb"))
sequence tables = db_table_list(), found = {}
for i = 1 to length(tables) do
	if ends("main.neu", tables[i]) then
		found &= tables[i][1]
	end if
end for
test_true("has the lines of the .neu file", find('l', found))
db_close()

chdir(start_dir)
remove_directory(work, 1)

end ifdef

test_report()

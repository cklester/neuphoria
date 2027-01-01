-- eudist copies a program and all that it includes
include std/filesys.e
include std/io.e
include std/search.e
include std/unittest.e

sequence cmd = command_line()

constant FOLDER = "eudist_files", OUT = FOLDER & "/out", EUDIST = canonical_path("../source/eudist.ex"),
		INCLUDES = canonical_path("../include")

function run(sequence switches)
	system(sprintf(`%s -batch -i "%s" "%s" %s %s/app/main.neu > %s/log.txt 2>&1`,
		{cmd[1], INCLUDES, EUDIST, switches, FOLDER, FOLDER}), 2)
	return read_file(FOLDER & "/log.txt")
end function

function there(sequence name)
	return file_exists(OUT & "/" & name)
end function

if not equal(cmd[1], cmd[2]) then
	remove_directory(FOLDER, 1)
	create_directory(FOLDER & "/app/lib/deep")
	write_file(FOLDER & "/app/main.neu", "include std/types.e\ninclude lib/one.e\ninclude \"lib/a b.e\"\nputs(1, one() & two())\n")
	write_file(FOLDER & "/app/lib/one.e", "include deep/three.e\npublic function one() return \"1\" & three() end function\n")
	write_file(FOLDER & "/app/lib/a b.e", "public function two() return \"2\" end function\n")
	write_file(FOLDER & "/app/lib/deep/three.e", "public function three() return \"3\" end function\n")

	test_true("it runs", match("files were found", run("-d " & OUT)))
	test_true("the program", there("main.neu"))
	test_true("an include file", there("lib/one.e"))
	test_true("a name with a space", there("lib/a b.e"))
	test_true("what an include file includes", there("lib/deep/three.e"))
	test_true("the library", there("std/types.e"))

	write_file(OUT & "/old.txt", "old")
	run("-d " & OUT)
	test_true("other files stay", there("old.txt"))
	run("--clear -d " & OUT & " -e " & FOLDER & "/app/lib/one.e")
	test_false("--clear", there("old.txt"))
	test_false("-e", there("lib/one.e"))
	test_true("-e: the others", there("lib/a b.e"))
	run("--clear -d " & OUT & " -ed " & FOLDER & "/app/lib/deep")
	test_false("-ed", there("lib/deep/three.e"))
	test_true("-ed: the others", there("lib/one.e"))
	run("--clear -d " & OUT & " -edr " & FOLDER & "/app/lib")
	test_false("-edr", there("lib/one.e"))
	test_true("-edr: the others", there("main.neu"))

	test_true("not into the program itself", match("is in the output directory", run("-d " & FOLDER & "/app")))
	test_true("the program is whole", match("one() & two()", read_file(FOLDER & "/app/main.neu")))

	remove_directory(FOLDER, 1)
end if

test_report()

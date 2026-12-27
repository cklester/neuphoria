-- The packages of a project, in neu_packages next to neu.json: include finds their
-- files, and open_dll() their C libraries. Also programs of more than 256 files.
-- Runs the interpreter that runs this test, and the translator that is next to it.

include std/cmdline.e
include std/filesys.e
include std/io.e
include std/search.e
include std/unittest.e

ifdef EUI then

ifdef WINDOWS then
	constant EXE = ".exe"
elsedef
	constant EXE = ""
end ifdef

constant
	cl = command_line(),
	neu = canonical_path(cl[1]),
	neuc = dirname(neu) & SLASH & "neuc" & EXE,
	start_dir = current_dir(),
	work = start_dir & SLASH & "packages_test_dir"

integer runs = 0
function run_command(sequence cmd)
	runs += 1
	sequence out = sprintf("%s%sout%d.txt", {work, SLASH, runs})
	cmd &= ` > "` & out & `" 2>&1`
	ifdef WINDOWS then
		-- system_exec does not use a shell here
		sequence bat = sprintf("%s%srun%d.bat", {work, SLASH, runs})
		write_file(bat, "@" & cmd & "\r\n")
		cmd = `cmd /c "` & bat & `"`
	end ifdef
	integer status = system_exec(cmd, 2)
	return {status, read_file(out, TEXT_MODE)}
end function

function run(sequence arguments)
	return run_command(`"` & neu & `" -batch ` & arguments)
end function

-- write a file, with / between its folders, and make those
procedure make(sequence name, sequence text)
	name = work & SLASH & match_replace("/", name, {SLASH})
	create_directory(dirname(name))
	write_file(name, text)
end procedure

if file_exists(work) then
	remove_directory(work, 1)
end if
create_directory(work)

make("app/neu.json", "{}")
make("app/neu_packages/csv/neu.json", "{}")
make("app/neu_packages/csv/csv.e", "namespace csv\ninclude parts/one.e\npublic function name()\nreturn \"csv \" & one()\nend function\n")
make("app/neu_packages/csv/parts/one.e", "include text/text.e\nexport function one()\nreturn text:name()\nend function\n")
make("app/neu_packages/csv/try.neu", "include csv/csv.e\nputs(1, csv:name() & \"\\n\")\n")
make("app/neu_packages/text/text.e", "namespace text\npublic function name()\nreturn \"text\"\nend function\n")
make("app/neu_packages/std/math.e", "this is not the standard library\n")
make("app/main.neu", "include csv/csv.e\ninclude std/math.e\nprintf(1, \"%s %d\\n\", {csv:name(), max({1, 2})})\n")
make("app/src/deep/main.neu", "include csv/csv.e\nputs(1, csv:name() & \"\\n\")\n")
make("app/own/csv/csv.e", "namespace csv\npublic function name()\nreturn \"my own\"\nend function\n")
make("app/own/main.neu", "include csv/csv.e\nputs(1, csv:name() & \"\\n\")\n")
make("app/missing.neu", "include none/none.e\n")
make("app/paths.neu", "include std/search.e\nfor p in include_paths(0) do\nif match(\"neu_packages\", p) then\nputs(1, \"yes\\n\")\nend if\nend for\n")
make("app/inner/neu.json", "{}")
make("app/inner/main.neu", "include csv/csv.e\n")
make("other/main.neu", "include csv/csv.e\n")

sequence app = `"` & work & SLASH & "app" & SLASH
test_equal("from another folder", {0, "csv text 2\n"}, run(app & `main.neu"`))
test_equal("deeper in the project", {0, "csv text\n"}, run(app & "src" & SLASH & "deep" & SLASH & `main.neu"`))
test_equal("the program's own file comes first", {0, "my own\n"}, run(app & "own" & SLASH & `main.neu"`))
test_equal("a program in a package", {0, "csv text\n"},
	run(app & "neu_packages" & SLASH & "csv" & SLASH & `try.neu"`))
test_equal("include_paths()", {0, "yes\n"}, run(app & `paths.neu"`))
object r = run(app & `missing.neu"`)
test_equal("a package that is not there", 1, r[1])
test_true("and it says where it looked", match("neu_packages", r[2]))
r = run(app & "inner" & SLASH & `main.neu"`)
test_equal("the nearest neu.json counts", 1, r[1])
r = run(`"` & work & SLASH & "other" & SLASH & `main.neu"`)
test_equal("outside the project", 1, r[1])
chdir(work & SLASH & "app" & SLASH & "src")
test_equal("with .. in the name", {0, "csv text 2\n"}, run(".." & SLASH & "main.neu"))
chdir(start_dir)

--
-- A C library
--

constant USE_LIBRARY = "include std/dll.e\nprintf(1, \"%d\\n\", open_dll(\"packagelib.dll\") != 0)\n"
make("app/lib.neu", USE_LIBRARY)
make("other/lib.neu", USE_LIBRARY)
constant library = start_dir & SLASH & "lib818.dll"
integer has_library = file_exists(library)
if has_library then
	test_equal("without the library", {0, "0\n"}, run(app & `lib.neu"`))
	create_directory(work & SLASH & "app" & SLASH & "neu_packages" & SLASH & ".libraries")
	copy_file(library, work & SLASH & "app" & SLASH & "neu_packages" & SLASH & ".libraries" & SLASH & "packagelib.dll")
	test_equal("with the library", {0, "1\n"}, run(app & `lib.neu"`))
	test_equal("not in another project", {0, "0\n"}, run(`"` & work & SLASH & "other" & SLASH & `lib.neu"`))
end if

--
-- 300 files, and an error in the last
--

sequence many = "", total = "0"
for i = 1 to 300 do
	make(sprintf("many/f%d.e", i), sprintf("export function f%d()\nreturn %d\nend function\n", {i, i}))
	many &= sprintf("include f%d.e\n", i)
	total &= sprintf(" + f%d()", i)
end for
make("many/main.neu", many & "printf(1, \"%d\\n\", " & total & ")\n")
make("many/last.e", "public procedure last()\n? 1 / 0\nend procedure\n")
make("many/wrong.neu", many & "include last.e\nlast()\n")
make("many/rid.neu", many & "? call_func(routine_id(\"f300\"), {})\n")
sequence many_dir = `"` & work & SLASH & "many" & SLASH
test_equal("300 files", {0, "45150\n"}, run(many_dir & `main.neu"`))
test_equal("routine_id() in the 300th", {0, "300\n"}, run(many_dir & `rid.neu"`))
r = run(many_dir & `wrong.neu"`)
test_true("an error names the 302nd file", match("last.e:2", r[2]))

--
-- The translator
--

r = run_command("zig version")
if file_exists(neuc) and r[1] = 0 then
	chdir(work)
	r = run_command(`"` & neuc & `" -batch -silent -con -o main` & EXE & " " & app & `main.neu"`)
	test_equal("neuc", 0, r[1])
	test_equal("a translated program", {0, "csv text 2\n"}, run_command(`"` & work & SLASH & "main" & EXE & `"`))
	r = run_command(`"` & neuc & `" -batch -silent -con -o rid` & EXE & " " & many_dir & `rid.neu"`)
	test_equal("neuc with 300 files", 0, r[1])
	test_equal("300 files, translated", {0, "300\n"}, run_command(`"` & work & SLASH & "rid" & EXE & `"`))
	if has_library then
		r = run_command(`"` & neuc & `" -batch -silent -con -o lib` & EXE & " " & app & `lib.neu"`)
		test_equal("neuc with a library", 0, r[1])
		chdir(start_dir)
		test_true("neuc copies the library", file_exists(work & SLASH & "packagelib.dll"))
		delete_file(work & SLASH & "packagelib.dll")
		test_equal("no library next to the program", {0, "0\n"}, run_command(`"` & work & SLASH & "lib" & EXE & `"`))
		copy_file(library, work & SLASH & "packagelib.dll")
		test_equal("the library next to the program", {0, "1\n"}, run_command(`"` & work & SLASH & "lib" & EXE & `"`))
	end if
	chdir(start_dir)
end if

remove_directory(work, 1)
if file_exists("ex.err") then
	-- from the errors above; a test that leaves one has failed
	delete_file("ex.err")
end if

end ifdef

test_report()

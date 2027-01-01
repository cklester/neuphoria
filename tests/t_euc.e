-- Runs the translator that was built next to this interpreter. Needs zig cc,
-- and does nothing when either is missing.

include std/cmdline.e
include std/convert.e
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
	cl  = command_line(),
	bin = dirname(canonical_path(cl[1])),
	neuc = bin & SLASH & "neuc" & EXE,
	start_dir = current_dir(),
	work = start_dir & SLASH & "euc_test_dir"

-- Runs a command; returns its exit status and what it wrote to stdout and stderr.
-- Each command gets its own output files: when a compile fails, zig exits while
-- its other compiles still hold theirs, and Windows would refuse to reuse them.
integer runs = 0
function run(sequence cmd)
	runs += 1
	sequence out = sprintf("out%d.txt", runs), err = sprintf("err%d.txt", runs)
	cmd &= " > " & out & " 2> " & err
	ifdef WINDOWS then
		-- system_exec does not use a shell here
		write_file("run.bat", "@" & cmd & "\r\n")
		cmd = `cmd /c .\run.bat`
	end ifdef
	integer status = system_exec(cmd, 2)
	return { status, read_file(out, TEXT_MODE), read_file(err, TEXT_MODE) }
end function

function translate(sequence args)
	return run(`"` & neuc & `" -batch -silent ` & args)
end function

ifdef WINDOWS then
	-- 2: a window program, 3: a console program, for which Windows opens a
	-- console when it is started from Explorer. -1: not a program.
	function subsystem(sequence program)
		-- BINARY_MODE: as text, bytes that happen to be valid UTF-8 would become one
		-- character, and move the rest. The linker puts 4 random ones in the header.
		object image = read_file(program, BINARY_MODE)
		if atom(image) or length(image) < #40 or not equal(image[1..2], "MZ") then
			return -1
		end if
		integer header = bytes_to_int(image[#3D..#40])
		return image[header + 93] + 256 * image[header + 94]
	end function
end ifdef

if file_exists(work) then
	remove_directory(work, 1)
end if
create_directory(work)
chdir(work)

object r = run("zig version")
if file_exists(neuc) and r[1] = 0 then
	write_file("hello.ex", `puts(1, "hello\n")`)

	r = translate("-con hello.ex")
	test_equal("neuc succeeds", 0, r[1])
	r = run("." & SLASH & "hello" & EXE)
	test_equal("the program runs", {0, "hello\n"}, r[1..2])

	-- A program does not say where it was made: not in the options of neuc, nor in the
	-- include folders, which locate_file() uses.
	create_directory("secret_folder")
	write_file("private.ex", `
include std/filesys.e
? length(option_switches())
? length(include_paths(0))
puts(1, locate_file("private.ex") & "\n")
`)
	r = translate("-con -i secret_folder -d SECRET_WORD private.ex")
	test_equal("neuc -i succeeds", 0, r[1])
	r = run("." & SLASH & "private" & EXE)
	test_equal("no options and no include folders", {0, "0\n0\n"}, {r[1], head(r[2], 4)})
	test_true("locate_file() still finds a file", match("private.ex", r[2]))
	object made = read_file("private" & EXE, BINARY_MODE)
	test_true("the program can be read", sequence(made))
	sequence hidden = {"secret_folder", "SECRET_WORD", "euc_test_dir"}
	for i = 1 to length(hidden) do
		test_equal("the program does not contain " & hidden[i], 0, match(hidden[i], made))
	end for

	write_file("fresh.neu", `puts(1, "fresh\n")`)
	r = translate("-con fresh")
	test_equal("neuc finds a .neu file", 0, r[1])
	r = run("." & SLASH & "fresh" & EXE)
	test_equal("that program runs", {0, "fresh\n"}, r[1..2])

	create_directory("a b")
	for i = 1 to 2 do -- the second time, the file exists
		r = translate(`-con -o "a b/my prog` & EXE & `" hello.ex`)
		test_equal("neuc -o with spaces", 0, r[1])
		r = run(sprintf(`"a b%smy prog%s"`, {SLASH, EXE}))
		test_equal("the program with spaces runs", {0, "hello\n"}, r[1..2])
	end for
	object files = dir("a b")
	sequence programs = {}
	for i = 1 to length(files) do
		-- on Windows the linker also leaves a .pdb file
		if not find(files[i][D_NAME], {".", ".."}) and not equal(fileext(files[i][D_NAME]), "pdb") then
			programs = append(programs, files[i][D_NAME])
		end if
	end for
	test_equal("only the named program is there", {"my prog" & EXE}, programs)

	-- a source name with spaces, and an include whose C file would get the same name
	create_directory("spaces")
	chdir("spaces")
	write_file("my src.ex", `
include my_src.e
include "my lib.e"
puts(1, one() & two())
`)
	write_file("my_src.e", `export function one() return "one " end function`)
	write_file("my lib.e", `export function two() return "two\n" end function`)
	sequence my_src = `"` & "." & SLASH & "my src" & EXE & `"`

	r = translate(`-con "my src.ex"`)
	test_equal("neuc with spaces in the source name", 0, r[1])
	r = run(my_src)
	test_equal("the program gets the source's name", {0, "one two\n"}, r[1..2])

	r = translate(`-con -o other` & EXE & ` "my src.ex"`)
	test_equal("neuc -o with spaces in the source name", 0, r[1])
	r = run("." & SLASH & "other" & EXE)
	test_equal("the program named by -o runs", {0, "one two\n"}, r[1..2])

	r = translate(`-con -makefile-partial "my src.ex"`)
	test_equal("neuc -makefile-partial with spaces in the source name", 0, r[1])
	sequence makefile = "" & read_file("my_src.mak", TEXT_MODE)
	test_true("the partial makefile's variables have no spaces",
		match("MY_SRC_SOURCES =", makefile))

	delete_file("my src" & EXE)
	r = translate(`-con -makefile "my src.ex"`)
	test_equal("neuc -makefile with spaces in the source name", 0, r[1])
	r = run("make --version")
	if r[1] = 0 then
		r = run("make -f my_src.mak")
		test_equal("make builds it", 0, r[1])
		r = run(my_src)
		test_equal("the program from the makefile runs", {0, "one two\n"}, r[1..2])
	end if
	chdir(work)

	ifdef WINDOWS then
		-- resources: zig rc is enough, windres is not needed. The folder has a
		-- space. One file is beside the .rc file, the other in this folder.
		create_directory("re sources")
		write_file("re sources/data.txt", "from the resource file")
		write_file("src.txt", "from SRCDIR")
		write_file("re sources/my res.rc", "#include <windows.h>\n1 RCDATA \"data.txt\"\n2 RCDATA SRCDIR\\src.txt\n" &
			"STRINGTABLE BEGIN 1 \"Zoë €\" END\n")
		write_file("res.ex", `
include std/dll.e
include std/machine.e
constant
	kernel = open_dll("kernel32.dll"),
	user = open_dll("user32.dll"),
	text = allocate_data(100)
for i = 1 to 2 do
	atom
		info = c_func(define_c_func(kernel, "FindResourceA", {C_POINTER, C_POINTER, C_POINTER}, C_POINTER), {0, i, 10}),
		data = c_func(define_c_func(kernel, "LoadResource", {C_POINTER, C_POINTER}, C_POINTER), {0, info}),
		size = c_func(define_c_func(kernel, "SizeofResource", {C_POINTER, C_POINTER}, C_INT), {0, info})
	puts(1, peek({data, size}) & "\n")
end for
integer n = c_func(define_c_func(user, "LoadStringA", {C_POINTER, C_UINT, C_POINTER, C_INT}, C_INT), {0, 1, text, 100})
puts(1, peek_string(text) & "\n")
`)
		sequence resources = "from the resource file\nfrom SRCDIR\nZoë €\n"
		r = translate(`-con -rc-file "re sources/my res.rc" res.ex`)
		test_equal("neuc -rc-file", 0, r[1])
		if r[1] then
			puts(1, r[2] & r[3])
		end if
		r = run(`.\res.exe`)
		test_equal("the program has the resources", {0, resources}, r[1..2])

		r = run("make --version")
		if r[1] = 0 then
			delete_file("res.exe")
			r = translate(`-con -makefile -rc-file "re sources/my res.rc" res.ex`)
			test_equal("neuc -makefile -rc-file", 0, r[1])
			r = run("make -f res.mak")
			test_equal("make builds it with the resources", 0, r[1])
			if r[1] then
				puts(1, r[2] & r[3])
			end if
			r = run(`.\res.exe`)
			test_equal("the program from the makefile has them", {0, resources}, r[1..2])
		end if

		test_equal("neuc -con makes a console program", 3, subsystem("hello.exe"))
		test_equal("neu is a console program", 3, subsystem(bin & `\neu.exe`))
		test_equal("neuw is not", 2, subsystem(bin & `\neuw.exe`))

		write_file("quiet.ex", `
integer f = open("quiet.txt", "w")
ifdef GUI then
	puts(f, "window")
end ifdef
ifdef CONSOLE then
	puts(f, "console")
end ifdef
close(f)
`)
		r = translate("quiet.ex")
		test_equal("neuc without -con", 0, r[1])
		test_equal("it makes a window program (if not, is there a -con in build/eu.cfg? Run configure)", 2, subsystem("quiet.exe"))
		r = run(`.\quiet.exe`)
		test_equal("the window program runs", {0, "window"}, {r[1], read_file("quiet.txt")})
		r = translate("-con quiet.ex")
		test_equal("neuc -con", 0, r[1])
		r = run(`.\quiet.exe`)
		test_equal("the console program runs", {0, "console"}, {r[1], read_file("quiet.txt")})

		r = run("make --version")
		if r[1] = 0 then
			delete_file("quiet.exe")
			r = translate("-makefile quiet.ex")
			test_equal("neuc -makefile without -con", 0, r[1])
			r = run("make -f quiet.mak")
			test_equal("make builds the window program", 0, r[1])
			test_equal("it is one", 2, subsystem("quiet.exe"))
		end if

		write_file("bad.rc", "1 RCDATA \"no_such_file\"\n")
		r = translate(`-con -o broken -rc-file bad.rc hello.ex`)
		test_equal("neuc fails when the resource file is wrong", 1, r[1])
	end ifdef

	r = translate(`-con -o flags` & EXE & ` -cflags "-O1" hello.ex`)
	test_equal("neuc -cflags, without warnings about our own C code", {0, 0}, {r[1], match("warning", r[2] & r[3])})
	r = run("." & SLASH & "flags" & EXE)
	test_equal("the program made with -cflags runs", {0, "hello\n"}, r[1..2])

	-- -test only checks, and leaves no files behind
	write_file("wrong.ex", "puts(1, \"x\"\n")
	delete_file("hello" & EXE)
	r = translate("-con -test hello.ex")
	test_equal("neuc -test, a good program", 0, r[1])
	test_false("neuc -test makes no program", file_exists("hello" & EXE))
	r = translate("-con -test -build-dir testdir hello.ex")
	test_equal("neuc -test -build-dir", {0, 0}, {r[1], file_exists("testdir")})
	r = translate("-con -test wrong.ex")
	test_equal("neuc -test, a program with a mistake", 1, r[1])
	test_true("neuc -test says what the mistake is", match("wrong.ex:2", r[2] & r[3]))

	for i = 1 to 4 do
		sequence old = {"-stack 100000", "-force-build", "-com .", "-no-cygwin"}
		r = translate("-con -o broken " & old[i] & " hello.ex")
		test_equal("neuc no longer has " & old[i], 1, r[1])
	end for

	r = translate(`-con -o broken -extra-cflags "-DNewS1=" hello.ex`)
	test_equal("neuc fails when the C compiler does", 1, r[1])
	r = translate(`-con -o broken -extra-lflags no_such_file.o hello.ex`)
	test_equal("neuc fails when the linker does", 1, r[1])

	write_file("mylib.ex", `
include std/dll.e
sequence log = {}
export function addone(object x)
	log = append(log, x)
	return x + 1
end function
public function weigh(object a, object b, object c, object d, object e, object f)
	return 100000 * a + 10000 * b + 1000 * c + 100 * d + 10 * e + f
end function
export procedure reset()
	log = {}
end procedure
global function count()
	return length(log)
end function
`)
	r = translate("-dll -o mylib." & SHARED_LIB_EXT & " mylib.ex")
	ifdef WINDOWS then
		integer have_library = 1 -- a DLL uses the ordinary one
	elsedef
		integer have_library = file_exists(bin & SLASH & "euso.a")
	end ifdef
	if have_library then
		test_equal("neuc -dll succeeds", 0, r[1])
		-- in another process, so that this one does not keep a DLL's file open
		write_file("use.ex", `
include std/dll.e
sequence cl = command_line()
atom lib = open_dll(cl[$])
? lib != 0
? c_func(define_c_func(lib, "addone", {C_LONGLONG}, C_LONGLONG), {41})
? c_func(define_c_func(lib, "addone", {C_LONGLONG}, C_LONGLONG), {-1000000000000})
? c_func(define_c_func(lib, "weigh", repeat(C_LONGLONG, 6), C_LONGLONG), {1, 2, 3, 4, 5, 6})
integer count = define_c_func(lib, "count", {}, C_LONGLONG)
? c_func(count, {})
c_proc(define_c_proc(lib, "reset", {}), {})
? c_func(count, {})
`)
		r = run(sprintf(`"%s" -batch use.ex "%s"`,
			{ canonical_path(cl[1]), work & SLASH & "mylib." & SHARED_LIB_EXT }))
		test_equal("a program can use the library", {0, "1\n42\n-999999999999\n123456\n2\n0\n"}, r[1..2])

		-- a debugger, first as source and then as a library with a run-time
		-- library of its own
		sequence debugger = canonical_path("../../demo/simple_debug.e")
		sequence program = `
sequence s = {1, 2.5, "hello"}
sequence f = repeat(0.5, 20) * 1.5
procedure work(integer n)
	trace(1)
	n += 1
	? n
end procedure
with trace
work(3)
puts(1, s[3])
`
		if file_exists(debugger) then
			sequence keys = "print s\nprint s\nprint f\nbt\nbt\nprint s\nc\n"
			write_file("keys.txt", keys)
			write_file("traced.ex", "include " & filename(debugger) & "\nwith trace\n" & program)
			copy_file(debugger, filename(debugger))
			write_file("plain.ex", "with trace\n" & program)
			r = translate("-dll -con -o sdb." & SHARED_LIB_EXT & " " & filename(debugger))
			test_equal("neuc translates a debugger", 0, r[1])
			sequence commands = {
				sprintf(`"%s" -batch traced.ex < keys.txt`, { canonical_path(cl[1]) }),
				sprintf(`"%s" -batch --debugger "%s" plain.ex < keys.txt`,
					{ canonical_path(cl[1]), work & SLASH & "sdb." & SHARED_LIB_EXT }) }
			for i = 1 to length(commands) do
				r = run(commands[i])
				test_equal("a program runs in the debugger", 0, r[1])
				if r[1] then
					puts(1, commands[i] & "\n" & r[2] & r[3])
				end if
				test_equal("it shows variables", 3, length(match_all(`"hello"`, r[2])))
				test_true("and a compact list", match("{0.75,0.75", r[2]))
				test_equal("and the call stack", 2, length(match_all("(sdb 2)", r[2])))
				test_true("and the program goes on", match("4\nhello", r[2]))
			end for
		end if
	else
		test_equal("neuc -dll fails without euso.a", 1, r[1])
		test_true("neuc -dll names the missing library", match("euso.a", r[3]))
	end if

end if

chdir(start_dir)
remove_directory(work, 1)

end ifdef

test_report()

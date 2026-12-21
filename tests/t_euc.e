-- Runs the translator that was built next to this interpreter. Needs zig cc,
-- and does nothing when either is missing.

include std/cmdline.e
include std/dll.e
include std/filesys.e
include std/io.e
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
	euc = bin & SLASH & "euc" & EXE,
	start_dir = current_dir(),
	work = start_dir & SLASH & "euc_test_dir"

-- Runs a command; returns its exit status and what it wrote to stdout and stderr.
function run(sequence cmd)
	cmd &= " > out.txt 2> err.txt"
	ifdef WINDOWS then
		-- system_exec does not use a shell here
		write_file("run.bat", "@" & cmd & "\r\n")
		cmd = `cmd /c .\run.bat`
	end ifdef
	integer status = system_exec(cmd, 2)
	return { status, read_file("out.txt", TEXT_MODE), read_file("err.txt", TEXT_MODE) }
end function

function translate(sequence args)
	return run(`"` & euc & `" -batch -silent ` & args)
end function

if file_exists(work) then
	remove_directory(work, 1)
end if
create_directory(work)
chdir(work)

object r = run("zig version")
if file_exists(euc) and r[1] = 0 then
	write_file("hello.ex", `puts(1, "hello\n")`)

	r = translate("-con hello.ex")
	test_equal("euc succeeds", 0, r[1])
	r = run("." & SLASH & "hello" & EXE)
	test_equal("the program runs", {0, "hello\n"}, r[1..2])

	r = translate(`-con -o broken -extra-cflags "-DNewS1=" hello.ex`)
	test_equal("euc fails when the C compiler does", 1, r[1])
	r = translate(`-con -o broken -extra-lflags no_such_file.o hello.ex`)
	test_equal("euc fails when the linker does", 1, r[1])

end if

chdir(start_dir)
remove_directory(work, 1)

end ifdef

test_report()

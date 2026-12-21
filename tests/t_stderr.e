-- What a program writes to stderr goes where stderr was redirected to.

include std/cmdline.e
include std/filesys.e
include std/io.e
include std/unittest.e

constant
	cl      = command_line(),
	PROGRAM = "stderr_test.ex",
	SCRIPT  = "stderr_test.bat",
	OUT     = "stderr_test.out",
	ERR     = "stderr_test.err"

ifdef EUI then

write_file(PROGRAM, `
puts(1, "to stdout\n")
puts(2, "to stderr\n")
printf(2, "%d%s", {7, "\n"})
puts(2, 'c' & '\n')
`)

procedure run(sequence redirection)
	sequence cmd = sprintf(`"%s" -batch %s %s`,
		{ canonical_path(cl[1]), PROGRAM, redirection })
	ifdef WINDOWS then
		-- system_exec does not use a shell here
		write_file(SCRIPT, "@" & cmd & "\r\n")
		cmd = `cmd /c .\` & SCRIPT
	end ifdef
	test_equal(redirection, 0, system_exec(cmd, 2))
end procedure

constant
	TO_STDOUT = "to stdout\n",
	TO_STDERR = "to stderr\n7\nc\n"

run("> " & OUT & " 2> " & ERR)
test_equal("separate files: stdout", TO_STDOUT, read_file(OUT, TEXT_MODE))
test_equal("separate files: stderr", TO_STDERR, read_file(ERR, TEXT_MODE))

run("> " & OUT & " 2>&1")
object both = read_file(OUT, TEXT_MODE)
test_true("one file: stdout", sequence(both) and match(TO_STDOUT, both))
test_true("one file: stderr", sequence(both) and match(TO_STDERR, both))

delete_file(PROGRAM)
delete_file(SCRIPT)
delete_file(OUT)
delete_file(ERR)

end ifdef

test_report()

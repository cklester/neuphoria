include std/unittest.e
include std/pipeio.e as pipe
include std/filesys.e as fs
include std/io.e
include std/sequence.e

sequence list, interpreter
list = command_line()
ifdef not EUI then
	-- The tests test are here to test interpreters and libraries as we do not know where the
	-- interpreter is we just quit.
	test_report()
	abort(0)
elsedef
	if compare(list[1],list[2]) != 0 then
		-- okay, let's trust the EC variable.
		interpreter = list[1]
	else
		-- It's most likely the EC variable was not defined when translating
		-- yet this is a translated application.
		interpreter = "neu"
	end if
end ifdef

object z = pipe:create()

object p = pipe:exec(interpreter & " "& stdseq:join({"..","demo","pipe_sub.ex"},fs:SLASH), z)
if atom(p) then
	test_fail("pipe:exec #1")
	abort(1)
end if

sequence message = "Hello from eutest!"
integer bytes = pipe:write(p[pipe:STDIN], message & "\n")
test_equal("pipe:write #1", length(message), bytes - 1)

object r = pipe:read(p[pipe:STDOUT], 256)
if atom(r) then
	test_fail("pipe:read")
else
	test_equal("pipe:read", sprintf("pipe_sub.ex: read from STDIN: '%s'", { message }), r)
end if

pipe:kill(p)

-- all that a program writes, until it ends
function rest(atom handle)
	sequence text = ""
	while 1 do
		sequence part = pipe:read(handle, 1000)
		if length(part) = 0 then
			return text
		end if
		text &= part
	end while
end function

constant PART = "pipeio_part.e"
write_file(PART, `
	sequence words = command_line()
	puts(1, words[3])
	puts(2, "an error: " & words[3])
`)
p = pipe:exec("\"" & interpreter & "\" -batch " & PART & " café€", pipe:create())
test_equal("the output, and letters in the command", "café€", rest(p[pipe:STDOUT]))
test_equal("the errors", "an error: café€", rest(p[pipe:STDERR]))

-- it has ended: this must not stop the program
test_equal("writing to a program that has ended", -1, pipe:write(p[pipe:STDIN], "x"))
test_not_equal("error_no()", 0, pipe:error_no())
pipe:kill(p)
pipe:kill(p)
delete_file(PART)

-- "sort" answers when its input is closed
sequence one = pipe:exec("sort", pipe:create()), two = pipe:exec("sort", pipe:create())
pipe:write(one[pipe:STDIN], "pear\napple\n")
test_equal("close()", 0, pipe:close(one[pipe:STDIN]))
test_equal("the input ends, though another program runs", "apple\npear\n", remove_all('\r', rest(one[pipe:STDOUT])))

-- the system gives the number of the closed handle to another one
sequence three = pipe:exec("sort", pipe:create())
pipe:kill(one)
for other in {two, three} do
	test_equal("another handle stays open", 12, pipe:write(other[pipe:STDIN], "plum\ncherry\n"))
	pipe:close(other[pipe:STDIN])
	test_equal("and works", "cherry\nplum\n", remove_all('\r', rest(other[pipe:STDOUT])))
	pipe:kill(other)
end for

ifdef WINDOWS then
	test_equal("no such program", -1, pipe:exec("no_such_program_at_all", pipe:create()))
	test_equal("error_no() of that", 2, pipe:error_no())
elsedef
	p = pipe:exec("no_such_program_at_all", pipe:create())
	test_true("no such program", length(rest(p[pipe:STDERR])))
	pipe:kill(p)
end ifdef

test_report()

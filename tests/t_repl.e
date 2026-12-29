-- The interactive prompt, source/repl.ex: each part below is typed into it through a
-- pipe, and what it writes is compared.

include std/cmdline.e
include std/filesys.e
include std/io.e
include std/search.e
include std/unittest.e

constant
	cl      = command_line(),
	REPL    = "../source/repl.ex",
	SCRIPT  = "repl_test.bat",
	TYPED   = "repl_test.in",
	OUT     = "repl_test.out",
	ERR     = "repl_test.err",
	INCLUDE = "repl_test.e",
	PROGRAM = "repl_test.ex"

ifdef EUI then

integer status

function contents(sequence file_name)
	object text = read_file(file_name)
	if atom(text) then
		return "no " & file_name
	end if
	return match_replace("\r", text, "")
end function

function type_in(sequence text, sequence program = "")
-- returns {what goes to stdout, what goes to stderr}
	sequence cmd = sprintf(`"%s" -batch -i ../include %s %s < %s > %s 2> %s`,
		{canonical_path(cl[1]), REPL, program, TYPED, OUT, ERR})
	write_file(TYPED, text)
	ifdef WINDOWS then
		-- system_exec does not use a shell here
		write_file(SCRIPT, "@" & cmd & "\r\n")
		cmd = `cmd /c .\` & SCRIPT
	end ifdef
	status = system_exec(cmd, 2)
	return {contents(OUT), contents(ERR)}
end function

function mentions(sequence text, sequence words)
-- the first of the words that are not there in this order, or ""
	integer at = 1
	for i = 1 to length(words) do
		at = match(words[i], text, at)
		if at = 0 then
			return words[i]
		end if
		at += length(words[i])
	end for
	return ""
end function

procedure check(sequence name, sequence text, sequence output, sequence messages = {})
	sequence written = type_in(text)
	test_equal(name & ": output", output, written[1])
	test_equal(name & ": messages", "", mentions(written[2], messages))
	if length(messages) = 0 then
		test_equal(name & ": no message", "", written[2])
	end if
	test_equal(name & ": status", 0, status)
end procedure

delete_file("ex.err") -- the prompt must not make one

check("nothing", "", "")
check("a declaration and a statement", "integer x = 5\n? x * 2\n", "10\n")
check("no end of line at the end", "integer x = 5\n? x * 2", "10\n")
check("Windows line ends", "integer x = 5\r\nif x then\r\n? x * 2\r\nend if\r\n", "10\n")
check("blank lines and comments", "\n-- nothing\n/* two\nlines */\n? 1\n", "1\n")
check("expressions", `
integer x = 5
x
x + 1
length("four")
(1 +
	2) * 3
"a" & 'b'
`, "5\n6\n4\n9\n\"ab\"\n")

check("a routine over several lines", `
function twice(integer n)
	integer m = n * 2

	return m
end function
twice(21)
procedure say(sequence s)
	puts(1, s & "\n")
end procedure
say("hello")
function thrice(integer n)
	return twice(n) + n
end function
? thrice(3)
`, "42\nhello\n9\n")

check("blocks", `
integer x = 0
for i = 1 to 3 do
	x += i
end for
if x = 6 then
	puts(1, "six\n")
else
	puts(1, "other\n")
end if
constant N = 6
switch x do
	case N then
		puts(1, "N\n")
end switch
while x > 4 do x -= 1 end while
x
`, "six\nN\n4\n")

check("try", `
try
	? 1 / 0
catch e
	puts(1, e["message"] & "\n")
	? e["line"]
finally
	puts(1, "finally\n")
end try
integer try = 3
try
`, "attempt to divide by 0\n2\nfinally\n3\n")

check("include", `
include std/text.e
puts(1, upper("done") & "\n")
include std/text.e as txt
puts(1, txt:lower("DONE") & "\n")
`, "DONE\ndone\n")

check("tasks", `
integer n = 0
procedure count()
	while 1 do
		n += 1
		task_yield()
	end while
end procedure
atom t = task_create(routine_id("count"), {})
task_schedule(t, 1)
task_yield()
task_yield()
n
`, "2\n")

-- mistakes

check("syntax errors", `
integer x = 5
x = = 3
x = 6
if x = 6 then
	y = = 3
end if
x
`, "6\n", {"<prompt>:2\n", "x = = 3\n    ^", "<prompt>:5\n"})

check("names that are not there", `
nothere
? nothere
nothere(1)
integer here = nothere + 1
integer here = 2
here
`, "2\n", {"'nothere' (<prompt>:1) has not been declared", "<prompt>:2", "<prompt>:3", "<prompt>:4"})

check("after a mistake within a text with values", `
? $"a {1
? $"""
b {3}
"""
? {4, 5}[2]
`, "\"b 3\"\n5\n", {"<prompt>:1\n"})

check("a routine with a mistake is not there", `
function f(integer n)
	return n + nothere
end function
function f(integer n)
	return n + 1
end function
f(1)
`, "2\n", {"nothere"})

check("run-time errors", `
integer x = 5
? 1 / 0
x = "abc"
function f(sequence s, integer i)
	integer unset
	if i = 0 then
		return unset
	end if
	unset = 1
	return s[i]
end function
f("abc", 4)
f("abc", 1)
f("abc", 0)
x
`, "97\n0\n", {"<prompt>:2", "attempt to divide by 0", "type_check failure, x is", "<prompt>:10 in function f()",
	"subscript value 4 is out of bounds", "called from <prompt>:12", "unset has not been assigned"})

check("an error in a task", `
procedure fails(integer n)
	task_yield()
	? 1 / n
end procedure
task_schedule(task_create(routine_id("fails"), {0}), 1)
task_yield()
task_yield()
? 7
task_yield()
? 8
`, "7\n8\n", {"attempt to divide by 0"})

-- the parser is in the middle of something else at each of these
constant MISTAKES = {
	"? (1 + ]\n",
	"? {1, 2, (3 & )}\n",
	"? repeat(1, 2, 3)\n",
	"? \"not closed\n",
	"for i = 1 to 3 do if i then x = = 1 end if end for\n",
	"while 1 do switch 1 do case 1 then break 7 end switch end while\n",
	"try ? 1 catch e ? = end try\n",
	"procedure p(integer a, integer b = = 2) end procedure\n",
	"function q(integer a) for i = 1 to a do return ] end for end function\n",
	"type t(object o) return and end type\n",
	"x[1][$][ = 2\n",
	"{x, y} {1, 2}\n",
	"ifdef WINDOWS then ? = elsedef ? = end ifdef\n",
	"goto \"nowhere\"\n",
	"end if\n",
	"include no_such_file.e\n",
	"include repl_test.e\n"
}
write_file(INCLUDE, "public integer included = 1\n? = 2\n")
sequence typed = "sequence x = {{1, 2}, {3}}\n", wanted = ""
for i = 1 to length(MISTAKES) do
	typed &= MISTAKES[i] & sprintf("x[1][$] = %d\nfor i = 1 to 1 do ? x[1][$] end for\n", i)
	wanted &= sprintf("%d\n", i)
end for
sequence written = type_in(typed)
test_equal("after a mistake: output", wanted, written[1])
integer at = 0
for i = 1 to length(MISTAKES) do
	if atom(written[2]) then
		exit
	end if
	-- each has its message, in order
	at = match(sprintf(":%d", {i * 3 - 1}) & "\n", written[2])
	if i < length(MISTAKES) then
		test_true("message for " & MISTAKES[i], at)
	end if
end for
test_true("a mistake in an include file", match("repl_test.e:2\n", written[2]))
test_equal("no failure of the parser itself", 0, match("machine-level", written[2])
	or match("out of bounds", written[2]))

check("text and lists after a mistake",
	"? {\"one\", \"two\", \"three\", = }\nconstant a = {72, 105}, b = \"Hi\", c = {72, 105}\n"
	& "? a\n? b\n? c\n? {string(a), string(b), string(c)}\nstring s = a\n? s\n? a\n",
	"{72,105}\n\"Hi\"\n{72,105}\n{0,1,0}\n\"Hi\"\n{72,105}\n", {"<prompt>:1"})

check("the end of the input in the middle", "? 1\nif 1 then\n? 2\n", "1\n", {"<prompt>:4"})

written = type_in("? 1\nabort(3)\n? 2\n")
test_equal("abort", {"1\n", "", 3}, append(written, status))

write_file(PROGRAM, "integer x = 3\nfunction f()\n\treturn x\nend function\n? f()\n")
written = type_in("x += 1\nf()\n", PROGRAM)
test_equal("a program first", {"3\n4\n", "", 0}, append(written, status))

test_false("no ex.err", file_exists("ex.err"))

delete_file(SCRIPT)
delete_file(TYPED)
delete_file(OUT)
delete_file(ERR)
delete_file(INCLUDE)
delete_file(PROGRAM)

end ifdef

test_report()

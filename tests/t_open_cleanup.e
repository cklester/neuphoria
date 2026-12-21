-- files that close by themselves, with their number in different places
include std/unittest.e
include std/filesys.e

constant NAME = "t_open_cleanup.tmp"
integer fn = open(NAME, "w")
-- the first number that is free, which the next file gets
integer first = fn
puts(fn, "one\ntwo\n")
close(fn)

function closed(integer n)
	integer next = open(NAME, "r")
	close(next)
	return next = n
end function

-- the same open() again and again, into an element
sequence files = {0, 0}
procedure open_into(integer i, integer auto)
	files[i] = open(NAME, "r", auto)
end procedure
atom sum = 0
for i = 1 to 200 do
	open_into(1, 1)
	sum += files[1] - first + 1
	files[1] = 0
	open_into(2, 1)
	files[1] = files[2]
	files[2] = {i, i + 0.5}
	sum += files[1] - first + 1
end for
test_equal("numbers", 599, sum)
test_equal("reads", "one\n", gets(files[1]))
test_false("open while there is a reference", closed(first))
files[1] = 0
test_true("closed after the last", closed(first))
open_into(1, 0)
test_equal("not to be closed", first, files[1])
integer number = files[1]
files[1] = 0
test_equal("still open", "one\n", gets(number))
close(number)

-- used at once: more often than there can be open files, so they have to be closed
integer opened = 0
object x
for i = 1 to 100 do
	if open(NAME, "r", 1) > 0 then
		opened += 1
	end if
	x = open(NAME, "r", 1) + 1
	x = {open(NAME, "r", 1)}
end for
test_equal("in a condition", 100, opened)
test_true("in a sequence", x[1] >= first)
x = 0
first = open(NAME, "r") -- one of those may be open until its place is used again
close(first)

-- in an integer
function first_line()
	integer f = open(NAME, "r", 1)
	return gets(f)
end function
for i = 1 to 100 do
	if not equal("one\n", first_line()) then
		test_fail("integer variable")
		exit
	end if
end for
integer f = open(NAME, "r", 1)
test_equal("integer variable reads", {"one\n", "two\n", -1}, {gets(f), gets(f), gets(f)})
f = 0
test_true("integer variable, closed", closed(first))

atom a = open(NAME, "r", 1)
delete(a)
test_true("delete()", closed(first))
a = 0
test_equal("no such file", -1, open("no such file", "r", 1))

delete_file(NAME)
test_report()

-- demo/billion.neu, and the adding up in demo/rows.neu
include std/cmdline.e
include std/filesys.e
include std/io.e
include std/unittest.e
include ../demo/rows.neu

test_equal("decimal", {"0.0", "0.7", "-0.7", "12.0", "-12.3"},
	{decimal(0), decimal(7), decimal(-7), decimal(120), decimal(-123)})

constant ROWS = "rows_demo.txt", OUTPUT = "rows_demo.out"
integer ignored = write_file(ROWS, "Oslo;-3.1\nRome;12.0\r\nnot a row\n\nOslo;0.4\nOslo;-0.0\nempty;\nSao Paulo;99.9\nRome;-12.5", BINARY_MODE)
object found = add_up(ROWS)
test_equal("add up", {{"Oslo", -31, -27, 4, 3}, {"Rome", -125, -5, 120, 2}, {"Sao Paulo", 999, 999, 999, 1}}, found)
test_equal("answer", "{Oslo=-3.1/-0.9/0.4, Rome=-12.5/-0.2/12.0, Sao Paulo=99.9/99.9/99.9}", answer(found))
ignored = write_file(ROWS, "", BINARY_MODE)
test_equal("an empty file", {}, add_up(ROWS))
test_equal("nothing to say", "{}", answer({}))
ignored = write_file(ROWS, "short;1.2", BINARY_MODE)
test_equal("a short row", {{"short", 12, 12, 12, 1}}, add_up(ROWS))
ignored = write_file(ROWS, "x;", BINARY_MODE)
test_equal("half a row", {}, add_up(ROWS))
test_equal("no file", -1, add_up("not_there.txt"))

test_true("make rows", make_rows(ROWS, 3000))
found = add_up(ROWS)
atom total = 0
for i = 1 to length(found) do
	total += found[i][5]
	test_true(found[i][1], found[i][4] - found[i][2] <= 300 and found[i][2] <= average(found[i]) and average(found[i]) <= found[i][4])
end for
test_equal("all rows", 3000, total)
test_equal("all places", 70, length(found))

ifdef EUI then
constant cmd = command_line()
sequence line = build_commandline({cmd[1]} & option_switches() & {"../demo/billion.neu"})
system(line & " 2000 > " & OUTPUT, 2)
object text = read_file(OUTPUT)
test_true("rows of its own", sequence(text) and match("2000 rows in ", text))
system(line & " " & ROWS & " > " & OUTPUT, 2)
text = read_file(OUTPUT)
test_true("a file", sequence(text) and match("3000 rows in ", text) and match("\nYakutsk ", text))
test_true("the file is still there", file_exists(ROWS))
ignored = delete_file(OUTPUT)
end ifdef
ignored = delete_file(ROWS)

test_report()

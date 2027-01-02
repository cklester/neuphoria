-- Does a failing test fail? Each of these runs in a program of its own, which must end with 1.

include std/unittest.e
include std/filesys.e
include std/io.e

ifdef EUI then

constant FILE = "unittest_part.e"
sequence command = command_line()

function fails(sequence line)
	write_file(FILE, "include std/unittest.e\nset_test_verbosity(TEST_QUIET)\n" & line & "\ntest_report()\n")
	return system_exec(sprintf("\"%s\" -batch -i ../include %s", {command[1], FILE}), 2)
end function

for line in {
	`test_equal("", 5_000_000_000_000, 5_000_000_000_003)`,
	`test_equal("", {1, {9007199254740993}}, {1, {9007199254740992}})`,
	`test_equal("", 1, 1.00001)`,
	`test_equal("", {1, 2}, {1, {2}})`,
	`test_equal("", {1, 2}, {1, 2, 3})`,
	`test_equal("", {"a" => 1}, {"a" => 2})`,
	`test_equal("", {"a" => 1}, {"b" => 1})`,
	`test_equal("", "", 0)`,
	`test_equal("", 1e308 * 10, 5)`,
	`test_not_equal("", 0.3, 0.1 + 0.2)`,
	`test_not_equal("", {1, 2}, {1, 2})`,
	`test_true("", 0)`,
	`test_false("", {})`,
	`test_fail("")`,
	`assert("", 0)`,
	`? 1 / 0`
} do
	test_equal("fails: " & line, 1, fails(line))
end for
delete_file(FILE)
delete_file("ex.err")

end ifdef

test_equal("fractions", 0.3, 0.1 + 0.2)
test_equal("fractions in a sequence", {"ab", {}, {0.3, 1e308 * 10}}, {"ab", {}, {0.1 + 0.2, 1e308 * 10}})
test_equal("fractions in a map", {"a" => {0.3}}, {"a" => {0.1 + 0.2}})
test_equal("a large number", 1e20 / 3, 1e20 / 3 + 1e5)
test_not_equal("large whole numbers", 5_000_000_000_000, 5_000_000_000_003)
test_not_equal("maps", {"a" => 1}, {"a" => 2})
test_not_equal("a map and a number", {"a" => 1}, 1)
test_report()

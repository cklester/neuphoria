-- A value that is stored over itself is let go of like any other: its
-- delete_routine() runs once nothing has it any more. Translated programs used
-- to lose the memory of such a value.
include std/unittest.e

integer freed = 0
procedure on_free(object x)
	freed += 1
end procedure
constant ON_FREE = routine_id("on_free")

function thing(atom value)
	return delete_routine(value + 0.5, ON_FREE)
end function

-- The counts are read after each routine has ended: until then its temporary
-- values may keep some of these.

procedure last_place()
	sequence s = {1, thing(1)}
	integer k = 2
	s[k] = s[$]
	s = s[1 .. $ - 1]
end procedure
last_place()
test_equal("s[k] = s[$]", 1, freed)

freed = 0
procedure nested()
	sequence s = {{thing(1), thing(2)}}
	integer k = 2
	s[1][k] = s[1][$]
	s[1][1] = s[1][1]
	s = {}
end procedure
nested() -- the interpreter keeps a temporary value until the next call
freed = 0
nested()
test_equal("s[1][k] = s[1][$]", 2, freed)

freed = 0
sequence outside = {}
procedure at_file_level(integer k)
	outside = {thing(1), {thing(2)}, thing(3)}
	outside[k] = outside[k]
	outside[2] = outside[2]
	outside[3] = outside[$]
	outside = {}
end procedure
at_file_level(1)
test_equal("a variable of the file", 3, freed)

freed = 0
procedure in_a_map()
	map m = {"a" => thing(1), "b" => {thing(2)}}
	sequence key = "a"
	m[key] = m["a"]
	m["b"][1] = m["b"][$]
	m = {=>}
end procedure
in_a_map()
test_equal("a map", 2, freed)

freed = 0
sequence kept = {}
procedure other_values()
	kept = {thing(1), thing(2), thing(3)}
	kept[1] = kept[2]
	kept[2] = kept[$]
end procedure
other_values()
test_equal("only the one that is nowhere", 1, freed)
kept = {}
test_equal("all of them", 3, freed)

test_report()

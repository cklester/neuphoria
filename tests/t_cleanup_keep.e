-- A delete routine may keep the value it is given. That value may have been in a
-- sequence that is being freed.
include std/unittest.e

sequence kept = {}
integer ran = 0

procedure on_delete(object x)
	kept = append(kept, x)
	ran += 1
end procedure
constant ID = routine_id("on_delete")

-- take up the memory of anything freed by mistake
procedure use_memory()
	sequence junk = {}
	for i = 1 to 20 do
		junk = append(junk, i * 1.25)
		junk = append(junk, {i, i, i})
	end for
end procedure

sequence s = {}
for i = 1 to 4 do
	s = append(s, delete_routine(i + 0.5, ID))
end for
s = {}
use_memory()
test_equal("each ran once", 4, ran)
test_equal("numbers kept from a sequence", {1.5, 2.5, 3.5, 4.5}, kept)

kept = {}
s = {0, {0}}
for i = 1 to 3 do
	s = append(s, delete_routine({i, i + 0.5}, ID))
end for
s = {}
use_memory()
test_equal("sequences kept from a sequence", {{1, 1.5}, {2, 2.5}, {3, 3.5}}, kept)

-- one that is not kept is freed, and what follows it too
integer dropped = 0
procedure on_drop(object x)
	dropped += 1
end procedure
constant DROP = routine_id("on_drop")
for i = 1 to 3 do
	s = append(s, delete_routine(i + 0.5, DROP))
	s = append(s, delete_routine({i}, DROP))
end for
s = {}
use_memory()
test_equal("those not kept", 6, dropped)

test_report()

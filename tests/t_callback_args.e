-- A call-back from C after the interpreter's own internal calls.
--
-- A switch whose case values are known only when it runs is set up the
-- first time it runs, with a map that the interpreter makes, fills and frees
-- through its own internal calls. Those calls used to leave the map behind in
-- the slots that call-backs from C use for their arguments. The next
-- call-back from C let go of it again, freeing whatever fraction had taken
-- its place, so that two values shared one place in memory. (The dashboard
-- demo crashed on Linux this way: curl calls back into the web client.)
include std/dll.e
include std/unittest.e

constant lib818 = open_dll("./lib818.dll")
assert("can open lib818.dll", lib818)

function positive(integer i)
	return i > 0
end function

constant
	cb_bool = call_back(routine_id("positive"), {C_INT}, C_BOOL8),
	call_bool = define_c_func(lib818, "call_bool", {C_POINTER, C_INT}, C_BOOL8)

test_equal("a call-back", 1, c_func(call_bool, {cb_bool, 3}))

-- case values the parser cannot know, so the switch is set up as it runs
constant K1 = length(command_line()) + 100, K2 = K1 + 1
function pick(integer k)
	switch k do
		case K1 then return 1
		case K2 then return 2
	end switch
	return 0
end function
test_equal("a switch set up as it runs", 2, pick(K2))

sequence kept = {}
for i = 1 to 100 do
	kept &= i + 0.5
end for
test_equal("a call-back after it", 1, c_func(call_bool, {cb_bool, 3}))
sequence other = {}
for i = 1 to 100 do
	other &= i + 0.25
end for
sequence want = {}
for i = 1 to 100 do
	want &= i + 0.5
end for
test_equal("fractions made before the call-back keep their values", want, kept)
test_equal("and so do those made after it", want - 0.25, other)

-- a number that is not a routine is an error, not a crash
integer not_routines = 0
try ? call_back( -1 ) catch e not_routines += 1 end try
try ? call_back( -1, {C_INT}, C_INT ) catch e not_routines += 1 end try
try ? call_back( 99_999_999 ) catch e not_routines += 1 end try
test_equal( "call_back of a number that is not a routine", 3, not_routines )

test_report()

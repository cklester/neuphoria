-- the call stack of a running program: names and line numbers

include std/unittest.e
include std/dll.e
include std/task.e
include euphoria/debug/debug.e

function lines(sequence stack)
	sequence result = {}
	for i = 2 to length(stack) do  -- the first is call_stack() itself
		result = append(result, {stack[i][CS_ROUTINE_NAME], stack[i][CS_LINE_NO]})
	end for
	return result
end function

function inner()
	return call_stack()
end function

function outer(integer deep)
	if deep then
		return outer(deep - 1)
	end if
	object result = inner()
	return result
end function
ifdef EUI then
sequence s = call_stack()
test_equal("at the top level", {{"<TopLevel>", 28}}, lines(s))
test_equal("three values a level", 3, length(s[$]))
s = outer(2)
test_equal("in nested calls",
	{{"inner", 17}, {"outer", 24}, {"outer", 22}, {"outer", 22}, {"<TopLevel>", 31}}, lines(s))

function called_back(atom x)
	s = outer(0)
	return x
end function
atom twice = call_back(routine_id("called_back"))
integer call_it = define_c_func("", {'+', twice}, {C_POINTER}, C_POINTER)
procedure through_c()
	atom x = c_func(call_it, {5})
	test_equal("a call-back returns", 5, x)
end procedure
through_c()
s[5][CS_ROUTINE_NAME] = "from C"
test_equal("through a call-back",
	{{"inner", 17}, {"outer", 24}, {"called_back", 36}, {"from C", -1}, {"through_c", 42}, {"<TopLevel>", 45}},
	lines(s))

procedure in_task()
	s = outer(1)
end procedure
atom t = task_create(routine_id("in_task"), {})
task_schedule(t, 1)
task_yield()
test_equal("in a task", {{"inner", 17}, {"outer", 24}, {"outer", 22}, {"in_task", 52}}, lines(s))
elsedef
	test_equal("a translated program has none", {}, lines(call_stack()))
end ifdef

test_report()

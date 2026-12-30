-- A program that does the same thing many times must not need more and more memory
include std/dll.e
include std/filesys.e
include std/io.e
include std/get.e
include std/machine.e
include std/os.e
include std/pipeio.e as pipe
include std/unittest.e

ifdef WINDOWS then
	constant kernel = open_dll("kernel32.dll"),
		PROCESS_MEMORY = define_c_func(kernel, "K32GetProcessMemoryInfo", {C_POINTER, C_POINTER, C_DWORD}, C_BOOL),
		THIS_PROCESS = define_c_func(kernel, "GetCurrentProcess", {}, C_POINTER),
		HANDLES = define_c_func(kernel, "GetProcessHandleCount", {C_POINTER, C_POINTER}, C_BOOL),
		counters = allocate(128)

	function memory_in_use()
		integer size = 8 + 9 * sizeof(C_POINTER)
		poke4(counters, size)
		if not c_func(PROCESS_MEMORY, {c_func(THIS_PROCESS, {}), counters, size}) then
			return 0
		end if
		return peek_pointer(counters + 8 + 8 * sizeof(C_POINTER))
	end function

	function handles_in_use()
		if not c_func(HANDLES, {c_func(THIS_PROCESS, {}), counters}) then
			return 0
		end if
		return peek4u(counters)
	end function

elsifdef LINUX then
	function memory_in_use()
		-- pages: all, those in memory, ...
		sequence sizes = value('{' & match_replace_blanks(read_file("/proc/self/statm")) & '}')
		return sizes[2][2] * 4096
	end function

	function match_replace_blanks(sequence s)
		sequence found = ""
		for c in s do
			if c = ' ' then
				found &= ','
			elsif c != '\n' then
				found &= c
			end if
		end for
		return found
	end function
end ifdef

constant LONG = repeat('x', 2000)

function big(integer n)
	return LONG & n
end function

function same(object x)
	return x
end function

procedure nothing(object x)
end procedure

function defaults(sequence a, object b = LONG & 1, object c = {b, 2}, object d = b & length(c))
	return {a, b, c, d}
end function

procedure use_defaults()
	object x = defaults("")
	x = defaults("", big(2))
	x = defaults("", big(2), , big(3))
	x = defaults(big(1), d => big(3))
end procedure

procedure use_environment()
	setenv("NEU_TEST_KEPT", LONG)
	unsetenv("NEU_TEST_KEPT")
end procedure

procedure use_code()
	atom address = allocate_protect({1, 2, 3, 4}, 1, PAGE_EXECUTE_READ)
	free_code(address, 4)
end procedure

procedure use_delete()
	object x = delete_routine(1.5, routine_id("nothing"))
	delete(x)
	x = delete_routine(same(1.5), routine_id("nothing"))
	delete(x)
	x = delete_routine(big(1), routine_id("nothing"))
	delete(x)
end procedure

-- neuc knows that this is a fraction
procedure use_delete_of_fraction()
	object x = delete_routine(1.5, routine_id("nothing"))
	delete(x)
end procedure

procedure test_memory(sequence name, integer rid, integer count)
	ifdef WINDOWS or LINUX then
		for i = 1 to count do
			call_proc(rid, {})
		end for
		atom before = memory_in_use()
		for i = 1 to count do
			call_proc(rid, {})
		end for
		atom kept = memory_in_use() - before
		if kept < 1_000_000 then
			test_pass(name)
		else
			test_equal(name & ": bytes kept", 0, kept)
		end if
	elsedef
		call_proc(rid, {})
	end ifdef
end procedure

test_memory("default values that use another parameter", routine_id("use_defaults"), 1000)
test_memory("setenv and unsetenv", routine_id("use_environment"), 2000)
test_memory("allocate_protect and free_code", routine_id("use_code"), 1000)
test_memory("delete", routine_id("use_delete"), 1000)
test_memory("delete a fraction", routine_id("use_delete_of_fraction"), 1000)

ifdef WINDOWS then
	procedure use_process()
		object process = pipe:exec("cmd /c rem", pipe:create())
		if sequence(process) then
			pipe:kill(process)
		end if
	end procedure
	use_process()
	atom handles = handles_in_use()
	for i = 1 to 10 do
		use_process()
	end for
	handles = handles_in_use() - handles
	test_true("a killed process leaves no handle", handles < 5)
elsifdef LINUX then
	function start_and_kill()
		sequence process = pipe:exec("sleep 9", pipe:create())
		pipe:kill(process)
		sleep(0.2)
		return process[pipe:PID]
	end function
	sequence pids = {}
	for i = 1 to 4 do
		pids &= start_and_kill()
	end for
	integer left = 0
	for i = 1 to 3 do
		left += file_exists(sprintf("/proc/%d", pids[i]))
	end for
	test_equal("killed processes are gone", 0, left)
end ifdef

test_report()

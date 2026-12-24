-- Pointers, addresses and handles from C are signed integers and are never
-- rounded. C_SIZE_T and C_UINTPTR are unsigned numbers, apart from pointers.
include std/dll.e
include std/machine.e
include std/unittest.e

ifdef not BITS64 then
	-- a 32-bit pointer is unsigned, and fits a double
	test_report()
	abort(0)
end ifdef

constant lib818 = open_dll("./lib818.dll")
test_true("can open lib818.dll", lib818 != 0)

constant
	-- the same 64 bits, given and taken as another type
	to_pointer = define_c_func(lib818, "+C_LONGLONG_id", {C_LONGLONG}, C_POINTER),
	from_pointer = define_c_func(lib818, "+C_POINTER_id", {C_POINTER}, C_LONGLONG),
	pointer_id = define_c_func(lib818, "+C_POINTER_id", {C_POINTER}, C_POINTER),
	to_size = define_c_func(lib818, "+C_LONGLONG_id", {C_LONGLONG}, C_SIZE_T),
	to_uintptr = define_c_func(lib818, "+C_LONGLONG_id", {C_LONGLONG}, C_UINTPTR),
	too_low = define_c_func(lib818, "+C_LONGLONG_below_EUPHORIA_MIN_INT", {}, C_POINTER),
	too_high = define_c_func(lib818, "+C_LONGLONG_above_EUPHORIA_MAX_INT", {}, C_POINTER)

-- #FFFFFFFF81302F19, a pen of Windows that came back as #FFFFFFFF81303000
constant HANDLE = #81302F19 - #100000000
constant BYTES = {#19, #2F, #30, #81, #FF, #FF, #FF, #FF}
constant LOWEST = -#4000000000000000, HIGHEST = #3FFFFFFFFFFFFFFF
constant SAMPLES = {0, 1, -1, HANDLE, #7FFF12345679, -#7FFF12345679, LOWEST, HIGHEST}

function message(integer id, sequence args)
-- the message of the error that a call gives, or "" if there is none
	try
		call_proc(id, args)
	catch e
		return e["message"]
	end try
	return ""
end function

procedure call_c(integer id, sequence args)
	object x = c_func(id, args)
end procedure

procedure store(atom address, object x)
	poke_pointer(address, x)
end procedure

procedure fetch(object address)
	object x = peek_pointer(address)
end procedure

procedure fetch_byte(object address)
	object x = peek(address)
end procedure

-- results and arguments of C functions
for i = 1 to length(SAMPLES) do
	atom p = SAMPLES[i]
	test_equal(sprintf("C result %d", p), p, c_func(to_pointer, {p}))
	test_true(sprintf("C result %d is an integer", p), integer(c_func(to_pointer, {p})))
	test_equal(sprintf("C argument %d", p), p, c_func(from_pointer, {p}))
	test_equal(sprintf("there and back %d", p), p, c_func(pointer_id, {p}))
end for

test_true("a result that does not fit, low", match("does not fit an integer",
	message(routine_id("call_c"), {too_low, {}})))
test_true("a result that does not fit, high", match("does not fit an integer",
	message(routine_id("call_c"), {too_high, {}})))
test_true("an argument that is rounded", match("is not a pointer",
	message(routine_id("call_c"), {from_pointer, {power(2, 64) - 1}})))
test_true("an argument that is rounded, negative", match("is not a pointer",
	message(routine_id("call_c"), {from_pointer, {-power(2, 63)}})))
test_equal("an argument that is a double", 4096, c_func(from_pointer, {8192.5 - 4096.5}))

-- memory
atom mem = allocate(64)
poke(mem, BYTES)
test_equal("peek_pointer", HANDLE, peek_pointer(mem))
test_equal("peek_c", HANDLE, peek_c(mem, C_POINTER))
poke(mem, repeat(0, 64))
poke_pointer(mem, HANDLE)
test_equal("poke_pointer", BYTES, peek({mem, 8}))
poke_c(mem + 8, C_POINTER, HANDLE)
test_equal("poke_c", BYTES, peek({mem + 8, 8}))
poke_pointer(mem, SAMPLES)
test_equal("a list of pointers", SAMPLES, peek_pointer({mem, length(SAMPLES)}))
test_equal("a list with peek_c", SAMPLES, peek_c(mem, {C_POINTER, length(SAMPLES)}))
poke_c(mem, {C_POINTER}, reverse_(SAMPLES))
test_equal("a list with poke_c", reverse_(SAMPLES), peek_pointer({mem, length(SAMPLES)}))
test_equal("no pointers", {}, peek_pointer({mem, 0}))
poke_pointer(mem, {8192.5 - 4096.5, 5})
test_equal("a list with a double", {4096, 5}, peek_pointer({mem, 2}))

function reverse_(sequence s)
	sequence r = s
	for i = 1 to length(s) do
		r[$ - i + 1] = s[i]
	end for
	return r
end function

poke8(mem, {LOWEST * 2, HANDLE})
test_true("peek_pointer of what is no pointer", match("does not fit an integer",
	message(routine_id("fetch"), {mem})))
test_true("the same in a list", match("does not fit an integer",
	message(routine_id("fetch"), {{mem, 2}})))
test_equal("poke_pointer of a rounded number",
	"poke_pointer: 1.8446744073709552e+19 is not a pointer: a pointer is an integer, negative if its highest bit is set",
	message(routine_id("store"), {mem, power(2, 64)}))
test_true("the same in a list", match("is not a pointer",
	message(routine_id("store"), {mem, {1, power(2, 64)}})))
test_true("a rounded address", match("is not a pointer",
	message(routine_id("fetch_byte"), {power(2, 64)})))
test_true("a rounded address with a length", match("is not a pointer",
	message(routine_id("fetch_byte"), {{power(2, 64), 1}})))
test_equal("an address that is a double", 5, peek_pointer(mem_with_5() + 0.5 - 0.5))

function mem_with_5()
	poke_pointer(mem, 5)
	return mem
end function

-- members of a struct
constant Pair = define_c_struct({{"p", C_POINTER}, {"list", C_POINTER, 2}, {"n", C_SIZE_T}})
poke_c(mem, Pair, {HANDLE, {-1, HANDLE}, 7})
test_equal("struct", {HANDLE, {-1, HANDLE}, 7}, peek_c(mem, Pair))
test_equal("struct in memory", BYTES, peek({mem, 8}))
free(mem)

-- call-backs, with types and without
object got = 0
function take(atom p)
	got = p
	return p
end function
constant
	typed = define_c_func({}, call_back(routine_id("take"), {C_POINTER}, C_POINTER), {C_LONGLONG}, C_LONGLONG),
	untyped = define_c_func({}, call_back(routine_id("take")), {C_LONGLONG}, C_LONGLONG)
for i = 1 to length(SAMPLES) do
	test_equal(sprintf("typed call-back result %d", SAMPLES[i]), SAMPLES[i], c_func(typed, {SAMPLES[i]}))
	test_equal(sprintf("typed call-back argument %d", SAMPLES[i]), SAMPLES[i], got)
	test_equal(sprintf("call-back result %d", SAMPLES[i]), SAMPLES[i], c_func(untyped, {SAMPLES[i]}))
	test_equal(sprintf("call-back argument %d", SAMPLES[i]), SAMPLES[i], got)
end for

-- sizes are unsigned, and not pointers
test_equal("sizeof C_SIZE_T", sizeof(C_POINTER), sizeof(C_SIZE_T))
test_equal("sizeof C_UINTPTR", sizeof(C_POINTER), sizeof(C_UINTPTR))
test_equal("C_SIZE_T is unsigned", power(2, 64), c_func(to_size, {-1}))
test_equal("C_UINTPTR is unsigned", power(2, 64), c_func(to_uintptr, {-1}))
test_equal("a small C_SIZE_T", 12345, c_func(to_size, {12345}))

ifdef WINDOWS then
	constant
		kernel32 = open_dll("kernel32.dll"),
		gdi32 = open_dll("gdi32.dll"),
		GetCurrentProcess = define_c_func(kernel32, "GetCurrentProcess", {}, C_POINTER),
		CreatePen = define_c_func(gdi32, "CreatePen", {C_INT, C_INT, C_UINT}, C_POINTER),
		GetObjectType = define_c_func(gdi32, "GetObjectType", {C_POINTER}, C_UINT),
		DeleteObject = define_c_func(gdi32, "DeleteObject", {C_POINTER}, C_INT)
	test_equal("GetCurrentProcess() is -1", -1, c_func(GetCurrentProcess, {}))
	-- a place in the table of handles is used again with another top byte, so
	-- this many pens have some with the highest bit set
	integer good = 0, high = 0
	for i = 1 to 2000 do
		atom pen = c_func(CreatePen, {0, 1, 255})
		high += pen < 0
		good += c_func(GetObjectType, {pen}) = 1   -- OBJ_PEN
		c_func(DeleteObject, {pen})
	end for
	test_equal("every pen is good", 2000, good)
	test_true("some have the highest bit set", high > 0)
end ifdef

test_report()

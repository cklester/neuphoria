-- Every kind of call-back, called through its address as C would. CI also
-- runs this in eu.ex, the interpreter written in Euphoria, which gets its
-- call-backs from the run-time system in its own way (see execute.e).
include std/dll.e
include std/unittest.e

function via(atom address, sequence types, object result_type, sequence args)
	return c_func(define_c_func({}, address, types, result_type), args)
end function

-- the classic form: numbers as large as a pointer
function none()
	return -1
end function
function one(atom x)
	return x + 1
end function
function two(atom x, atom y)
	return x * 10 + y
end function
function eleven(atom a, atom b, atom c, atom d, atom e, atom f, atom g, atom h, atom i, atom j, atom k)
	return a + 2 * b + 3 * c + 4 * d + 5 * e + 6 * f + 7 * g + 8 * h + 9 * i + 10 * j + 11 * k
end function

test_equal("no arguments", -1, via(call_back(routine_id("none")), {}, C_INT, {}))
test_equal("one argument", 5, via(call_back(routine_id("one")), {C_POINTER}, C_POINTER, {4}))
test_equal("a negative argument", -4, via(call_back(routine_id("one")), {C_POINTER}, C_POINTER, {-5}))
test_equal("two arguments", 42, via(call_back(routine_id("two")), {C_POINTER, C_POINTER}, C_POINTER, {4, 2}))
test_equal("cdecl", 42, via(call_back({'+', routine_id("two")}), {C_POINTER, C_POINTER}, C_POINTER, {4, 2}))
test_equal("eleven arguments", 506, via(call_back(routine_id("eleven")),
	repeat(C_POINTER, 11), C_POINTER, {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11}))

-- declared types
constant Vector = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}})
function half(atom x, integer n)
	return x / 2 + n
end function
function turned(sequence v)
	return {-v[2], v[1]}
end function
test_equal("a double and a byte", 1.75, via(call_back(routine_id("half"), {C_DOUBLE, C_CHAR}, C_DOUBLE),
	{C_DOUBLE, C_CHAR}, C_DOUBLE, {9.5, -3}))
test_equal("a struct in and out", {-2, 1.5}, via(call_back(routine_id("turned"), {Vector}, Vector),
	{Vector}, Vector, {{1.5, 2}}))
test_equal("no arguments, declared", -1, via(call_back(routine_id("none"), {}, C_INT), {}, C_INT, {}))

-- return type 0: a procedure, or a function whose result nobody takes
object seen = 0
procedure note(atom x, atom y)
	seen = {x, y}
end procedure
function note_too(atom x)
	seen = x
	return {"nobody", "takes", "this"}
end function
c_proc(define_c_proc({}, call_back(routine_id("note"), {C_INT, C_DOUBLE}, 0), {C_INT, C_DOUBLE}), {-7, 0.5})
test_equal("a procedure", {-7, 0.5}, seen)
c_proc(define_c_proc({}, call_back(routine_id("note_too"), {C_INT}, 0), {C_INT}), {8})
test_equal("a function for void", 8, seen)

-- addresses
test_equal("the same routine, the same address", call_back(routine_id("one")), call_back(routine_id("one")))
test_equal("the same types, the same address",
	call_back(routine_id("half"), {C_DOUBLE, C_CHAR}, C_DOUBLE),
	call_back(routine_id("half"), {C_DOUBLE, C_CHAR}, C_DOUBLE))
test_false("another routine, another address",
	call_back(routine_id("one")) = call_back(routine_id("note_too")))
test_false("other types, another address",
	call_back(routine_id("one"), {C_INT}, C_INT) = call_back(routine_id("one"), {C_DOUBLE}, C_INT))

-- a call-back that makes C call back, and calls itself
function factorial(integer n)
	atom before = n
	if n < 2 then
		return 1
	end if
	atom rest = via(call_back(routine_id("factorial"), {C_INT}, C_DOUBLE), {C_INT}, C_DOUBLE, {n - 1})
	return before * rest
end function
test_equal("a call-back inside a call-back", 3628800,
	via(call_back(routine_id("factorial"), {C_INT}, C_DOUBLE), {C_INT}, C_DOUBLE, {10}))

procedure note_deeper(integer n)
	if n > 0 then
		c_proc(define_c_proc({}, call_back(routine_id("note_deeper"), {C_INT}, 0), {C_INT}), {n - 1})
	end if
	seen &= n
end procedure
seen = {}
c_proc(define_c_proc({}, call_back(routine_id("note_deeper"), {C_INT}, 0), {C_INT}), {3})
test_equal("a procedure inside a procedure", {0, 1, 2, 3}, seen)

-- an error that the call-back itself catches
function careful(integer x)
	try
		return 100 / x
	catch e
		return -1
	end try
end function
test_equal("no error", 25, via(call_back(routine_id("careful"), {C_INT}, C_INT), {C_INT}, C_INT, {4}))
test_equal("an error caught inside", -1, via(call_back(routine_id("careful"), {C_INT}, C_INT), {C_INT}, C_INT, {0}))
test_equal("and it still works", 50, via(call_back(routine_id("careful"), {C_INT}, C_INT), {C_INT}, C_INT, {2}))

-- mistakes
function why_not(object id, object types, atom result_type)
	try
		atom address = call_back(id, types, result_type)
	catch e
		return e["message"]
	end try
	return "no error"
end function
ifdef not EUC then
	test_true("a bad routine id", match("bad routine id", why_not(1000000, 0, C_POINTER)))
	test_true("a procedure needs a void return", match("procedure", why_not(routine_id("note"), {C_INT, C_INT}, C_INT)))
	test_true("a procedure in the classic form", match("must be a function", why_not(routine_id("note"), 0, C_POINTER)))
end ifdef
test_true("too few types", match("takes 2 arguments, but 1 type", why_not(routine_id("two"), {C_INT}, C_INT)))

test_report()

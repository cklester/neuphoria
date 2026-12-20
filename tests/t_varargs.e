-- Calls to variadic C functions, defined with C_VARARGS.
-- Some conventions pass variable arguments differently from fixed ones:
-- 64-bit ARM on macOS puts them all on the stack, and 64-bit Windows reads
-- them from the integer registers.
include std/unittest.e
include std/dll.e
include std/machine.e

ifdef WINDOWS then
	constant libc = open_dll("msvcrt.dll"), snprintf_name = "+_snprintf"
elsifdef OSX then
	constant libc = open_dll("libc.dylib"), snprintf_name = "snprintf"
elsedef
	constant libc = open_dll(""), snprintf_name = "snprintf"
end ifdef

constant BUFSIZE = 256
atom buf = allocate(BUFSIZE, 1)

function format(sequence fmt, sequence var_types, sequence args)
	integer rid = define_c_func(libc, snprintf_name,
		{C_POINTER, C_SIZE_T, C_POINTER, C_VARARGS} & var_types, C_INT)
	if rid = -1 then
		return "snprintf not found"
	end if
	atom pfmt = allocate_string(fmt, 1)
	mem_set(buf, 0, BUFSIZE)
	c_func(rid, {buf, BUFSIZE - 1, pfmt} & args)
	return peek_string(buf)
end function

test_equal("one int", "42", format("%d", {C_INT}, {42}))
test_equal("one double", "1020.50", format("%.2f", {C_DOUBLE}, {1020.5}))
test_equal("a float is promoted to a double", "2.25",
	format("%.2f", {C_FLOAT}, {2.25}))
test_equal("ints and doubles", "7 0.500 -3 2.125",
	format("%d %.3f %d %.3f", {C_INT, C_DOUBLE, C_INT, C_DOUBLE}, {7, 0.5, -3, 2.125}))
test_equal("a pointer", "abc",
	format("%s", {C_POINTER}, {allocate_string("abc", 1)}))
test_equal("nine variable arguments", "1 2.5 3 4.5 5 6.5 7 8.5 9.5",
	format("%d %.1f %d %.1f %d %.1f %d %.1f %.1f",
		{C_INT, C_DOUBLE, C_INT, C_DOUBLE, C_INT, C_DOUBLE, C_INT, C_DOUBLE, C_DOUBLE},
		{1, 2.5, 3, 4.5, 5, 6.5, 7, 8.5, 9.5}))

-- C_VARARGS is a marker, so it takes no argument of its own
integer rid = define_c_func(libc, snprintf_name,
	{C_POINTER, C_SIZE_T, C_POINTER, C_VARARGS, C_INT}, C_INT)
test_not_equal("snprintf can be defined as variadic", -1, rid)

test_report()

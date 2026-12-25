-- Windows gives a program its modern controls, and does not stretch its windows
-- on a scaled screen, only if the program's manifest asks for it: see source/be_manifest.c and source/eu.manifest.

include std/dll.e
include std/machine.e
include std/unittest.e

ifdef WINDOWS then
	atom comctl32 = open_dll("comctl32.dll")
	test_true("comctl32.dll is there", comctl32)

	-- DLLVERSIONINFO: its size, major, minor, build, platform
	atom info = allocate_data(20)
	poke4(info, {20, 0, 0, 0, 0})
	test_equal("DllGetVersion", 0,
		c_func(define_c_func(comctl32, "DllGetVersion", {C_POINTER}, C_INT), {info}))
	test_equal("version of the controls", 6, peek4u(info + 4))
	free(info)

	atom user32 = open_dll("user32.dll")
	atom context = c_func(define_c_func(user32, "GetThreadDpiAwarenessContext", {}, C_POINTER), {})
	test_true("windows are drawn at the screen's resolution (PerMonitorV2)",
		c_func(define_c_func(user32, "AreDpiAwarenessContextsEqual", {C_POINTER, C_POINTER}, C_INT), {context, -4}))
elsedef
	test_pass("only for Windows")
end ifdef

test_report()

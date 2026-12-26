-- bin/neubind.neu: lib818_bind.e is made by it from lib818.h. This tests the
-- bindings against lib818.dll (source/test818.c), and, when zig is there,
-- that lib818_bind.e is what neubind makes now.
include std/dll.e
include std/machine.e
include std/math.e
include std/io.e
include std/filesys.e
include std/sequence.e
include std/unittest.e

ifdef not BITS64 then
	-- the libffi FFI is the 64-bit back end; the 32-bit one has none of this
	test_report()
	abort(0)
end ifdef

include lib818_bind.e

function near(object a, object b)
	if atom(a) then
		return atom(b) and abs(a - b) < 1e-4
	end if
	if atom(b) or length(a) != length(b) then
		return 0
	end if
	for i = 1 to length(a) do
		if not near(a[i], b[i]) then
			return 0
		end if
	end for
	return 1
end function

-- constants: macros, expressions, enums and struct literals
test_equal("#define integer", 3, LIB818_VERSION)
test_equal("#define float", 2.5, LIB818_SCALE)
test_equal("#define string", "lib818", LIB818_NAME)
test_equal("#define hex", 1, LIB818_FLAG_A)
test_equal("#define shift", 16, LIB818_FLAG_B)
test_equal("#define or", #111, LIB818_MASK)
test_equal("#define character", {'s', 8}, {LIB818_KEY, LIB818_BACKSPACE})
test_equal("#define with a macro that has arguments", {#20000073, #60000073},
	{LIB818_CTRL_KEY, LIB818_CTRL_ALT_KEY})
test_equal("a macro's argument named as a constant", 23, LIB818_BLENDED)
test_equal("enum values", {0, 10, 11, 16}, {SHAPE_NONE, SHAPE_CIRCLE, SHAPE_SQUARE, SHAPE_LAST})
test_equal("struct literal", {230, 41, 55, 255}, LIB818_RED)
test_equal("float struct literal", {0, 0}, LIB818_ORIGIN)

-- struct types, laid out as C lays them out
test_equal("Vec2 layout", {8, 4, {0, 4}}, c_type_info(Vec2))
test_equal("Cam3 size", 44, sizeof(Cam3))
test_equal("Mat4 size", 64, sizeof(Mat4))
test_equal("Named size", 12, sizeof(Named))
test_equal("Poly layout", {28, 4, {0, 24}}, c_type_info(Poly))

-- functions
test_true("struct in and out", near({4, 6}, vec2_add({1, 2}, {3, 4})))
test_true("struct and float", near({2, 4, 6}, vec3_scale({1, 2, 3}, 2)))
test_true("struct to float", near(12, rect_area({0, 0, 3, 4})))
test_true("rect_grow", near({-1, -1, 5, 6}, rect_grow({0, 0, 3, 4}, 1)))
test_equal("bytes", {245, 235, 225, 40}, color_invert({10, 20, 30, 40}))
test_equal("unsigned result", #0A141E28, color_pack({10, 20, 30, 40}))
test_true("int and double", near({6, 5}, intdouble_twice({3, 2.5})))
test_true("nested structs", near({{2, 3, 4}, {0, 0, 0}, {0, 1, 0}, 46, 1},
	cam_move({{1, 1, 1}, {0, 0, 0}, {0, 1, 0}, 45, 0}, {1, 2, 3})))
test_true("array member", near(8, mat4_trace(mat4_identity_scaled(2))))
test_equal("char array from a string", 305, named_len({"abc", 5}))
test_true("struct in a struct", near({{3, 2}, {1, 2, 3, 7}},
	sprite_shift({{1, 2}, {1, 2, 3, 4}}, 2)))
test_true("struct after nine floats", near(45 + 10 + 200,
	many_then_vec2(1, 2, 3, 4, 5, 6, 7, 8, 9, {1, 2})))
test_true("array of structs", near(21, poly_sum({{{1, 2}, {3, 4}, {5, 6}}, 3})))

-- a struct that C reads through a pointer: one, a list, or an address
constant poly = {{{1, 2}, {3, 4}, {5, 6}}, 3}
test_equal("const struct *", 21, poly_sum_at(poly))
test_equal("const struct *, a list of one", 21, poly_sum_at({poly}))
atom poly_mem = allocate(sizeof(Poly), 1)
poke_c(poly_mem, Poly, poly)
test_equal("const struct *, an address", 21, poly_sum_at(poly_mem))
test_equal("const struct *, NULL", -1, poly_sum_at(0))
test_equal("const struct *, a list", {4, 6}, sum_vec2s({{1, 2}, {3, 4}}, 2))
test_equal("const struct *, a struct", {1, 2}, sum_vec2s({1, 2}, 1))
test_equal("const struct * that starts with a text", {305, 5},
	{named_len_at({"abc", 5}), named_len_at({"", 5})})
test_equal("const struct * that starts with a text, a list", {305, 5},
	{named_len_at({{"abc", 5}}), named_len_at({{"", 5}})})
test_equal("static const structs", {{1, 1}, {{3, 4}, {230, 41, 55, 255}}}, {vec2_ones, sprite_red})
test_equal("the numbers of members", {1, 2, 2}, {Sprite_pos, Sprite_color, Poly_n})
test_equal("bool", {0, 1}, {bool_not(1), bool_not(0)})
test_equal("bool result", {1, 0}, {bool_is_positive(5), bool_is_positive(-5)})
test_equal("long", -1, long_minus_one())
test_equal("const char * argument", 5, text_length("hello"))
test_equal("const char * result", "neuphoria", text_greeting(1))

-- call-back types
function add_scaled(atom a, atom b, integer i)
	return (a + b) * i
end function
test_equal("call-back type, doubles", 21, call_dd_i(DDIFunc(routine_id("add_scaled")), 3, 4, 3))

function scale_vec2(sequence v, atom s)
	return v * s
end function
test_true("call-back type, structs", near({3, 6},
	call_vec2(Vec2Func(routine_id("scale_vec2")), {1, 2}, 3)))

atom got_float = 0
procedure take_float(atom x)
	got_float = x
end procedure
call_void_float(FloatProc(routine_id("take_float")), 1.5)
test_equal("call-back type, procedure", 1.5, got_float)

function sum_color(sequence c)
	return c[1] + c[2] + c[3] + c[4]
end function
test_equal("call-back type, struct argument", 100, call_color(ColorFunc(routine_id("sum_color"))))

function positive(integer i)
	return i > 0
end function
test_equal("call-back type, bool", {1, 0}, {call_bool(BoolFunc(routine_id("positive")), 2),
	call_bool(BoolFunc(routine_id("positive")), -2)})

-- variadic functions
test_equal("variadic ints", 10, sum_ints(4, {1, 2, 3, 4}))
test_equal("variadic, none", 0, sum_ints(0))
test_equal("variadic, again with other types", 6, sum_ints(3, {1, 2, 3}))
test_equal("variadic string and int", "7-ab", format_text("%d-%s", {7, "ab"}))
test_equal("variadic double", "2.50", format_text("%.2f", {2.5}))
test_equal("variadic with types", "2.00", format_text("%.2f", {2}, {C_DOUBLE}))

-- variables
test_equal("extern variable", 42, peek_c(counter818, C_INT))

-- lib818_bind.e is what neubind makes from lib818.h now
ifdef EUI then
	sequence neu = command_line()
	neu = neu[1]
	if system_exec("zig version", 2) = 0 then
		sequence fresh = temp_file("", "t_bindgen-", "e")
		integer rc = system_exec(sprintf("\"%s\" -batch -i ../include ../bin/neubind.neu -members -lib ./lib818.dll -o \"%s\" lib818.h",
			{neu, fresh}), 2)
		test_equal("neubind runs", 0, rc)
		object made = read_file(fresh)
		object kept = read_file("lib818_bind.e")
		delete_file(fresh)
		if sequence(made) and sequence(kept) then
			test_equal("lib818_bind.e is up to date: run neubind again", remove_all('\r', kept),
				remove_all('\r', made))
		else
			test_fail("neubind made no lib818_bind.e")
		end if
	end if

	-- a header and zig's output for it, written here, so that no zig is
	-- needed: names used before they are declared, C's restrict, a pointer to
	-- a system struct, -type, the library names, and -optional, with a
	-- library that is not there
	sequence h_file = temp_file("", "t_bindgen-", "h"), zig_file = temp_file("", "t_bindgen-", "zig")
	sequence e_file = temp_file("", "t_bindgen-", "e"), ex_file = temp_file("", "t_bindgen-", "ex")
	integer wrote = write_file(h_file, "gone_sock gone_late gone_open gone_copy GONE_ONE gone_read " &
		"gone_head gone_tail gone_sum\n")
	wrote = write_file(zig_file, `
pub const gone_late = LATER;
pub const gone_sock = SOCK;
pub const SOCK = c_ulonglong;
pub const LATER = c_short;
pub const struct_sys = extern struct {
    a: c_int,
};
pub const GONE_ONE = @as(c_int, 1);
pub extern fn gone_open(s: gone_sock, x: gone_late) gone_sock;
pub extern fn gone_copy(noalias to: ?*anyopaque, noalias from: [*c]const u8) void;
pub extern fn gone_read(f: [*c]struct_sys) c_int;
pub const gone_head = extern struct {
    a: c_int,
};
pub const gone_tail = extern struct {
    a: c_int,
};
pub extern fn gone_sum(h: [*c]const gone_head, t: [*c]const gone_tail) c_int;
`)
	integer has_code = system_exec(sprintf("\"%s\" -batch -i ../include ../bin/neubind.neu -optional " &
		"-winlib gone-1.dll -maclib gone.1.dylib -unixlib gone.so.1 -lib gone.x " &
		"-type gone_sock=C_UINTPTR,C_INT -address gone_tail -from \"%s\" -o \"%s\" \"%s\"",
		{neu, zig_file, e_file, h_file}), 2)
	test_equal("neubind -optional runs", 0, has_code)
	object text = read_file(e_file)
	if sequence(text) then
		text = remove_all('\r', text)
		test_true("-winlib before -lib", match(`open_dll({"gone-1.dll", "gone.x"})`, text))
		test_true("-maclib before -lib", match(`open_dll({"gone.1.dylib", "gone.x"})`, text))
		test_true("-unixlib before -lib", match(`open_dll({"gone.so.1", "gone.x"})`, text))
		test_true("-type, and a type declared after its use",
			match(`"gone_open", {gone_sock, C_SHORT}, gone_sock)`, text))
		test_true("-type on each platform", match("ifdef WINDOWS then\n\tpublic constant gone_sock = " &
			"C_UINTPTR\nelsedef\n\tpublic constant gone_sock = C_INT\nend ifdef", text))
		test_true("restrict parameters", match(`"gone_copy", {C_POINTER, C_STRING})`, text))
		test_false("a system struct behind a pointer is left out", match("sys", text))
		test_true("-address", match(`"gone_sum", {{gone_head}, C_POINTER}`, text))
		test_false("everything is bound", match("Not bound", text))
		-- the function is named after the header, a temporary name here
		sequence has = filebase(h_file)
		for i = 1 to length(has) do
			if has[i] = '-' then
				has[i] = '_'
			end if
		end for
		wrote = write_file(ex_file, "include " & filename(e_file) & "\nabort(10 + " & has &
			"_has() + " & has & "_has(\"gone_open\") + GONE_ONE)\n")
		test_equal("a program without the library starts, and can tell", 11,
			system_exec(sprintf("\"%s\" -batch -i ../include \"%s\"", {neu, ex_file}), 2))
	else
		test_fail("neubind -optional made no file")
	end if
	delete_file(h_file)
	delete_file(zig_file)
	delete_file(e_file)
	delete_file(ex_file)
end ifdef

test_report()

-- Neuphoria's libffi FFI: structs by value, C99 bool, C_STRING, typed
-- call-backs and typed memory. The C side is source/test818.c (lib818.dll).
include std/dll.e
include std/machine.e
include std/math.e
include std/unittest.e

ifdef not BITS64 then
	-- the libffi FFI is the 64-bit back end; the 32-bit one has none of this
	test_report()
	abort(0)
end ifdef

constant lib818 = open_dll("./lib818.dll")
test_true("can open lib818.dll", lib818 != 0)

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

-- struct types, laid out as C lays them out
constant
	Vec2   = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}}),
	Vec3   = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}, {"z", C_FLOAT}}),
	Rect   = define_c_struct({C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT}),
	Color4 = define_c_struct({{"r", C_UCHAR}, {"g", C_UCHAR}, {"b", C_UCHAR}, {"a", C_UCHAR}}),
	IntDouble = define_c_struct({C_INT, C_DOUBLE}),
	Cam3   = define_c_struct({{"position", Vec3}, {"target", Vec3}, {"up", Vec3},
	                          {"fovy", C_FLOAT}, {"projection", C_INT}}),
	Mat4   = define_c_struct({{"m", C_FLOAT, 16}}),
	Named  = define_c_struct({{"name", C_CHAR, 8}, {"id", C_INT}}),
	Sprite = define_c_struct({{"pos", Vec2}, {"color", Color4}})

test_equal("sizeof Vec2", 8, sizeof(Vec2))
test_equal("sizeof Vec3", 12, sizeof(Vec3))
test_equal("sizeof Color4", 4, sizeof(Color4))
test_equal("IntDouble layout", {16, 8, {0, 8}}, c_type_info(IntDouble))
test_equal("Cam3 layout", {44, 4, {0, 12, 24, 36, 40}}, c_type_info(Cam3))
test_equal("sizeof Mat4", 64, sizeof(Mat4))
test_equal("Named layout", {12, 4, {0, 8}}, c_type_info(Named))
test_equal("Sprite layout", {12, 4, {0, 8}}, c_type_info(Sprite))
test_equal("offset by name", 36, c_struct_offset(Cam3, "fovy"))
test_equal("sizeof C_BOOL8", 1, sizeof(C_BOOL8))
test_equal("sizeof C_SIZE_T", 8, sizeof(C_SIZE_T))
ifdef WINDOWS then
	test_equal("sizeof C_LONG on Windows", 4, sizeof(C_LONG))
elsedef
	test_equal("sizeof C_LONG on Unix", 8, sizeof(C_LONG))
end ifdef

-- structs passed and returned by value
constant
	vec2_add = define_c_func(lib818, "vec2_add", {Vec2, Vec2}, Vec2),
	vec3_scale = define_c_func(lib818, "vec3_scale", {Vec3, C_FLOAT}, Vec3),
	rect_area = define_c_func(lib818, "rect_area", {Rect}, C_FLOAT),
	rect_grow = define_c_func(lib818, "rect_grow", {Rect, C_FLOAT}, Rect),
	color_invert = define_c_func(lib818, "color_invert", {Color4}, Color4),
	color_pack = define_c_func(lib818, "color_pack", {Color4}, C_UINT),
	intdouble_twice = define_c_func(lib818, "intdouble_twice", {IntDouble}, IntDouble),
	cam_move = define_c_func(lib818, "cam_move", {Cam3, Vec3}, Cam3),
	mat4_identity_scaled = define_c_func(lib818, "mat4_identity_scaled", {C_FLOAT}, Mat4),
	mat4_trace = define_c_func(lib818, "mat4_trace", {Mat4}, C_FLOAT),
	named_len = define_c_func(lib818, "named_len", {Named}, C_INT),
	sprite_shift = define_c_func(lib818, "sprite_shift", {Sprite, C_FLOAT}, Sprite),
	many_then_vec2 = define_c_func(lib818, "many_then_vec2",
		{C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, Vec2},
		C_FLOAT)

test_true("Vec2 in and out", near({4, 6}, c_func(vec2_add, {{1, 2}, {3, 4}})))
test_true("Vec3 in and out", near({2, 4, 6}, c_func(vec3_scale, {{1, 2, 3}, 2})))
test_true("Rect in", near(12, c_func(rect_area, {{0, 0, 3, 4}})))
test_true("Rect in and out", near({-1, -1, 5, 6}, c_func(rect_grow, {{0, 0, 3, 4}, 1})))
test_equal("Color in and out", {245, 235, 225, 40}, c_func(color_invert, {{10, 20, 30, 40}}))
test_equal("Color in", #0A141E28, c_func(color_pack, {{10, 20, 30, 40}}))
test_true("int and double struct", near({6, 5}, c_func(intdouble_twice, {{3, 2.5}})))
test_true("44-byte struct in and out",
	near({{2, 3, 4}, {0, 0, 0}, {0, 1, 0}, 46, 2},
		c_func(cam_move, {{{1, 1, 1}, {0, 0, 0}, {0, 1, 0}, 45, 1}, {1, 2, 3}})))
constant m = c_func(mat4_identity_scaled, {2})
test_equal("array member out", 16, length(m[1]))
test_true("array member in and out", near(8, c_func(mat4_trace, {m})))
test_equal("char array member from a string", 4 * 100 + 7, c_func(named_len, {{"abcd", 7}}))
test_true("nested struct in and out",
	near({{3, 2}, {1, 2, 3, 7}}, c_func(sprite_shift, {{{1, 2}, {1, 2, 3, 4}}, 2})))
test_true("struct after nine floats",
	near(45 + 10 * 1 + 100 * 2,
		c_func(many_then_vec2, {1, 2, 3, 4, 5, 6, 7, 8, 9, {1, 2}})))

-- C99 bool, long, strings
constant
	bool_not = define_c_func(lib818, "bool_not", {C_BOOL8}, C_BOOL8),
	bool_is_positive = define_c_func(lib818, "bool_is_positive", {C_INT}, C_BOOL8),
	long_minus_one = define_c_func(lib818, "long_minus_one", {}, C_LONG),
	text_length = define_c_func(lib818, "text_length", {C_STRING}, C_INT),
	text_greeting = define_c_func(lib818, "text_greeting", {C_INT}, C_STRING)

test_equal("bool true -> false", 0, c_func(bool_not, {1}))
test_equal("bool false -> true", 1, c_func(bool_not, {0}))
test_equal("bool result", {1, 0}, {c_func(bool_is_positive, {5}), c_func(bool_is_positive, {-5})})
test_equal("long -1", -1, c_func(long_minus_one, {}))
test_equal("C_STRING from a sequence", 9, c_func(text_length, {"neuphoria"}))
test_equal("C_STRING NULL", -1, c_func(text_length, {0}))
atom s = allocate_string("abc")
test_equal("C_STRING from an address", 3, c_func(text_length, {s}))
free(s)
test_equal("C_STRING result", "hello", c_func(text_greeting, {0}))
test_equal("C_STRING NULL result", 0, c_func(text_greeting, {2}))

-- typed call-backs
function add_dd_i(atom a, atom b, atom i)
	return a + b + i
end function

function scale_vec2(sequence v, atom s)
	return {v[1] * s, v[2] * s}
end function

atom got_float = 0
procedure take_float(atom x)
	got_float = x
end procedure

function twelve(integer a, integer b, integer c, integer d, integer e, integer f,
                integer g, integer h, integer i, integer j, integer k, integer l)
	return a + b * 2 + c * 3 + d * 4 + e * 5 + f * 6 + g * 7 + h * 8 + i * 9 + j * 10 + k * 11 + l * 12
end function

function color_sum(sequence c)
	return c[1] + c[2] + c[3] + c[4]
end function

function positive(integer i)
	return i > 0
end function

constant
	cb_dd_i = call_back(routine_id("add_dd_i"), {C_DOUBLE, C_DOUBLE, C_INT}, C_DOUBLE),
	cb_vec2 = call_back(routine_id("scale_vec2"), {Vec2, C_FLOAT}, Vec2),
	cb_float = call_back(routine_id("take_float"), {C_FLOAT}, 0),
	cb_twelve = call_back(routine_id("twelve"), repeat(C_INT, 12), C_LONGLONG),
	cb_color = call_back(routine_id("color_sum"), {Color4}, C_INT),
	cb_bool = call_back(routine_id("positive"), {C_INT}, C_BOOL8),
	call_dd_i = define_c_func(lib818, "call_dd_i", {C_POINTER, C_DOUBLE, C_DOUBLE, C_INT}, C_DOUBLE),
	call_vec2 = define_c_func(lib818, "call_vec2", {C_POINTER, Vec2, C_FLOAT}, Vec2),
	call_void_float = define_c_proc(lib818, "call_void_float", {C_POINTER, C_FLOAT}),
	call_twelve = define_c_func(lib818, "call_twelve", {C_POINTER}, C_LONGLONG),
	call_color = define_c_func(lib818, "call_color", {C_POINTER}, C_INT),
	call_bool = define_c_func(lib818, "call_bool", {C_POINTER, C_INT}, C_BOOL8)

test_true("call-back with doubles", near(7.75, c_func(call_dd_i, {cb_dd_i, 1.25, 2.5, 4})))
test_true("call-back with a struct in and out", near({3, 6}, c_func(call_vec2, {cb_vec2, {1, 2}, 3})))
c_proc(call_void_float, {cb_float, 2.5})
test_true("void call-back to a procedure, with a float", near(2.5, got_float))
test_equal("call-back with twelve arguments", 650, c_func(call_twelve, {cb_twelve}))
test_equal("call-back with a small struct", 100, c_func(call_color, {cb_color}))
test_equal("call-back returning bool", {1, 0}, {c_func(call_bool, {cb_bool, 3}), c_func(call_bool, {cb_bool, -3})})
test_equal("same routine and types, same address", cb_dd_i,
	call_back(routine_id("add_dd_i"), {C_DOUBLE, C_DOUBLE, C_INT}, C_DOUBLE))

-- typed memory
atom mem = allocate(sizeof(Cam3))
poke_c(mem, Cam3, {{1, 2, 3}, {4, 5, 6}, {0, 1, 0}, 45, 0})
test_true("peek_c a struct", near({{1, 2, 3}, {4, 5, 6}, {0, 1, 0}, 45, 0}, peek_c(mem, Cam3)))
test_true("c_struct_get by name", near({4, 5, 6}, c_struct_get(mem, Cam3, "target")))
c_struct_set(mem, Cam3, "fovy", 60)
test_true("c_struct_set by name", near(60, c_struct_get(mem, Cam3, 4)))
poke_c(mem, C_DOUBLE, 1.5)
test_equal("peek_c a double", 1.5, peek_c(mem, C_DOUBLE))
poke_c(mem, C_SHORT, -2)
test_equal("peek_c a short", -2, peek_c(mem, C_SHORT))
free(mem)

atom nmem = allocate(sizeof(Named))
poke_c(nmem, Named, {"hi", 3})
test_equal("array member by c_struct_get", {'h', 'i', 0, 0, 0, 0, 0, 0}, c_struct_get(nmem, Named, "name"))
free(nmem)

-- Many struct types, as a binding like raylib's defines: types made before
-- the table of them grew must still work, nested and passed by value. (The
-- table used to move as it grew, and libffi read freed memory.)
sequence many = {}
for i = 1 to 100 do
	many &= define_c_struct({C_INT, C_DOUBLE, Vec2})
end for
constant Sprite2 = define_c_struct({{"pos", Vec2}, {"color", Color4}})
constant sprite_shift2 = define_c_func(lib818, "sprite_shift", {Sprite2, C_FLOAT}, Sprite2)
test_true("a struct type made before many others, nested and by value",
	near({{3, 2}, {1, 2, 3, 7}}, c_func(sprite_shift2, {{{1, 2}, {1, 2, 3, 4}}, 2})))
test_true("and one made before them, called again",
	near({4, 6}, c_func(vec2_add, {{1, 2}, {3, 4}})))
test_equal("the last of many", {24, 8, {0, 8, 16}}, c_type_info(many[$]))

-- lists: {type} as an argument, {type, count} in memory
constant
	sum_doubles = define_c_func(lib818, "+sum_doubles", {{C_DOUBLE}, C_INT}, C_DOUBLE),
	sum_floats = define_c_func(lib818, "+sum_floats", {{C_FLOAT}, C_INT}, C_DOUBLE),
	sum_vec2s = define_c_func(lib818, "+sum_vec2s", {{Vec2}, C_INT}, Vec2),
	total_length = define_c_func(lib818, "+total_length", {{C_STRING}, C_INT}, C_INT),
	is_null = define_c_func(lib818, "+is_null", {{C_DOUBLE}}, C_INT),
	double_in_place = define_c_func(lib818, "+double_in_place", {{C_DOUBLE}, C_INT}, C_DOUBLE),
	sum_after = define_c_func(lib818, "+sum_after", {{C_DOUBLE}, C_INT, C_POINTER}, C_DOUBLE),
	int_types = {C_CHAR, C_SHORT, C_INT, C_LONG, C_LONGLONG}

-- a list of n numbers: integers, fractions, or both; the second is stored
-- compactly when it is long enough
function numbers(integer n, integer kind)
	sequence s = repeat(0, n)
	for i = 1 to n do
		s[i] = remainder(i, 50) - 20
	end for
	if kind = 2 then
		s = s * 1.5 + 0.25
	elsif kind = 3 and n then
		s[$] = 0.5
	end if
	return s
end function

function total(sequence s, integer whole = 0)
	atom t = 0
	for i = 1 to length(s) do
		if whole then
			t += trunc(s[i])
		else
			t += s[i]
		end if
	end for
	return t
end function

constant big = allocate(8 * 1000)
sequence lengths = {0, 1, 15, 16, 17, 1000}
for i = 1 to length(lengths) do
	integer n = lengths[i]
	for kind = 1 to 3 do
		sequence list = numbers(n, kind)
		sequence what = sprintf("%d numbers of kind %d: ", {n, kind})
		test_equal(what & "double", total(list), c_func(sum_doubles, {numbers(n, kind), n}))
		test_equal(what & "float", total(list), c_func(sum_floats, {numbers(n, kind), n}))
		for t = 1 to length(int_types) do
			integer sum_list = define_c_func(lib818, "+sum_list", {{int_types[t]}, C_INT, C_INT}, C_LONGLONG)
			test_equal(what & sprintf("integer type %d", t), total(list, 1),
				c_func(sum_list, {numbers(n, kind), sizeof(int_types[t]), n}))
			poke_c(big, {int_types[t]}, numbers(n, kind))
			sequence r = peek_c(big, {int_types[t], n})
			test_equal(what & "to and from memory", {n, total(list, 1)}, {length(r), total(r)})
		end for
		poke_c(big, {C_DOUBLE}, numbers(n, kind))
		test_equal(what & "to and from memory as doubles", list, peek_c(big, {C_DOUBLE, n}))
		test_equal(what & "by address", total(list), c_func(sum_doubles, {big, n}))
		poke_c(big, {C_FLOAT, n}, numbers(n, kind))
		test_equal(what & "to and from memory as floats", list, peek_c(big, {C_FLOAT, n}))
	end for
end for

test_equal("a list of structs", {9, 12}, c_func(sum_vec2s, {{{1, 2}, {3, 4}, {5, 6}}, 3}))
poke_c(big, {Vec2, 2}, {{1, 2}, {3, 4}})
test_equal("structs in memory", {{1, 2}, {3, 4}}, peek_c(big, {Vec2, 2}))
test_equal("a list of texts", 8, c_func(total_length, {{"one", "", "three"}, 3}))
test_equal("a text as a list of characters", 'a' + 'b' + 'c',
	c_func(define_c_func(lib818, "+sum_list", {{C_CHAR}, C_INT, C_INT}, C_LONGLONG), {"abc", 1, 3}))
test_equal("NULL for a list", {1, 0, 0},
	{c_func(is_null, {0}), c_func(is_null, {{}}), c_func(is_null, {{1}})})
poke_c(big, {C_FLOAT}, {1, 2})
test_equal("a list from memory in an expression", {{1.5}, {3, 5}},
	{peek_c(big, {C_DOUBLE, 0}) & 1.5, peek_c(big, {C_FLOAT, 2}) * 2 + 1})

-- all 64 bits set is more than a double can hold: it is read as 2^64, and must
-- go back to C as it was
constant
	all_bits = define_c_func(lib818, "+all_bits", {C_UINT64}, C_INT),
	same_bits = define_c_func(lib818, "+same_bits", {C_UINT64}, C_UINT64),
	Mask = define_c_struct({C_UINT64})
atom most = c_func(same_bits, {-1})
test_equal("the largest uint64", power(2, 64), most)
test_equal("the largest uint64 back to C", 1, c_func(all_bits, {most}))
test_equal("2^63 to C", power(2, 63), c_func(same_bits, {power(2, 63)}))
poke_c(big, Mask, {most})
test_equal("the largest uint64 in a struct", repeat(255, 8), peek({big, 8}))
poke_c(big, {C_UINT64}, {most, 1.5})
test_equal("the largest uint64 in a list", repeat(255, 8), peek({big, 8}))

-- C changes its copy, not the sequence
sequence before = numbers(100, 2), same = before
test_equal("C may change the array", before[$] * 2, c_func(double_in_place, {before, 100}))
test_equal("the sequence stays as it was", numbers(100, 2), before)
test_equal("and another name for it too", numbers(100, 2), same)

-- a call-back that takes the list apart while C has it
atom read_back = 0
procedure read_all()
	for i = 1 to length(before) do
		read_back += before[i]
		before[i] = -1
	end for
end procedure
test_equal("a call-back changes the sequence during the call", total(same),
	c_func(sum_after, {before, 100, call_back(routine_id("read_all"), {}, 0)}))
test_equal("the call-back read it", {total(same), repeat(-1, 100)}, {read_back, before})

test_report()

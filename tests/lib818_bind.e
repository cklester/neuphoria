-- Bindings for lib818.h, made by bin/neubind.neu. Do not edit: run neubind
-- again instead.

public include std/dll.e
include std/error.e

constant lib_ = open_dll({"./lib818.dll"})
if lib_ = 0 then
	error:crash("cannot open the library for lib818.h")
end if

public constant
	SHAPE_NONE = 0,
	SHAPE_CIRCLE = 10,
	SHAPE_SQUARE = 11,
	SHAPE_LAST = 16,
	vec2_ones = {1, 1},
	sprite_red = {{3, 4}, {230, 41, 55, 255}},
	LIB818_VERSION = 3,
	LIB818_SCALE = 2.5,
	LIB818_NAME = "lib818",
	LIB818_FLAG_A = #01,
	LIB818_FLAG_B = 16,
	LIB818_MASK = 273,
	LIB818_KEY = 115,
	LIB818_BACKSPACE = 8,
	LIB818_CTRL_KEY = 536871027,
	LIB818_CTRL_ALT_KEY = 1610612851,
	LIB818_BLENDED = 23,
	LIB818_RED = {230, 41, 55, 255},
	LIB818_ORIGIN = {0, 0}

-- struct types; their values are sequences of their members
public constant
	Vec2 = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}}),
	Vec3 = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}, {"z", C_FLOAT}}),
	Rect = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}, {"w", C_FLOAT}, {"h", C_FLOAT}}),
	Color4 = define_c_struct({{"r", C_UCHAR}, {"g", C_UCHAR}, {"b", C_UCHAR}, {"a", C_UCHAR}}),
	IntDouble = define_c_struct({{"i", C_INT}, {"d", C_DOUBLE}}),
	Cam3 = define_c_struct({{"position", Vec3}, {"target", Vec3}, {"up", Vec3}, {"fovy", C_FLOAT}, {"projection", C_INT}}),
	Mat4 = define_c_struct({{"m", C_FLOAT, 16}}),
	Named = define_c_struct({{"name", C_UCHAR, 8}, {"id", C_INT}}),
	Sprite = define_c_struct({{"pos", Vec2}, {"color", Color4}}),
	Poly = define_c_struct({{"pts", Vec2, 3}, {"n", C_INT}})

-- the number of each struct's members, to get or set one in a sequence
public constant
	Vec2_x = 1,
	Vec2_y = 2,
	Vec3_x = 1,
	Vec3_y = 2,
	Vec3_z = 3,
	Rect_x = 1,
	Rect_y = 2,
	Rect_w = 3,
	Rect_h = 4,
	Color4_r = 1,
	Color4_g = 2,
	Color4_b = 3,
	Color4_a = 4,
	IntDouble_i = 1,
	IntDouble_d = 2,
	Cam3_position = 1,
	Cam3_target = 2,
	Cam3_up = 3,
	Cam3_fovy = 4,
	Cam3_projection = 5,
	Mat4_m = 1,
	Named_name = 1,
	Named_id = 2,
	Sprite_pos = 1,
	Sprite_color = 2,
	Poly_pts = 1,
	Poly_n = 2

-- a DDIFunc call-back that calls the routine rid
public function DDIFunc(integer rid)
	return call_back(rid, {C_DOUBLE, C_DOUBLE, C_INT}, C_DOUBLE)
end function

-- a Vec2Func call-back that calls the routine rid
public function Vec2Func(integer rid)
	return call_back(rid, {Vec2, C_FLOAT}, Vec2)
end function

-- a FloatProc call-back that calls the routine rid
public function FloatProc(integer rid)
	return call_back(rid, {C_FLOAT}, 0)
end function

-- a ColorFunc call-back that calls the routine rid
public function ColorFunc(integer rid)
	return call_back(rid, {Color4}, C_INT)
end function

-- a BoolFunc call-back that calls the routine rid
public function BoolFunc(integer rid)
	return call_back(rid, {C_INT}, C_BOOL8)
end function

-- For a struct that C reads through a pointer: x is a struct, a list of them, or
-- an address. Going into the first element depth times ends at a number for a
-- struct, and one level above it for a list.
function structs_(object x, integer depth)
	if atom(x) or length(x) = 0 then
		return x
	end if
	object first = x
	for i = 1 to depth do
		if atom(first) or length(first) = 0 then
			return {x}
		end if
		first = first[1]
	end for
	if atom(first) then
		return {x}
	end if
	return x
end function

-- A variadic function is defined again for each list of argument types.
sequence variadic_keys_ = {}, variadic_ids_ = {}
function variadic_(sequence name, sequence fixed, atom result, sequence args,
		sequence types)
	sequence key
	integer k
	if length(types) = 0 then
		for i = 1 to length(args) do
			if integer(args[i]) then
				if args[i] >= -#80000000 and args[i] <= #7FFFFFFF then
					types &= C_INT
				else
					types &= C_LONGLONG
				end if
			elsif atom(args[i]) then
				types &= C_DOUBLE
			else
				types &= C_STRING
			end if
		end for
	end if
	key = {name, types, result}
	k = find(key, variadic_keys_)
	if k = 0 then
		variadic_keys_ = append(variadic_keys_, key)
		if result = 0 then
			variadic_ids_ &= define_c_proc(lib_, name, fixed & C_VARARGS & types)
		else
			variadic_ids_ &= define_c_func(lib_, name, fixed & C_VARARGS & types, result)
		end if
		k = length(variadic_ids_)
	end if
	return variadic_ids_[k]
end function

constant vec2_add_ = define_c_func(lib_, "vec2_add", {Vec2, Vec2}, Vec2)
public function vec2_add(sequence a, sequence b)
	return c_func(vec2_add_, {a, b})
end function

constant vec3_scale_ = define_c_func(lib_, "vec3_scale", {Vec3, C_FLOAT}, Vec3)
public function vec3_scale(sequence v, atom s)
	return c_func(vec3_scale_, {v, s})
end function

constant rect_area_ = define_c_func(lib_, "rect_area", {Rect}, C_FLOAT)
public function rect_area(sequence r)
	return c_func(rect_area_, {r})
end function

constant rect_grow_ = define_c_func(lib_, "rect_grow", {Rect, C_FLOAT}, Rect)
public function rect_grow(sequence r, atom by_)
	return c_func(rect_grow_, {r, by_})
end function

constant color_invert_ = define_c_func(lib_, "color_invert", {Color4}, Color4)
public function color_invert(sequence c)
	return c_func(color_invert_, {c})
end function

constant color_pack_ = define_c_func(lib_, "color_pack", {Color4}, C_UINT)
public function color_pack(sequence c)
	return c_func(color_pack_, {c})
end function

constant intdouble_twice_ = define_c_func(lib_, "intdouble_twice", {IntDouble}, IntDouble)
public function intdouble_twice(sequence v)
	return c_func(intdouble_twice_, {v})
end function

constant cam_move_ = define_c_func(lib_, "cam_move", {Cam3, Vec3}, Cam3)
public function cam_move(sequence c, sequence by_)
	return c_func(cam_move_, {c, by_})
end function

constant mat4_identity_scaled_ = define_c_func(lib_, "mat4_identity_scaled", {C_FLOAT}, Mat4)
public function mat4_identity_scaled(atom s)
	return c_func(mat4_identity_scaled_, {s})
end function

constant mat4_trace_ = define_c_func(lib_, "mat4_trace", {Mat4}, C_FLOAT)
public function mat4_trace(sequence m)
	return c_func(mat4_trace_, {m})
end function

constant named_len_ = define_c_func(lib_, "named_len", {Named}, C_INT)
public function named_len(sequence n)
	return c_func(named_len_, {n})
end function

constant sprite_shift_ = define_c_func(lib_, "sprite_shift", {Sprite, C_FLOAT}, Sprite)
public function sprite_shift(sequence s, atom dx)
	return c_func(sprite_shift_, {s, dx})
end function

constant many_then_vec2_ = define_c_func(lib_, "many_then_vec2", {C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, Vec2}, C_FLOAT)
public function many_then_vec2(atom a, atom b, atom c, atom d, atom e, atom f, atom g, atom h, atom i, sequence v)
	return c_func(many_then_vec2_, {a, b, c, d, e, f, g, h, i, v})
end function

constant poly_sum_ = define_c_func(lib_, "poly_sum", {Poly}, C_FLOAT)
public function poly_sum(sequence p)
	return c_func(poly_sum_, {p})
end function

constant poly_sum_at_ = define_c_func(lib_, "poly_sum_at", {{Poly}}, C_FLOAT)
public function poly_sum_at(object p)
	return c_func(poly_sum_at_, {structs_(p, 3)})
end function

constant sum_vec2s_ = define_c_func(lib_, "sum_vec2s", {{Vec2}, C_INT}, Vec2)
public function sum_vec2s(object p, atom n)
	return c_func(sum_vec2s_, {structs_(p, 1), n})
end function

constant named_len_at_ = define_c_func(lib_, "named_len_at", {{Named}}, C_INT)
public function named_len_at(object p)
	return c_func(named_len_at_, {structs_(p, 2)})
end function

constant bool_not_ = define_c_func(lib_, "bool_not", {C_BOOL8}, C_BOOL8)
public function bool_not(atom b)
	return c_func(bool_not_, {b})
end function

constant bool_is_positive_ = define_c_func(lib_, "bool_is_positive", {C_INT}, C_BOOL8)
public function bool_is_positive(atom i)
	return c_func(bool_is_positive_, {i})
end function

constant long_minus_one_ = define_c_func(lib_, "long_minus_one", {}, C_LONG)
public function long_minus_one()
	return c_func(long_minus_one_, {})
end function

constant text_length_ = define_c_func(lib_, "text_length", {C_STRING}, C_INT)
public function text_length(object s)
	return c_func(text_length_, {s})
end function

constant text_greeting_ = define_c_func(lib_, "text_greeting", {C_INT}, C_STRING)
public function text_greeting(atom which)
	return c_func(text_greeting_, {which})
end function

constant call_dd_i_ = define_c_func(lib_, "call_dd_i", {C_POINTER, C_DOUBLE, C_DOUBLE, C_INT}, C_DOUBLE)
public function call_dd_i(atom f, atom a, atom b, atom i)
	return c_func(call_dd_i_, {f, a, b, i})
end function

constant call_vec2_ = define_c_func(lib_, "call_vec2", {C_POINTER, Vec2, C_FLOAT}, Vec2)
public function call_vec2(atom f, sequence v, atom s)
	return c_func(call_vec2_, {f, v, s})
end function

constant call_void_float_ = define_c_proc(lib_, "call_void_float", {C_POINTER, C_FLOAT})
public procedure call_void_float(atom f, atom x)
	c_proc(call_void_float_, {f, x})
end procedure

constant call_color_ = define_c_func(lib_, "call_color", {C_POINTER}, C_INT)
public function call_color(atom f)
	return c_func(call_color_, {f})
end function

constant call_bool_ = define_c_func(lib_, "call_bool", {C_POINTER, C_INT}, C_BOOL8)
public function call_bool(atom f, atom i)
	return c_func(call_bool_, {f, i})
end function

public function sum_ints(atom n, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("sum_ints", {C_INT}, C_INT, varargs, vartypes), {n} & varargs)
end function

public function format_text(object fmt, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("format_text", {C_STRING}, C_STRING, varargs, vartypes), {fmt} & varargs)
end function

-- the addresses of the library's variables: read them with peek_c()
public constant
	counter818 = define_c_var(lib_, "counter818")

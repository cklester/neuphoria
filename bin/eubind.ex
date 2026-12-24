-- eubind: make a Neuphoria binding for a C library from its header.
--
--   neu bin/eubind.ex [options] header.h
--
-- The header is read by "zig translate-c", which runs the C preprocessor
-- and works out every type; eubind turns zig's declarations into a .e file:
--
-- * #define constants and enum values become public constants, struct
--   literal macros (raylib's RED) included: {230, 41, 55, 255}.
-- * structs become define_c_struct() types, under their typedef names.
-- * functions become public functions and procedures that call
--   c_func()/c_proc(). Structs are passed and returned as sequences; a
--   "const char *" argument takes a sequence (or an address).
-- * a typedef of a function pointer becomes a function that takes a
--   routine id and returns a call-back address of that type.
-- * a variadic function takes its variable arguments as a sequence; each
--   integer goes as an int, any other atom as a double, a sequence as a
--   string, unless you pass their types too.
-- * an extern variable becomes a constant holding its address.
--
-- Only names that appear in the header itself are bound, not the ones
-- from the system headers it includes.
--
-- Options:
--   -o FILE      the .e file to write (default: the header's name, .e)
--   -lib NAME    the library to open. A plain name, like raylib, opens
--                raylib.dll, libraylib.dylib or libraylib.so; a name with
--                a dot or a slash is opened as it is. Give -lib more than
--                once for other names to try.
--   -winlib NAME, -maclib NAME, -unixlib NAME
--                a name to open on Windows only, on macOS only, or on the
--                other Unixes only, exactly as it is, before any -lib name.
--                For libraries whose names do not follow one pattern:
--                -winlib libcurl-x64.dll -unixlib libcurl.so.4
--   -optional    do not stop the program when the library is missing. The
--                file gets a function, HEADER_has(name), that tells whether
--                the library was opened, or has the function called name:
--                curl.h gives curl_has("curl_ws_recv"). Calling a function
--                that is not there is still a fatal error.
--   -ns NAME     start the file with "namespace NAME"
--   -prefix P    bind only names that start with P (more than once: any)
--   -skip NAME   do not bind NAME (more than once for more). NULL, TRUE,
--                FALSE and PI are left out anyway: Euphoria has them.
--   -use FILE    a binding made before, for a header that this one builds on.
--                Its names are not bound again; the new file includes it.
--                For a FILE in a folder called include, that is by its path
--                from there: -use include/raylib/raylib.e
--   -type NAME=WINDOWS,UNIX
--                use these Euphoria type codes for the C type NAME, which
--                is not the same type on every platform. zig works types out
--                for one platform only:
--                -type curl_socket_t=C_UINTPTR,C_INT
--   -I DIR, -D NAME[=VALUE], -target TRIPLE
--                passed to zig translate-c
--   -zig PATH    the zig to run (default: zig)
--   -from FILE   read zig translate-c's output from FILE; do not run zig
--   -all         bind every name, the system headers' too

include std/io.e
include std/filesys.e
include std/text.e
include std/sequence.e
include std/search.e
include std/map.e
include std/get.e
include std/math.e
include std/convert.e
include std/unicode.e

constant EU_RESERVED = {
	"if", "end", "then", "procedure", "else", "for", "return", "do", "elsif",
	"while", "type", "constant", "to", "and", "or", "exit", "function",
	"global", "by", "not", "include", "with", "without", "xor", "continue",
	"ifdef", "elsedef", "elsifdef", "label", "loop", "until", "entry",
	"break", "retry", "enum", "export", "switch", "case", "override", "goto",
	"public", "fallthru", "as", "namespace", "routine",
	"length", "puts", "integer", "sequence", "position", "object", "append",
	"prepend", "print", "printf", "clear_screen", "floor", "getc", "gets",
	"get_key", "rand", "repeat", "atom", "compare", "find", "match", "time",
	"command_line", "open", "close", "trace", "getenv", "sqrt", "sin", "cos",
	"tan", "log", "system", "date", "remainder", "power", "machine_func",
	"machine_proc", "abort", "peek", "poke", "call", "sprintf", "arctan",
	"and_bits", "or_bits", "xor_bits", "not_bits", "mem_copy", "mem_set",
	"c_proc", "c_func", "routine_id", "call_proc", "call_func", "poke4",
	"peek4s", "peek4u", "profile", "equal", "system_exec", "platform",
	"task_create", "task_schedule", "task_yield", "task_self",
	"task_suspend", "task_list", "task_status", "task_clock_stop",
	"task_clock_start", "find_from", "match_from", "poke2", "peek2s",
	"peek2u", "peeks", "peek_string", "option_switches", "warning", "splice",
	"insert", "include_paths", "hash", "head", "tail", "remove", "replace",
	"delete_routine", "delete", "poke8", "peek8s", "peek8u", "poke_pointer",
	"peek_pointer", "sizeof", "deprecate", "poke_long", "peek_longs",
	"peek_longu"
}

-- names the C headers define that Euphoria code gets from elsewhere: std/dll.e
-- has NULL, std/types.e TRUE and FALSE, std/math.e PI
sequence skip_names = {"NULL", "true", "false", "bool", "TRUE", "FALSE", "PI"}

constant PRIMITIVES = {
	{"c_int", "C_INT"}, {"c_uint", "C_UINT"}, {"c_short", "C_SHORT"},
	{"c_ushort", "C_USHORT"}, {"c_long", "C_LONG"}, {"c_ulong", "C_ULONG"},
	{"c_longlong", "C_LONGLONG"}, {"c_ulonglong", "C_ULONGLONG"},
	{"c_char", "C_CHAR"}, {"i8", "C_CHAR"}, {"u8", "C_UCHAR"},
	{"i16", "C_SHORT"}, {"u16", "C_USHORT"}, {"i32", "C_INT"},
	{"u32", "C_UINT"}, {"i64", "C_INT64"}, {"u64", "C_UINT64"},
	{"isize", "C_SSIZE_T"}, {"usize", "C_SIZE_T"}, {"f32", "C_FLOAT"},
	{"f64", "C_DOUBLE"}, {"bool", "C_BOOL8"}
}
sequence prim_names = {}, prim_codes = {}
for i = 1 to length(PRIMITIVES) do
	prim_names = append(prim_names, PRIMITIVES[i][1])
	prim_codes = append(prim_codes, PRIMITIVES[i][2])
end for

-- what a type is used for: it changes how char pointers are passed
enum ARG, RESULT, FIELD, CB_ARG, CB_RESULT

-- options
sequence header = "", out_file = "", libs = {}, win_libs = {}, mac_libs = {},
	unix_libs = {}, ns = "", prefixes = {},
	zig_args = {}, zig = "zig", from_file = ""
integer bind_all = 0, optional = 0

-- other bindings: the files to include, and the names they have
sequence uses = {}
map used_names = map:new()
constant PUBLIC = {"public constant ", "public function ", "public procedure "}

-- what zig declared, in its order
map records = map:new()      -- zig name -> {kind, fields {{name, type}}}
sequence record_order = {}
map aliases = map:new()      -- name -> zig type text (types and records)
sequence alias_order = {}
map type_codes = map:new()   -- name -> {on Windows, elsewhere}, from -type
map consts = map:new()       -- name -> zig expression text
sequence const_order = {}
sequence fns = {}            -- {name, params {{name, type}}, variadic, result}
sequence vars = {}           -- {name, type}
map header_names = map:new() -- identifiers in the header's own text

procedure fail(sequence msg)
	puts(2, "eubind: " & msg & "\n")
	abort(1)
end procedure

-- the public names of another binding, which eubind wrote too
procedure use_binding(sequence file)
	object lines = read_lines(file)
	if atom(lines) then
		fail("cannot read " & file)
	end if
	integer in_constants = 0
	for i = 1 to length(lines) do
		sequence ln = lines[i]
		if equal(ln, "public constant") then
			in_constants = 1
			continue
		end if
		integer start = 0
		if in_constants and begins("\t", ln) then
			start = 2
		else
			in_constants = 0
			for j = 1 to length(PUBLIC) do
				if begins(PUBLIC[j], ln) then
					start = length(PUBLIC[j]) + 1
				end if
			end for
		end if
		integer e = start
		while start and e <= length(ln) and is_ident_char(ln[e]) do
			e += 1
		end while
		if e > start then
			map:put(used_names, ln[start .. e - 1], 1)
		end if
	end for
	file = match_replace("\\", file, "/")
	integer k = match("/include/", "/" & file)
	if k then
		file = file[k + 8 .. $]
	end if
	uses = append(uses, file)
end procedure

procedure usage()
	puts(2, "usage: neu eubind.ex [-o out.e] [-lib name] [-ns name] [-prefix p] [-skip name]\n" &
		"       [-winlib name] [-maclib name] [-unixlib name] [-optional]\n" &
		"       [-type name=windows,unix] [-use binding.e]\n" &
		"       [-I dir] [-D name] [-target triple] [-zig path] [-from file] [-all]\n" &
		"       header.h\n")
	abort(1)
end procedure

procedure parse_args()
	sequence cmd = command_line()
	integer i = 3
	while i <= length(cmd) do
		sequence a = cmd[i]
		if find(a, {"-o", "-lib", "-ns", "-prefix", "-skip", "-I", "-D", "-target",
				"-zig", "-from", "-winlib", "-maclib", "-unixlib", "-type", "-use"}) then
			if i = length(cmd) then
				usage()
			end if
			i += 1
			sequence v = cmd[i]
			switch a do
				case "-o" then out_file = v
				case "-lib" then libs = append(libs, v)
				case "-winlib" then win_libs = append(win_libs, v)
				case "-maclib" then mac_libs = append(mac_libs, v)
				case "-unixlib" then unix_libs = append(unix_libs, v)
				case "-type" then
					integer eq = find('=', v), comma = find(',', v)
					if eq < 2 or comma < eq + 2 or comma = length(v) then
						usage()
					end if
					map:put(type_codes, v[1 .. eq - 1],
						{v[eq + 1 .. comma - 1], v[comma + 1 .. $]})
				case "-ns" then ns = v
				case "-prefix" then prefixes = append(prefixes, v)
				case "-skip" then skip_names = append(skip_names, v)
				case "-I" then zig_args = append(zig_args, "-I" & v)
				case "-D" then zig_args = append(zig_args, "-D" & v)
				case "-target" then zig_args &= {"-target", v}
				case "-zig" then zig = v
				case "-from" then from_file = v
				case "-use" then use_binding(v)
			end switch
		elsif equal(a, "-all") then
			bind_all = 1
		elsif equal(a, "-optional") then
			optional = 1
		elsif length(a) and a[1] = '-' then
			usage()
		elsif length(header) = 0 then
			header = a
		else
			usage()
		end if
		i += 1
	end while
	if length(header) = 0 then
		usage()
	end if
	if length(out_file) = 0 then
		out_file = filebase(header) & ".e"
	end if
	if length(libs) = 0 and length(win_libs & mac_libs & unix_libs) = 0 then
		libs = {filebase(header)}
	end if
end procedure

function is_ident_start(integer c)
	return (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or c = '_'
end function

function is_ident_char(integer c)
	return is_ident_start(c) or (c >= '0' and c <= '9')
end function

-- The identifiers in a header, leaving out comments and strings, and in the
-- headers it includes with quotes (#include "x.h"), which are the library's
-- own. Those with <x.h> are the system's.
sequence headers_read = {}
procedure read_header_names(sequence file)
	if find(file, headers_read) then
		return
	end if
	headers_read = append(headers_read, file)
	object text = read_file(file)
	if atom(text) then
		fail("cannot read " & file)
	end if
	sequence dir = dirname(file)
	if length(dir) then
		dir &= SLASH
	end if
	sequence src_lines = split(text, '\n')
	for j = 1 to length(src_lines) do
		-- "#include", "# include" and "#\tinclude" all count
		sequence ln = trim(src_lines[j])
		if begins("#", ln) then
			ln = trim(ln[2 .. $])
			if begins("include", ln) then
				ln = trim(ln[8 .. $])
				if begins("\"", ln) and find('"', ln, 2) then
					sequence inc = dir & ln[2 .. find('"', ln, 2) - 1]
					if file_exists(inc) then
						read_header_names(inc)
					end if
				end if
			end if
		end if
	end for
	integer i = 1, n = length(text)
	while i <= n do
		integer c = text[i]
		if c = '/' and i < n and text[i + 1] = '*' then
			integer e = match("*/", text, i + 2)
			if e = 0 then
				exit
			end if
			i = e + 2
		elsif c = '/' and i < n and text[i + 1] = '/' then
			while i <= n and text[i] != '\n' do
				i += 1
			end while
		elsif c = '"' or c = '\'' then
			i += 1
			while i <= n and text[i] != c and text[i] != '\n' do
				if text[i] = '\\' then
					i += 1
				end if
				i += 1
			end while
			i += 1
		elsif is_ident_start(c) then
			integer s = i
			while i <= n and is_ident_char(text[i]) do
				i += 1
			end while
			map:put(header_names, text[s .. i - 1], 1)
		else
			i += 1
		end if
	end while
end procedure

function quote_arg(sequence s)
	if find(' ', s) then
		return '"' & s & '"'
	end if
	return s
end function

function zig_output()
	if length(from_file) then
		object lines = read_lines(from_file)
		if atom(lines) then
			fail("cannot read " & from_file)
		end if
		return lines
	end if
	sequence tmp = temp_file("", "eubind-", "zig")
	sequence err = temp_file("", "eubind-", "txt")
	-- -lc: the header may include libc headers such as stdlib.h
	sequence cmd = quote_arg(zig) & " translate-c -lc"
	for i = 1 to length(zig_args) do
		cmd &= " " & quote_arg(zig_args[i])
	end for
	cmd &= " " & quote_arg(header) & " > " & quote_arg(tmp) & " 2> " & quote_arg(err)
	system(cmd, 2)
	object lines = read_lines(tmp)
	object msg = read_file(err)
	delete_file(tmp)
	delete_file(err)
	if atom(lines) or length(lines) = 0 then
		if sequence(msg) and length(msg) then
			puts(2, msg)
		end if
		fail("zig translate-c failed: " & cmd)
	end if
	return lines
end function

-- @"type" -> type
function zig_name(sequence s)
	s = trim(s)
	if begins("@\"", s) and ends("\"", s) then
		return s[3 .. $ - 1]
	end if
	return s
end function

-- an identifier, or zig's @"identifier"
function is_name(sequence s)
	s = zig_name(s)
	if length(s) = 0 or not is_ident_start(s[1]) then
		return 0
	end if
	for i = 2 to length(s) do
		if not is_ident_char(s[i]) then
			return 0
		end if
	end for
	return 1
end function

-- s split at commas outside brackets
function split_top(sequence s)
	sequence parts = {}
	integer depth = 0, start = 1, in_str = 0, escaped = 0
	for i = 1 to length(s) do
		integer c = s[i]
		if escaped then
			escaped = 0
		elsif in_str then
			if c = '\\' then
				escaped = 1
			elsif c = '"' then
				in_str = 0
			end if
		elsif c = '"' then
			in_str = 1
		elsif find(c, "([{") then
			depth += 1
		elsif find(c, ")]}") then
			depth -= 1
		elsif c = ',' and depth = 0 then
			parts = append(parts, trim(s[start .. i - 1]))
			start = i + 1
		end if
	end for
	if length(trim(s[start .. $])) then
		parts = append(parts, trim(s[start .. $]))
	end if
	return parts
end function

-- the index of the bracket that closes the one at s[i]
function closing(sequence s, integer i)
	integer depth = 0
	for j = i to length(s) do
		if find(s[j], "([{") then
			depth += 1
		elsif find(s[j], ")]}") then
			depth -= 1
			if depth = 0 then
				return j
			end if
		end if
	end for
	return 0
end function

function strip_callconv(sequence s)
	integer k = match("callconv(", s)
	if k then
		integer e = closing(s, k + 8)
		s = s[1 .. k - 1] & s[e + 1 .. $]
	end if
	return trim(s)
end function

-- "name: type" pairs from a parameter list; "..." marks variadic
function parse_params(sequence text)
	sequence params = {}
	integer variadic = 0
	sequence parts = split_top(text)
	for i = 1 to length(parts) do
		sequence p = parts[i]
		if equal(p, "...") then
			variadic = 1
		else
			if begins("noalias ", p) then
				-- C's restrict
				p = p[9 .. $]
			end if
			-- "name: type", or just "type" when the C prototype names none;
			-- a function pointer type has ": " of its own inside
			integer k = match(": ", p)
			if k and not is_name(p[1 .. k - 1]) then
				k = 0
			end if
			if k then
				params = append(params, {zig_name(p[1 .. k - 1]), trim(p[k + 2 .. $])})
			else
				params = append(params, {sprintf("arg%d", i), p})
			end if
		end if
	end for
	return {params, variadic}
end function

-- "fn (params) callconv(.c) result" -> {params, variadic, result}
function parse_fn_type(sequence t)
	integer k = match("fn (", t)
	integer e = closing(t, k + 3)
	sequence pv = parse_params(t[k + 4 .. e - 1])
	return {pv[1], pv[2], strip_callconv(t[e + 1 .. $])}
end function

function parse_field(sequence line)
	sequence s = trim(line)
	if begins("pub ", s) or begins("//", s) or length(s) = 0 then
		return 0
	end if
	integer k = match(": ", s)
	if k = 0 or not (is_ident_start(s[1]) or s[1] = '@') then
		return 0
	end if
	sequence name = zig_name(s[1 .. k - 1])
	sequence t = s[k + 2 .. $]
	integer e = match(" = ", t)
	if e then
		t = t[1 .. e - 1]
	elsif ends(",", t) then
		t = t[1 .. $ - 1]
	end if
	integer a = match(" align(", t)
	if a then
		t = t[1 .. a - 1] & t[closing(t, a + 6) + 1 .. $]
	end if
	return {name, trim(t)}
end function

function looks_like_type(sequence rhs)
	if find(rhs, prim_names) or find(rhs, {"void", "anyopaque", "noreturn"}) then
		return 1
	end if
	if length(rhs) and find(rhs[1], "?*[") then
		return 1
	end if
	if begins("fn ", rhs) or match("callconv(", rhs) then
		return 1
	end if
	if begins("struct_", rhs) or begins("union_", rhs) or begins("enum_", rhs) then
		return 1
	end if
	if map:has(records, rhs) or map:has(aliases, rhs) then
		return 1
	end if
	return 0
end function

procedure parse_zig(sequence lines)
	integer i = 1
	while i <= length(lines) do
		sequence line = lines[i]
		if begins("pub const ", line) then
			sequence rest = line[11 .. $]
			integer eq = match(" = ", rest)
			if eq = 0 then
				i += 1
				continue
			end if
			sequence lhs = rest[1 .. eq - 1]
			sequence rhs = trim(rest[eq + 3 .. $])
			integer colon = match(": ", lhs)
			if colon then
				lhs = lhs[1 .. colon - 1]
			end if
			sequence name = zig_name(lhs)
			integer kind = 0
			if begins("extern struct {", rhs) then
				kind = 's'
			elsif begins("extern union {", rhs) then
				kind = 'u'
			elsif begins("opaque {", rhs) then
				kind = 'o'
			end if
			if kind then
				sequence fields = {}
				if not ends("};", rhs) then
					i += 1
					while i <= length(lines) and not equal(lines[i], "};") do
						object f = parse_field(lines[i])
						if sequence(f) then
							fields = append(fields, f)
						end if
						i += 1
					end while
				end if
				map:put(records, name, {kind, fields})
				record_order = append(record_order, name)
			elsif ends("{", rhs) then
				-- a declaration we do not bind; skip its body
				while i <= length(lines) and not find(lines[i], {"}", "};"}) do
					i += 1
				end while
			elsif ends(";", rhs) then
				rhs = trim(rhs[1 .. $ - 1])
				if begins("@compileError", rhs) then
					-- a macro zig could not translate
				elsif colon = 0 and looks_like_type(rhs) then
					map:put(aliases, name, rhs)
					alias_order = append(alias_order, name)
				else
					map:put(consts, name, rhs)
					const_order = append(const_order, name)
				end if
			end if
		elsif begins("pub extern fn ", line) then
			sequence rest = line[15 .. $]
			integer p = find('(', rest)
			integer e = closing(rest, p)
			if p and e then
				sequence pv = parse_params(rest[p + 1 .. e - 1])
				sequence result = trim(rest[e + 1 .. $])
				if ends(";", result) then
					result = result[1 .. $ - 1]
				end if
				fns = append(fns, {zig_name(rest[1 .. p - 1]), pv[1], pv[2],
					strip_callconv(result)})
			end if
		elsif begins("pub extern var ", line) or begins("pub extern const ", line) then
			sequence rest = line[match("extern ", line) + 7 .. $]
			rest = rest[find(' ', rest) + 1 .. $]
			integer k = match(": ", rest)
			if k and ends(";", rest) then
				vars = append(vars, {zig_name(rest[1 .. k - 1]), trim(rest[k + 2 .. $ - 1])})
			end if
		elsif length(line) and line[$] = '{' then
			while i <= length(lines) and not find(lines[i], {"}", "};"}) do
				i += 1
			end while
		end if
		i += 1
	end while
end procedure

-- zig does not declare names in the order it uses them: "a = b" was taken for
-- a constant if b was not known as a type yet
procedure find_aliases()
	integer found = 1
	while found do
		found = 0
		integer i = 1
		while i <= length(const_order) do
			sequence name = const_order[i]
			sequence rhs = map:get(consts, name)
			if map:has(records, rhs) or map:has(aliases, rhs) then
				map:put(aliases, name, rhs)
				alias_order = append(alias_order, name)
				map:remove(consts, name)
				const_order = remove(const_order, i)
				found = 1
			else
				i += 1
			end if
		end while
	end while
end procedure

function wanted(sequence name)
	if find(name, skip_names) or begins("__", name) or map:has(used_names, name) then
		return 0
	end if
	if length(prefixes) then
		integer ok = 0
		for i = 1 to length(prefixes) do
			if begins(prefixes[i], name) then
				ok = 1
				exit
			end if
		end for
		if not ok then
			return 0
		end if
	end if
	return bind_all or map:has(header_names, name)
end function

-- follow typedefs to a primitive, pointer, array or record
function resolve(sequence t)
	integer guard = 0
	while map:has(aliases, t) and not map:has(type_codes, t) and guard < 100 do
		t = map:get(aliases, t)
		guard += 1
	end while
	return t
end function

-- a record's name in Euphoria: its typedef's, else its tag
map record_eu = map:new()
procedure name_records()
	for i = 1 to length(alias_order) do
		sequence a = alias_order[i]
		sequence t = map:get(aliases, a)
		if map:has(records, t) and not map:has(record_eu, t) then
			map:put(record_eu, t, a)
		end if
	end for
	for i = 1 to length(record_order) do
		sequence r = record_order[i]
		if not map:has(record_eu, r) then
			sequence n = r
			if begins("struct_", n) then
				n = n[8 .. $]
			elsif begins("union_", n) then
				n = n[7 .. $]
			end if
			map:put(record_eu, r, n)
		end if
	end for
end procedure

function eu_name(sequence n)
	if find(n, EU_RESERVED) then
		return n & "_"
	end if
	return n
end function

function is_char_type(sequence t)
	return find(resolve(t), {"u8", "c_char", "i8"})
end function

-- {code, kind}: the C type code (as Euphoria text) and what Euphoria passes
-- for it: "atom", "sequence", "object", "void", or "?" with the reason
function ctype(sequence t, integer use)
	t = resolve(trim(t))
	if map:has(type_codes, t) then
		return {t, "atom"}
	end if
	if find(t, {"void", "noreturn"}) then
		return {"0", "void"}
	end if
	integer k = find(t, prim_names)
	if k then
		return {prim_codes[k], "atom"}
	end if
	if begins("fn ", t) or match("fn (", t) then
		return {"C_POINTER", "atom"}
	end if
	if begins("[*", t) or begins("?[*", t) or (length(t) and find(t[1], "?*")) then
		-- [*c]const u8, ?*const T, *T, ?[*]T: what it points to
		sequence inner = t
		if begins("?", inner) then
			inner = inner[2 .. $]
		end if
		if begins("[*c]", inner) then
			inner = inner[5 .. $]
		elsif begins("[*]", inner) then
			inner = inner[4 .. $]
		elsif begins("*", inner) then
			inner = inner[2 .. $]
		end if
		if begins("const ", inner) and is_char_type(inner[7 .. $])
				and find(use, {ARG, RESULT, CB_ARG}) then
			return {"C_STRING", "object"}
		end if
		return {"C_POINTER", "atom"}
	end if
	if length(t) and t[1] = '[' then
		-- an array, in a struct: {element type, count}
		integer e = find(']', t)
		sequence n = value(t[2 .. e - 1])
		if n[1] != GET_SUCCESS or not integer(n[2]) then
			return {"", "?an array of unknown length"}
		end if
		sequence el = ctype(t[e + 1 .. $], FIELD)
		if el[2][1] = '?' then
			return el
		end if
		if begins("{", el[1]) then
			-- [4][4]f32: one array of 16
			sequence parts = split_top(el[1][2 .. $ - 1])
			return {sprintf("{%s, %d}", {parts[1], n[2] * to_number(parts[2])}), "array"}
		end if
		return {sprintf("{%s, %d}", {el[1], n[2]}), "array"}
	end if
	if map:has(records, t) then
		sequence r = map:get(records, t)
		if r[1] = 'u' then
			return {"", "?a union"}
		elsif r[1] = 'o' then
			return {"", "?an opaque struct by value"}
		end if
		return {map:get(record_eu, t), "sequence"}
	end if
	return {"", "?type " & t}
end function

-- Constant expressions ------------------------------------------------------

sequence ex_s = ""
integer ex_p = 1, ex_ok = 1
map const_values = map:new()
map const_busy = map:new()

procedure ex_space()
	while ex_p <= length(ex_s) and find(ex_s[ex_p], " \t") do
		ex_p += 1
	end while
end procedure

function ex_peek(sequence tok)
	ex_space()
	-- "and" does not short-circuit outside a condition, so test the length first
	if ex_p + length(tok) - 1 > length(ex_s) then
		return 0
	end if
	return equal(ex_s[ex_p .. ex_p + length(tok) - 1], tok)
end function

function ex_take(sequence tok)
	if ex_peek(tok) then
		ex_p += length(tok)
		return 1
	end if
	return 0
end function

procedure ex_expect(sequence tok)
	if not ex_take(tok) then
		ex_ok = 0
	end if
end procedure

-- skip a type argument, up to the comma after it
procedure ex_skip_arg()
	integer depth = 0
	while ex_p <= length(ex_s) do
		integer c = ex_s[ex_p]
		if find(c, "([{") then
			depth += 1
		elsif find(c, ")]}") then
			if depth = 0 then
				return
			end if
			depth -= 1
		elsif c = ',' and depth = 0 then
			return
		end if
		ex_p += 1
	end while
end procedure

function const_value(sequence name)
	if map:has(const_values, name) then
		return {1, map:get(const_values, name)}
	end if
	if not map:has(consts, name) or map:has(const_busy, name) then
		return {0, 0}
	end if
	map:put(const_busy, name, 1)
	sequence save_s = ex_s
	integer save_p = ex_p, save_ok = ex_ok
	ex_s = map:get(consts, name)
	ex_p = 1
	ex_ok = 1
	object v = ex_expr()
	ex_space()
	integer ok = ex_ok and ex_p > length(ex_s)
	ex_s = save_s
	ex_p = save_p
	ex_ok = save_ok
	map:remove(const_busy, name)
	if ok then
		map:put(const_values, name, v)
	end if
	return {ok, v}
end function

function ex_number()
	integer s = ex_p
	if ex_take("0x") or ex_take("0X") then
		atom v = 0
		integer any = 0
		while ex_p <= length(ex_s) do
			integer c = lower(ex_s[ex_p])
			integer d = find(c, "0123456789abcdef")
			if d = 0 then
				exit
			end if
			v = v * 16 + d - 1
			any = 1
			ex_p += 1
		end while
		if not any or (ex_p <= length(ex_s) and find(ex_s[ex_p], ".pP")) then
			ex_ok = 0
		end if
		return v
	end if
	if ex_take("0o") or ex_take("0b") then
		integer base = 8
		if ex_s[ex_p - 1] = 'b' then
			base = 2
		end if
		atom v = 0
		while ex_p <= length(ex_s) and ex_s[ex_p] >= '0' and ex_s[ex_p] < '0' + base do
			v = v * base + ex_s[ex_p] - '0'
			ex_p += 1
		end while
		return v
	end if
	while ex_p <= length(ex_s) and (find(ex_s[ex_p], "0123456789.eE_")
			or (find(ex_s[ex_p], "+-") and find(ex_s[ex_p - 1], "eE"))) do
		ex_p += 1
	end while
	sequence v = value(remove_all('_', ex_s[s .. ex_p - 1]))
	if v[1] != GET_SUCCESS then
		ex_ok = 0
		return 0
	end if
	return v[2]
end function

function ex_string()
	sequence r = ""
	ex_p += 1
	while ex_p <= length(ex_s) and ex_s[ex_p] != '"' do
		integer c = ex_s[ex_p]
		if c = '\\' and ex_p < length(ex_s) then
			ex_p += 1
			c = ex_s[ex_p]
			switch c do
				case 'n' then c = '\n'
				case 't' then c = '\t'
				case 'r' then c = '\r'
				case 'x' then
					c = 0
					for j = 1 to 2 do
						ex_p += 1
						c = c * 16 + find(lower(ex_s[ex_p]), "0123456789abcdef") - 1
					end for
			end switch
		end if
		r &= c
		ex_p += 1
	end while
	ex_p += 1
	return r
end function

function ex_list()
	sequence items = {}
	if ex_take("}") then
		return items
	end if
	while ex_ok do
		items = append(items, ex_expr())
		if ex_take("}") then
			exit
		end if
		ex_expect(",")
		if ex_take("}") then
			exit
		end if
	end while
	return items
end function

function ex_call(sequence fname)
	object v = 0
	if find(fname, {"as", "cast", "zeroInit", "promoteIntLiteral"}) then
		ex_skip_arg()
		ex_expect(",")
		v = ex_expr()
		while ex_take(",") do
			ex_skip_arg()
		end while
	elsif find(fname, {"intCast", "floatFromInt", "floatCast", "truncate",
			"intFromFloat", "bitCast", "intFromBool", "ptrFromInt"}) then
		v = ex_expr()
	elsif find(fname, {"divTrunc", "div", "rem", "mod"}) then
		object a = ex_expr()
		ex_expect(",")
		object b = ex_expr()
		if atom(a) and atom(b) and b != 0 then
			if equal(fname, "rem") or equal(fname, "mod") then
				v = remainder(a, b)
			elsif integer(a) and integer(b) then
				v = trunc(a / b)
			else
				v = a / b
			end if
		else
			ex_ok = 0
		end if
	else
		ex_ok = 0
	end if
	ex_expect(")")
	return v
end function

function ex_primary()
	ex_space()
	if ex_p > length(ex_s) then
		ex_ok = 0
		return 0
	end if
	integer c = ex_s[ex_p]
	if c = '(' then
		ex_p += 1
		object v = ex_expr()
		ex_expect(")")
		return v
	elsif c = '"' then
		return ex_string()
	elsif c = '\'' then
		ex_p += 1
		integer ch = ex_s[ex_p]
		if ch = '\\' then
			ex_p += 1
			ch = ex_s[ex_p]
			switch ch do
				case 'n' then ch = '\n'
				case 't' then ch = '\t'
				case 'r' then ch = '\r'
				case '0' then ch = 0
			end switch
		end if
		ex_p += 1
		ex_expect("'")
		return ch
	elsif ex_take(".{") then
		return ex_list()
	elsif c >= '0' and c <= '9' then
		return ex_number()
	elsif c = '@' or is_ident_start(c) then
		-- a builtin, a std library call, or a constant
		integer s = ex_p
		ex_p += 1
		while ex_p <= length(ex_s) do
			integer d = ex_s[ex_p]
			if is_ident_char(d) or d = '.' then
				ex_p += 1
			elsif d = '(' and equal(ex_s[s .. ex_p - 1], "@import") then
				ex_p = closing(ex_s, ex_p) + 1
			else
				exit
			end if
		end while
		sequence word = ex_s[s .. ex_p - 1]
		if ex_take("(") then
			sequence fname = word
			integer dot = rfind('.', fname)
			if dot then
				fname = fname[dot + 1 .. $]
			elsif fname[1] = '@' then
				fname = fname[2 .. $]
			end if
			return ex_call(fname)
		end if
		if equal(word, "true") then
			return 1
		elsif find(word, {"false", "null"}) then
			return 0
		end if
		sequence cv = const_value(word)
		if not cv[1] then
			ex_ok = 0
		end if
		return cv[2]
	end if
	ex_ok = 0
	return 0
end function

function ex_unary()
	if ex_take("-") then
		object v = ex_unary()
		if atom(v) then
			return -v
		end if
		ex_ok = 0
		return 0
	elsif ex_take("~") then
		object v = ex_unary()
		if integer(v) or (atom(v) and v = floor(v)) then
			return -v - 1
		end if
		ex_ok = 0
		return 0
	elsif ex_take("!") then
		return not ex_unary()
	end if
	return ex_primary()
end function

function ex_binop(sequence op, object a, object b)
	if not atom(a) or not atom(b) then
		ex_ok = 0
		return 0
	end if
	switch op do
		case "*" then return a * b
		case "/" then
			if b = 0 then
				ex_ok = 0
				return 0
			end if
			if a = floor(a) and b = floor(b) then
				return trunc(a / b)
			end if
			return a / b
		case "%" then
			if b = 0 then
				ex_ok = 0
				return 0
			end if
			return remainder(a, b)
		case "+" then return a + b
		case "-" then return a - b
		case "<<" then return a * power(2, b)
		case ">>" then return floor(a / power(2, b))
		case "&" then return and_bits(a, b)
		case "^" then return xor_bits(a, b)
		case "|" then return or_bits(a, b)
	end switch
	ex_ok = 0
	return 0
end function

constant LEVELS = {{"|"}, {"^"}, {"&"}, {"<<", ">>"}, {"+", "-"}, {"*", "/", "%"}}

function ex_level(integer lv)
	if lv > length(LEVELS) then
		return ex_unary()
	end if
	object v = ex_level(lv + 1)
	while ex_ok do
		integer hit = 0
		for i = 1 to length(LEVELS[lv]) do
			sequence op = LEVELS[lv][i]
			-- "|" is not "||", "&" is not "&&"
			if ex_peek(op) and not (length(op) = 1 and ex_peek(op & op)) then
				ex_p += length(op)
				v = ex_binop(op, v, ex_level(lv + 1))
				hit = 1
				exit
			end if
		end for
		if not hit then
			exit
		end if
	end while
	return v
end function

function ex_expr()
	return ex_level(1)
end function

-- Writing Euphoria ---------------------------------------------------------

function eu_string(sequence s)
	sequence r = "\""
	for i = 1 to length(s) do
		integer c = s[i]
		if c = '"' then
			r &= "\\\""
		elsif c = '\\' then
			r &= "\\\\"
		elsif c = '\n' then
			r &= "\\n"
		elsif c = '\t' then
			r &= "\\t"
		elsif c = '\r' then
			r &= "\\r"
		elsif c >= 32 and c <= 126 then
			r &= c
		else
			r &= sprintf("\\x%02x", c)
		end if
	end for
	return r & "\""
end function

function eu_value(object v)
	if integer(v) then
		return sprintf("%d", v)
	elsif atom(v) then
		if v = floor(v) and v > -1e18 and v < 1e18 then
			return sprintf("%d", v)
		end if
		sequence s = sprintf("%.15g", v)
		sequence back = value(s)
		if back[2] != v then
			s = sprintf("%.17g", v)
		end if
		if not find('.', s) and not find('e', s) then
			s &= ".0"
		end if
		return s
	end if
	sequence parts = {}
	for i = 1 to length(v) do
		parts = append(parts, eu_value(v[i]))
	end for
	return "{" & join(parts, ", ") & "}"
end function

-- a hex literal stays hex: flags read better that way
function eu_const_text(sequence rhs, object v)
	sequence s = trim(rhs)
	if begins("@as(", s) and ends(")", s) and closing(s, 4) = length(s) then
		sequence inner = s[5 .. $ - 1]
		s = trim(inner[find(',', inner) + 1 .. $])
	end if
	if begins("\"", s) and sequence(v) then
		return eu_string(v)
	end if
	if (begins("0x", s) or begins("0X", s)) and integer(v) and v >= 0 then
		integer all_hex = 1
		for i = 3 to length(s) do
			if not find(lower(s[i]), "0123456789abcdef") then
				all_hex = 0
				exit
			end if
		end for
		if all_hex then
			return "#" & upper(s[3 .. $])
		end if
	end if
	return eu_value(v)
end function

function eu_strings(sequence names)
	for i = 1 to length(names) do
		names[i] = eu_string(names[i])
	end for
	return names
end function

-- a file's base name made into an identifier: "my-lib" -> "my_lib"
function eu_ident(sequence s)
	for i = 1 to length(s) do
		if not is_ident_char(s[i]) then
			s[i] = '_'
		end if
	end for
	if length(s) = 0 or not is_ident_start(s[1]) then
		s = "_" & s
	end if
	return s
end function

sequence out = {}
procedure emit(sequence line)
	out = append(out, line)
end procedure

sequence skipped = {}
procedure skip(sequence name, sequence why)
	skipped = append(skipped, sprintf("%s: %s", {name, why}))
end procedure

-- the records the bindings use by value, so the ones to define
map needed = map:new()
procedure need_type(sequence t)
	t = resolve(trim(t))
	-- an array's elements, but not what a [*c]pointer points to
	while begins("[", t) and not begins("[*", t) do
		t = resolve(t[find(']', t) + 1 .. $])
	end while
	if map:has(records, t) and not map:has(needed, t) then
		map:put(needed, t, 1)
		sequence r = map:get(records, t)
		for i = 1 to length(r[2]) do
			need_type(r[2][i][2])
		end for
	end if
end procedure

function is_fn_pointer(sequence t)
	return match("fn (", t) > 0
end function

-- The Euphoria parameter list, and the names to pass, for C parameters.
function eu_params(sequence params, integer use)
	sequence decl = {}, names = {}, codes = {}
	for i = 1 to length(params) do
		sequence ct = ctype(params[i][2], use)
		if ct[2][1] = '?' then
			return {0, sprintf("parameter %s is %s", {params[i][1], ct[2][2 .. $]})}
		end if
		sequence n = eu_name(params[i][1])
		if length(n) = 0 or find(n, names) then
			n = sprintf("arg%d", i)
		end if
		names = append(names, n)
		decl = append(decl, ct[2] & " " & n)
		codes = append(codes, ct[1])
	end for
	return {1, decl, names, codes}
end function

procedure write_bindings()
	sequence base = filename(header)
	emit("-- Bindings for " & base & ", made by bin/eubind.ex. Do not edit: run eubind")
	emit("-- again instead.")
	if length(ns) then
		emit("")
		emit("namespace " & ns)
	end if
	emit("")
	-- public: callers need the C_ types (vartypes) and peek_c() too
	emit("public include std/dll.e")
	for i = 1 to length(uses) do
		emit("public include " & uses[i])
	end for
	if not optional then
		emit("include std/error.e")
	end if
	emit("")

	-- the library
	sequence plain = {}, literal = {}
	for i = 1 to length(libs) do
		if find('.', libs[i]) or find('/', libs[i]) or find('\\', libs[i]) then
			literal = append(literal, eu_string(libs[i]))
		else
			plain = append(plain, libs[i])
		end if
	end for
	if length(plain) = 0 and length(win_libs & mac_libs & unix_libs) = 0 then
		emit("constant lib_ = open_dll({" & join(literal, ", ") & "})")
	else
		sequence win = eu_strings(win_libs) & literal,
			mac = eu_strings(mac_libs) & literal,
			nix = eu_strings(unix_libs) & literal
		for i = 1 to length(plain) do
			win = append(win, eu_string(plain[i] & ".dll"))
			-- dlopen() of a bare name does not look in Homebrew's folders
			-- (/opt/homebrew/lib on Apple Silicon) and, run from some
			-- shells, not in /usr/local/lib either: name them
			mac &= {eu_string("lib" & plain[i] & ".dylib"),
				eu_string("/opt/homebrew/lib/lib" & plain[i] & ".dylib"),
				eu_string("/usr/local/lib/lib" & plain[i] & ".dylib")}
			nix = append(nix, eu_string("lib" & plain[i] & ".so"))
		end for
		emit("ifdef WINDOWS then")
		emit("\tconstant lib_ = open_dll({" & join(win, ", ") & "})")
		emit("elsifdef OSX then")
		emit("\tconstant lib_ = open_dll({" & join(mac, ", ") & "})")
		emit("elsedef")
		emit("\tconstant lib_ = open_dll({" & join(nix, ", ") & "})")
		emit("end ifdef")
	end if
	if optional then
		sequence has = eu_ident(filebase(header)) & "_has"
		emit("")
		emit("-- Whether the library was opened, and has the function called name, if")
		emit("-- one is given. Call nothing else here when it was not.")
		emit("public function " & has & "(sequence name = \"\")")
		emit("\tif lib_ = 0 then")
		emit("\t\treturn 0")
		emit("\tend if")
		emit("\tif length(name) = 0 then")
		emit("\t\treturn 1")
		emit("\tend if")
		emit("\treturn define_c_var(lib_, name) != -1")
		emit("end function")
	else
		emit("if lib_ = 0 then")
		emit("\terror:crash(\"cannot open the library for " & base & "\")")
		emit("end if")
	end if

	-- constants
	sequence lines = {}
	for i = 1 to length(const_order) do
		sequence n = const_order[i]
		if wanted(n) and not map:has(type_codes, n) then
			sequence cv = const_value(n)
			if not cv[1] then
				skip(n, "not a constant expression: " & map:get(consts, n))
			elsif sequence(cv[2]) and length(cv[2]) = 0 then
				-- an empty macro: an include guard or a flag
			else
				lines = append(lines, sprintf("\t%s = %s", {eu_name(n),
					eu_const_text(map:get(consts, n), cv[2])}))
			end if
		end if
	end for
	if length(lines) then
		emit("")
		emit("public constant")
		for i = 1 to length(lines) - 1 do
			lines[i] &= ","
		end for
		out &= lines
	end if

	-- types from -type
	sequence type_names = map:keys(type_codes, 1)
	if length(type_names) then
		emit("")
		emit("-- types that depend on the platform")
		emit("ifdef WINDOWS then")
		for i = 1 to 2 do
			for j = 1 to length(type_names) do
				sequence codes = map:get(type_codes, type_names[j])
				emit(sprintf("\tpublic constant %s = %s", {type_names[j], codes[i]}))
			end for
			if i = 1 then
				emit("elsedef")
			end if
		end for
		emit("end ifdef")
	end if

	-- which records to define: the header's, and those they use
	for i = 1 to length(record_order) do
		sequence r = record_order[i]
		if wanted(r) or wanted(map:get(record_eu, r)) then
			need_type(r)
		end if
	end for
	for i = 1 to length(fns) do
		if wanted(fns[i][1]) then
			for j = 1 to length(fns[i][2]) do
				need_type(fns[i][2][j][2])
			end for
			need_type(fns[i][4])
		end if
	end for

	-- structs, and typedefs of them, in the header's order
	sequence type_lines = {}
	map done = map:new()
	sequence order = {}
	for i = 1 to length(record_order) do
		order = append(order, {'r', record_order[i]})
	end for
	-- a typedef of a record comes after the record
	for i = 1 to length(alias_order) do
		sequence a = alias_order[i]
		sequence t = resolve(a)
		if map:has(records, t) and not equal(map:get(record_eu, t), a) and wanted(a) then
			order = append(order, {'a', a})
		end if
	end for
	for i = 1 to length(order) do
		sequence n = order[i][2]
		if order[i][1] = 'r' then
			if not map:has(needed, n) or map:has(used_names, map:get(record_eu, n)) then
				continue
			end if
			sequence r = map:get(records, n)
			sequence en = map:get(record_eu, n)
			if r[1] = 'o' then
				continue
			elsif r[1] = 'u' then
				skip(en, "a union; it can be used only through a pointer")
				continue
			end if
			sequence members = {}
			integer ok = 1
			for j = 1 to length(r[2]) do
				sequence f = r[2][j]
				sequence ct = ctype(f[2], FIELD)
				if ct[2][1] = '?' then
					skip(en, sprintf("member %s is %s", {f[1], ct[2][2 .. $]}))
					ok = 0
					exit
				end if
				if equal(ct[2], "array") then
					members = append(members, "{" & eu_string(f[1]) & ", " & ct[1][2 .. $])
				else
					members = append(members, "{" & eu_string(f[1]) & ", " & ct[1] & "}")
				end if
			end for
			if ok then
				type_lines = append(type_lines, sprintf("\t%s = define_c_struct({%s})",
					{eu_name(en), join(members, ", ")}))
				map:put(done, n, 1)
			else
				map:put(records, n, {'o', {}})
			end if
		else
			sequence t = resolve(n)
			if map:has(done, t) then
				type_lines = append(type_lines, sprintf("\t%s = %s",
					{eu_name(n), eu_name(map:get(record_eu, t))}))
			end if
		end if
	end for
	if length(type_lines) then
		emit("")
		emit("-- struct types; their values are sequences of their members")
		emit("public constant")
		for i = 1 to length(type_lines) - 1 do
			type_lines[i] &= ","
		end for
		out &= type_lines
	end if

	-- call-back types
	for i = 1 to length(alias_order) do
		sequence n = alias_order[i]
		sequence t = map:get(aliases, n)
		if wanted(n) and is_fn_pointer(t) then
			sequence f = parse_fn_type(t)
			sequence p = eu_params(f[1], CB_ARG)
			sequence r = ctype(f[3], CB_RESULT)
			if not p[1] then
				skip(n, p[2])
			elsif r[2][1] = '?' then
				skip(n, "its result is " & r[2][2 .. $])
			elsif f[2] then
				skip(n, "a variadic call-back")
			else
				emit("")
				emit(sprintf("-- a %s call-back that calls the routine rid", {n}))
				emit(sprintf("public function %s(integer rid)", {eu_name(n)}))
				emit(sprintf("\treturn call_back(rid, {%s}, %s)", {join(p[4], ", "), r[1]}))
				emit("end function")
			end if
		end if
	end for

	-- functions
	integer any_variadic = 0
	sequence fn_lines = {}
	for i = 1 to length(fns) do
		sequence f = fns[i]
		sequence n = f[1]
		if not wanted(n) then
			continue
		end if
		sequence p = eu_params(f[2], ARG)
		sequence r = ctype(f[4], RESULT)
		if not p[1] then
			skip(n, p[2])
			continue
		elsif r[2][1] = '?' then
			skip(n, "its result is " & r[2][2 .. $])
			continue
		end if
		sequence en = eu_name(n)
		sequence decl = p[2], args = join(p[3], ", ")
		integer is_proc = equal(r[2], "void")
		fn_lines = append(fn_lines, "")
		if f[3] then
			any_variadic = 1
			decl &= {"sequence varargs = {}", "sequence vartypes = {}"}
			sequence call = sprintf("variadic_(\"%s\", {%s}, %s, varargs, vartypes)",
				{n, join(p[4], ", "), r[1]})
			sequence argv = "{" & args & "} & varargs"
			if length(args) = 0 then
				argv = "varargs"
			end if
			if is_proc then
				fn_lines = append(fn_lines, sprintf("public procedure %s(%s)", {en, join(decl, ", ")}))
				fn_lines = append(fn_lines, sprintf("\tc_proc(%s, %s)", {call, argv}))
				fn_lines = append(fn_lines, "end procedure")
			else
				fn_lines = append(fn_lines, sprintf("public function %s(%s)", {en, join(decl, ", ")}))
				fn_lines = append(fn_lines, sprintf("\treturn c_func(%s, %s)", {call, argv}))
				fn_lines = append(fn_lines, "end function")
			end if
		elsif is_proc then
			fn_lines = append(fn_lines, sprintf("constant %s_ = define_c_proc(lib_, \"%s\", {%s})",
				{n, n, join(p[4], ", ")}))
			fn_lines = append(fn_lines, sprintf("public procedure %s(%s)", {en, join(decl, ", ")}))
			fn_lines = append(fn_lines, sprintf("\tc_proc(%s_, {%s})", {n, args}))
			fn_lines = append(fn_lines, "end procedure")
		else
			fn_lines = append(fn_lines, sprintf("constant %s_ = define_c_func(lib_, \"%s\", {%s}, %s)",
				{n, n, join(p[4], ", "), r[1]}))
			fn_lines = append(fn_lines, sprintf("public function %s(%s)", {en, join(decl, ", ")}))
			fn_lines = append(fn_lines, sprintf("\treturn c_func(%s_, {%s})", {n, args}))
			fn_lines = append(fn_lines, "end function")
		end if
	end for
	if any_variadic then
		emit("")
		emit("-- A variadic function is defined again for each list of argument types.")
		emit("sequence variadic_keys_ = {}, variadic_ids_ = {}")
		emit("function variadic_(sequence name, sequence fixed, atom result, sequence args,")
		emit("\t\tsequence types)")
		emit("\tsequence key")
		emit("\tinteger k")
		emit("\tif length(types) = 0 then")
		emit("\t\tfor i = 1 to length(args) do")
		emit("\t\t\tif integer(args[i]) then")
		emit("\t\t\t\tif args[i] >= -#80000000 and args[i] <= #7FFFFFFF then")
		emit("\t\t\t\t\ttypes &= C_INT")
		emit("\t\t\t\telse")
		emit("\t\t\t\t\ttypes &= C_LONGLONG")
		emit("\t\t\t\tend if")
		emit("\t\t\telsif atom(args[i]) then")
		emit("\t\t\t\ttypes &= C_DOUBLE")
		emit("\t\t\telse")
		emit("\t\t\t\ttypes &= C_STRING")
		emit("\t\t\tend if")
		emit("\t\tend for")
		emit("\tend if")
		emit("\tkey = {name, types, result}")
		emit("\tk = find(key, variadic_keys_)")
		emit("\tif k = 0 then")
		emit("\t\tvariadic_keys_ = append(variadic_keys_, key)")
		emit("\t\tif result = 0 then")
		emit("\t\t\tvariadic_ids_ &= define_c_proc(lib_, name, fixed & C_VARARGS & types)")
		emit("\t\telse")
		emit("\t\t\tvariadic_ids_ &= define_c_func(lib_, name, fixed & C_VARARGS & types, result)")
		emit("\t\tend if")
		emit("\t\tk = length(variadic_ids_)")
		emit("\tend if")
		emit("\treturn variadic_ids_[k]")
		emit("end function")
	end if
	out &= fn_lines

	-- variables
	sequence var_lines = {}
	for i = 1 to length(vars) do
		if wanted(vars[i][1]) then
			var_lines = append(var_lines, sprintf("\t%s = define_c_var(lib_, \"%s\")",
				{eu_name(vars[i][1]), vars[i][1]}))
		end if
	end for
	if length(var_lines) then
		emit("")
		emit("-- the addresses of the library's variables: read them with peek_c()")
		emit("public constant")
		for i = 1 to length(var_lines) - 1 do
			var_lines[i] &= ","
		end for
		out &= var_lines
	end if

	if length(skipped) then
		emit("")
		emit("-- Not bound:")
		for i = 1 to length(skipped) do
			emit("--   " & skipped[i])
		end for
	end if
end procedure

parse_args()
read_header_names(header)
parse_zig(zig_output())
find_aliases()
name_records()
write_bindings()
integer fh = open(out_file, "wb")
if fh = -1 then
	fail("cannot write " & out_file)
end if
for i = 1 to length(out) do
	puts(fh, utf8_encode(out[i] & "\n"))
end for
close(fh)
printf(1, "%s: %d lines", {out_file, length(out)})
if length(skipped) then
	printf(1, ", %d declarations not bound (listed at the end)", {length(skipped)})
end if
puts(1, "\n")

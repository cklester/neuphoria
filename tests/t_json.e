-- std/json.e, and the runtime behind it (source/be_json.c)
include std/json.e
include std/math.e
include std/sequence.e
include std/search.e
include std/unittest.e

-- x is text that json_text() writes just so, and value is what it means
procedure both_ways(sequence name, sequence text, object value)
	test_equal(name & ": parse", value, json_parse(text))
	test_equal(name & ": text", text, json_text(value))
	test_equal(name & ": and back", value, json_parse(json_text(value, 1)))
	test_true(name & ": valid", json_valid(value))
end procedure

-- text is not JSON; the error is at this position, and mentions this
procedure bad(sequence name, sequence text, integer position, sequence mention = "")
	object x = json_parse(text)
	test_true(name & ": is an error", json_is_error(x))
	if json_is_error(x) then
		test_equal(name & ": position", position, x[2])
		if length(mention) then
			test_true(name & ": says " & mention & ", not " & x[3], match(mention, x[3]) != 0)
		end if
	end if
end procedure

------------------------------------------------------------------ simple values

both_ways("null", "null", JSON_NULL)
both_ways("true", "true", JSON_TRUE)
both_ways("false", "false", JSON_FALSE)
both_ways("zero", "0", 0)
both_ways("integer", "-42", -42)
both_ways("string", `"abc"`, "abc")
both_ways("empty string", `""`, "")
both_ways("empty array", "[]", {JSON_ARRAY, {}})
both_ways("empty object", "{}", {JSON_OBJECT, {}, {}})
both_ways("array", `[1,"two",null,true]`, {JSON_ARRAY, {1, "two", JSON_NULL, JSON_TRUE}})
both_ways("object", `{"a":1,"b":"x"}`, {JSON_OBJECT, {"a", "b"}, {1, "x"}})

test_equal("white space", {JSON_ARRAY, {1, 2}}, json_parse(" \t\r\n[ 1 ,\n2 ] \n"))
test_equal("byte order mark", {JSON_ARRAY, {1}}, json_parse({#EF, #BB, #BF} & "[1]"))

-- the forms that must not look alike
test_not_equal("array of bytes is not a string", json_parse("[97,98]"), json_parse(`"ab"`))
test_not_equal("array is not an object", json_parse("[]"), json_parse("{}"))
test_not_equal("empty array is not an empty string", json_parse("[]"), json_parse(`""`))
test_not_equal("true is not 1", json_parse("true"), json_parse("1"))
test_not_equal("null is not 0", json_parse("null"), json_parse("0"))

------------------------------------------------------------------ nesting

both_ways("nested", `{"a":[1,{"b":[[],{}]},"c"],"d":{"e":{"f":null}}}`,
	json_object({"a", "d"}, {
		json_array({1, json_object({"b"}, {json_array({json_array(), json_object()})}), "c"}),
		json_object({"e"}, {json_object({"f"}, {JSON_NULL})})}))

both_ways("nested tags in arrays", `[[[-1,-2]],[-1],[-3]]`,
	json_array({json_array({json_array({-1, -2})}), json_array({-1}), json_array({-3})}))

-- the parser shares the keys of objects with the same shape: these differ in
-- the last key, the number of keys, or not at all
both_ways("objects of like shape",
	`[{"id":1,"b":2},{"id":3,"b":4},{"id":5,"c":6},{"id":7},{},{"id":8,"b":9,"d":0},{"id":1,"b":2}]`,
	json_array({
		json_object({"id", "b"}, {1, 2}), json_object({"id", "b"}, {3, 4}),
		json_object({"id", "c"}, {5, 6}), json_object({"id"}, {7}), json_object(),
		json_object({"id", "b", "d"}, {8, 9, 0}), json_object({"id", "b"}, {1, 2})}))

both_ways("objects of like shape, at several depths",
	`[{"a":{"x":1},"b":{"x":2}},{"a":{"x":{"a":3}},"b":{"y":4}}]`,
	json_array({
		json_object({"a", "b"}, {json_object({"x"}, {1}), json_object({"x"}, {2})}),
		json_object({"a", "b"}, {json_object({"x"}, {json_object({"a"}, {3})}),
			json_object({"y"}, {4})})}))

-- changing one object must not change another that shares its keys
sequence shared = json_parse(`[{"k":1},{"k":2}]`)
shared[2][1][2][1] = "changed"
test_equal("shared keys are copied on change", `[{"changed":1},{"k":2}]`, json_text(shared))
shared = json_parse("[true,true,null,null]")
shared[2][1][1] = "x"
test_equal("shared constants are copied on change", {"x", JSON_TRUE[1]}, {shared[2][1][1], shared[2][2][1]})
test_equal("the constants are unharmed", {{-3}, {-4}, {-5}}, {JSON_NULL, JSON_TRUE, JSON_FALSE})

both_ways("the same key twice", `{"a":1,"a":2}`, {JSON_OBJECT, {"a", "a"}, {1, 2}})
both_ways("empty key", `{"":1}`, {JSON_OBJECT, {""}, {1}})

-- 1024 levels are allowed
sequence deep = repeat('[', 1024) & repeat(']', 1024)
test_equal("1024 deep", deep, json_text(json_parse(deep)))
bad("1025 deep", '[' & deep & ']', 1025, "more than 1024 deep")
bad("very deep", repeat('[', 100_000), 1025, "more than 1024 deep")
sequence deep_objects = join(repeat(`{"a":`, 1024), "") & "1" & repeat('}', 1024)
test_equal("1024 objects deep", deep_objects, json_text(json_parse(deep_objects)))
bad("1025 objects deep", `[` & deep_objects & `]`, 1024 * 5 - 5 + 2, "more than 1024 deep")
object too_deep = 1
for i = 1 to 1025 do
	too_deep = json_array({too_deep})
end for
test_false("1025 deep is not valid", json_valid(too_deep))
test_true("1024 deep is valid", json_valid(too_deep[2][1]))

------------------------------------------------------------------ strings

both_ways("escapes", `"\"\\/\b\f\n\r\t"`, "\"\\/" & {8, 12, 10, 13, 9})
both_ways("control characters", `"\u0000\u0001\u001f"`, {0, 1, 31})
both_ways("delete is not escaped", {'"', 127, '"'}, {127})
test_equal("escaped slash", "/", json_parse(`"\/"`))
test_equal("escaped letters", "Aa", json_parse(`"\u0041\u0061"`))
test_equal("2-byte character", {#C3, #A9}, json_parse(`"\u00e9"`))
test_equal("3-byte character", {#E2, #82, #AC}, json_parse(`"\u20AC"`))
test_equal("surrogate pair", {#F0, #9F, #98, #80}, json_parse(`"\ud83d\ude00"`))
both_ways("UTF-8 as it is", {'"', #C3, #A9, #E2, #82, #AC, #F0, #9F, #98, #80, '"'},
	{#C3, #A9, #E2, #82, #AC, #F0, #9F, #98, #80})
both_ways("escape in a key", `{"a\"b\n":1}`, {JSON_OBJECT, {"a\"b\n"}, {1}})
both_ways("NUL in a key", `{"a\u0000b":1}`, {JSON_OBJECT, {{'a', 0, 'b'}}, {1}})

sequence every_byte = repeat(0, 128)
for i = 1 to 128 do
	every_byte[i] = i - 1
end for
test_equal("all of ASCII", every_byte, json_parse(json_text(every_byte)))

sequence long = repeat_pattern("0123456789\n", 20_000)
test_equal("a long string", long, json_parse(json_text(long)))

------------------------------------------------------------------ numbers

-- exact up to the largest integer; atoms past it
ifdef BITS64 then
	both_ways("above 2^53", "9007199254740993", 9007199254740993)
	both_ways("largest integer", "4611686018427387903", 4611686018427387903)
	both_ways("smallest integer", "-4611686018427387904", -4611686018427387904)
	test_true("still an integer", integer(json_parse("4611686018427387903")))
end ifdef
both_ways("past 32-bit integers", "1073741824", 1073741824)
test_equal("2^62", power(2, 62), json_parse("4611686018427387904"))
test_equal("-2^62 - 1024", -power(2, 62) - 1024, json_parse("-4611686018427388928"))
test_equal("2^63", power(2, 63), json_parse("9223372036854775808"))
test_equal("2^64", power(2, 64), json_parse("18446744073709551616"))
test_equal("-2^63", -power(2, 63), json_parse("-9223372036854775808"))
test_equal("thirty digits", 1e29, json_parse("100000000000000000000000000000"))
test_equal("-2^64", -power(2, 64), json_parse("-18446744073709551616"))

sequence numbers = {
	0.1, -0.1, 0.5, 1/3, 97250.5, 1e-7, 1.5e300, -2.5e-300, 5e-324,
	1.7976931348623157e308, 1e21, 1e22, 1e23, 123456789.123456789,
	power(2, 62), power(2, 63), power(2, 64), -power(2, 63), power(2, 53) + 2, PI, E
}
for i = 1 to length(numbers) do
	test_equal(sprintf("%g and back", numbers[i]), 0,
		compare(numbers[i], json_parse(json_text(numbers[i]))))
end for
both_ways("fraction", "0.1", 0.1)
both_ways("price", "97250.55", 97250.55)

test_true("5.0 is an integer", integer(json_parse("5.0")))
test_equal("5.0 is 5", 5, json_parse("5.0"))
test_equal("5e0 is 5", 5, json_parse("5e0"))
test_equal("1E+2 is 100", 100, json_parse("1E+2"))
atom half = 2.5
test_equal("a whole number in an atom", "[5,-5]", json_text(json_array({half * 2, half * -2})))
test_equal("bytes in atoms", `"A"`, json_text({half * 26}))
test_equal("negative zero", "-0.0", json_text(json_parse("-0.0")))
test_equal("tiny becomes zero", 0, json_parse("1e-999"))

------------------------------------------------------------------ errors

bad("empty", "", 1, "empty")
bad("blank", "  ", 3, "empty")
bad("only a byte order mark", {#EF, #BB, #BF}, 4, "empty")
bad("cut short", "[1, 2", 6, "line 1, column 6")
bad("missing comma", "[1 2]", 4)
bad("trailing comma", "[1,]", 3, "trailing comma")
bad("after the end", "[1] x", 5)
bad("two values", "1 2", 3)
bad("no colon", `{"a" 1}`, 6)
bad("key not a string", "{1:2}", 2)
bad("open string", `"abc`, 5)
bad("line number", "[1,\n 2,\n x]", 10, "line 3, column 2")
bad("after a byte order mark", {#EF, #BB, #BF} & "[x]", 5)
bad("literal", "[nul]", 2)
bad("leading zero", "01", 1)
bad("too big", "[1e999]", 2)
bad("NaN", "NaN", 1)
bad("comment", "[1/*x*/]", 3)
bad("single quotes", "'a'", 1)
bad("newline in a string", "\"a\nb\"", 3)
bad("bad escape", `"a\x"`, 3)
bad("half a surrogate pair", `"\ud83d"`, 2)
bad("not UTF-8", {'"', 'a', #E9, '"'}, 3)
bad("element too large", "[1" & 256 & "]", 3, "not a byte")
bad("negative element", {'1', -1}, 2, "not a byte")
bad("element is a sequence", {"[1]"}, 1, "not a byte")

test_false("a string is not an error", json_is_error("abc"))
test_false("a value is not an error", json_is_error(json_parse("[]")))
test_false("an atom is not an error", json_is_error(JSON_ERROR))

-- what json_text() refuses
test_false("untagged sequence", json_valid({"a", "b"}))
test_false("bytes then a sequence", json_valid({'a', "b"}))
test_false("not a byte", json_valid({300}))
test_false("fraction in a string", json_valid({65.5}))
test_false("unknown tag", json_valid({-9, 1}))
test_false("array with no items", json_valid({JSON_ARRAY}))
test_false("array of an atom", json_valid({JSON_ARRAY, 1}))
test_false("object with no values", json_valid({JSON_OBJECT, {"a"}}))
test_false("more keys than values", json_valid({JSON_OBJECT, {"a", "b"}, {1}}))
test_false("key is an atom", json_valid({JSON_OBJECT, {1}, {1}}))
test_false("key is an array", json_valid({JSON_OBJECT, {json_array()}, {1}}))
test_false("null with something after", json_valid({-3, 1}))
test_false("an error", json_valid(json_parse("x")))
test_false("infinity", json_valid(PINF))
test_false("minus infinity", json_valid(json_array({MINF})))
test_false("deep inside", json_valid(json_array({1, json_object({"a"}, {{300}})})))
test_false("Latin-1", json_valid({#E9}))
test_false("overlong", json_valid({#C0, #80}))
test_false("overlong, 3 bytes", json_valid({#E0, #80, #80}))
test_false("surrogate", json_valid({#ED, #A0, #80}))
test_false("past U+10FFFF", json_valid({#F4, #90, #80, #80}))
test_false("cut short", json_valid({'a', #E2, #82}))
test_true("last character", json_valid({#F4, #8F, #BF, #BF}))

-- the message json_text() stops with says where
test_equal("place of an error",
	{JSON_ERROR, 0, `element 1 of a string is not a byte (0 to 255), at ["data"][2]["x"]`},
	machine_func(113, {json_object({"data"}, {json_array({1, json_object({"x"}, {{300}})})}), 0}))

------------------------------------------------------------------ pretty

test_equal("pretty", join({
		`{`,
		`    "a": [`,
		`        1,`,
		`        {`,
		`            "b": null`,
		`        }`,
		`    ],`,
		`    "c": [],`,
		`    "d": {}`,
		`}`}, "\n"),
	json_text(json_parse(`{"a":[1,{"b":null}],"c":[],"d":{}}`), 1))
test_equal("pretty atom", "1", json_text(1, 1))

------------------------------------------------------------------ helpers

object doc = json_parse(
	`{"coin": "BTC", "prices": [97250.5, 97301], "items": [{"id": 7}, {"id": 8, "tags": ["x", "y"]}], "none": null, "": "blank"}`)

test_equal("get by key", "BTC", json_get(doc, "coin"))
test_equal("get by path of one", "BTC", json_get(doc, {"coin"}))
test_equal("get by path", 97301, json_get(doc, {"prices", 2}))
test_equal("get deep", "y", json_get(doc, {"items", 2, "tags", 2}))
test_equal("get by index", 8, json_get(json_get(json_get(doc, "items"), 2), "id"))
test_equal("get by a path that starts with an index", 8, json_get(json_get(doc, "items"), {2, "id"}))
test_equal("get by a path of indexes", 3, json_get(json_parse("[1,[2,3]]"), {2, 2}))
test_equal("get null", JSON_NULL, json_get(doc, "none", "default"))
test_equal("get with the empty path", doc, json_get(doc, {}))
test_equal("get the empty key", "blank", json_get(doc, {""}))
test_equal("missing key", 0, json_get(doc, "nope"))
test_equal("missing key, default", "?", json_get(doc, "nope", "?"))
test_equal("missing in the middle", -1, json_get(doc, {"nope", 1, "id"}, -1))
test_equal("index 0", -1, json_get(doc, {"prices", 0}, -1))
test_equal("index past the end", -1, json_get(doc, {"prices", 3}, -1))
test_equal("negative index", -1, json_get(doc, {"prices", -1}, -1))
test_equal("fractional index", -1, json_get(doc, {"prices", 1.5}, -1))
test_equal("index into an object", -1, json_get(doc, 1, -1))
test_equal("key into an array", -1, json_get(doc, {"prices", "x"}, -1))
test_equal("into a string", -1, json_get(doc, {"coin", 1}, -1))
test_equal("into a number", -1, json_get(5, "x", -1))
test_equal("into an error", -1, json_get(json_parse("{"), "x", -1))
test_equal("first of the same key", 1, json_get(json_parse(`{"a":1,"a":2}`), "a"))

test_equal("keys", {"coin", "prices", "items", "none", ""}, json_keys(doc))
test_equal("keys of an array", {}, json_keys(json_get(doc, "prices")))
test_equal("values of an array", {97250.5, 97301}, json_values(json_get(doc, "prices")))
test_equal("values of an object", {1, 2}, json_values(json_parse(`{"a":1,"b":2}`)))
test_equal("values of a string", {}, json_values("abc"))
test_equal("values of a number", {}, json_values(1))

test_equal("types", {"object", "array", "string", "string", "number", "number", "boolean",
		"boolean", "null", "error", "", "", ""},
	{json_type(doc), json_type(json_array()), json_type("abc"), json_type(""), json_type(1),
	 json_type(1.5), json_type(JSON_TRUE), json_type(JSON_FALSE), json_type(JSON_NULL),
	 json_type(json_parse("")), json_type({"a"}), json_type({-9}), json_type({JSON_ARRAY})})

test_equal("json_bool", {JSON_TRUE, JSON_FALSE, JSON_TRUE}, {json_bool(1), json_bool(0), json_bool(0.5)})
test_equal("json_object", {JSON_OBJECT, {"a"}, {1}}, json_object({"a"}, {1}))
test_equal("json_array", {JSON_ARRAY, {1, 2}}, json_array({1, 2}))

------------------------------------------------------------------ larger

sequence rows = repeat(0, 5000)
for i = 1 to length(rows) do
	rows[i] = json_object({"id", "name", "price", "ok", "tags"},
		{i, sprintf("row %d", i), i / 7, json_bool(remainder(i, 2)), json_array({"a", i, JSON_NULL})})
end for
object big = json_array(rows)
test_true("5000 rows and back", equal(big, json_parse(json_text(big))))
test_true("5000 rows and back, pretty", equal(big, json_parse(json_text(big, 1))))

test_report()

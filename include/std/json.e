--****
-- == JSON
--
-- <<LEVELTOC level=2 depth=4>>
--
-- Reads and writes JSON ([[https://www.rfc-editor.org/rfc/rfc8259|RFC 8259]]).
-- The work is done in C, inside Neuphoria's runtime, so it is fast enough for
-- large files and for live data.
--
-- <eucode>
-- include std/json.e
--
-- object doc = json_parse(`{"coin": "BTC", "prices": [97250.5, 97301]}`)
-- if json_is_error(doc) then
--     printf(2, "bad JSON at %d: %s\n", {doc[2], doc[3]})
-- else
--     ? json_get(doc, {"prices", 2})        -- 97301
--     puts(1, json_get(doc, "coin") & '\n') -- BTC
-- end if
-- </eucode>
--
-- === How JSON Looks in Neuphoria
--
-- Arrays and objects carry a tag that says which they are:
--
-- |= JSON              |= Neuphoria |
-- | object             | ##{JSON_OBJECT, keys, values}##: ##keys## is a sequence of strings and ##values## a sequence of the same length, in the order of the text |
-- | array              | ##{JSON_ARRAY, items}## |
-- | string             | a [[:string]] |
-- | number             | an integer, or an atom if it has a fraction or is out of an integer's range |
-- | true, false, null  | ##JSON_TRUE##, ##JSON_FALSE##, ##JSON_NULL## |
--
-- So ##`{"a": [1, true]}`## is
-- ##{JSON_OBJECT, {"a"}, {{JSON_ARRAY, {1, JSON_TRUE}}}}##.
--
-- For everyday work, [[:json_to_data]] and [[:json_from_data]] turn this form into
-- maps and plain sequences, and back.
--
-- You can work on this form directly, or use the routines below.
-- [[:json_text]] turns it back into text, and ##json_parse(json_text(x))##
-- always equals ##x##.
--
-- **Compare with** ##equal()##. ##JSON_TRUE##, ##JSON_FALSE## and
-- ##JSON_NULL## are sequences, so that they are never mistaken for a number:
-- write ##if equal(v, JSON_TRUE) then##, not ##if v = JSON_TRUE then## or
-- ##if v then##.
--
-- === Constants

namespace json

include std/error.e

constant
	M_JSON_PARSE = 112,
	M_JSON_TEXT  = 113

-- be_json.c has the same values. All tags are negative, so that a sequence
-- which starts with one cannot be a string.

--****
-- Tags, the first element of an object, an array and an error:

public constant
	JSON_OBJECT = -1,
	JSON_ARRAY  = -2,
	JSON_ERROR  = -6

--****
-- Values:

public constant
	JSON_NULL  = {-3},
	JSON_TRUE  = {-4},
	JSON_FALSE = {-5}

--****
-- === Reading and Writing

--**
-- reads JSON text.
--
-- Parameters:
--   # ##text## : a sequence of characters, the JSON text
--
-- Returns:
--   An **object**, the value in the form described above, or if ##text## is
--   not valid JSON, ##{JSON_ERROR, position, message}##. ##position## is the
--   index in ##text## where the problem is (one past the end if the text
--   stops too soon), and ##message## says what is wrong, with the line and
--   column. Test for this with [[:json_is_error]].
--
-- Comments:
--   * Only standard JSON is accepted: no comments, trailing commas or
--     ##NaN##. A byte order mark at the start is ignored.
--   * An escape in a string becomes the character: ##\u00e9## gives ##'é'##.
--   * A file with JSON in it is UTF-8: read it as text, with [[:read_file]]. The
--     bytes of one, such as a message from a socket, have to be decoded first, with
--     [[:utf8_decode]].
--   * A whole number is an integer however it is written, so ##5##, ##5.0##
--     and ##5e0## are all 5. A number out of an integer's range (on 64-bit,
--     beyond about 4.6e18) becomes the nearest atom, which has about 16
--     digits. A number too big for an atom, such as ##1e999##, is an error.
--   * If an object has the same key more than once, every one is kept.
--   * Arrays and objects may nest 1024 deep; deeper is an error.
--
-- Example 1:
-- <eucode>
-- object x = json_parse(`[1, 2.5, "three", null]`)
-- -- x is {JSON_ARRAY, {1, 2.5, "three", JSON_NULL}}
-- </eucode>
--
-- Example 2:
-- <eucode>
-- object x = json_parse("[1, 2")
-- if json_is_error(x) then
--     printf(1, "position %d: %s\n", {x[2], x[3]})
-- end if
-- </eucode>
--
-- See Also:
--   [[:json_is_error]], [[:json_get]], [[:json_text]]

public function json_parse(sequence text)
	return machine_func(M_JSON_PARSE, text)
end function

--**
-- tells whether the result of [[:json_parse]] is an error.
--
-- Parameters:
--   # ##x## : any object
--
-- Returns:
--   An **integer**, 1 if ##x## is ##{JSON_ERROR, position, message}##, else 0.
--
-- See Also:
--   [[:json_parse]]

public function json_is_error(object x)
	if sequence(x) and length(x) = 3 and equal(x[1], JSON_ERROR) then
		return 1
	end if
	return 0
end function

--**
-- writes a value as JSON text.
--
-- Parameters:
--   # ##x## : a value in the form described above
--   # ##pretty## : if not 0, put each item on its own line, indented by four
--     spaces a level. The default is 0, the shortest text.
--
-- Returns:
--   A **sequence** of characters, the JSON text.
--
-- Errors:
--   Stops the program if ##x## is not such a value, with a message that says
--   what is wrong and where. That covers a sequence that is neither tagged
--   nor a string of characters, keys and values of different lengths, an
--   infinity or a NaN, and nesting deeper than 1024. Use [[:json_valid]] first for data that may not be right.
--
-- Comments:
--   Numbers with a fraction are written with the fewest digits that read
--   back as the same number. Characters outside ASCII are written as they
--   are, not as ##\u## escapes.
--
-- Example 1:
-- <eucode>
-- sequence s = json_text(json_object({"name", "sizes"},
--                                    {"box", json_array({3, 4.5})}))
-- -- s is `{"name":"box","sizes":[3,4.5]}`
-- </eucode>
--
-- See Also:
--   [[:json_parse]], [[:json_valid]], [[:json_object]], [[:json_array]]

public function json_text(object x, integer pretty = 0)
	sequence text = machine_func(M_JSON_TEXT, {x, pretty})
	if json_is_error(text) then
		error:crash("json_text: %s", {text[3]})
	end if
	return text
end function

--**
-- tells whether [[:json_text]] can write a value.
--
-- Parameters:
--   # ##x## : any object
--
-- Returns:
--   An **integer**, 1 if ##x## is a value in the form described above, else 0.
--
-- Comments:
--   This does the work of ##json_text##, so it takes as long.
--
-- See Also:
--   [[:json_text]]

public function json_valid(object x)
	return not json_is_error(machine_func(M_JSON_TEXT, {x, 0}))
end function

--****
-- === Looking Inside

--**
-- gets a value from inside an object or array.
--
-- Parameters:
--   # ##x## : a value, usually from [[:json_parse]]
--   # ##path## : where to look. One of:
--     ** a key, such as ##"price"##, if ##x## is an object
--     ** an index, counted from 1, if ##x## is an array
--     ** a sequence of keys and indexes, such as ##{"items", 1, "price"}##,
--        each looked up in what the one before it found
--   # ##default## : what to return if there is no such value. The default is 0.
--
-- Returns:
--   An **object**, the value found, or ##default##.
--
-- Comments:
--   * A value that is there but is ##null## is returned as ##JSON_NULL##, not
--     as ##default##.
--   * If a key is there more than once, the first is used.
--   * The empty path ##{}## gives ##x## itself. For the key ##""##, use ##{""}##.
--   * An error from ##json_parse## has nothing inside, so ##default## is
--     returned.
--
-- Example 1:
-- <eucode>
-- object x = json_parse(`{"items": [{"id": 7, "price": 2.5}]}`)
-- ? json_get(x, {"items", 1, "price"})     -- 2.5
-- ? json_get(x, {"items", 2, "price"}, -1) -- -1
-- ? json_get(json_get(x, "items"), {1, "id"}) -- 7
-- </eucode>
--
-- See Also:
--   [[:json_keys]], [[:json_values]], [[:json_type]]

public function json_get(object x, object path, object default = 0)
	if atom(path) then
		path = {path}
	elsif length(path) and atom(path[1]) and is_object(x) then
		-- An object has no indexes, so this is one key, not a path
		path = {path}
	end if

	for i = 1 to length(path) do
		object step = path[i]
		if atom(step) then
			if not is_array(x) then
				return default
			end if
			x = x[2]
			if not integer(step) or step < 1 or step > length(x) then
				return default
			end if
			x = x[step]
		else
			if not is_object(x) then
				return default
			end if
			integer k = find(step, x[2])
			if k = 0 then
				return default
			end if
			x = x[3][k]
		end if
	end for
	return x
end function

function is_object(object x)
	if sequence(x) and length(x) = 3 then
		return equal(x[1], JSON_OBJECT)
	end if
	return 0
end function

function is_array(object x)
	if sequence(x) and length(x) = 2 then
		return equal(x[1], JSON_ARRAY)
	end if
	return 0
end function

--**
-- names the type of a value.
--
-- Parameters:
--   # ##x## : any object
--
-- Returns:
--   A **sequence**, one of ##"object"##, ##"array"##, ##"string"##,
--   ##"number"##, ##"boolean"##, ##"null"## or ##"error"##, or ##""## if
--   ##x## is none of these.
--
-- Comments:
--   Only the outside of ##x## is looked at. For a string, that means its
--   first element; [[:json_valid]] checks all of a value.
--
-- Example 1:
-- <eucode>
-- switch json_type(x) do
--     case "object" then
--         show_keys(json_keys(x))
--     case "string" then
--         puts(1, x)
-- end switch
-- </eucode>
--
-- See Also:
--   [[:json_valid]], [[:json_is_error]]

public function json_type(object x)
	if atom(x) then
		return "number"
	elsif length(x) = 0 then
		return "string"
	elsif sequence(x[1]) then
		return ""
	elsif x[1] >= 0 then
		return "string"
	elsif is_object(x) then
		return "object"
	elsif is_array(x) then
		return "array"
	elsif equal(x, JSON_NULL) then
		return "null"
	elsif equal(x, JSON_TRUE) or equal(x, JSON_FALSE) then
		return "boolean"
	elsif json_is_error(x) then
		return "error"
	end if
	return ""
end function

--**
-- gets the keys of an object.
--
-- Parameters:
--   # ##x## : a value
--
-- Returns:
--   A **sequence**, the object's keys in order, or ##{}## if ##x## is not an
--   object.
--
-- Example 1:
-- <eucode>
-- sequence keys = json_keys(x), values = json_values(x)
-- for i = 1 to length(keys) do
--     printf(1, "%s: %s\n", {keys[i], json_text(values[i])})
-- end for
-- </eucode>
--
-- See Also:
--   [[:json_values]], [[:json_get]]

public function json_keys(object x)
	if is_object(x) then
		return x[2]
	end if
	return {}
end function

--**
-- gets the values of an object, or the items of an array.
--
-- Parameters:
--   # ##x## : a value
--
-- Returns:
--   A **sequence**, the object's values in the order of [[:json_keys]], or
--   the array's items, or ##{}## if ##x## is neither.
--
-- Example 1:
-- <eucode>
-- sequence prices = json_values(json_get(x, "prices"))
-- for i = 1 to length(prices) do
--     ? prices[i]
-- end for
-- </eucode>
--
-- See Also:
--   [[:json_keys]], [[:json_get]]

public function json_values(object x)
	if is_object(x) then
		return x[3]
	elsif is_array(x) then
		return x[2]
	end if
	return {}
end function

--****
-- === Building Values

--**
-- makes an object.
--
-- Parameters:
--   # ##keys## : a sequence of strings
--   # ##values## : a sequence of as many values
--
-- Returns:
--   A **sequence**, ##{JSON_OBJECT, keys, values}##. With no arguments it is
--   the empty object.
--
-- Errors:
--   Stops the program if ##keys## and ##values## have different lengths.
--
-- Example 1:
-- <eucode>
-- sequence point = json_object({"x", "y"}, {10, 20})
-- puts(1, json_text(point)) -- {"x":10,"y":20}
-- </eucode>
--
-- See Also:
--   [[:json_array]], [[:json_text]]

public function json_object(sequence keys = {}, sequence values = {})
	if length(keys) != length(values) then
		error:crash("json_object: %d keys but %d values", {length(keys), length(values)})
	end if
	return {JSON_OBJECT, keys, values}
end function

--**
-- makes an array.
--
-- Parameters:
--   # ##items## : a sequence of values
--
-- Returns:
--   A **sequence**, ##{JSON_ARRAY, items}##. With no arguments it is the empty
--   array.
--
-- Example 1:
-- <eucode>
-- puts(1, json_text(json_array({1, "two", JSON_NULL}))) -- [1,"two",null]
-- </eucode>
--
-- See Also:
--   [[:json_object]], [[:json_text]]

public function json_array(sequence items = {})
	return {JSON_ARRAY, items}
end function

--**
-- makes ##JSON_TRUE## or ##JSON_FALSE## from the result of a test.
--
-- Parameters:
--   # ##test## : an atom
--
-- Returns:
--   A **sequence**, ##JSON_FALSE## if ##test## is 0, else ##JSON_TRUE##.
--
-- Example 1:
-- <eucode>
-- sequence x = json_object({"in_stock"}, {json_bool(count > 0)})
-- </eucode>

public function json_bool(atom test)
	if test then
		return JSON_TRUE
	end if
	return JSON_FALSE
end function

--****
-- === Maps and JSON

--**
-- turns a value from [[:json_parse]] into maps and plain sequences.
--
-- Parameters:
--   # ##x## : a value in the form described at the top
--
-- Returns:
--   An **object**. An object becomes a map, an array a sequence, true 1 and
--   false 0. ##JSON_NULL## stays as it is. If an object has the same key more
--   than once, the last one counts.
--
-- Comments:
--   This is the easy form to work with. It does not tell 1 from true: where that
--   matters, use the value as ##json_parse## returned it. A string stays a
--   [[:string]], and an array is an ordinary list.
--
-- Example 1:
-- <eucode>
-- map user = json_to_data(json_parse(`{"name": "Ann", "langs": ["en", "fr"]}`))
-- puts(1, user["name"])        -- Ann
-- puts(1, user["langs"][2])    -- fr
-- </eucode>
--
-- See Also:
--   [[:json_from_data]]

public function json_to_data(object x)
	if atom(x) or length(x) = 0 then
		return x
	elsif equal(x[1], JSON_OBJECT) then
		neu:map m = {=>}
		for i = 1 to length(x[2]) do
			m[x[2][i]] = json_to_data(x[3][i])
		end for
		return m
	elsif equal(x[1], JSON_ARRAY) then
		sequence items = x[2]
		for i = 1 to length(items) do
			if sequence(items[i]) then
				items[i] = json_to_data(items[i])
			end if
		end for
		return items
	elsif equal(x, JSON_TRUE) then
		return 1
	elsif equal(x, JSON_FALSE) then
		return 0
	end if
	return x
end function

--**
-- turns maps and plain sequences into the form that [[:json_text]] writes.
--
-- Parameters:
--   # ##x## : an object: a number, a string, a map whose keys are strings, or a list,
--     with more of these in it. Values in the form described at the top can be
--     anywhere in it, and stay as they are.
--
-- Returns:
--   An **object**, for ##json_text##.
--
-- Comments:
--   A [[:string]] becomes a JSON string, and any other sequence an array. So
--   ##"Hi"## is written as ##"Hi"##, ##{72, 105}## as ##[72,105]##, ##""## as ##""##
--   and ##{}## as ##[]##.
--
--   Text that was put together as a list, starting from ##{}## or with
--   ##repeat()##, is not a string, and is written as numbers. Start with ##""##, or
--   put it in a variable of the type ##string##:
--
-- <eucode>
-- string line = repeat('-', 10)
-- json_from_data({"line" => line, "ages" => {31, 45}})
-- </eucode>
--
--   The lists ##{-3}##, ##{-4}## and ##{-5}## are ##JSON_NULL##, ##JSON_TRUE## and
--   ##JSON_FALSE##. Where a list can be one of these, use [[:json_array]].
--
-- Example 1:
-- <eucode>
-- map user = {"name" => "Ann", "langs" => {"en", "fr"}, "admin" => JSON_TRUE}
-- puts(1, json_text(json_from_data(user)))
-- -- {"name":"Ann","langs":["en","fr"],"admin":true}
-- </eucode>
--
-- See Also:
--   [[:json_to_data]], [[:json_array]], [[:json_bool]]

public function json_from_data(object x)
	if neu:map(x) then
		sequence keys = {}, values = {}
		for key => value in x do
			if not sequence(key) then
				error:crash("json_from_data: the key %v is not a string, as keys in JSON are", {key})
			end if
			keys = append(keys, key)
			values = append(values, json_from_data(value))
		end for
		return {JSON_OBJECT, keys, values}
	elsif routine(x) and not atom(x) then
		error:crash("json_from_data: the routine %v has no form in JSON", {x})
	elsif atom(x) or string(x) then
		return x
	elsif find(x, {JSON_NULL, JSON_TRUE, JSON_FALSE}) then
		return x
	elsif length(x) = 2 and equal(x[1], JSON_ARRAY) and sequence(x[2]) then
		return {JSON_ARRAY, items_from_data(x[2])}
	elsif length(x) = 3 and equal(x[1], JSON_OBJECT) and sequence(x[2]) and sequence(x[3]) then
		return {JSON_OBJECT, x[2], items_from_data(x[3])}
	end if
	return {JSON_ARRAY, items_from_data(x)}
end function

function items_from_data(sequence items)
	for i = 1 to length(items) do
		if not atom(items[i]) then
			items[i] = json_from_data(items[i])
		end if
	end for
	return items
end function

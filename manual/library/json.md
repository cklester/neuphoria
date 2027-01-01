<!-- Made from include/std/json.e by source/make_library.neu: change the comments there -->
# JSON

```euphoria
include std/json.e
```

Its namespace is `json`.

Reads and writes JSON ([RFC 8259](https://www.rfc-editor.org/rfc/rfc8259)).
The work is done in C, inside Neuphoria's runtime, so it is fast enough for
large files and for live data.

```euphoria
include std/json.e

object doc = json_parse(`{"coin": "BTC", "prices": [97250.5, 97301]}`)
if json_is_error(doc) then
    printf(2, "bad JSON at %d: %s\n", {doc[2], doc[3]})
else
    ? json_get(doc, {"prices", 2})        -- 97301
    puts(1, json_get(doc, "coin") & '\n') -- BTC
end if
```

- [How JSON Looks in Neuphoria](#how-json-looks-in-neuphoria)
- [Constants](#constants)
- [Reading and Writing](#reading-and-writing): [`json_parse`](#json_parse), [`json_is_error`](#json_is_error), [`json_text`](#json_text), [`json_valid`](#json_valid)
- [Looking Inside](#looking-inside): [`json_get`](#json_get), [`json_type`](#json_type), [`json_keys`](#json_keys), [`json_values`](#json_values)
- [Building Values](#building-values): [`json_object`](#json_object), [`json_array`](#json_array), [`json_bool`](#json_bool)
- [Maps and JSON](#maps-and-json): [`json_to_data`](#json_to_data), [`json_from_data`](#json_from_data)

## How JSON Looks in Neuphoria

Arrays and objects carry a tag that says which they are:

| JSON | Neuphoria |
| --- | --- |
| object | `{JSON_OBJECT, keys, values}`: `keys` is a sequence of strings and `values` a sequence of the same length, in the order of the text |
| array | `{JSON_ARRAY, items}` |
| string | a [string](../language/types.md) |
| number | an integer, or an atom if it has a fraction or is out of an integer's range |
| true, false, null | `JSON_TRUE`, `JSON_FALSE`, `JSON_NULL` |

So `` `{"a": [1, true]}` `` is
`{JSON_OBJECT, {"a"}, {{JSON_ARRAY, {1, JSON_TRUE}}}}`.

For everyday work, [`json_to_data`] and [`json_from_data`] turn this form into
maps and plain sequences, and back.

You can work on this form directly, or use the routines below.
[`json_text`] turns it back into text, and `json_parse(json_text(x))`
always equals `x`.

**Compare with** `equal()`. `JSON_TRUE`, `JSON_FALSE` and
`JSON_NULL` are sequences, so that they are never mistaken for a number:
write `if equal(v, JSON_TRUE) then`, not `if v = JSON_TRUE then` or
`if v then`.

## Constants

Tags, the first element of an object, an array and an error:

`JSON_OBJECT`, `JSON_ARRAY`, `JSON_ERROR`

**Values:**

`JSON_NULL`, `JSON_TRUE`, `JSON_FALSE`

## Reading and Writing

### json_parse

```euphoria
function json_parse(sequence text)
```

Reads JSON text.

**Parameters:**

- `text`: a sequence of characters, the JSON text

**Returns:** An object, the value in the form described above, or if `text` is
not valid JSON, `{JSON_ERROR, position, message}`. `position` is the
index in `text` where the problem is (one past the end if the text
stops too soon), and `message` says what is wrong, with the line and
column. Test for this with [`json_is_error`].

- Only standard JSON is accepted: no comments, trailing commas or
  `NaN`. A byte order mark at the start is ignored.
- An escape in a string becomes the character: `\u00e9` gives `'é'`.
- A file with JSON in it is UTF-8: read it as text, with [`read_file`]. The
  bytes of one, such as a message from a socket, have to be decoded first, with
  [`utf8_decode`].
- A whole number is an integer however it is written, so `5`, `5.0`
  and `5e0` are all 5. A number out of an integer's range (on 64-bit,
  beyond about 4.6e18) becomes the nearest atom, which has about 16
  digits. A number too big for an atom, such as `1e999`, is an error.
- If an object has the same key more than once, every one is kept.
- Arrays and objects may nest 1024 deep; deeper is an error.

**Example 1:**

```euphoria
object x = json_parse(`[1, 2.5, "three", null]`)
-- x is {JSON_ARRAY, {1, 2.5, "three", JSON_NULL}}
```

**Example 2:**

```euphoria
object x = json_parse("[1, 2")
if json_is_error(x) then
    printf(1, "position %d: %s\n", {x[2], x[3]})
end if
```

**See also:** [`json_is_error`], [`json_get`], [`json_text`]

### json_is_error

```euphoria
function json_is_error(object x)
```

Tells whether the result of [`json_parse`] is an error.

**Parameters:**

- `x`: any object

**Returns:** An integer, 1 if `x` is `{JSON_ERROR, position, message}`, else 0.

**See also:** [`json_parse`]

### json_text

```euphoria
function json_text(object x, integer pretty = 0)
```

Writes a value as JSON text.

**Parameters:**

- `x`: a value in the form described above
- `pretty`: if not 0, put each item on its own line, indented by four
  spaces a level. The default is 0, the shortest text.

**Returns:** A sequence of characters, the JSON text.

**Errors:** Stops the program if `x` is not such a value, with a message that says
what is wrong and where. That covers a sequence that is neither tagged
nor a string of characters, keys and values of different lengths, an
infinity or a NaN, and nesting deeper than 1024. Use [`json_valid`] first for data that may not be right.

Numbers with a fraction are written with the fewest digits that read
back as the same number. Characters outside ASCII are written as they
are, not as `\u` escapes.

**Example:**

```euphoria
sequence s = json_text(json_object({"name", "sizes"},
                                   {"box", json_array({3, 4.5})}))
-- s is `{"name":"box","sizes":[3,4.5]}`
```

**See also:** [`json_parse`], [`json_valid`], [`json_object`], [`json_array`]

### json_valid

```euphoria
function json_valid(object x)
```

Tells whether [`json_text`] can write a value.

**Parameters:**

- `x`: any object

**Returns:** An integer, 1 if `x` is a value in the form described above, else 0.

This does the work of `json_text`, so it takes as long.

**See also:** [`json_text`]

## Looking Inside

### json_get

```euphoria
function json_get(object x, object path, object default = 0)
```

Gets a value from inside an object or array.

**Parameters:**

- `x`: a value, usually from [`json_parse`]
- `path`: where to look. One of:
  - a key, such as `"price"`, if `x` is an object
  - an index, counted from 1, if `x` is an array
  - a sequence of keys and indexes, such as `{"items", 1, "price"}`,
    each looked up in what the one before it found
- `default`: what to return if there is no such value. The default is 0.

**Returns:** An object, the value found, or `default`.

- A value that is there but is `null` is returned as `JSON_NULL`, not
  as `default`.
- If a key is there more than once, the first is used.
- The empty path `{}` gives `x` itself. For the key `""`, use `{""}`.
- An error from `json_parse` has nothing inside, so `default` is
  returned.

**Example:**

```euphoria
object x = json_parse(`{"items": [{"id": 7, "price": 2.5}]}`)
? json_get(x, {"items", 1, "price"})     -- 2.5
? json_get(x, {"items", 2, "price"}, -1) -- -1
? json_get(json_get(x, "items"), {1, "id"}) -- 7
```

**See also:** [`json_keys`], [`json_values`], [`json_type`]

### json_type

```euphoria
function json_type(object x)
```

Names the type of a value.

**Parameters:**

- `x`: any object

**Returns:** A sequence, one of `"object"`, `"array"`, `"string"`,
`"number"`, `"boolean"`, `"null"` or `"error"`, or `""` if
`x` is none of these.

Only the outside of `x` is looked at. For a string, that means its
first element; [`json_valid`] checks all of a value.

**Example:**

```euphoria
switch json_type(x) do
    case "object" then
        show_keys(json_keys(x))
    case "string" then
        puts(1, x)
end switch
```

**See also:** [`json_valid`], [`json_is_error`]

### json_keys

```euphoria
function json_keys(object x)
```

Gets the keys of an object.

**Parameters:**

- `x`: a value

**Returns:** A sequence, the object's keys in order, or `{}` if `x` is not an
object.

**Example:**

```euphoria
sequence keys = json_keys(x), values = json_values(x)
for i = 1 to length(keys) do
    printf(1, "%s: %s\n", {keys[i], json_text(values[i])})
end for
```

**See also:** [`json_values`], [`json_get`]

### json_values

```euphoria
function json_values(object x)
```

Gets the values of an object, or the items of an array.

**Parameters:**

- `x`: a value

**Returns:** A sequence, the object's values in the order of [`json_keys`], or
the array's items, or `{}` if `x` is neither.

**Example:**

```euphoria
sequence prices = json_values(json_get(x, "prices"))
for i = 1 to length(prices) do
    ? prices[i]
end for
```

**See also:** [`json_keys`], [`json_get`]

## Building Values

### json_object

```euphoria
function json_object(sequence keys = {}, sequence values = {})
```

Makes an object.

**Parameters:**

- `keys`: a sequence of strings
- `values`: a sequence of as many values

**Returns:** A sequence, `{JSON_OBJECT, keys, values}`. With no arguments it is
the empty object.

**Errors:** Stops the program if `keys` and `values` have different lengths.

**Example:**

```euphoria
sequence point = json_object({"x", "y"}, {10, 20})
puts(1, json_text(point)) -- {"x":10,"y":20}
```

**See also:** [`json_array`], [`json_text`]

### json_array

```euphoria
function json_array(sequence items = {})
```

Makes an array.

**Parameters:**

- `items`: a sequence of values

**Returns:** A sequence, `{JSON_ARRAY, items}`. With no arguments it is the empty
array.

**Example:**

```euphoria
puts(1, json_text(json_array({1, "two", JSON_NULL}))) -- [1,"two",null]
```

**See also:** [`json_object`], [`json_text`]

### json_bool

```euphoria
function json_bool(atom test)
```

Makes `JSON_TRUE` or `JSON_FALSE` from the result of a test.

**Parameters:**

- `test`: an atom

**Returns:** A sequence, `JSON_FALSE` if `test` is 0, else `JSON_TRUE`.

**Example:**

```euphoria
sequence x = json_object({"in_stock"}, {json_bool(count > 0)})
```

## Maps and JSON

### json_to_data

```euphoria
function json_to_data(object x)
```

Turns a value from [`json_parse`] into maps and plain sequences.

**Parameters:**

- `x`: a value in the form described at the top

**Returns:** An object. An object becomes a map, an array a sequence, true 1 and
false 0. `JSON_NULL` stays as it is. If an object has the same key more
than once, the last one counts.

This is the easy form to work with. It does not tell 1 from true: where that
matters, use the value as `json_parse` returned it. A string stays a
[string](../language/types.md), and an array is an ordinary list.

**Example:**

```euphoria
map user = json_to_data(json_parse(`{"name": "Ann", "langs": ["en", "fr"]}`))
puts(1, user["name"])        -- Ann
puts(1, user["langs"][2])    -- fr
```

**See also:** [`json_from_data`]

### json_from_data

```euphoria
function json_from_data(object x)
```

Turns maps and plain sequences into the form that [`json_text`] writes.

**Parameters:**

- `x`: an object: a number, a string, a map whose keys are strings, or a list,
  with more of these in it. Values in the form described at the top can be
  anywhere in it, and stay as they are.

**Returns:** An object, for `json_text`.

A [string](../language/types.md) becomes a JSON string, and any other sequence an array. So
`"Hi"` is written as `"Hi"`, `{72, 105}` as `[72,105]`, `""` as `""`
and `{}` as `[]`.

Text that was put together as a list, starting from `{}` or with
`repeat()`, is not a string, and is written as numbers. Start with `""`, or
put it in a variable of the type `string`:

```euphoria
string line = repeat('-', 10)
json_from_data({"line" => line, "ages" => {31, 45}})
```

The lists `{-3}`, `{-4}` and `{-5}` are `JSON_NULL`, `JSON_TRUE` and
`JSON_FALSE`. Where a list can be one of these, use [`json_array`].

**Example:**

```euphoria
map user = {"name" => "Ann", "langs" => {"en", "fr"}, "admin" => JSON_TRUE}
puts(1, json_text(json_from_data(user)))
-- {"name":"Ann","langs":["en","fr"],"admin":true}
```

**See also:** [`json_to_data`], [`json_array`], [`json_bool`]

[`json_array`]: #json_array
[`json_bool`]: #json_bool
[`json_from_data`]: #json_from_data
[`json_get`]: #json_get
[`json_is_error`]: #json_is_error
[`json_keys`]: #json_keys
[`json_object`]: #json_object
[`json_parse`]: #json_parse
[`json_text`]: #json_text
[`json_to_data`]: #json_to_data
[`json_type`]: #json_type
[`json_valid`]: #json_valid
[`json_values`]: #json_values
[`read_file`]: io.md#read_file
[`utf8_decode`]: unicode.md#utf8_decode

<!-- Made from include/std/net/url.e by source/make_library.neu: change the comments there -->
# URLs

```euphoria
include std/net/url.e
```

Its namespace is `url`.

Takes the address of a page apart, and puts text in one. A URL holds only a few signs: others
are written as a percent sign and two hexadecimal digits, `%26` for `&`.

This file has a `decode` and an `encode`, as `std/base64.e` does. Write `url:decode` and
`url:encode` if you include both.

- [Taking a URL apart](#taking-a-url-apart): [`parse_querystring`](#parse_querystring), [`parse`](#parse)
- [Text in a URL](#text-in-a-url): [`encode`](#encode), [`decode`](#decode)

## Taking a URL apart

### parse_querystring

```euphoria
function parse_querystring(object query_string)
```

Makes a map of the part of a URL after the question mark.

**Parameters:**

- `query_string`: such as `"name=Ann&age=18"`. Pairs can have `&` or `;` between them.

**Returns:** A map of [`std/map.e`] from names to values, which are all texts. They are decoded, as [`decode`] does. A name
without `=` has the value `""`. If a name is there several times, the last one counts. For an
atom the map is empty.

**Example:**

```euphoria
include std/map.e
include std/net/url.e

map:map asked = parse_querystring("name=Ann&city=Small+Town")
? map:get(asked, "name")  -- "Ann"
? map:get(asked, "city")  -- "Small Town"
```

**See also:** [`parse`], [`param`]

### The parts of a URL

Use these with what [`parse`] returns.

| Name | Meaning |
| --- | --- |
| `URL_PROTOCOL` | The protocol, without the colon |
| `URL_HOSTNAME` | The name or the address of the computer |
| `URL_PORT` | The port, a number |
| `URL_PATH` | The path, from its slash on |
| `URL_USER` | The name of the user |
| `URL_PASSWORD` | The password |
| `URL_QUERY_STRING` | What is after the question mark |

#### parse

```euphoria
function parse(sequence url, integer querystring_also=0)
```

Takes a URL of any protocol apart.

**Parameters:**

- `url`: the URL
- `querystring_also`: 1 to get the query as a map, which [`parse_querystring`] makes. With 0 it
  is a text.

**Returns:** `{protocol, computer, port, path, user, password, query}`, or 0 if there is no colon in
`url`. A part that is missing is 0, and so is a port that is not a whole number from 1 to 65535.

The parts are as they are in the URL: only a map is decoded. A part after `#` stays at the end
of the query, or of the path if there is no query.

**Example:**

```euphoria
sequence parts = parse("http://ann:secret@example.com:8080/index.html?page=2")
? parts[URL_PROTOCOL]      -- "http"
? parts[URL_HOSTNAME]      -- "example.com"
? parts[URL_PORT]          -- 8080
? parts[URL_PATH]          -- "/index.html"
? parts[URL_USER]          -- "ann"
? parts[URL_PASSWORD]      -- "secret"
? parts[URL_QUERY_STRING]  -- "page=2"

? parse("ftp://example.com")
-- {"ftp", "example.com", 0, 0, 0, 0, 0}
```

**See also:** [`parse_querystring`], [`parse_url`]

## Text in a URL

### encode

```euphoria
function encode(sequence what, sequence spacecode="+")
```

Writes a text so that it can be a part of a URL.

**Parameters:**

- `what`: the text, in any language
- `spacecode`: what to write for a space. `"+"` is right in a query; use `"%20"` in a path.

**Returns:** The text, in which only letters from A to Z and digits are as they were. For each other sign
it has the bytes of its UTF-8, such as `%C3%A9` for é.

Encode each value on its own, and then put `=` and `&` between them.

**Example:**

```euphoria
? encode("Fred & Ethel")         -- "Fred+%26+Ethel"
? encode("Fred & Ethel", "%20")  -- "Fred%20%26%20Ethel"
? encode("café")                 -- "caf%C3%A9"
```

**See also:** [`decode`]

### decode

```euphoria
function decode(sequence what)
```

Gives the text that a part of a URL stands for.

**Parameters:**

- `what`: the part

**Returns:** The text, in which `+` has become a space, and `%` with two hexadecimal digits the sign that
it stands for. A `%` without them stays.

**Example:**

```euphoria
? decode("Fred+%26+Ethel")  -- "Fred & Ethel"
? decode("caf%C3%A9")       -- "café"
? decode("100%")            -- "100%"
```

**See also:** [`encode`]

[`decode`]: #decode
[`encode`]: #encode
[`param`]: net-server.md#param
[`parse_querystring`]: #parse_querystring
[`parse_url`]: net-common.md#parse_url
[`parse`]: #parse
[`std/map.e`]: map.md

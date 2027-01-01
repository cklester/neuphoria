<!-- Made from include/std/net/url.e by source/make_library.neu: change the comments there -->
# URLs

```euphoria
include std/net/url.e
```

Its namespace is `url`.

- [Parsing](#parsing): [`parse_querystring`](#parse_querystring)
- [URL Parse Accessor Constants](#url-parse-accessor-constants): [`parse`](#parse)
- [URL encoding and decoding](#url-encoding-and-decoding): [`encode`](#encode), [`decode`](#decode)

## Parsing

### parse_querystring

```euphoria
function parse_querystring(object query_string)
```

Parse a query string into a map

**Parameters:**

- `query_string`: Query string to parse

**Returns:** [`map`] containing the key/value pairs

**Example:**

```euphoria
map qs = parse_querystring("name=John&age=18")
printf(1, "%s is %s years old\n", { map:get(qs, "name"), map:get(qs, "age) })
```

## URL Parse Accessor Constants

Use with the result of [`parse`].

**Notes:** If the host name, port, path, username, password or query string are not part of the
URL they will be returned as an integer value of zero.

| Name | Meaning |
| --- | --- |
| `URL_PROTOCOL` | The protocol of the URL |
| `URL_HOSTNAME` | The hostname of the URL |
| `URL_PORT` | The TCP port that the URL will connect to |
| `URL_PATH` | The protocol-specific pathname of the URL |
| `URL_USER` | The username of the URL |
| `URL_PASSWORD` | The password the URL |
| `URL_QUERY_STRING` | The HTTP query string |

### parse

```euphoria
function parse(sequence url, integer querystring_also=0)
```

Parse a URL returning its various elements.

**Parameters:**

- `url`: URL to parse
- `querystring_also`: Parse the query string into a map also?

**Returns:** A multi-element sequence containing:

- protocol
- host name
- port
- path
- user name
- password
- query string

Or, zero if the URL could not be parsed.

**Notes:** If the host name, port, path, username, password or query string are not part of the
URL they will be returned as an integer value of zero. So is a port that is not
a whole number from 1 to 65535.

**Example:**

```euphoria
sequence parsed =
      parse("http://user:pass@www.debian.org:80/index.html?name=John&age=39")
-- parsed is
-- {
--     "http",
--     "www.debian.org",
--     80,
--     "/index.html",
--     "user",
--     "pass",
--     "name=John&age=39"
-- }
```

## URL encoding and decoding

### encode

```euphoria
function encode(sequence what, sequence spacecode="+")
```

Converts all non-alphanumeric characters in a string to their
percent-sign hexadecimal representation, or plus sign for
spaces.

**Parameters:**

- `what`: the string to encode
- `spacecode`: what to insert in place of a space

**Returns:** A sequence, the encoded string.

`spacecode` defaults to `+` as it is more correct, however, some sites
want `%20` as the space encoding.

**Example:**

```euphoria
puts(1, encode("Fred & Ethel"))
-- Prints "Fred+%26+Ethel"
```

**See also:** [`decode`]

### decode

```euphoria
function decode(sequence what)
```

Convert all encoded entities to their decoded counter parts

**Parameters:**

- `what`: what value to decode

**Returns:** A decoded sequence. The entities are the UTF-8 of characters of any language.

**Example:**

```euphoria
puts(1, decode("Fred+%26+Ethel"))
-- Prints "Fred & Ethel"
```

**See also:** [`encode`]

[`decode`]: #decode
[`encode`]: #encode
[`map`]: map.md#map
[`parse`]: #parse

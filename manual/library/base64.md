<!-- Made from include/std/base64.e by source/make_library.neu: change the comments there -->
# Base64: bytes as letters

```euphoria
include std/base64.e
```

Its namespace is `base64`.

Writes any bytes with letters, digits, `+` and `/` only. That is how a picture gets into an
email, or a key into a text file. Every three bytes become four characters.

```euphoria
include std/base64.e

? base64:encode("Hello!")       -- "SGVsbG8h"
? base64:decode("SGVsbG8h")     -- "Hello!"
```

`std/net/url.e` has a `decode` and an `encode` as well. Write `base64:encode` and
`base64:decode` if your program includes both. This is not a way to keep something secret:
everybody can read it.

## Routines

### encode

```euphoria
function encode(sequence in, integer wrap_column = 0)
```

Writes bytes as base64.

**Parameters:**

- `in`: the bytes, numbers from 0 to 255. For text in any language, use [`utf8_encode`] on it
  first.
- `wrap_column`: how long a line can be. The default is 0: all in one line. Email wants lines of
  76 at most.

**Returns:** A **string**. Lines are separated by `"\r\n"`, and there is none after the last one.

**Errors:** Something else than bytes is an error.

**Example:**

```euphoria
include std/unicode.e

? base64:encode({0, 255, 16})                  -- "AP8Q"
? base64:encode(utf8_encode("Zoë"))            -- "Wm/Dqw=="
```

**See also:** [`decode`]

### decode

```euphoria
function decode(sequence in)
```

Reads bytes that are written as base64. Ends of lines, spaces and tabs in it do not matter.

**Parameters:**

- `in`: the text

**Returns:** A **sequence** of bytes, or -1 if the text is not base64. For text in any language, use
[`utf8_decode`] on the bytes.

Some web addresses have a form of base64 with `-` and `_`. Put `+` and `/` in their place first, and
add `=` until the length can be divided by 4.

**Example:**

```euphoria
? base64:decode("AP8Q")         -- {0,255,16}
? base64:decode("not base64!")  -- -1
```

**See also:** [`encode`]

[`decode`]: #decode
[`encode`]: #encode
[`utf8_decode`]: unicode.md#utf8_decode
[`utf8_encode`]: unicode.md#utf8_encode

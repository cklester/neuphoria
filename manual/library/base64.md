<!-- Made from include/std/base64.e by source/make_library.neu: change the comments there -->
# Base64: bytes as letters

```euphoria
include std/base64.e
```

Its namespace is `base64`.

Base64 is used to encode binary data into an ASCII string; this allows
binary data to be transmitted using media designed to transmit text data only.
See [Base64](https://en.wikipedia.org/wiki/Base64) and the RFC 2045 standard for more
information.

## Routines

### encode

```euphoria
function encode(sequence in, integer wrap_column = 0)
```

Encodes to base64.

**Parameters:**

- `in`: a sequence of bytes, integers from 0 to 255. Make bytes of text in
  other languages than English with [`utf8_encode`] of `std/unicode.e` first.
- `wrap_column`: column to wrap the base64 encoded message to;
  defaults to `0` which is do not wrap

**Returns:** A sequence, a base64 encoded sequence representing `in`.

**Example:**

```euphoria
puts(1, encode( "Hello Euphoria!") )
--> SGVsbG8gRXVwaG9yaWEh
```

### decode

```euphoria
function decode(sequence in)
```

Decodes from base64.

**Parameters:**

- `in`: must be a simple sequence of length `4` to `76` .

**Returns:** A sequence of bytes, base256 decode of passed sequence if the length of
the data to decode is a multiple of `4` and a valid Base64 code.
Otherwise, -1 is returned.

The calling program is expected to strip newlines and so on before calling.

[`utf8_encode`]: unicode.md#utf8_encode

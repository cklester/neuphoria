<!-- Made from include/std/net/common.e by source/make_library.neu: change the comments there -->
# Internet addresses

```euphoria
include std/net/common.e
```

Its namespace is `common`.

## IP Address Handling

### is_inetaddr

```euphoria
function is_inetaddr(sequence address)
```

Checks if x is an IP address in the form (#.#.#.#[:#])

**Parameters:**

- `address`: the address to check

**Returns:** An integer, 1 if x is an inetaddr, 0 if it is not

Some ip validation algorithms do not allow 0.0.0.0. We do here because
many times you will want to bind to 0.0.0.0. However, you cannot connect
to 0.0.0.0 of course.

With sockets, normally binding to 0.0.0.0 means bind to all interfaces
that the computer has.

### parse_ip_address

```euphoria
function parse_ip_address(sequence address, integer port = -1)
```

Converts a text "address:port" into {"address", port} format.

**Parameters:**

- `address`: ip address to connect, optionally with :PORT at the end
- `port`: optional, if not specified you may include :PORT in
  the address parameter otherwise the default port 80 is used.

If `port` is supplied, it overrides any ":PORT" value in the input
address.

**Returns:** A sequence, of two elements: "address" and integer port number.

**Example:**

```euphoria
addr = parse_ip_address("11.1.1.1") --> {"11.1.1.1", 80} -- default port
addr = parse_ip_address("11.1.1.1:110") --> {"11.1.1.1", 110}
addr = parse_ip_address("11.1.1.1", 345) --> {"11.1.1.1", 345}
```

## URL Parsing

`URL_ENTIRE`, `URL_PROTOCOL`, `URL_HTTP_DOMAIN`, `URL_HTTP_PATH`, `URL_HTTP_QUERY`, `URL_MAIL_ADDRESS`, `URL_MAIL_USER`, `URL_MAIL_DOMAIN`, `URL_MAIL_QUERY`

### parse_url

```euphoria
function parse_url(sequence url)
```

Parse a common URL. Currently supported URLs are http(s), ftp(s), gopher(s) and mailto.

**Parameters:**

- `url`: url to be parsed

**Returns:** A sequence, containing the URL details. You should use the `URL_` constants
to access the values of the returned sequence. You should first check the
protocol ([`URL_PROTOCOL`]) that was returned as the data contained in the
return value can be of different lengths.

On a parse error, -1 will be returned.

**Example:**

```euphoria
object url_data = parse_url("http://john.com/index.html?name=jeff")
-- url_data = {
--     "http://john.com/index.html?name=jeff", -- URL_ENTIRE
--     "http",          -- URL_PROTOCOL
--     "john.com",      -- URL_DOMAIN
--     "/index.html",   -- URL_PATH
--     "?name=jeff"     -- URL_QUERY
-- }

url_data = parse_url("mailto:john@mail.doe.com?subject=Hello%20John%20Doe")
-- url_data = {
--   "mailto:john@mail.doe.com?subject=Hello%20John%20Doe",
--   "mailto",
--   "john@mail.doe.com",
--   "john",
--   "mail.doe.com",
--   "?subject=Hello%20John%20Doe"
-- }
```

[`URL_PROTOCOL`]: #url-parsing

<!-- Made from include/std/net/common.e by source/make_library.neu: change the comments there -->
# Internet addresses

```euphoria
include std/net/common.e
```

Its namespace is `common`.

Takes the address of a computer, such as `"127.0.0.1:8080"`, and that of a page apart.

## Addresses of computers

These are for IPv4, as all of [`std/socket.e`] is.

### is_inetaddr

```euphoria
function is_inetaddr(sequence address)
```

Tells whether a text is the address of a computer: four numbers from 0 to 255 with dots
between them, and perhaps a colon and a port.

**Parameters:**

- `address`: the text

**Returns:** 1 if it is one, or 0.

`0.0.0.0` counts too. A server takes it to mean every address that the computer has. The
size of the port is not looked at.

**Example:**

```euphoria
? is_inetaddr("127.0.0.1")       -- 1
? is_inetaddr("127.0.0.1:8080")  -- 1
? is_inetaddr("300.0.0.1")       -- 0
? is_inetaddr("localhost")       -- 0
```

**See also:** [`host_by_name`]

### parse_ip_address

```euphoria
function parse_ip_address(sequence address, integer port = -1)
```

Takes an address and its port apart.

**Parameters:**

- `address`: the address, which can have a colon and a port at its end
- `port`: the port. If you give one from 0 to 65535, it counts, and not the one in `address`.

**Returns:** `{address, port}`. The port is 80 if there is none, or none that can be used. The address
itself is not checked.

**Example:**

```euphoria
? parse_ip_address("11.1.1.1")           -- {"11.1.1.1", 80}
? parse_ip_address("11.1.1.1:110")       -- {"11.1.1.1", 110}
? parse_ip_address("11.1.1.1:110", 345)  -- {"11.1.1.1", 345}
```

**See also:** [`is_inetaddr`]

## Addresses of pages

[`parse`] of `std/net/url.e` does more: it takes a port, a user name and a password apart
too, and knows any protocol.

What [`parse_url`] returns. The part at 3 is the computer or the whole mail address, depending
on the protocol.

| Name | Meaning |
| --- | --- |
| `URL_ENTIRE` | The whole address |
| `URL_PROTOCOL` | The protocol, without the colon |
| `URL_HTTP_DOMAIN` | The computer, with its port if there is one |
| `URL_HTTP_PATH` | The path, from its slash on |
| `URL_HTTP_QUERY` | The query, from its question mark on |
| `URL_MAIL_ADDRESS` | With `mailto:`, the mail address |
| `URL_MAIL_USER` | With `mailto:`, what is before the `@` |
| `URL_MAIL_DOMAIN` | With `mailto:`, what is after the `@` |
| `URL_MAIL_QUERY` | With `mailto:`, the query, from its question mark on |

### parse_url

```euphoria
function parse_url(sequence url)
```

Takes the address of a page, or of mail, apart.

**Parameters:**

- `url`: the address. It has to start with `http:`, `https:`, `ftp:`, `ftps:`, `gopher:`,
  `gophers:` or `mailto:`.

**Returns:** A sequence of texts, or -1 if it is no such address.

- For `mailto:`, six: the whole, the protocol, the mail address, the user, the computer and the
  query.
- For the others, five: the whole, the protocol, the computer with its port, the path and the
  query. The path is `"/"` if there is none.

A query starts with its question mark. It is empty if there is none.

**Example:**

```euphoria
sequence page = parse_url("http://john.com/index.html?name=jeff")
? page[URL_PROTOCOL]      -- "http"
? page[URL_HTTP_DOMAIN]   -- "john.com"
? page[URL_HTTP_PATH]     -- "/index.html"
? page[URL_HTTP_QUERY]    -- "?name=jeff"

sequence mail = parse_url("mailto:john@mail.doe.com?subject=Hello")
? mail[URL_MAIL_ADDRESS]  -- "john@mail.doe.com"
? mail[URL_MAIL_USER]     -- "john"
? mail[URL_MAIL_DOMAIN]   -- "mail.doe.com"
? mail[URL_MAIL_QUERY]    -- "?subject=Hello"

? parse_url("john.com")   -- -1
```

**See also:** [`parse`]

[`host_by_name`]: net-dns.md#host_by_name
[`is_inetaddr`]: #is_inetaddr
[`parse_url`]: #parse_url
[`parse`]: datetime.md#parse
[`std/socket.e`]: socket.md

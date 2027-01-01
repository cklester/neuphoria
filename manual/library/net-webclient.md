<!-- Made from include/std/net/webclient.e by source/make_library.neu: change the comments there -->
# Web client: HTTPS and WebSockets

```euphoria
include std/net/webclient.e
```

Its namespace is `web`.

HTTP, HTTPS and WebSocket (`ws://` and `wss://`) clients, made with
[libcurl](https://curl.se/libcurl/).

libcurl is not part of Neuphoria: this file uses the system's.

- Linux has it in nearly every installation (`libcurl.so.4`; the
  package is called `libcurl4`, `libcurl4t64` or `libcurl`).
- macOS has it. Homebrew's (`brew install curl`) is used first, if
  there is one, because it is newer.
- Windows does not have it. Download curl for Windows from
  <https://curl.se/windows/> and put `libcurl-x64.dll` next to your
  program, or in a folder on `PATH`.

Without libcurl a program that includes this file still starts:
[`web_available`] returns 0, and every request returns an error value.

WebSockets need a libcurl that was built with them. That is usual from
version 8.11 on; before that they were an experiment that most builds left
out. [`ws_available`] tells.

- [Coming from Euphoria 4](#coming-from-euphoria-4)
- [Text](#text)
- [Waiting](#waiting)
- [Errors](#errors)
- [Security](#security)
- [Constants](#constants)
- [What libcurl can do](#what-libcurl-can-do): [`web_available`](#web_available), [`web_info`](#web_info), [`ws_available`](#ws_available), [`is_error`](#is_error)
- [libcurl's options](#libcurls-options): [`curl_setopt`](#curl_setopt), [`curl_getinfo`](#curl_getinfo)
- [Settings](#settings): [`set_ca_file`](#set_ca_file), [`set_verify_certificates`](#set_verify_certificates)
- [HTTP requests](#http-requests): [`http_request`](#http_request), [`http_get`](#http_get), [`http_post`](#http_post), [`http_download`](#http_download), [`http_header`](#http_header)
- [WebSockets](#websockets): [`ws_connect`](#ws_connect), [`ws_recv`](#ws_recv), [`ws_send`](#ws_send), [`ws_close`](#ws_close)

## Coming from Euphoria 4

This file takes the place of Euphoria 4's `std/net/http.e`, which had no
HTTPS. To move a program to it, mind these differences:

- An answer is `{status, headers, body}`, not `{headers, body}`. The
  status line is no longer the first of the headers.
- A failure is `{code, message}`, not a negative integer. Test for it with
  [`is_error`].
- The arguments of `http_get` and `http_post` after the headers are not
  the most redirects to follow and the timeout, but the timeout only.
- To send no headers, leave them out or give `{}`, not 0.
- `http_post` sends a form of `{name, value}` pairs or bytes. It does not
  make `multipart/form-data`.
- There is no `set_proxy_server`: libcurl reads the environment variables
  `http_proxy` and `https_proxy`.

## Text

Text is characters of any language on the side of the program, and UTF-8 on the
network. The `Content-Type` decides which data is text: `text/*`, JSON, XML,
JavaScript and the fields of a form. Such an answer comes as characters, and such
data is encoded when it is sent, also when no `Content-Type` is given. Any other
data, such as a picture, is a sequence of bytes both ways. An answer in another
character set than UTF-8, which is rare, stays bytes too.

To get the bytes of an answer whatever its type is, use [`http_download`].

## Waiting

A request waits for its answer, but only the task that made it does: the
others go on meanwhile. In a program without tasks nothing is different.

To make several requests at once, or one that does not hold up a program's
window, start them as jobs with [`async`] of `std/async.e`. When such a
job is cancelled, its request stops and returns `CANCELLED`, which is an
error value like the others here.

```euphoria
atom a = async(http_get, {url_a, {}, 30})
atom b = async(http_get, {url_b, {}, 30})
sequence answers = wait_all({a, b})
```

The same goes for WebSockets: [`ws_connect`], [`ws_send`] and
[`ws_close`] let the other tasks go on while they wait, and [`ws_recv`]
never waits. Several tasks can use one WebSocket: a message is sent whole
before the next one starts.

## Errors

Any function here that can fail returns an **error value** when it does:
`{code, message}`, where `code` is negative and `message` says in
English what went wrong. [`is_error`] tells an error value from a result.
A code from -1 down to -999 is a libcurl error code with its sign changed
(-28: timed out; see `CURLE_...` in `std/net/curl.e`). The others are `WEB_ERR_...`.

An answer with a status such as 404 is not an error here: the server was
reached, and it answered.

## Security

The server's certificate and host name are checked for `https://` and
`wss://`. Leave it so: see [`set_verify_certificates`]. Redirects are
followed only to `http://` and `https://` addresses, never to
`file://` or anything else libcurl can open.

## Constants

| Name | Meaning |
| --- | --- |
| `WEB_ERR_NO_LIBRARY` | libcurl was not found, or could not be started |
| `WEB_ERR_NO_WEBSOCKETS` | This libcurl was built without WebSockets |
| `WEB_ERR_BAD_ARGUMENT` | An argument cannot be sent: a URL or header with a line break, say |
| `WEB_ERR_CLOSED` | The WebSocket is closed, or was never open |
| `WEB_ERR_FILE` | The file of [`http_download`] cannot be written |

| Name | Meaning |
| --- | --- |
| `HTTP_STATUS` | The index of the status, such as 200, in an answer |
| `HTTP_HEADERS` | The index of the headers in an answer |
| `HTTP_BODY` | The index of the body in an answer; for [`http_download`], of its size |

| Name | Meaning |
| --- | --- |
| `WS_TEXT` | A WebSocket text message |
| `WS_BINARY` | A WebSocket binary message |
| `WS_CLOSE` | The WebSocket was closed |

## What libcurl can do

### web_available

```euphoria
function web_available()
```

Tells whether libcurl was found, so that requests can work.

**Returns:** An integer, 1 if it was and 0 if not.

**See also:** [`ws_available`], [`web_info`]

### web_info

```euphoria
function web_info()
```

Describes the libcurl that was found.

**Returns:** A sequence, `{version, tls, protocols}`, or an error value.
`version` is text such as `"8.19.0"`, `tls` the name of the library
that does its encryption (`""` if it has none), and `protocols` a list
of the protocols it was built with, such as `"https"` and `"wss"`.

**Example:**

```euphoria
sequence info = web_info()
if not is_error(info) then
    printf(1, "libcurl %s with %s\n", {info[1], info[2]})
end if
```

### ws_available

```euphoria
function ws_available(integer secure = 1)
```

Tells whether libcurl was found and has WebSockets.

**Parameters:**

- `secure`: an integer. 1 (the default) asks about `wss://`, 0
  about `ws://`.

**Returns:** An integer, 1 if it has them and 0 if not.

**See also:** [`ws_connect`]

### is_error

```euphoria
function is_error(object x)
```

Tells an error value from a result.

**Parameters:**

- `x`: an object that a function of this file returned

**Returns:** An integer, 1 if `x` is an error value, `{code, message}`, and
0 if it is not.

**Example:**

```euphoria
sequence r = http_get("https://example.com/")
if is_error(r) then
    puts(2, r[2] & "\n")
end if
```

## libcurl's options

`curl_easy_setopt` and `curl_easy_getinfo` take a C argument whose type
depends on the option. These two functions work it out. They are for
programs that use `std/net/curl.e` themselves; the functions further down
need no options.

### curl_setopt

```euphoria
function curl_setopt(atom h, integer option, object value)
```

Sets an option of a libcurl handle, with the C type that the option takes.

**Parameters:**

- `h`: an atom, a handle from `curl_easy_init`
- `option`: an integer, one of the `CURLOPT_...` constants of `std/net/curl.e`
- `value`: an object: a number, an address, or, for an option that
  takes a string or a blob, a sequence of bytes

**Returns:** An integer, `CURLE_OK` (0) or a libcurl error code.

libcurl copies a string, except that of `CURLOPT_POSTFIELDS`. It would
keep the address of a string that is gone when this function returns, so
give that option the address of memory you allocated, or use
`CURLOPT_COPYPOSTFIELDS`.

**Example:**

```euphoria
if curl_setopt(h, CURLOPT_URL, "https://example.com/") != CURLE_OK then
    puts(2, "cannot set the URL\n")
end if
```

### curl_getinfo

```euphoria
function curl_getinfo(atom h, integer info)
```

Gets information about a libcurl handle's last transfer.

**Parameters:**

- `h`: an atom, a handle from `curl_easy_init`
- `info`: an integer, one of the `CURLINFO_...` constants of `std/net/curl.e`

**Returns:** An object: a number, a string for those that are one (0 when there
is none), or an address. If libcurl does not know `info`, an error value.

**Example:**

```euphoria
object status = curl_getinfo(h, CURLINFO_RESPONSE_CODE)
```

## Settings

### set_ca_file

```euphoria
procedure set_ca_file(sequence path)
```

Sets a file of certificate authorities to trust.

**Parameters:**

- `path`: a sequence, the name of a file of certificates in PEM form,
  or `""` for what libcurl trusts by itself, which is the default

Use this for a server whose certificate your own authority signed, rather
than turning the checks off.

**See also:** [`set_verify_certificates`]

### set_verify_certificates

```euphoria
procedure set_verify_certificates(integer on)
```

Turns the check of the server's certificate off or on.

**Parameters:**

- `on`: an integer, 1 to check it, which is the default, or 0 not to

Without this check, anyone between you and the server can read and change
all that is sent, passwords included. Turn it off only to experiment with
a server of your own; [`set_ca_file`] is the better way for that too.

## HTTP requests

### http_request

```euphoria
function http_request(sequence method, sequence url, sequence headers = {}, sequence body = "", atom timeout = 30)
```

Makes an HTTP or HTTPS request.

**Parameters:**

- `method`: a sequence, such as `"GET"` or `"PUT"`
- `url`: a sequence, the address, with `http://` or `https://`
- `headers`: a sequence, headers to send, each `{name, value}`
- `body`: a sequence to send: characters if it is text, or else bytes. See
  *Text* above.
- `timeout`: an atom, the seconds the whole request may take; 0
  for no limit

**Returns:** A sequence, `{status, headers, body}`, or an error value (see
[`is_error`]).

- `status` is the server's answer, such as 200 or 404.
- `headers` is a list of `{name, value}`, with the names in lower
  case.
- `body` is a sequence of characters if the answer is text, or else of
  bytes. See *Text* above.

Redirects are followed, up to ten, for GET, HEAD and POST. Another method,
and a GET or HEAD with a body, gets the redirect itself (status 301, 302,
303, 307 or 308) as its answer.

A redirect can lead to another host. libcurl does not send the headers
`Authorization` and `Cookie` there, but it does send any others you
gave, such as `X-Api-Key`.

Only the current task waits for the answer. A program with a window must
not call this from the loop that draws it: see *Waiting* above.

Connections are kept open for the next request to the same server.

Compression of the body is undone.

**Example:**

```euphoria
sequence r = http_request("DELETE", "https://example.com/notes/7",
    {{"Authorization", "Bearer " & token}})
if is_error(r) then
    puts(2, r[2] & "\n")
elsif r[HTTP_STATUS] = 204 then
    puts(1, "deleted\n")
end if
```

**See also:** [`http_get`], [`http_post`], [`http_header`]

### http_get

```euphoria
function http_get(sequence url, sequence headers = {}, atom timeout = 30)
```

Gets the resource at an address.

**Parameters:**

- `url`: a sequence, the address, with `http://` or `https://`
- `headers`: a sequence, headers to send, each `{name, value}`
- `timeout`: an atom, the seconds the whole request may take

**Returns:** A sequence, `{status, headers, body}`, or an error value. See
[`http_request`].

**Example:**

```euphoria
include std/net/webclient.e

sequence r = http_get("https://example.com/")
if is_error(r) then
    puts(2, "failed: " & r[2] & "\n")
else
    printf(1, "status %d, %d bytes\n", {r[HTTP_STATUS], length(r[HTTP_BODY])})
end if
```

**See also:** [`http_post`], [`http_request`]

### http_post

```euphoria
function http_post(sequence url, sequence data, sequence headers = {}, atom timeout = 30)
```

Sends data to an address.

**Parameters:**

- `url`: a sequence, the address, with `http://` or `https://`
- `data`: a sequence, either text or bytes to send, or the fields
  of a form, each `{name, value}`, which are encoded
- `headers`: a sequence, headers to send, each `{name, value}`
- `timeout`: an atom, the seconds the whole request may take

**Returns:** A sequence, `{status, headers, body}`, or an error value. See
[`http_request`].

The data is sent as `application/x-www-form-urlencoded`, unless
`headers` has a `Content-Type`.

**Example 1:**

```euphoria
sequence r = http_post("https://example.com/login",
    {{"name", "euphoria"}, {"city", "Small Town"}})
```

**Example 2:**

```euphoria
sequence r = http_post("https://example.com/api", `{"price": 5}`,
    {{"Content-Type", "application/json"}})
```

**See also:** [`http_get`], [`http_request`]

### http_download

```euphoria
function http_download(sequence url, sequence filename, object progress = -1, sequence headers = {}, atom timeout = 0)
```

Gets the resource at an address and writes it to a file.

**Parameters:**

- `url`: a sequence, the address, with `http://` or `https://`
- `filename`: a sequence, the file. One that is there is replaced.
- `progress`: a procedure to call about
  ten times a second, or -1, the default, for none. It gets the number of
  bytes that have arrived, and the number there will be, or -1 if the
  server did not tell.
- `headers`: a sequence, headers to send, each `{name, value}`
- `timeout`: an atom, the seconds the whole download may take, or 0,
  the default, for no limit

**Returns:** A sequence, `{status, headers, size}`, where `size` is the number
of bytes written, or an error value. See [`http_request`].

The file is made only by a download that is complete and has a status from
200 to 299. Until then the data is in a file of the same name with
`.part` at the end, which is deleted if the download fails or is
cancelled.

**Example:**

```euphoria
procedure show(atom received, atom total)
    if total > 0 then
        percent = floor(100 * received / total)
    end if
end procedure

atom job = async(http_download,
    {url, "map.png", show, {}, 0})
-- and when the user has had enough:
cancel(job)
```

**See also:** [`http_get`], [`http_request`]

### http_header

```euphoria
function http_header(sequence response, sequence name)
```

Finds a header in an answer.

**Parameters:**

- `response`: a sequence that [`http_request`], [`http_get`] or
  [`http_post`] returned
- `name`: a sequence, the header's name, in upper or lower case

**Returns:** An object, the header's value, or 0 if there is no such header. If
it is there more than once, the first.

**Example:**

```euphoria
object t = http_header(r, "Content-Type") -- "text/html; charset=UTF-8"
```

## WebSockets

### ws_connect

```euphoria
function ws_connect(sequence url, sequence headers = {}, atom timeout = 30)
```

Opens a WebSocket.

**Parameters:**

- `url`: a sequence, the address, with `ws://` or `wss://`
- `headers`: a sequence, headers to send, each `{name, value}`
- `timeout`: an atom, the seconds that connecting may take

**Returns:** An object, an integer greater than 0 that stands for the WebSocket,
or an error value (see [`is_error`]). The error is
`WEB_ERR_NO_WEBSOCKETS` when libcurl was built without them.

Only the current task waits for the connection. To connect without
holding up a window, do it in a job: see *Waiting* above.

**Example:**

```euphoria
object ws = ws_connect("wss://example.com/prices")
if is_error(ws) then
    puts(2, ws[2] & "\n")
    abort(1)
end if
```

**See also:** [`ws_recv`], [`ws_send`], [`ws_close`], [`ws_available`]

### ws_recv

```euphoria
function ws_recv(integer ws)
```

Receives a message from a WebSocket, if one has arrived. It never waits.

**Parameters:**

- `ws`: an integer from [`ws_connect`]

**Returns:** An object:

- 0 if no whole message has arrived yet
- `{WS_TEXT, characters}` or `{WS_BINARY, bytes}`, a message
- `{WS_CLOSE, {code, reason}}` if the WebSocket was closed; `code`
  is 1000 for a normal end, 1005 if the server gave none, and 1006 if
  the connection just ended
- an error value (see [`is_error`]). The WebSocket is of no more use
  then.

Call it often, such as once for each frame that you draw, and until it
returns 0, because several messages may have arrived since the last time.

A message in several parts is returned as one, when its last part is
there. A server's pings are answered while this function runs, which is
one more reason to call it often: a server may hang up on a client that
does not answer.

After `WS_CLOSE` or an error, call [`ws_close`] to free the WebSocket.

**Example:**

```euphoria
object m = ws_recv(ws)
while sequence(m) do
    if is_error(m) or m[1] = WS_CLOSE then
        connected = 0
        exit
    end if
    show(m[2])
    m = ws_recv(ws)
end while
```

**See also:** [`ws_connect`], [`ws_send`]

### ws_send

```euphoria
function ws_send(integer ws, sequence data, integer kind = WS_TEXT, atom timeout = 10)
```

Sends a message through a WebSocket.

**Parameters:**

- `ws`: an integer from [`ws_connect`]
- `data`: a sequence of characters, or of bytes if `kind` is
  `WS_BINARY`
- `kind`: an integer, `WS_TEXT` (the default) or `WS_BINARY`
- `timeout`: an atom, the seconds to wait for a network that is too
  busy to take the message, and for messages that other tasks are sending

**Returns:** An object, 0 if the message was sent or an error value (see
[`is_error`]). The WebSocket is of no more use after an error from
libcurl, since a part of the message may have been sent.

Most often the message goes at once. When it cannot, only the current task
waits. If that is a job, and it is cancelled while a part of the message
may have been sent, the WebSocket is of no more use either.

**Example:**

```euphoria
object e = ws_send(ws, `{"subscribe": "BTC-USD"}`)
if is_error(e) then
    puts(2, e[2] & "\n")
end if
```

**See also:** [`ws_connect`], [`ws_recv`]

### ws_close

```euphoria
procedure ws_close(integer ws, integer code = 1000, sequence reason = "", atom timeout = 1)
```

Closes a WebSocket and frees it.

**Parameters:**

- `ws`: an integer from [`ws_connect`]
- `code`: an integer, the reason as a number: 1000 for a normal end,
  or 3000 to 4999 for your own
- `reason`: a sequence, the reason as text, at most 123 bytes
- `timeout`: an atom, the seconds to wait for the server's answer.
  Messages that arrive in that time are lost.

Nothing happens if `ws` was closed with this procedure before.

Only the current task waits. For the others the WebSocket is closed as
soon as this is called. A message that one of them is sending may still be
finished within `timeout`.

A job that was cancelled does not wait: it hangs up.

**See also:** [`ws_connect`]

[`async`]: async.md#async
[`http_download`]: #http_download
[`http_get`]: #http_get
[`http_header`]: #http_header
[`http_post`]: #http_post
[`http_request`]: #http_request
[`is_error`]: #is_error
[`set_ca_file`]: #set_ca_file
[`set_verify_certificates`]: #set_verify_certificates
[`web_available`]: #web_available
[`web_info`]: #web_info
[`ws_available`]: #ws_available
[`ws_close`]: #ws_close
[`ws_connect`]: #ws_connect
[`ws_recv`]: #ws_recv
[`ws_send`]: #ws_send

<!-- Made from include/std/net/server.e by source/make_library.neu: change the comments there -->
# Web server

```euphoria
include std/net/server.e
```

Its namespace is `server`.

Makes a program that answers web browsers and other programs over HTTP.

```euphoria
include std/net/server.e

function hello(map request)
    return "Hello, " & param(request, "name")
end function

route("GET /hello/:name", hello)
serve(8080)
```

Run it, and open `http://127.0.0.1:8080/hello/Ann` in a browser.

- [How it works](#how-it-works)
- [The request](#the-request)
- [The reply](#the-reply)
- [Text](#text)
- [Security](#security)
- [When a handler fails](#when-a-handler-fails)
- [Routes](#routes): [`route`](#route)
- [WebSockets](#websockets): [`websocket`](#websocket)
- [Files and checks](#files-and-checks): [`static_files`](#static_files), [`before_each`](#before_each), [`error_pages`](#error_pages)
- [Reading a request](#reading-a-request): [`param`](#param), [`param_list`](#param_list), [`header`](#header), [`cookie`](#cookie), [`uploaded_file`](#uploaded_file), [`json_body`](#json_body)
- [Making a reply](#making-a-reply): [`escape_html`](#escape_html), [`html_reply`](#html_reply), [`text_reply`](#text_reply), [`json_reply`](#json_reply), [`redirect_reply`](#redirect_reply), [`error_reply`](#error_reply), [`file_reply`](#file_reply), [`with_header`](#with_header), [`set_cookie`](#set_cookie), [`receive_message`](#receive_message), [`send_message`](#send_message), [`send_to_all`](#send_to_all), [`visitors_of`](#visitors_of)
- [Running](#running): [`start_server`](#start_server), [`stop_server`](#stop_server), [`serve`](#serve), [`wait_for_server`](#wait_for_server)

## How it works

[`route`] says which function answers which address. The function, called a
**handler**, gets the request as a map and returns the reply. [`serve`]
waits for requests and calls the handlers.

Each connection is a job of [`std/async.e`], so a handler can wait for a
timer, another web site or a task while the server answers others. A handler
that calculates for a long time without waiting holds up everyone: call
`task_yield` in its loop.

## The request

| Key | Value |
| --- | --- |
| `"method"` | such as `"GET"` or `"POST"` |
| `"path"` | the address without the part after the question mark, decoded: `"/hello/Ann"` |
| `"target"` | the address as it was sent |
| `"params"` | a map of the parts of the path that the route names |
| `"query"` | a map of what comes after the question mark |
| `"form"` | a map of the fields of a form that was sent |
| `"files"` | a sequence of the files that were sent with a form: see [`uploaded_file`] |
| `"headers"` | a map; its keys are in lower case. See [`header`] |
| `"cookies"` | a map |
| `"body"` | a sequence of bytes, what was sent, as it was sent. [`utf8_decode`] makes text of it, and [`json_body`] reads it as JSON |
| `"address"` | the IP address of the visitor |

[`param`] reads a value from `"params"`, `"query"` or `"form"`, and does
not mind if it is missing.

## The reply

A handler can return

- a **sequence of characters**, sent as plain text
- a map, sent as JSON: `return {"name" => "Ann", "age" => 30}`
- a **status number**, such as 404
- what [`html_reply`], [`json_reply`], [`text_reply`], [`file_reply`],
  [`redirect_reply`] or [`error_reply`] returned.

Such a reply is a map with the keys `"status"`, `"headers"` and `"body"`.
The body is a sequence of bytes, as it will be sent: `html_reply` and the
others have made UTF-8 of their text. A program that makes a map of its own can
send other data in this way, such as a picture, and uses [`utf8_encode`] for text.
So that they are not mistaken for one, send data that has a `"status"` with
`json_reply`.

## Text

Text is characters of any language on the side of the program, and UTF-8 on the
side of the visitor. The server converts addresses, forms, cookies, messages of
a [`websocket`] and the replies above. What a visitor sends can hold bytes that
are not text: each becomes `REPLACEMENT_CHARACTER`.

## Security

- Pages of other sites cannot open a [`websocket`] of this server.
- What a visitor sends can be anything. Put it in a page only through
  [`escape_html`], or a visitor could add a program of their own to the page.
  A plain sequence is sent as text, not as a page, for this reason.
- The server only answers this computer until you say otherwise: see
  `"address"` in [`serve`].
- It speaks HTTP, not HTTPS. For a public site put a program such as Caddy or
  nginx in front of it, which does the encryption.

## When a handler fails

An error in a handler, such as a subscript that is out of bounds, does not
stop the server. Its visitor gets a short page without details and the status
500, which [`error_pages`] can replace. A [`websocket`] is closed with the
code 1011. The others notice nothing.

What went wrong, and where, is written to the error output of the program:

```text
2026-12-24 10:15:02 error in GET /orders/7
subscript value 9 is out of bounds, reading from a sequence of length 3
    at shop.neu:41 in show_order()
```

The same goes for a job that a handler started with [`async`] and did not
wait for, from the start of the server on, unless the program has its own
[`on_job_error`].

A handler that fails half way leaves what it has done so far. If it must not
leave a file open or a list half changed, use `try ... finally`. Some
errors still end the program, such as no memory left, or a mistake inside a C
library. So run a public server under something that starts it again, such as
systemd or Docker.

## Routes

### route

```euphoria
procedure route(sequence pattern, object handler)
```

Says which function answers which address.

**Parameters:**

- `pattern`: a sequence, the method, a space and the path, such as
  `"GET /users/:id"`. A part that starts with a colon matches anything up
  to the next slash. A last part that starts with a star matches all the
  rest, slashes too: `"GET /docs/*page"`.
- `handler`: a function that gets the
  request and returns the reply. Both are described above.

A path without such parts is looked for first, and then the others, in the
order in which they were added.

A `GET` route also answers `HEAD`. An address that no route has gets a
404 reply, and one that has routes for other methods only a 405.

**Example:**

```euphoria
function show_user(map request)
    return "User number " & param(request, "id")
end function
route("GET /users/:id", show_user)
```

**See also:** [`param`], [`static_files`], [`serve`]

## WebSockets

A page can keep a connection open, over which it and the program send each
other messages at any time:

```euphoria
procedure talk(atom visitor, map request)
    while 1 do
        object message = receive_message(visitor)
        if atom(message) then
            exit -- the page was closed
        end if
        send_to_all("/chat", message)
    end while
end procedure
websocket("/chat", talk)
```

In the page:

```text
const chat = new WebSocket("ws://" + location.host + "/chat");
chat.onmessage = event => show(event.data);
chat.send("Hello");
```

- Sending never waits. What a visitor cannot take yet is kept, and one who
  leaves too much of it is sent away, so nobody holds up the others.
- Any web page that somebody has open could try to connect to a server on their
  computer or in their network. The server only lets its own pages in: see
  `"origins"` in [`websocket`]. Programs, which are not web pages, can
  always connect.

### websocket

```euphoria
procedure websocket(sequence path, object handler, neu:map options = {=>})
```

Lets web pages open a WebSocket at an address.

**Parameters:**

- `path`: a sequence, the path. It can have parts such as `:room`, as in
  [`route`].
- `handler`: a procedure that gets the
  visitor, an atom, and the request. The connection is closed when the
  procedure returns.
- `options`: a map
- `"origins"` => a sequence of the sites whose pages may connect, such as
  `{"https://example.com"}`, or `"*"` for all. By default only pages
  from this server may, and only if they were opened by an IP address, by
  `localhost` or by the computer's own name. A site with a name of its own
  must be given here.
- `"max_message"` => the most bytes in one message from a visitor. The
  default is 1 MB. A visitor who sends more is disconnected.
- `"max_waiting"` => the most bytes that are kept for a visitor who does
  not take them. The default is 4 MB.

A handler runs for each visitor, as a job of [`std/async.e`]. A visitor who
sends nothing is asked now and then whether they are still there, after as
many seconds as the server's `"timeout"`.

**See also:** [`receive_message`], [`send_message`], [`send_to_all`]

## Files and checks

### static_files

```euphoria
procedure static_files(sequence prefix, sequence folder, map options = {=>})
```

Makes the files in a folder available.

**Parameters:**

- `prefix`: a sequence, the path under which they appear, such as
  `"/images"`, or `"/"`
- `folder`: a sequence, the folder
- `options`: a map
- `"list"` => 1 shows what is in a folder that has no `index.html`
- `"max_age"` => the seconds for which a browser may use its copy
  without asking whether the file has changed. The default is 0.

Routes come first, so `static_files("/", "public")` can stand beside them.

Files and folders whose names start with a dot are never sent, nor is
anything outside the folder, unless a link in it leads there.

**Example:**

```euphoria
static_files("/", "public")   -- public/index.html, public/style.css, ...
```

**See also:** [`file_reply`]

### before_each

```euphoria
procedure before_each(object handler)
```

Has a function look at every request before its handler does.

**Parameters:**

- `handler`: a function that gets the
  request. It returns the request, to let it go on, or a reply, which then
  goes to the visitor at once.

The function may add to the request: the handler gets what it returned. This
is the place to find out who the visitor is.

**Example:**

```euphoria
function check_login(map request)
    if equal(request["path"], "/login") then
        return request
    end if
    object user = user_of_session(cookie(request, "session"))
    if atom(user) then
        return redirect_reply("/login")
    end if
    request["user"] = user
    return request
end function
before_each(check_login)
```

### error_pages

```euphoria
procedure error_pages(object handler)
```

Has a function make the pages that tell of an error, such as 404.

**Parameters:**

- `handler`: a function with three

**Parameters:** the request, the status number and a message in English. It
returns the reply.

The function is called when no route matches, and for a handler that
returned a status number of 400 or more, or failed (500). It is not called for something
that is not a proper request, since there is no request to give it.

**Example:**

```euphoria
function on_error(map request, integer status, sequence message)
    return html_reply(page("Sorry", escape_html(message)), status)
end function
error_pages(on_error)
```

## Reading a request

### param

```euphoria
function param(neu:map request, sequence name, object otherwise = "")
```

Reads a value from the address or from a form.

**Parameters:**

- `request`: a map, the request
- `name`: a sequence
- `otherwise`: an object, what to return if there is no such value. The
  default is an empty sequence.

**Returns:** An object, the value, which is always text: use `to_number` if you need
a number. The named parts of the path come first, then what is after the
question mark, then the form.

**Example:**

```euphoria
-- GET /search?q=maps&page=2
sequence q = param(request, "q")
atom page = to_number(param(request, "page", "1"))
```

**See also:** [`param_list`], [`json_body`]

### param_list

```euphoria
function param_list(neu:map request, sequence name)
```

Reads all the values that have the same name, as a list of ticked boxes sends
them.

**Returns:** A sequence of sequences, which is empty if there is none.

**Example:**

```euphoria
-- GET /pick?color=red&color=blue
? param_list(request, "color")  -- {"red", "blue"}
```

**See also:** [`param`]

### header

```euphoria
function header(neu:map request, sequence name, object otherwise = "")
```

Reads a header.

**Parameters:**

- `request`: a map, the request
- `name`: a sequence, in upper or lower case
- `otherwise`: an object, what to return if there is no such header

**Example:**

```euphoria
sequence browser = header(request, "User-Agent")
```

### cookie

```euphoria
function cookie(neu:map request, sequence name, object otherwise = "")
```

Reads a cookie.

**Parameters:**

- `request`: a map, the request
- `name`: a sequence
- `otherwise`: an object, what to return if there is no such cookie

**See also:** [`set_cookie`]

### uploaded_file

```euphoria
function uploaded_file(neu:map request, sequence name)
```

Finds a file that was sent with a form.

**Parameters:**

- `request`: a map, the request
- `name`: a sequence, the name of the field in the form

**Returns:** A map, or 0 if there is no such file. Its keys are `"name"`, the field;
`"filename"`, without any folder; `"type"`, such as `"image/png"`; and
`"data"`, the bytes.

The form needs `method="post" enctype="multipart/form-data"`. A field that
takes several files has several entries in `request["files"]`.

The file name comes from the visitor. Do not save a file under it: make a
name of your own.

**Example:**

```euphoria
object photo = uploaded_file(request, "photo")
if map(photo) then
    write_file("photos/" & new_name() & ".png", photo["data"], BINARY_MODE)
end if
```

### json_body

```euphoria
function json_body(neu:map request, object otherwise = 0)
```

Reads the JSON that was sent.

**Parameters:**

- `request`: a map, the request
- `otherwise`: an object, what to return if there is none or it is not
  proper JSON. The default is 0.

**Returns:** An object, as [`json_to_data`] makes it: a map for an object, and a
sequence for an array.

**Example:**

```euphoria
object order = json_body(request)
if not map(order) or not has(order, "item") then
    return 400
end if
```

**See also:** [`json_reply`]

## Making a reply

### escape_html

```euphoria
function escape_html(sequence s)
```

Makes text safe to put in a web page.

**Returns:** A sequence, in which `<`, `>`, `&` and both kinds of quotes are
written so that a browser shows them, and never takes them for a part of the
page.

**Example:**

```euphoria
return html_reply("<h1>Hello, " & escape_html(param(request, "name")) & "</h1>")
```

### html_reply

```euphoria
function html_reply(sequence page, integer status = 200)
```

Makes a reply that is a web page.

**Parameters:**

- `page`: a sequence of characters, the HTML
- `status`: an integer, 200 by default

**Example:**

```euphoria
return html_reply("<!doctype html><title>Hi</title><h1>Hello</h1>")
```

**See also:** [`escape_html`]

### text_reply

```euphoria
function text_reply(sequence text, integer status = 200)
```

Makes a reply that is plain text.

**Parameters:**

- `text`: a sequence of characters
- `status`: an integer, 200 by default

### json_reply

```euphoria
function json_reply(object value, integer status = 200)
```

Makes a reply that is JSON.

**Parameters:**

- `value`: an object, a value as [`json_from_data`] takes it, or one in
  the form of [`std/json.e`]
- `status`: an integer, 200 by default

**Example:**

```euphoria
return json_reply({"id" => 7, "tags" => {"new", "blue"}}, 201)
```

**See also:** [`json_body`]

### redirect_reply

```euphoria
function redirect_reply(sequence address, integer status = 303)
```

Makes a reply that sends the browser to another address.

**Parameters:**

- `address`: a sequence, a path on this server or a whole address
- `status`: an integer, 303 by default, which suits the answer to a form.
  Use 301 if the page has moved for good.

Do not send a visitor to an address that came with the request without
checking it: it could lead to someone else's site.

### error_reply

```euphoria
function error_reply(integer status, sequence message = "")
```

Makes a reply that is a small page about an error.

**Parameters:**

- `status`: an integer, such as 404
- `message`: a sequence, what to tell the visitor, as plain text. By
  default it is a short sentence that suits the status.

### file_reply

```euphoria
function file_reply(sequence path, sequence download = "")
```

Makes a reply that is a file.

**Parameters:**

- `path`: a sequence, the file. It must not come from the visitor: for a
  folder of files use [`static_files`], which checks the name.
- `download`: a sequence, the name under which the browser should save the
  file. By default it is empty, and the browser shows the file if it can.

**Returns:** A map, the reply. It is a 404 reply if there is no such file.

The file is read as it is sent, so it can be larger than the memory.

### with_header

```euphoria
function with_header(neu:map reply, sequence name, sequence value)
```

Adds a header to a reply.

**Returns:** A map, the reply with the header. The one it was given does not change.

**Example:**

```euphoria
return with_header(html_reply(page), "Cache-Control", "no-store")
```

### set_cookie

```euphoria
function set_cookie(neu:map reply, sequence name, sequence value, neu:map options = {=>})
```

Adds a cookie to a reply: a value that the browser keeps, and sends with every
request from then on.

**Parameters:**

- `reply`: a map, the reply
- `name`: a sequence of letters and digits
- `value`: a sequence of characters, short: browsers keep about 4000
- `options`: a map
- `"max_age"` => the seconds to keep it. Without it, the browser forgets
  the cookie when it closes. 0 deletes it.
- `"secure"` => 1 to send it over HTTPS only. Use this on a public site.
- `"scripts"` => 1 to let JavaScript in the page read it
- `"path"` => the part of the site it is for. The default is `"/"`.
- `"same_site"` => `"Strict"`, `"None"`, or the default, `"Lax"`,
  which keeps other sites from sending a form in the visitor's name

**Returns:** A map, the reply with the cookie. The one it was given does not change.

The visitor can read and change a cookie. For a login, keep a [`random_token`] in
it, and what belongs to that token on the server. `demo/net/login.neu` does that.

**Example:**

```euphoria
return set_cookie(redirect_reply("/"), "theme", "dark", {"max_age" => 365 * 86400})
```

### receive_message

```euphoria
function receive_message(atom visitor, atom seconds = 0)
```

Waits for the next message from a visitor of a WebSocket.

**Parameters:**

- `visitor`: an atom, which the handler got
- `seconds`: an atom, how long to wait at most. By default there is no
  limit.

**Returns:** An object:

- a sequence, the message: characters if it was sent as text, or bytes if it
  was sent as binary data
- 0 if the visitor has left, or the server stops
- -1 if no message came in time

**See also:** [`send_message`], [`websocket`]

### send_message

```euphoria
function send_message(atom visitor, sequence message, integer binary = 0)
```

Sends a message to a visitor of a WebSocket.

**Parameters:**

- `visitor`: an atom, which the handler got
- `message`: a sequence of characters, or of bytes if `binary` is 1
- `binary`: an integer, 1 to send it as binary data. The page then gets a
  `Blob` or an `ArrayBuffer` rather than a string.

**Returns:** An integer, 1, or 0 if the visitor has left or the server stops.

This does not wait, so 1 does not mean that the message has arrived.

**Example:**

```euphoria
while send_message(visitor, json_text(readings())) do
    wait_for(after(0.5))
end while
```

**See also:** [`send_to_all`], [`receive_message`]

### send_to_all

```euphoria
procedure send_to_all(sequence path, sequence message, atom except = 0, integer binary = 0)
```

Sends a message to everyone who is connected to a WebSocket.

**Parameters:**

- `path`: a sequence, the path as it was given to [`websocket`]
- `message`: a sequence, as for [`send_message`]
- `except`: an atom, a visitor who should not get it
- `binary`: an integer, 1 to send it as binary data

**See also:** [`send_message`], [`visitors_of`]

### visitors_of

```euphoria
function visitors_of(sequence path)
```

Tells who is connected to a WebSocket.

**Parameters:**

- `path`: a sequence, the path as it was given to [`websocket`]

**Returns:** A sequence of visitors, for [`send_message`].

**See also:** [`send_to_all`]

## Running

### start_server

```euphoria
function start_server(integer port = 8080, neu:map options = {=>})
```

Starts a server and returns, so that the program can do other things as well.

**Parameters:**

- `port`: an integer, or 0 to have the system choose one that is free
- `options`: a map, as for [`serve`]

**Returns:** An integer, the port, or 0 if it cannot be used: most often another
program uses it already.

The server works while the program waits with [`wait_for`] or calls
`task_yield`. A program has one server at a time.

**Example:**

```euphoria
if start_server(8080) = 0 then
    puts(2, "Port 8080 is in use\n")
    abort(1)
end if
while 1 do
    collect_prices()
    wait_for(after(60))
end while
```

**See also:** [`serve`], [`stop_server`]

### stop_server

```euphoria
procedure stop_server()
```

Stops the server. Requests that are being answered are finished first, and
WebSockets are closed.

A handler can call this too. `serve` then returns.

### serve

```euphoria
procedure serve(integer port = 8080, neu:map options = {=>})
```

Answers requests until [`stop_server`] is called or the program is stopped.

**Parameters:**

- `port`: an integer. The address in a browser is then
  `http://127.0.0.1:8080`, with this number at its end.
- `options`: a map
- `"address"` => `"0.0.0.0"` to answer other computers too. The default
  is `"127.0.0.1"`, this computer only.
- `"log"` => 0 not to show a line for each request
- `"max_body"` => the most bytes that a visitor may send at once. The
  default is 10 MB. Larger requests get a 413 reply.
- `"max_connections"` => how many visitors may be connected at the same
  time. The default is 1000. More of them wait.
- `"timeout"` => how many seconds a visitor may take to send a request,
  or leave a connection unused. The default is 30.

The program stops with a message if the port cannot be used.

**Example:**

```euphoria
serve(8080, {"address" => "0.0.0.0", "log" => 0})
```

**See also:** [`route`], [`start_server`]

### wait_for_server

```euphoria
procedure wait_for_server()
```

Waits until a server that [`start_server`] started has stopped.

**See also:** [`stop_server`]

[`async`]: async.md#async
[`error_pages`]: #error_pages
[`error_reply`]: #error_reply
[`escape_html`]: #escape_html
[`file_reply`]: #file_reply
[`header`]: #header
[`html_reply`]: #html_reply
[`json_body`]: #json_body
[`json_from_data`]: json.md#json_from_data
[`json_reply`]: #json_reply
[`json_to_data`]: json.md#json_to_data
[`on_job_error`]: async.md#on_job_error
[`param_list`]: #param_list
[`param`]: #param
[`random_token`]: rand.md#random_token
[`receive_message`]: #receive_message
[`redirect_reply`]: #redirect_reply
[`route`]: #route
[`send_message`]: #send_message
[`send_to_all`]: #send_to_all
[`serve`]: #serve
[`set_cookie`]: #set_cookie
[`start_server`]: #start_server
[`static_files`]: #static_files
[`std/async.e`]: async.md
[`std/json.e`]: json.md
[`stop_server`]: #stop_server
[`text_reply`]: #text_reply
[`uploaded_file`]: #uploaded_file
[`utf8_decode`]: unicode.md#utf8_decode
[`utf8_encode`]: unicode.md#utf8_encode
[`visitors_of`]: #visitors_of
[`wait_for`]: async.md#wait_for
[`websocket`]: #websocket

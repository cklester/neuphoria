--****
-- == Web Server
--
-- <<LEVELTOC level=2 depth=4>>
--
-- Makes a program that answers web browsers and other programs over HTTP.
--
-- <eucode>
-- include std/net/server.e
--
-- function hello(map request)
--     return "Hello, " & param(request, "name")
-- end function
--
-- route("GET /hello/:name", routine_id("hello"))
-- serve(8080)
-- </eucode>
--
-- Run it, and open ##http:~//127.0.0.1:8080/hello/Ann## in a browser.
--
-- === How it works
--
-- [[:route]] says which function answers which address. The function, called a
-- **handler**, gets the request as a map and returns the reply. [[:serve]]
-- waits for requests and calls the handlers.
--
-- Each connection is a job of [[:std/async.e]], so a handler can wait for a
-- timer, another web site or a task while the server answers others. A handler
-- that calculates for a long time without waiting holds up everyone: call
-- ##task_yield## in its loop.
--
-- === The request
--
-- |= Key         |= Value |
-- | ##"method"##  | such as ##"GET"## or ##"POST"## |
-- | ##"path"##    | the address without the part after the question mark, decoded: ##"/hello/Ann"## |
-- | ##"target"##  | the address as it was sent |
-- | ##"params"##  | a map of the parts of the path that the route names |
-- | ##"query"##   | a map of what comes after the question mark |
-- | ##"form"##    | a map of the fields of a form that was sent |
-- | ##"files"##   | a sequence of the files that were sent with a form: see [[:uploaded_file]] |
-- | ##"headers"## | a map; its keys are in lower case. See [[:header]] |
-- | ##"cookies"## | a map |
-- | ##"body"##    | a sequence of bytes, what was sent, as it was sent |
-- | ##"address"## | the IP address of the visitor |
--
-- [[:param]] reads a value from ##"params"##, ##"query"## or ##"form"##, and does
-- not mind if it is missing.
--
-- === The reply
--
-- A handler can return
-- * a **sequence of bytes**, sent as plain text
-- * a **map**, sent as JSON: ##return {"name" => "Ann", "age" => 30}##
-- * a **status number**, such as 404
-- * what [[:html_reply]], [[:json_reply]], [[:text_reply]], [[:file_reply]],
--   [[:redirect_reply]] or [[:error_reply]] returned.
--
-- Such a reply is a map with the keys ##"status"##, ##"headers"## and ##"body"##.
-- So that they are not mistaken for one, send data that has a ##"status"## with
-- ##json_reply##.
--
-- === Security
--
-- * Pages of other sites cannot open a [[:websocket]] of this server.
-- * What a visitor sends can be anything. Put it in a page only through
--   [[:escape_html]], or a visitor could add a program of their own to the page.
--   A plain sequence is sent as text, not as a page, for this reason.
-- * The server only answers this computer until you say otherwise: see
--   ##"address"## in [[:serve]].
-- * It speaks HTTP, not HTTPS. For a public site put a program such as Caddy or
--   nginx in front of it, which does the encryption.
--
-- === When a handler fails
--
-- An error in a handler, such as a subscript that is out of bounds, does not
-- stop the server. Its visitor gets a short page without details and the status
-- 500, which [[:error_pages]] can replace. A [[:websocket]] is closed with the
-- code 1011. The others notice nothing.
--
-- What went wrong, and where, is written to the error output of the program:
--
-- {{{
-- 2026-12-24 10:15:02 error in GET /orders/7
-- subscript value 9 is out of bounds, reading from a sequence of length 3
--     at shop.neu:41 in show_order()
-- }}}
--
-- The same goes for a job that a handler started with [[:async]] and did not
-- wait for, from the start of the server on, unless the program has its own
-- [[:on_job_error]].
--
-- A handler that fails half way leaves what it has done so far. If it must not
-- leave a file open or a list half changed, use ##try ... finally##. Some
-- errors still end the program, such as no memory left, or a mistake inside a C
-- library. So run a public server under something that starts it again, such as
-- systemd or Docker.

namespace server

include std/async.e
include std/base64.e as base64
include std/data.e as data
include std/datetime.e as dt
include std/dll.e
include std/error.e
include std/filesys.e as fs
include std/io.e as io
include std/json.e
include std/machine.e
include std/socket.e as sock

constant
	M_ROUTINE_INFO = 114,
	M_JSON_TEXT = 113

constant REASONS = {
	100 => "Continue",
	101 => "Switching Protocols",
	200 => "OK",
	201 => "Created",
	202 => "Accepted",
	204 => "No Content",
	206 => "Partial Content",
	301 => "Moved Permanently",
	302 => "Found",
	303 => "See Other",
	304 => "Not Modified",
	307 => "Temporary Redirect",
	308 => "Permanent Redirect",
	400 => "Bad Request",
	401 => "Unauthorized",
	403 => "Forbidden",
	404 => "Not Found",
	405 => "Method Not Allowed",
	406 => "Not Acceptable",
	408 => "Request Timeout",
	409 => "Conflict",
	410 => "Gone",
	411 => "Length Required",
	413 => "Content Too Large",
	414 => "URI Too Long",
	415 => "Unsupported Media Type",
	416 => "Range Not Satisfiable",
	417 => "Expectation Failed",
	422 => "Unprocessable Content",
	426 => "Upgrade Required",
	429 => "Too Many Requests",
	431 => "Request Header Fields Too Large",
	500 => "Internal Server Error",
	501 => "Not Implemented",
	502 => "Bad Gateway",
	503 => "Service Unavailable",
	505 => "HTTP Version Not Supported"
}

constant EXPLAINED = {
	400 => "The server could not understand the request.",
	401 => "Please log in first.",
	403 => "You may not see this.",
	404 => "There is nothing at this address.",
	405 => "This address cannot be used in this way.",
	408 => "The request took too long to arrive.",
	413 => "That is more than this server accepts at once.",
	429 => "Too many requests. Please try again later.",
	500 => "The server had a problem and could not answer.",
	503 => "The server is busy. Please try again later."
}

constant TYPES = {
	"html" => "text/html; charset=utf-8",
	"htm" => "text/html; charset=utf-8",
	"css" => "text/css; charset=utf-8",
	"js" => "text/javascript; charset=utf-8",
	"mjs" => "text/javascript; charset=utf-8",
	"json" => "application/json",
	"map" => "application/json",
	"txt" => "text/plain; charset=utf-8",
	"md" => "text/plain; charset=utf-8",
	"csv" => "text/csv; charset=utf-8",
	"xml" => "application/xml",
	"svg" => "image/svg+xml",
	"png" => "image/png",
	"jpg" => "image/jpeg",
	"jpeg" => "image/jpeg",
	"gif" => "image/gif",
	"webp" => "image/webp",
	"avif" => "image/avif",
	"ico" => "image/x-icon",
	"bmp" => "image/bmp",
	"woff" => "font/woff",
	"woff2" => "font/woff2",
	"ttf" => "font/ttf",
	"otf" => "font/otf",
	"mp3" => "audio/mpeg",
	"ogg" => "audio/ogg",
	"wav" => "audio/wav",
	"mp4" => "video/mp4",
	"webm" => "video/webm",
	"wasm" => "application/wasm",
	"pdf" => "application/pdf",
	"zip" => "application/zip"
}

constant HEX = "0123456789ABCDEF", CRLF = "\r\n"

-- Text ----------------------------------------------------------------------

function lowercase(sequence s)
	return s + 32 * (s >= 'A' and s <= 'Z')
end function

function trimmed(sequence s)
	integer a = 1, b = length(s)
	while a <= b and (s[a] = ' ' or s[a] = '\t') do
		a += 1
	end while
	while b >= a and (s[b] = ' ' or s[b] = '\t') do
		b -= 1
	end while
	return s[a .. b]
end function

function split_at(sequence s, integer c)
	sequence parts = {}
	integer from = 1
	while 1 do
		integer k = find(c, s, from)
		if k = 0 then
			return append(parts, s[from .. $])
		end if
		parts = append(parts, s[from .. k - 1])
		from = k + 1
	end while
end function

function join_with(sequence parts, sequence between)
	sequence s = ""
	for i = 1 to length(parts) do
		if i > 1 then
			s &= between
		end if
		s &= parts[i]
	end for
	return s
end function

-- the length of the valid UTF-8 character at s[i], or 0
function utf8_length(sequence s, integer i)
	integer c = s[i], more, least
	if c < #80 then
		return 1
	elsif c >= #C2 and c < #E0 then
		more = 1 least = #80
		c = and_bits(c, #1F)
	elsif c >= #E0 and c < #F0 then
		more = 2 least = #800
		c = and_bits(c, #0F)
	elsif c >= #F0 and c < #F5 then
		more = 3 least = #10000
		c = and_bits(c, #07)
	else
		return 0
	end if
	if i + more > length(s) then
		return 0
	end if
	for k = i + 1 to i + more do
		if s[k] < #80 or s[k] > #BF then
			return 0
		end if
		c = c * 64 + s[k] - #80
	end for
	if c < least or c > #10FFFF or (c >= #D800 and c <= #DFFF) then
		return 0
	end if
	return more + 1
end function

-- What a visitor sends can hold bytes that are not text, which json_text()
-- and others refuse. Each becomes the character that stands for such a byte.
function clean_text(sequence s)
	integer i = 1
	while i <= length(s) and s[i] < #80 do
		i += 1
	end while
	if i > length(s) then
		return s
	end if
	sequence t = s[1 .. i - 1]
	while i <= length(s) do
		integer n = utf8_length(s, i)
		if n then
			t &= s[i .. i + n - 1]
			i += n
		else
			t &= {#EF, #BF, #BD}
			i += 1
		end if
	end while
	return t
end function

function hex_digit(integer c)
	if c >= '0' and c <= '9' then
		return c - '0'
	elsif c >= 'a' and c <= 'f' then
		return c - 'a' + 10
	elsif c >= 'A' and c <= 'F' then
		return c - 'A' + 10
	end if
	return -1
end function

function url_decode(sequence s, integer plus = 1)
	if not find('%', s) and not (plus and find('+', s)) then
		return clean_text(s)
	end if
	sequence t = ""
	integer i = 1
	while i <= length(s) do
		integer c = s[i]
		if c = '%' and i + 2 <= length(s) then
			integer high = hex_digit(s[i + 1]), low = hex_digit(s[i + 2])
			if high >= 0 and low >= 0 then
				c = high * 16 + low
				i += 2
			end if
		elsif c = '+' and plus then
			c = ' '
		end if
		t &= c
		i += 1
	end while
	return clean_text(t)
end function

function url_encode(sequence s)
	sequence t = ""
	for i = 1 to length(s) do
		integer c = s[i]
		if (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or
				(c >= '0' and c <= '9') or find(c, "-._~") then
			t &= c
		else
			t &= '%' & HEX[floor(c / 16) + 1] & HEX[remainder(c, 16) + 1]
		end if
	end for
	return t
end function

-- "a=1&b=2" as a sequence of {name, value}
function fields_of(sequence s)
	sequence fields = {}
	if length(s) = 0 then
		return fields
	end if
	sequence parts = split_at(s, '&')
	for i = 1 to length(parts) do
		if length(parts[i]) then
			integer k = find('=', parts[i])
			if k then
				fields = append(fields, {url_decode(parts[i][1 .. k - 1]),
					url_decode(parts[i][k + 1 .. $])})
			else
				fields = append(fields, {url_decode(parts[i]), ""})
			end if
		end if
	end for
	return fields
end function

function fields_map(sequence fields)
	map m = {=>}
	for i = 1 to length(fields) do
		m[fields[i][1]] = fields[i][2]
	end for
	return m
end function

--****
-- === Routes

-- R_EXTRA is {path, options} for a WebSocket, and 0 for others
enum R_METHOD, R_SEGMENTS, R_HANDLER, R_EXTRA
sequence routes = {}      -- those with parameters, in the order they were added
map exact = {=>}          -- "GET /about" => a route without parameters
map exact_paths = {=>}    -- "/about" => the methods it has
sequence folders = {}     -- {segments of the address, folder, options}
integer before_handler = -1, error_handler = -1

procedure check_handler(sequence who, integer rid, integer count, sequence takes)
	object info = machine_func(M_ROUTINE_INFO, rid)
	if atom(info) then
		error:crash("%s: %d is not a routine id. Is the function defined above this line, and its name spelled right?",
			{who, rid})
	end if
	if info[2] != count then
		error:crash("%s: %s() should have %s, but it has %d parameters",
			{who, info[3], takes, info[2]})
	end if
	if info[1] then
		error:crash("%s: %s() is a procedure, but it must be a function that returns the reply",
			{who, info[3]})
	end if
end procedure

--**
-- says which function answers which address.
--
-- Parameters:
--   # ##pattern## : a sequence, the method, a space and the path, such as
--     ##"GET /users/:id"##. A part that starts with a colon matches anything up
--     to the next slash. A last part that starts with a star matches all the
--     rest, slashes too: ##"GET /docs/*page"##.
--   # ##handler## : an integer, the routine id of a function that gets the
--     request and returns the reply. Both are described above.
--
-- Comments:
--   A path without such parts is looked for first, and then the others, in the
--   order in which they were added.
--
--   A ##GET## route also answers ##HEAD##. An address that no route has gets a
--   404 reply, and one that has routes for other methods only a 405.
--
-- Example 1:
-- <eucode>
-- function show_user(map request)
--     return "User number " & param(request, "id")
-- end function
-- route("GET /users/:id", routine_id("show_user"))
-- </eucode>
--
-- See Also:
--   [[:param]], [[:static_files]], [[:serve]]

public procedure route(sequence pattern, integer handler)
	check_handler("route(\"" & pattern & "\")", handler, 1, "one parameter, the request")
	add_route(pattern, handler, 0)
end procedure

procedure add_route(sequence pattern, integer handler, object extra)
	integer k = find(' ', pattern)
	if k < 2 or k = length(pattern) or pattern[k + 1] != '/' then
		error:crash("route: \"%s\" should be a method, a space and a path that starts with a slash, such as \"GET /users\"",
			{pattern})
	end if
	sequence method = pattern[1 .. k - 1], path = pattern[k + 1 .. $]
	if not match("/:", path) and not match("/*", path) then
		exact[pattern] = {method, {}, handler, extra}
		exact_paths[path] = data:get(exact_paths, path, {}) & {method}
		return
	end if
	sequence segments = split_at(path[2 .. $], '/')
	for i = 1 to length(segments) - 1 do
		if length(segments[i]) and segments[i][1] = '*' then
			error:crash("route: in \"%s\", the part with the star must be the last", {pattern})
		end if
	end for
	routes = append(routes, {method, segments, handler, extra})
end procedure

--****
-- === WebSockets
--
-- A page can keep a connection open, over which it and the program send each
-- other messages at any time:
--
-- <eucode>
-- procedure talk(atom visitor, map request)
--     while 1 do
--         object message = receive_message(visitor)
--         if atom(message) then
--             exit -- the page was closed
--         end if
--         send_to_all("/chat", message)
--     end while
-- end procedure
-- websocket("/chat", routine_id("talk"))
-- </eucode>
--
-- In the page:
--
-- {{{
-- const chat = new WebSocket("ws://" + location.host + "/chat");
-- chat.onmessage = event => show(event.data);
-- chat.send("Hello");
-- }}}
--
-- * Sending never waits. What a visitor cannot take yet is kept, and one who
--   leaves too much of it is sent away, so nobody holds up the others.
-- * Any web page that somebody has open could try to connect to a server on their
--   computer or in their network. The server only lets its own pages in: see
--   ##"origins"## in [[:websocket]]. Programs, which are not web pages, can
--   always connect.

--**
-- lets web pages open a WebSocket at an address.
--
-- Parameters:
--   # ##path## : a sequence, the path. It can have parts such as ##:room##, as in
--     [[:route]].
--   # ##handler## : an integer, the routine id of a procedure that gets the
--     visitor, an atom, and the request. The connection is closed when the
--     procedure returns.
--   # ##options## : a map
--     * ##"origins"## ~=> a sequence of the sites whose pages may connect, such as
--       ##{"https:~//example.com"}##, or ##"*"## for all. By default only pages
--       from this server may, and only if they were opened by an IP address, by
--       ##localhost## or by the computer's own name. A site with a name of its own
--       must be given here.
--     * ##"max_message"## ~=> the most bytes in one message from a visitor. The
--       default is 1 MB. A visitor who sends more is disconnected.
--     * ##"max_waiting"## ~=> the most bytes that are kept for a visitor who does
--       not take them. The default is 4 MB.
--
-- Comments:
--   A handler runs for each visitor, as a job of [[:std/async.e]]. A visitor who
--   sends nothing is asked now and then whether they are still there, after as
--   many seconds as the server's ##"timeout"##.
--
-- See Also:
--   [[:receive_message]], [[:send_message]], [[:send_to_all]]

public procedure websocket(sequence path, integer handler, neu:map options = {=>})
	object info = machine_func(M_ROUTINE_INFO, handler)
	if atom(info) then
		error:crash("websocket(\"%s\"): %d is not a routine id. Is the procedure defined above this line, and its name spelled right?",
			{path, handler})
	elsif info[2] != 2 or not info[1] then
		error:crash("websocket(\"%s\"): %s() must be a procedure with two parameters, the visitor and the request",
			{path, info[3]})
	end if
	for name => value in options do
		if not find(name, {"origins", "max_message", "max_waiting"}) then
			error:crash("websocket: there is no option \"%s\"", {name})
		end if
	end for
	add_route("GET " & path, handler, {path, options})
end procedure

--****
-- === Files and checks

--**
-- makes the files in a folder available.
--
-- Parameters:
--   # ##prefix## : a sequence, the path under which they appear, such as
--     ##"/images"##, or ##"/"##
--   # ##folder## : a sequence, the folder
--   # ##options## : a map
--     * ##"list"## ~=> 1 shows what is in a folder that has no ##index.html##
--     * ##"max_age"## ~=> the seconds for which a browser may use its copy
--       without asking whether the file has changed. The default is 0.
--
-- Comments:
--   Routes come first, so ##static_files("/", "public")## can stand beside them.
--
--   Files and folders whose names start with a dot are never sent, nor is
--   anything outside the folder, unless a link in it leads there.
--
-- Example 1:
-- <eucode>
-- static_files("/", "public")   -- public/index.html, public/style.css, ...
-- </eucode>
--
-- See Also:
--   [[:file_reply]]

public procedure static_files(sequence prefix, sequence folder, map options = {=>})
	if length(prefix) = 0 or prefix[1] != '/' then
		error:crash("static_files: the path \"%s\" should start with a slash", {prefix})
	end if
	if fs:file_type(folder) != fs:FILETYPE_DIRECTORY then
		error:crash("static_files: there is no folder \"%s\"", {folder})
	end if
	while length(prefix) and prefix[$] = '/' do
		prefix = prefix[1 .. $ - 1]
	end while
	sequence segments = {}
	if length(prefix) then
		segments = split_at(prefix[2 .. $], '/')
	end if
	folders = append(folders, {segments, fs:canonical_path(folder), options})
end procedure

--**
-- has a function look at every request before its handler does.
--
-- Parameters:
--   # ##handler## : an integer, the routine id of a function that gets the
--     request. It returns the request, to let it go on, or a reply, which then
--     goes to the visitor at once.
--
-- Comments:
--   The function may add to the request: the handler gets what it returned. This
--   is the place to find out who the visitor is.
--
-- Example 1:
-- <eucode>
-- function check_login(map request)
--     if equal(request["path"], "/login") then
--         return request
--     end if
--     object user = user_of_session(cookie(request, "session"))
--     if atom(user) then
--         return redirect_reply("/login")
--     end if
--     request["user"] = user
--     return request
-- end function
-- before_each(routine_id("check_login"))
-- </eucode>

public procedure before_each(integer handler)
	check_handler("before_each", handler, 1, "one parameter, the request")
	before_handler = handler
end procedure

--**
-- has a function make the pages that tell of an error, such as 404.
--
-- Parameters:
--   # ##handler## : an integer, the routine id of a function with three
--     parameters: the request, the status number and a message in English. It
--     returns the reply.
--
-- Comments:
--   The function is called when no route matches, and for a handler that
--   returned a status number of 400 or more, or failed (500). It is not called for something
--   that is not a proper request, since there is no request to give it.
--
-- Example 1:
-- <eucode>
-- function on_error(map request, integer status, sequence message)
--     return html_reply(page("Sorry", escape_html(message)), status)
-- end function
-- error_pages(routine_id("on_error"))
-- </eucode>

public procedure error_pages(integer handler)
	check_handler("error_pages", handler, 3, "three parameters: request, status and message")
	error_handler = handler
end procedure

--****
-- === Reading a request

--**
-- reads a value from the address or from a form.
--
-- Parameters:
--   # ##request## : a map, the request
--   # ##name## : a sequence
--   # ##otherwise## : an object, what to return if there is no such value. The
--     default is an empty sequence.
--
-- Returns:
--   An **object**, the value, which is always text: use ##to_number## if you need
--   a number. The named parts of the path come first, then what is after the
--   question mark, then the form.
--
-- Example 1:
-- <eucode>
-- -- GET /search?q=maps&page=2
-- sequence q = param(request, "q")
-- atom page = to_number(param(request, "page", "1"))
-- </eucode>
--
-- See Also:
--   [[:param_list]], [[:json_body]]

public function param(neu:map request, sequence name, object otherwise = "")
	map found = request["params"]
	if data:has(found, name) then
		return found[name]
	end if
	found = request["query"]
	if data:has(found, name) then
		return found[name]
	end if
	return data:get(request["form"], name, otherwise)
end function

--**
-- reads all the values that have the same name, as a list of ticked boxes sends
-- them.
--
-- Returns:
--   A **sequence** of sequences, which is empty if there is none.
--
-- Example 1:
-- <eucode>
-- -- GET /pick?color=red&color=blue
-- ? param_list(request, "color")  -- {"red", "blue"}
-- </eucode>
--
-- See Also:
--   [[:param]]

public function param_list(neu:map request, sequence name)
	sequence found = {}, all = request["fields"]
	for i = 1 to length(all) do
		if equal(all[i][1], name) then
			found = append(found, all[i][2])
		end if
	end for
	return found
end function

--**
-- reads a header.
--
-- Parameters:
--   # ##request## : a map, the request
--   # ##name## : a sequence, in upper or lower case
--   # ##otherwise## : an object, what to return if there is no such header
--
-- Example 1:
-- <eucode>
-- sequence browser = header(request, "User-Agent")
-- </eucode>

public function header(neu:map request, sequence name, object otherwise = "")
	return data:get(request["headers"], lowercase(name), otherwise)
end function

--**
-- reads a cookie.
--
-- Parameters:
--   # ##request## : a map, the request
--   # ##name## : a sequence
--   # ##otherwise## : an object, what to return if there is no such cookie
--
-- See Also:
--   [[:set_cookie]]

public function cookie(neu:map request, sequence name, object otherwise = "")
	return data:get(request["cookies"], name, otherwise)
end function

--**
-- finds a file that was sent with a form.
--
-- Parameters:
--   # ##request## : a map, the request
--   # ##name## : a sequence, the name of the field in the form
--
-- Returns:
--   A **map**, or 0 if there is no such file. Its keys are ##"name"##, the field;
--   ##"filename"##, without any folder; ##"type"##, such as ##"image/png"##; and
--   ##"data"##, the bytes.
--
-- Comments:
--   The form needs ##method="post" enctype="multipart/form-data"##. A field that
--   takes several files has several entries in ##request["files"]##.
--
--   The file name comes from the visitor. Do not save a file under it: make a
--   name of your own.
--
-- Example 1:
-- <eucode>
-- object photo = uploaded_file(request, "photo")
-- if map(photo) then
--     write_file("photos/" & new_name() & ".png", photo["data"], BINARY_MODE)
-- end if
-- </eucode>

public function uploaded_file(neu:map request, sequence name)
	sequence files = request["files"]
	for i = 1 to length(files) do
		if equal(files[i]["name"], name) then
			return files[i]
		end if
	end for
	return 0
end function

--**
-- reads the JSON that was sent.
--
-- Parameters:
--   # ##request## : a map, the request
--   # ##otherwise## : an object, what to return if there is none or it is not
--     proper JSON. The default is 0.
--
-- Returns:
--   An **object**, as [[:json_to_data]] makes it: a map for an object, and a
--   sequence for an array.
--
-- Example 1:
-- <eucode>
-- object order = json_body(request)
-- if not map(order) or not has(order, "item") then
--     return 400
-- end if
-- </eucode>
--
-- See Also:
--   [[:json_reply]]

public function json_body(neu:map request, object otherwise = 0)
	object x = json_parse(request["body"])
	if json_is_error(x) then
		return otherwise
	end if
	return json_to_data(x)
end function

--****
-- === Making a reply

function make_reply(integer status, sequence content_type, sequence body)
	return {"status" => status, "headers" => {"Content-Type" => content_type}, "body" => body}
end function

--**
-- makes text safe to put in a web page.
--
-- Returns:
--   A **sequence**, in which ##<##, ##>##, ##&## and both kinds of quotes are
--   written so that a browser shows them, and never takes them for a part of the
--   page.
--
-- Example 1:
-- <eucode>
-- return html_reply("<h1>Hello, " & escape_html(param(request, "name")) & "</h1>")
-- </eucode>

public function escape_html(sequence s)
	sequence t = ""
	integer from = 1
	for i = 1 to length(s) do
		integer k = find(s[i], `&<>"'`)
		if k then
			t &= s[from .. i - 1]
			switch k do
				case 1 then t &= "&amp;"
				case 2 then t &= "&lt;"
				case 3 then t &= "&gt;"
				case 4 then t &= "&quot;"
				case 5 then t &= "&#39;"
			end switch
			from = i + 1
		end if
	end for
	if from = 1 then
		return s
	end if
	return t & s[from .. $]
end function

--**
-- makes a reply that is a web page.
--
-- Parameters:
--   # ##page## : a sequence of bytes, HTML in UTF-8
--   # ##status## : an integer, 200 by default
--
-- Example 1:
-- <eucode>
-- return html_reply("<!doctype html><title>Hi</title><h1>Hello</h1>")
-- </eucode>
--
-- See Also:
--   [[:escape_html]]

public function html_reply(sequence page, integer status = 200)
	return make_reply(status, "text/html; charset=utf-8", page)
end function

--**
-- makes a reply that is plain text.
--
-- Parameters:
--   # ##text## : a sequence of bytes, text in UTF-8
--   # ##status## : an integer, 200 by default

public function text_reply(sequence text, integer status = 200)
	return make_reply(status, "text/plain; charset=utf-8", text)
end function

-- x is in the form that json_text() takes
function clean_json(object x)
	if atom(x) or length(x) = 0 then
		return x
	elsif equal(x[1], JSON_OBJECT) then
		return {JSON_OBJECT, clean_items(x[2]), clean_items(x[3])}
	elsif equal(x[1], JSON_ARRAY) then
		return {JSON_ARRAY, clean_items(x[2])}
	elsif find(x, {JSON_NULL, JSON_TRUE, JSON_FALSE}) then
		return x
	end if
	return clean_text(x)
end function

function clean_items(sequence items)
	for i = 1 to length(items) do
		if not atom(items[i]) then
			items[i] = clean_json(items[i])
		end if
	end for
	return items
end function

--**
-- makes a reply that is JSON.
--
-- Parameters:
--   # ##value## : an object, a value as [[:json_from_data]] takes it, or one in
--     the form of [[:std/json.e]]
--   # ##status## : an integer, 200 by default
--
-- Example 1:
-- <eucode>
-- return json_reply({"id" => 7, "tags" => {"new", "blue"}}, 201)
-- </eucode>
--
-- See Also:
--   [[:json_body]]

public function json_reply(object value, integer status = 200)
	value = json_from_data(value)
	sequence text = machine_func(M_JSON_TEXT, {value, 0})
	if json_is_error(text) then
		-- most likely something from a visitor that is not text
		text = json_text(clean_json(value))
	end if
	return make_reply(status, "application/json", text)
end function

--**
-- makes a reply that sends the browser to another address.
--
-- Parameters:
--   # ##address## : a sequence, a path on this server or a whole address
--   # ##status## : an integer, 303 by default, which suits the answer to a form.
--     Use 301 if the page has moved for good.
--
-- Comments:
--   Do not send a visitor to an address that came with the request without
--   checking it: it could lead to someone else's site.

public function redirect_reply(sequence address, integer status = 303)
	return {"status" => status, "headers" => {"Location" => address}, "body" => ""}
end function

function reason(integer status)
	return data:get(REASONS, status, "Status " & sprintf("%d", status))
end function

--**
-- makes a reply that is a small page about an error.
--
-- Parameters:
--   # ##status## : an integer, such as 404
--   # ##message## : a sequence, what to tell the visitor, as plain text. By
--     default it is a short sentence that suits the status.

public function error_reply(integer status, sequence message = "")
	if length(message) = 0 then
		message = data:get(EXPLAINED, status, "The request could not be answered.")
	end if
	sequence title = sprintf("%d %s", {status, reason(status)})
	return html_reply("<!doctype html><html lang=\"en\"><meta charset=\"utf-8\">" &
		"<meta name=\"viewport\" content=\"width=device-width\"><title>" & title & "</title>" &
		"<body style=\"font:1.1rem system-ui,sans-serif;max-width:36rem;margin:15vh auto;padding:0 1rem\"><h1>" &
		title & "</h1><p>" & escape_html(message) & "</p></body></html>\n", status)
end function

--**
-- makes a reply that is a file.
--
-- Parameters:
--   # ##path## : a sequence, the file. It must not come from the visitor: for a
--     folder of files use [[:static_files]], which checks the name.
--   # ##download## : a sequence, the name under which the browser should save the
--     file. By default it is empty, and the browser shows the file if it can.
--
-- Returns:
--   A **map**, the reply. It is a 404 reply if there is no such file.
--
-- Comments:
--   The file is read as it is sent, so it can be larger than the memory.

public function file_reply(sequence path, sequence download = "")
	if fs:file_type(path) != fs:FILETYPE_FILE then
		return error_reply(404)
	end if
	map headers = {"Content-Type" =>
		data:get(TYPES, lowercase(fs:fileext(path)), "application/octet-stream")}
	if length(download) then
		headers["Content-Disposition"] = "attachment; filename*=UTF-8''" & url_encode(download)
	end if
	return {"status" => 200, "headers" => headers, "body" => "", "file" => path}
end function

--**
-- adds a header to a reply.
--
-- Returns:
--   A **map**, the reply with the header. The one it was given does not change.
--
-- Example 1:
-- <eucode>
-- return with_header(html_reply(page), "Cache-Control", "no-store")
-- </eucode>

public function with_header(neu:map reply, sequence name, sequence value)
	map headers = reply["headers"]
	headers[name] = value
	reply["headers"] = headers
	return reply
end function

--**
-- adds a cookie to a reply: a value that the browser keeps, and sends with every
-- request from then on.
--
-- Parameters:
--   # ##reply## : a map, the reply
--   # ##name## : a sequence of letters and digits
--   # ##value## : a sequence of bytes, short: browsers keep about 4000
--   # ##options## : a map
--     * ##"max_age"## ~=> the seconds to keep it. Without it, the browser forgets
--       the cookie when it closes. 0 deletes it.
--     * ##"secure"## ~=> 1 to send it over HTTPS only. Use this on a public site.
--     * ##"scripts"## ~=> 1 to let JavaScript in the page read it
--     * ##"path"## ~=> the part of the site it is for. The default is ##"/"##.
--     * ##"same_site"## ~=> ##"Strict"##, ##"None"##, or the default, ##"Lax"##,
--       which keeps other sites from sending a form in the visitor's name
--
-- Returns:
--   A **map**, the reply with the cookie. The one it was given does not change.
--
-- Comments:
--   The visitor can read and change a cookie. For a login, keep a long random
--   number in it, and what belongs to that number on the server.
--
-- Example 1:
-- <eucode>
-- return set_cookie(redirect_reply("/"), "theme", "dark", {"max_age" => 365 * 86400})
-- </eucode>

public function set_cookie(neu:map reply, sequence name, sequence value, neu:map options = {=>})
	sequence text = url_encode(name) & "=" & url_encode(value) &
		"; Path=" & data:get(options, "path", "/") &
		"; SameSite=" & data:get(options, "same_site", "Lax")
	if data:has(options, "max_age") then
		text &= sprintf("; Max-Age=%d", {options["max_age"]})
	end if
	if data:get(options, "secure", 0) then
		text &= "; Secure"
	end if
	if not data:get(options, "scripts", 0) then
		text &= "; HttpOnly"
	end if
	reply["cookies"] = append(data:get(reply, "cookies", {}), text)
	return reply
end function

-- Connections -----------------------------------------------------------------

atom listener_job = 0
object listener = 0
integer stopping = 0, connections = 0, log_requests = 0
integer max_connections = 1000, max_body = 10 * 1024 * 1024
atom patience = 30                 -- seconds

constant MAX_HEAD = 64 * 1024

-- What each waiting task waits for. The four go together.
sequence w_sockets = {}, w_wants = {}, w_events = {}, w_idle = {}

procedure stop_watching(integer k)
	-- the order does not matter
	w_sockets[k] = w_sockets[$] w_sockets = w_sockets[1 .. $ - 1]
	w_wants[k] = w_wants[$]     w_wants = w_wants[1 .. $ - 1]
	w_events[k] = w_events[$]   w_events = w_events[1 .. $ - 1]
	w_idle[k] = w_idle[$]       w_idle = w_idle[1 .. $ - 1]
end procedure

function poll_sockets(atom seconds)
	if length(w_sockets) = 0 then
		return 0
	end if
	object found = sock:poll(w_sockets, w_wants, seconds)
	if sequence(found) then
		for i = length(found) - 1 to 1 by -2 do
			integer k = found[i]
			if k then
				atom event = w_events[k]
				integer what = found[i + 1]
				stop_watching(k)
				signal(event, what)
			end if
		end for
	end if
	return length(w_sockets) > 0
end function
constant POLL_SOCKETS = routine_id("poll_sockets")

-- Let others work until the socket is ready. The result is 0 if the time was up
-- or the server stops.
function wait_socket(sock:socket s, integer want, atom deadline, integer idle = 0)
	atom left = deadline - time()
	if left <= 0 or (idle and stopping) then
		return 0
	end if
	atom event = new_event()
	w_sockets = append(w_sockets, s)
	w_wants &= want
	w_events = append(w_events, event)
	w_idle &= idle
	add_poller(POLL_SOCKETS)
	object result = wait_for(event, left)
	if atom(result) then
		return result
	end if
	integer k = find(event, w_events)
	if k then
		stop_watching(k)
	end if
	return 0
end function

-- by connection number
map sockets = {=>}
map pending = {=>}      -- what has come and was not used yet
map running = {=>}      -- task => the connection whose handler it runs
map begun = {=>}        -- connection => 1 once a part of the reply was sent
integer last_connection = 0

constant CLOSED = 0, LATE = -1

-- what comes next on a connection, or CLOSED or LATE
function read_more(integer c, atom deadline, integer idle = 0)
	while 1 do
		object more = sock:receive(sockets[c], 0, 65536)
		if sequence(more) then
			return more
		end if
		if not find(more, {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN, sock:ERR_INTR}) then
			return CLOSED
		end if
		if wait_socket(sockets[c], sock:POLL_READ, deadline, idle) = 0 then
			return LATE
		end if
	end while
end function

function send_all(integer c, sequence bytes)
	integer at = 1
	while at <= length(bytes) do
		integer n = sock:send(sockets[c], bytes, 0, at)
		if n < 0 then
			if n = sock:ERR_NOT_BYTES then
				puts(2, "server: a reply holds something that is not a byte (0 to 255), so it was not sent\n")
			end if
			return 0
		end if
		begun[c] = 1
		at += n
		if at <= length(bytes) then
			if wait_socket(sockets[c], sock:POLL_WRITE, time() + patience) = 0 then
				return 0
			end if
		end if
	end while
	return 1
end function

-- Requests --------------------------------------------------------------------

-- A step in reading a request gives an integer if it failed: the status to
-- reply with, or 0 to just close the connection.

function is_token(sequence s)
	for i = 1 to length(s) do
		integer ch = s[i]
		if not ((ch >= 'a' and ch <= 'z') or (ch >= 'A' and ch <= 'Z') or
				(ch >= '0' and ch <= '9') or find(ch, "!#$%&'*+-.^_`|~")) then
			return 0
		end if
	end for
	return length(s) > 0
end function

function digits_value(sequence s)
	if length(s) = 0 or length(s) > 15 then
		return -1
	end if
	atom n = 0
	for i = 1 to length(s) do
		if s[i] < '0' or s[i] > '9' then
			return -1
		end if
		n = n * 10 + s[i] - '0'
	end for
	return n
end function

-- the lines from the request line up to the empty line
function parse_head(sequence head)
	sequence lines = {}
	integer from = 1
	while from <= length(head) do
		integer k = match(CRLF, head, from)
		if k = 0 then
			k = length(head) + 1
		end if
		lines = append(lines, head[from .. k - 1])
		from = k + 2
	end while

	-- GET /path HTTP/1.1
	sequence first = split_at(lines[1], ' ')
	if length(first) != 3 or not is_token(first[1]) or length(first[2]) = 0 then
		return 400
	end if
	sequence target = first[2]
	for i = 1 to length(target) do
		if target[i] < 33 or target[i] = 127 then
			return 400
		end if
	end for
	if not equal(first[3], "HTTP/1.1") and not equal(first[3], "HTTP/1.0") then
		if match("HTTP/", first[3]) = 1 then
			return 505
		end if
		return 400
	end if
	integer newer = first[3][8] = '1'

	map headers = {=>}
	for i = 2 to length(lines) do
		sequence line = lines[i]
		integer k = find(':', line)
		-- a line that starts with a space, or has one before the colon, can mean
		-- one thing here and another to a proxy
		if k = 0 or not is_token(line[1 .. k - 1]) then
			return 400
		end if
		for j = k + 1 to length(line) do
			if (line[j] < 32 and line[j] != '\t') or line[j] = 127 then
				return 400
			end if
		end for
		sequence name = lowercase(line[1 .. k - 1]), value = trimmed(line[k + 1 .. $])
		if data:has(headers, name) then
			if find(name, {"host", "content-length", "transfer-encoding"}) then
				return 400
			elsif equal(name, "cookie") then
				headers[name] = headers[name] & "; " & value
			else
				headers[name] = headers[name] & ", " & value
			end if
		else
			headers[name] = value
		end if
	end for
	if newer and not data:has(headers, "host") then
		return 400
	end if

	if target[1] != '/' then
		if equal(target, "*") and equal(first[1], "OPTIONS") then
			target = "/"
		elsif match("http://", target) = 1 or match("https://", target) = 1 then
			integer k = find('/', target, 9)
			if k then
				target = target[k .. $]
			else
				target = "/"
			end if
		else
			return 400
		end if
	end if
	sequence path = target, query = ""
	integer k = find('?', target)
	if k then
		path = target[1 .. k - 1]
		query = target[k + 1 .. $]
	end if
	k = find('#', path)
	if k or match("%00", path) then
		return 400
	end if

	sequence connection = lowercase(data:get(headers, "connection", ""))
	integer keep = newer
	if match("close", connection) then
		keep = 0
	elsif match("keep-alive", connection) then
		keep = 1
	end if

	map cookies = {=>}
	if data:has(headers, "cookie") then
		sequence parts = split_at(headers["cookie"], ';')
		for i = 1 to length(parts) do
			k = find('=', parts[i])
			if k then
				sequence name = url_decode(trimmed(parts[i][1 .. k - 1]), 0)
				if not data:has(cookies, name) then
					cookies[name] = url_decode(trimmed(parts[i][k + 1 .. $]), 0)
				end if
			end if
		end for
	end if

	sequence fields = fields_of(query)
	return {
		"method" => first[1],
		"path" => url_decode(path, 0),
		"target" => target,
		"raw_path" => path,
		"params" => {=>},
		"query" => fields_map(fields),
		"form" => {=>},
		"fields" => fields,
		"files" => {},
		"headers" => headers,
		"cookies" => cookies,
		"body" => "",
		"keep" => keep,
		"newer" => newer
	}
end function

-- make pending[c] hold at least n bytes; the result is a status, or -1
function need(integer c, atom n, atom deadline)
	-- A variable can grow in place. An element of a map would be copied each time.
	sequence all = pending[c]
	integer status = -1
	pending[c] = ""
	while length(all) < n do
		object more = read_more(c, deadline)
		if sequence(more) then
			all &= more
		elsif more = LATE then
			status = 408
			exit
		else
			status = 0
			exit
		end if
	end while
	pending[c] = all
	return status
end function

function use(integer c, integer n)
	sequence all = pending[c]
	pending[c] = all[n + 1 .. $]
	return all[1 .. n]
end function

-- the next line of a body in chunks
function chunk_line(integer c, atom deadline)
	while 1 do
		integer k = match(CRLF, pending[c])
		if k then
			sequence line = use(c, k + 1)
			return line[1 .. $ - 2]
		end if
		if length(pending[c]) > 4096 then
			return 400
		end if
		integer status = need(c, length(pending[c]) + 1, deadline)
		if status != -1 then
			return status
		end if
	end while
end function

function read_chunks(integer c, atom deadline)
	sequence body = ""
	while 1 do
		object line = chunk_line(c, deadline)
		if atom(line) then
			return line
		end if
		integer k = find(';', line)
		if k then
			line = line[1 .. k - 1]
		end if
		line = trimmed(line)
		if length(line) = 0 or length(line) > 8 then
			return 400
		end if
		atom size = 0
		for i = 1 to length(line) do
			integer digit = hex_digit(line[i])
			if digit < 0 then
				return 400
			end if
			size = size * 16 + digit
		end for
		if size = 0 then
			exit
		end if
		if length(body) + size > max_body then
			return 413
		end if
		integer status = need(c, size + 2, deadline)
		if status != -1 then
			return status
		end if
		sequence chunk = use(c, size + 2)
		if not equal(chunk[$ - 1 .. $], CRLF) then
			return 400
		end if
		body &= chunk[1 .. $ - 2]
	end while
	for i = 1 to 100 do
		object line = chunk_line(c, deadline)
		if atom(line) then
			return line
		elsif length(line) = 0 then
			return body
		end if
	end for
	return 400
end function

-- a value in a header such as: form-data; name="photo"; filename="a.png"
function header_part(sequence value, sequence name)
	integer i = find(';', value)
	while i do
		integer k = find('=', value, i + 1)
		if k = 0 then
			return 0
		end if
		sequence found = lowercase(trimmed(value[i + 1 .. k - 1])), part = ""
		k += 1
		while k <= length(value) and value[k] = ' ' do
			k += 1
		end while
		if k <= length(value) and value[k] = '"' then
			k += 1
			while k <= length(value) and value[k] != '"' do
				if value[k] = '\\' and k < length(value) and find(value[k + 1], `"\`) then
					k += 1
				end if
				part &= value[k]
				k += 1
			end while
			i = find(';', value, k)
		else
			i = find(';', value, k)
			if i then
				part = trimmed(value[k .. i - 1])
			else
				part = trimmed(value[k .. $])
			end if
		end if
		if equal(found, name) then
			return part
		end if
	end while
	return 0
end function

-- a form with files: the result is {fields, files}, or a status
function parse_multipart(sequence body, sequence content_type)
	object boundary = header_part(content_type, "boundary")
	if atom(boundary) or length(boundary) = 0 or length(boundary) > 200 then
		return 400
	end if
	sequence fields = {}, files = {}, between = CRLF & "--" & boundary
	body = CRLF & body
	integer at = match(between, body)
	if at = 0 then
		return 400
	end if
	while 1 do
		at += length(between)
		if at + 1 <= length(body) and body[at] = '-' and body[at + 1] = '-' then
			return {fields, files}
		end if
		integer from = match(CRLF, body, at)
		if from = 0 then
			return 400
		end if
		integer head_end = match(CRLF & CRLF, body, from)
		integer next = match(between, body, from)
		if next = 0 or head_end = 0 or head_end > next then
			return 400
		end if
		if length(fields) + length(files) >= 1000 then
			return 413
		end if
		object name = 0, filename = 0
		sequence kind = "application/octet-stream"
		at = from + 2
		while at < head_end do
			integer k = match(CRLF, body, at)
			sequence line = body[at .. k - 1]
			at = k + 2
			k = find(':', line)
			if k then
				sequence part_name = lowercase(trimmed(line[1 .. k - 1])), value = trimmed(line[k + 1 .. $])
				if equal(part_name, "content-disposition") then
					name = header_part(value, "name")
					filename = header_part(value, "filename")
				elsif equal(part_name, "content-type") then
					kind = value
				end if
			end if
		end while
		sequence content = body[head_end + 4 .. next - 1]
		if atom(name) then
			return 400
		end if
		name = clean_text(name)
		if atom(filename) then
			fields = append(fields, {name, clean_text(content)})
		elsif length(filename) or length(content) then
			-- old browsers send a whole path
			for i = length(filename) to 1 by -1 do
				if find(filename[i], `/\`) then
					filename = filename[i + 1 .. $]
					exit
				end if
			end for
			files = append(files, {"name" => name, "filename" => clean_text(filename),
				"type" => clean_text(kind), "data" => content})
		end if
		at = next
	end while
end function

-- the next request on a connection, or a status
function read_request(integer c)
	atom deadline = time() + patience
	integer from = 1, k
	while 1 do
		-- an empty line before a request is allowed
		while length(pending[c]) >= 2 and equal(pending[c][1 .. 2], CRLF) do
			pending[c] = pending[c][3 .. $]
		end while
		k = match(CRLF & CRLF, pending[c], from)
		if k then
			exit
		end if
		integer have = length(pending[c])
		if have > MAX_HEAD then
			return 431
		end if
		if have > 3 then
			from = have - 2
		end if
		object more = read_more(c, deadline, have = 0)
		if sequence(more) then
			pending[c] &= more
		elsif more = LATE and have > 0 then
			return 408
		else
			return 0
		end if
	end while
	if k > MAX_HEAD then
		return 431
	end if
	sequence head = use(c, k + 3)
	object request = parse_head(head[1 .. $ - 4])
	if integer(request) then
		return request
	end if

	map headers = request["headers"]
	integer chunked = 0
	atom size = 0
	if data:has(headers, "transfer-encoding") then
		-- two lengths can mean one thing here and another to a proxy
		if data:has(headers, "content-length") or not request["newer"] then
			return 400
		end if
		if not equal(lowercase(headers["transfer-encoding"]), "chunked") then
			return 501
		end if
		chunked = 1
	elsif data:has(headers, "content-length") then
		size = digits_value(headers["content-length"])
		if size < 0 then
			return 400
		end if
		if size > max_body then
			return 413
		end if
	end if
	if not chunked and size = 0 then
		return request
	end if

	if data:has(headers, "expect") then
		if not equal(lowercase(headers["expect"]), "100-continue") then
			return 417
		end if
		if send_all(c, "HTTP/1.1 100 Continue\r\n\r\n") = 0 then
			return 0
		end if
	end if
	object body
	if chunked then
		-- at least 10 KB a second, so that nobody can hold a place for ever
		body = read_chunks(c, time() + patience + max_body / 10000)
		if atom(body) then
			return body
		end if
	else
		integer status = need(c, size, time() + patience + size / 10000)
		if status != -1 then
			return status
		end if
		body = use(c, size)
	end if
	request["body"] = body

	sequence kind = data:get(headers, "content-type", "")
	sequence plain = split_at(kind, ';'), fields = {}
	plain = lowercase(trimmed(plain[1]))
	if equal(plain, "application/x-www-form-urlencoded") then
		fields = fields_of(body)
	elsif equal(plain, "multipart/form-data") then
		object parts = parse_multipart(body, kind)
		if atom(parts) then
			return parts
		end if
		fields = parts[1]
		request["files"] = parts[2]
	end if
	request["form"] = fields_map(fields)
	request["fields"] = request["fields"] & fields
	return request
end function

-- Files -----------------------------------------------------------------------

constant DEVICES = {"con", "prn", "aux", "nul", "conin$", "conout$",
	"com1", "com2", "com3", "com4", "com5", "com6", "com7", "com8", "com9",
	"lpt1", "lpt2", "lpt3", "lpt4", "lpt5", "lpt6", "lpt7", "lpt8", "lpt9"}

-- The web has file names in UTF-8, but on Windows open() and dir() take them in
-- the system's code page.
ifdef WINDOWS then
	constant
		KERNEL32 = open_dll("kernel32.dll"),
		TO_WIDE = define_c_func(KERNEL32, "MultiByteToWideChar",
			{C_UINT, C_DWORD, C_POINTER, C_INT, C_POINTER, C_INT}, C_INT),
		FROM_WIDE = define_c_func(KERNEL32, "WideCharToMultiByte",
			{C_UINT, C_DWORD, C_POINTER, C_INT, C_POINTER, C_INT, C_POINTER, C_POINTER}, C_INT),
		CODE_PAGE = c_func(define_c_func(KERNEL32, "GetACP", {}, C_UINT), {}),
		UTF8 = 65001,
		NO_BEST_FIT = #400 -- it would make a slash of some other characters

	function convert(sequence s, integer have, integer want)
		integer ascii = 1, n = length(s)
		for i = 1 to n do
			if s[i] >= #80 then
				ascii = 0
				exit
			end if
		end for
		if ascii or have = want then
			return s
		end if
		atom bytes = allocate_string(s), wide = allocate(2 * n + 2), room = allocate(4 * n + 4)
		integer flags = 0
		if want != UTF8 then
			flags = NO_BEST_FIT
		end if
		n = c_func(TO_WIDE, {have, 0, bytes, n, wide, n})
		n = c_func(FROM_WIDE, {want, flags, wide, n, room, 4 * length(s), NULL, NULL})
		s = peek({room, n})
		free(bytes)
		free(wide)
		free(room)
		return s
	end function

	function disk_name(sequence s)
		return convert(s, UTF8, CODE_PAGE)
	end function

	function web_name(sequence s)
		return convert(s, CODE_PAGE, UTF8)
	end function
elsedef
	function disk_name(sequence s)
		return s
	end function

	function web_name(sequence s)
		return s
	end function
end ifdef

-- can this part of an address be a file or folder that may be seen?
function safe_name(sequence name)
	if length(name) = 0 or name[1] = '.' then
		return equal(name, ".well-known")
	end if
	for i = 1 to length(name) do
		if name[i] < 32 or find(name[i], `/\`) then
			return 0
		end if
	end for
	ifdef WINDOWS then
		for i = 1 to length(name) do
			-- "secret~1" can be the short name of ".secret"
			if find(name[i], `:*?"<>|`) or (name[i] = '~' and i < length(name) and
					name[i + 1] >= '0' and name[i + 1] <= '9') then
				return 0
			end if
		end for
		if find(name[$], ". ") then
			return 0
		end if
		integer k = find('.', name)
		if k then
			name = name[1 .. k - 1]
		end if
		if find(lowercase(trimmed(name)), DEVICES) then
			return 0
		end if
	end ifdef
	return 1
end function

function folder_page(sequence folder, sequence path)
	sequence page = "<!doctype html><html lang=\"en\"><meta charset=\"utf-8\">" &
		"<meta name=\"viewport\" content=\"width=device-width\"><title>" & escape_html(path) &
		"</title><body style=\"font:1rem system-ui,sans-serif;max-width:48rem;margin:2rem auto;padding:0 1rem;line-height:1.7\"><h1>" &
		escape_html(path) & "</h1><ul>\n"
	if length(path) > 1 then
		page &= "<li><a href=\"../\">..</a></li>\n"
	end if
	object entries = dir(folder)
	if sequence(entries) then
		for pass = 1 to 2 do
			for i = 1 to length(entries) do
				sequence name = entries[i][1]
				integer is_folder = find('d', entries[i][2]) != 0
				if is_folder = (pass = 1) and safe_name(name) then
					name = web_name(name)
					sequence slash = "", size = ""
					if is_folder then
						slash = "/"
					else
						size = sprintf(" <small>%d bytes</small>", {entries[i][3]})
					end if
					page &= "<li><a href=\"./" & url_encode(name) & slash & "\">" &
						escape_html(clean_text(name)) & slash & "</a>" & size & "</li>\n"
				end if
			end for
		end for
	end if
	return html_reply(page & "</ul></body></html>\n")
end function

-- the reply from the folders, or 0 if none of them has this address
function from_folders(neu:map request, sequence segments)
	for f = 1 to length(folders) do
		sequence prefix = folders[f][1], folder = folders[f][2]
		map options = folders[f][3]
		if length(segments) >= length(prefix) and
				equal(segments[1 .. length(prefix)], prefix) then
			sequence rest = segments[length(prefix) + 1 .. $], path = folder
			integer slash = length(rest) > 0 and length(rest[$]) = 0, ok = 1
			if slash then
				rest = rest[1 .. $ - 1]
			end if
			for i = 1 to length(rest) do
				rest[i] = disk_name(rest[i])
				if not safe_name(rest[i]) then
					ok = 0
					exit
				end if
				if path[$] != SLASH then
					path &= SLASH
				end if
				path &= rest[i]
			end for
			if ok then
				integer kind = fs:file_type(path)
				if kind = fs:FILETYPE_DIRECTORY then
					if not slash then
						-- so that the links in its page work. "//name" would be
						-- another site.
						sequence there = request["raw_path"]
						while length(there) > 1 and there[2] = '/' do
							there = there[2 .. $]
						end while
						return redirect_reply(there & "/", 301)
					end if
					if path[$] != SLASH then
						path &= SLASH
					end if
					if fs:file_type(path & "index.html") = fs:FILETYPE_FILE then
						path &= "index.html"
						kind = fs:FILETYPE_FILE
					elsif data:get(options, "list", 0) then
						return folder_page(path, request["path"])
					end if
				elsif slash then
					kind = 0
				end if
				if kind = fs:FILETYPE_FILE then
					map reply = file_reply(path)
					atom age = data:get(options, "max_age", 0)
					if age then
						return with_header(reply, "Cache-Control", sprintf("public, max-age=%d", {age}))
					end if
					return with_header(reply, "Cache-Control", "no-cache")
				end if
			end if
		end if
	end for
	return 0
end function

-- Answers --------------------------------------------------------------------

-- does a route's path match? The result is a map of its parameters, or 0.
function match_path(sequence wanted, sequence segments)
	integer n = length(wanted), star = length(wanted[$]) and wanted[$][1] = '*'
	if star then
		if length(segments) < n then
			return 0
		end if
		n -= 1
	elsif length(segments) != n then
		return 0
	end if
	map found = {=>}
	for i = 1 to n do
		if length(wanted[i]) and wanted[i][1] = ':' then
			if length(segments[i]) = 0 then
				return 0
			end if
			found[wanted[i][2 .. $]] = segments[i]
		elsif not equal(wanted[i], segments[i]) then
			return 0
		end if
	end for
	if star then
		found[wanted[$][2 .. $]] = join_with(segments[n + 1 .. $], "/")
	end if
	return found
end function

function error_for(neu:map request, integer status, sequence message = "")
	if error_handler != -1 then
		if length(message) = 0 then
			message = data:get(EXPLAINED, status, reason(status))
		end if
		return call_func(error_handler, {request, status, message})
	end if
	return error_reply(status, message)
end function

-- what a handler returned, as a reply
function to_reply(object x, neu:map request)
	if neu:map(x) then
		if data:has(x, "status") and data:has(x, "headers") and data:has(x, "body") then
			return x
		end if
		return json_reply(x)
	elsif sequence(x) then
		if length(x) > 1 and (equal(x[1], JSON_OBJECT) or equal(x[1], JSON_ARRAY)) then
			return json_reply(x)
		end if
		return text_reply(x)
	elsif integer(x) and x >= 400 and x <= 599 then
		return to_reply(error_for(request, x), request)
	elsif integer(x) and x >= 200 and x <= 399 then
		return {"status" => x, "headers" => {=>}, "body" => ""}
	end if
	printf(2, "server: the handler of %s %s returned the number %g, which is not a reply\n",
		{request["method"], request["path"], x})
	return error_reply(500)
end function

function not_allowed(neu:map request, sequence methods)
	if find("GET", methods) then
		methods = append(methods, "HEAD")
	end if
	methods = append(methods, "OPTIONS")
	map reply
	if equal(request["method"], "OPTIONS") then
		reply = {"status" => 204, "headers" => {=>}, "body" => ""}
	else
		reply = to_reply(error_for(request, 405), request)
	end if
	return with_header(reply, "Allow", join_with(methods, ", "))
end function

function use_route(sequence found, neu:map request)
	if sequence(found[R_EXTRA]) then
		return upgrade_reply(request, found)
	end if
	return to_reply(call_func(found[R_HANDLER], {request}), request)
end function

function answer(neu:map request)
	if before_handler != -1 then
		object checked = call_func(before_handler, {request})
		if not neu:map(checked) then
			return to_reply(checked, request)
		elsif not data:has(checked, "method") then
			return to_reply(checked, request)
		end if
		request = checked
	end if

	sequence method = request["method"], path = request["path"], methods = {}
	if equal(method, "HEAD") then
		method = "GET"
	end if
	-- a slash that was sent as %2F belongs to a part, and does not separate two
	integer plain = not find('%', request["raw_path"])
	if plain and data:has(exact, method & " " & path) then
		return use_route(exact[method & " " & path], request)
	end if

	sequence segments = split_at(request["raw_path"][2 .. $], '/')
	if not plain then
		for i = 1 to length(segments) do
			segments[i] = url_decode(segments[i], 0)
		end for
		sequence again = "/" & join_with(segments, "/")
		if data:has(exact, method & " " & again) then
			return use_route(exact[method & " " & again], request)
		end if
		path = again
	end if
	for i = 1 to length(routes) do
		object found = match_path(routes[i][R_SEGMENTS], segments)
		if neu:map(found) then
			if equal(routes[i][R_METHOD], method) then
				request["params"] = found
				return use_route(routes[i], request)
			end if
			if not find(routes[i][R_METHOD], methods) then
				methods = append(methods, routes[i][R_METHOD])
			end if
		end if
	end for
	methods &= data:get(exact_paths, path, {})
	if equal(method, "GET") then
		object reply = from_folders(request, segments)
		if neu:map(reply) then
			return reply
		end if
	end if
	if length(methods) then
		return not_allowed(request, methods)
	end if
	return to_reply(error_for(request, 404), request)
end function

-- Sending --------------------------------------------------------------------

atom date_second = -1
sequence date_text = ""

function http_date()
	atom now = floor(time())
	if now != date_second then
		date_second = now
		date_text = dt:format(dt:now_gmt(), "%a, %d %b %Y %H:%M:%S GMT")
	end if
	return date_text
end function

-- A line break in a header would let a visitor write headers of their own.
function one_line(sequence s)
	for i = 1 to length(s) do
		if s[i] < 32 or s[i] = 127 then
			s[i] = ' '
		end if
	end for
	return s
end function

-- "bytes=10-20" as {first, last}, 0 to send everything, or -1 if it is outside
function byte_range(sequence s, atom size)
	if match("bytes=", s) != 1 or find(',', s) then
		return 0
	end if
	integer k = find('-', s)
	if k = 0 then
		return 0
	end if
	sequence a = trimmed(s[7 .. k - 1]), b = trimmed(s[k + 1 .. $])
	atom first = digits_value(a), last = digits_value(b)
	if length(a) = 0 then
		if last < 0 then
			return 0
		elsif last = 0 or size = 0 then
			return -1
		end if
		if last > size then
			last = size
		end if
		return {size - last, size - 1}
	end if
	if first < 0 or (length(b) and (last < 0 or last < first)) then
		return 0
	elsif first >= size then
		return -1
	end if
	if length(b) = 0 or last >= size then
		last = size - 1
	end if
	return {first, last}
end function

function head_text(integer status, neu:map headers, sequence cookies, atom size, integer keep, integer newer)
	sequence head = sprintf("HTTP/1.1 %d ", status) & reason(status) & "\r\nDate: " & http_date() & CRLF
	for name => value in headers do
		head &= one_line(name) & ": " & one_line(value) & CRLF
	end for
	for i = 1 to length(cookies) do
		head &= "Set-Cookie: " & one_line(cookies[i]) & CRLF
	end for
	if not data:has(headers, "X-Content-Type-Options") then
		head &= "X-Content-Type-Options: nosniff\r\n"
	end if
	if size >= 0 then
		head &= sprintf("Content-Length: %d\r\n", size)
	end if
	if not keep then
		head &= "Connection: close\r\n"
	elsif not newer then
		head &= "Connection: keep-alive\r\n"
	end if
	return head & CRLF
end function

-- The part of send_file() once the file is open. info: from dir()
function send_open_file(integer c, neu:map reply, neu:map request, integer keep, integer fn, sequence info)
	map headers = reply["headers"]
	atom size = info[D_SIZE], first = 0, last
	last = size - 1
	integer status = reply["status"]
	sequence tag = sprintf(`"%x-%x"`, {size, dt:to_unix(
		dt:new(info[D_YEAR], info[D_MONTH], info[D_DAY],
			info[D_HOUR], info[D_MINUTE], info[D_SECOND]))})
	headers["ETag"] = tag
	headers["Accept-Ranges"] = "bytes"
	sequence known = header(request, "If-None-Match")
	if length(known) and (match(tag, known) or equal(known, "*")) then
		status = 304
	elsif length(header(request, "Range")) and find(header(request, "If-Range"), {"", tag}) then
		object range = byte_range(header(request, "Range"), size)
		if sequence(range) then
			first = range[1]
			last = range[2]
			status = 206
			headers["Content-Range"] = sprintf("bytes %d-%d/%d", {first, last, size})
		elsif range = -1 then
			status = 416
			last = -1
			headers["Content-Range"] = sprintf("bytes */%d", size)
		end if
	end if
	atom left = last - first + 1
	reply["status"] = status
	integer ok
	if status = 304 then
		ok = send_all(c, head_text(status, headers, {}, -1, keep, request["newer"]))
		left = 0
	else
		ok = send_all(c, head_text(status, headers, data:get(reply, "cookies", {}), left, keep, request["newer"]))
	end if
	if equal(request["method"], "HEAD") then
		left = 0
	end if
	if ok and left > 0 and first > 0 then
		ok = io:seek(fn, first) = 0
	end if
	while ok and left > 0 do
		integer n = 65536
		if left < n then
			n = left
		end if
		sequence bytes = io:get_bytes(fn, n)
		if length(bytes) = 0 then
			-- The file became shorter. The visitor must not take this for all of it.
			ok = 0
		else
			ok = send_all(c, bytes)
			left -= length(bytes)
			task_yield()
		end if
	end while
	return ok and keep
end function

-- The result is 1 if the connection can go on.
function send_file(integer c, neu:map reply, neu:map request, integer keep)
	sequence path = reply["file"]
	object info = dir(path)
	integer fn = -1
	if sequence(info) and length(info) = 1 then
		fn = eu:open(path, "rb")
	end if
	if fn != -1 then
		try
			return send_open_file(c, reply, request, keep, fn, info[1])
		finally
			eu:close(fn)
		end try
	else
		reply = error_reply(404)
		return send_all(c, head_text(404, reply["headers"], {}, length(reply["body"]), keep,
			request["newer"]) & reply["body"]) and keep
	end if
end function

function send_reply(integer c, neu:map reply, neu:map request, integer keep)
	if data:has(reply, "file") then
		return send_file(c, reply, request, keep)
	end if
	integer status = reply["status"]
	sequence body = reply["body"]
	atom size = length(body)
	if status = 204 or status = 304 or status < 200 then
		size = -1
		body = ""
	elsif equal(request["method"], "HEAD") then
		body = ""
	end if
	return send_all(c, head_text(status, reply["headers"], data:get(reply, "cookies", {}), size,
		keep, request["newer"]) & body) and keep
end function

function printable(sequence s)
	for i = 1 to length(s) do
		if s[i] > 126 then
			s[i] = '?'
		end if
	end for
	return s
end function

procedure log_line(sequence address, neu:map request, integer status, atom began)
	if log_requests then
		sequence target = printable(request["target"])
		sequence now = dt:format(dt:now(), "%Y-%m-%d %H:%M:%S")
		printf(1, "%s %s %s %s %d %.1f ms\n",
			{now, address, request["method"], target, status, (time() - began) * 1000})
		io:flush(1) -- or a log that goes to a file would come late
	end if
end procedure

-- writes down an error that did not stop the server
procedure report(sequence where, neu:map problem)
	printf(2, "%s error in %s\n%s\n",
		{dt:format(dt:now(), "%Y-%m-%d %H:%M:%S"), where, error_text(problem)})
	io:flush(2)
end procedure

procedure report_job(object problem)
	report("a job", problem)
end procedure
constant REPORT_JOB = routine_id("report_job")

-- the page for a request whose handler failed
function failed_reply(neu:map request)
	try
		return to_reply(error_for(request, 500), request)
	catch problem
		report("the handler of error_pages()", problem)
	end try
	return error_reply(500)
end function

-- answers a request. The result is the reply that was sent, with "going": can
-- the connection be used again?
function answer_and_send(integer c, neu:map request)
	sequence where = printable(request["method"] & " " & request["raw_path"])
	atom me = task_self()
	map reply
	running[me] = c
	try
		reply = answer(request)
	catch problem
		report(where, problem)
		reply = failed_reply(request)
	end try
	running = remove(running, me)

	integer keep = request["keep"] and not stopping
	begun[c] = 0
	try
		reply["going"] = send_reply(c, reply, request, keep)
	catch problem
		-- something in the reply is not what it should be, such as a header that
		-- is a number
		report(where & ", in its reply", problem)
		if begun[c] then
			reply["going"] = 0
		else
			reply = failed_reply(request)
			try
				reply["going"] = send_reply(c, reply, request, keep)
			catch again
				reply = error_reply(500)
				reply["going"] = send_reply(c, reply, request, keep)
			end try
		end if
	end try
	return reply
end function

-- The server's crash routine, for an error that cannot be caught: tell the
-- visitors whose handlers were at work.
function on_crash(object ignored)
	sequence body = "The server had a problem and could not answer.\n"
	sequence text = sprintf("HTTP/1.1 500 Internal Server Error\r\nContent-Type: text/plain\r\nContent-Length: %d\r\nConnection: close\r\n\r\n",
		length(body)) & body
	for task => c in running do
		if data:has(sockets, c) then
			ignored = sock:send(sockets[c], text, 0, 1)
			ignored = sock:shutdown(sockets[c], sock:SD_SEND)
		end if
	end for
	return 0
end function

-- WebSockets (RFC 6455) --------------------------------------------------------

function rol(atom x, integer n)
	return and_bits(x * power(2, n), #FFFFFFFF) + floor(x / power(2, 32 - n))
end function

-- SHA-1, which only the handshake needs
function sha1(sequence s)
	atom h0 = #67452301, h1 = #EFCDAB89, h2 = #98BADCFE, h3 = #10325476, h4 = #C3D2E1F0
	integer n = length(s) * 8 -- of a short text
	s &= #80
	while remainder(length(s), 64) != 60 do
		s &= 0
	end while
	s &= {0, 0, floor(n / 256), remainder(n, 256)}
	for p = 1 to length(s) by 64 do
		sequence w = repeat(0, 80)
		for i = 1 to 16 do
			integer q = p + (i - 1) * 4
			w[i] = s[q] * #1000000 + s[q + 1] * #10000 + s[q + 2] * #100 + s[q + 3]
		end for
		for i = 17 to 80 do
			w[i] = rol(positive(xor_bits(xor_bits(w[i - 3], w[i - 8]), xor_bits(w[i - 14], w[i - 16]))), 1)
		end for
		atom a = h0, b = h1, c = h2, d = h3, e = h4, f, k
		for i = 1 to 80 do
			if i <= 20 then
				f = or_bits(and_bits(b, c), and_bits(#FFFFFFFF - b, d))
				k = #5A827999
			elsif i <= 40 then
				f = xor_bits(xor_bits(b, c), d)
				k = #6ED9EBA1
			elsif i <= 60 then
				f = or_bits(or_bits(and_bits(b, c), and_bits(b, d)), and_bits(c, d))
				k = #8F1BBCDC
			else
				f = xor_bits(xor_bits(b, c), d)
				k = #CA62C1D6
			end if
			f = positive(f)
			atom t = remainder(rol(a, 5) + f + e + k + w[i], #100000000)
			e = d
			d = c
			c = rol(b, 30)
			b = a
			a = t
		end for
		h0 = remainder(h0 + a, #100000000)
		h1 = remainder(h1 + b, #100000000)
		h2 = remainder(h2 + c, #100000000)
		h3 = remainder(h3 + d, #100000000)
		h4 = remainder(h4 + e, #100000000)
	end for
	sequence h = {h0, h1, h2, h3, h4}, bytes = ""
	for i = 1 to 5 do
		bytes &= {floor(h[i] / #1000000), remainder(floor(h[i] / #10000), 256),
			remainder(floor(h[i] / 256), 256), remainder(h[i], 256)}
	end for
	return bytes
end function

function positive(atom x)
	return remainder(x + #100000000, #100000000)
end function

-- whether a header such as "keep-alive, Upgrade" has a word, in lower case
function has_word(sequence value, sequence word)
	sequence parts = split_at(value, ',')
	for i = 1 to length(parts) do
		if equal(lowercase(trimmed(parts[i])), word) then
			return 1
		end if
	end for
	return 0
end function

-- A page from anywhere can have a name that leads to this computer. So a name
-- only counts as this server's own if it cannot belong to a site.
function is_local_name(sequence host)
	if length(host) and host[1] = '[' then
		return find(']', host) > 0 -- an IPv6 address
	end if
	integer k = find(':', host)
	if k then
		host = host[1 .. k - 1]
	end if
	host = lowercase(host)
	if length(host) = 0 then
		return 0
	elsif not find('.', host) then
		return 1 -- localhost, or a computer in this network
	elsif length(host) > 6 and equal(host[$ - 5 .. $], ".local") then
		return 1
	end if
	sequence parts = split_at(host, '.')
	for i = 1 to length(parts) do
		if digits_value(parts[i]) < 0 then
			return 0
		end if
	end for
	return length(parts) = 4
end function

function origin_allowed(neu:map request, object origins)
	sequence origin = header(request, "Origin")
	if length(origin) = 0 or equal(origins, "*") then
		return 1 -- without one it is no web page
	elsif sequence(origins) then
		return find(origin, origins) > 0
	end if
	sequence host = header(request, "Host")
	integer k = match("://", origin)
	if k and equal(lowercase(origin[k + 3 .. $]), lowercase(host)) then
		return is_local_name(host)
	end if
	return 0
end function

-- the reply to a request to open a WebSocket
function upgrade_reply(neu:map request, sequence found)
	map options = found[R_EXTRA][2]
	sequence key = header(request, "Sec-WebSocket-Key")
	if not equal(request["method"], "GET") or not request["newer"]
			or not has_word(header(request, "Upgrade"), "websocket")
			or not has_word(header(request, "Connection"), "upgrade") then
		return with_header(with_header(error_reply(426, "This address is for WebSockets."),
			"Upgrade", "websocket"), "Connection", "Upgrade")
	elsif not equal(header(request, "Sec-WebSocket-Version"), "13") then
		return with_header(error_reply(426, "The server speaks version 13 of WebSockets."),
			"Sec-WebSocket-Version", "13")
	elsif length(key) != 24 or not equal(key[23 .. 24], "==") then
		return error_reply(400)
	elsif not origin_allowed(request, data:get(options, "origins", 0)) then
		return error_reply(403, "This server does not take WebSockets from pages of other sites.")
	end if
	return {
		"status" => 101,
		"headers" => {
			"Upgrade" => "websocket",
			"Connection" => "Upgrade",
			"Sec-WebSocket-Accept" =>
				base64:encode(sha1(key & "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"))},
		"body" => "",
		"websocket" => {found[R_HANDLER], found[R_EXTRA][1], request,
			data:get(options, "max_message", 1024 * 1024),
			data:get(options, "max_waiting", 4 * 1024 * 1024)}}
end function

enum U_HANDLER, U_PATH, U_REQUEST, U_MAX_MESSAGE, U_MAX_WAITING

enum
	V_PATH,
	V_STATE,
	V_MAX_MESSAGE,
	V_MAX_WAITING,
	V_READING,   -- whether the job that reads still runs
	V_WRITING,   -- whether the job that sends what waits still runs
	V_WAITING    -- how many bytes wait to be sent

-- FAREWELL: a close frame was sent, or came. GONE: nothing can be sent any more.
enum OPEN, FAREWELL, GONE

map visitors = {=>}     -- by connection number
map inboxes = {=>}      -- the messages that came and nobody has taken
map outboxes = {=>}     -- the frames that wait to be sent
map wakers = {=>}       -- the events of those who wait for a message

constant F_TEXT = 1, F_BINARY = 2, F_CLOSE = 8, F_PING = 9, F_PONG = 10
constant MOST_MESSAGES = 1000 -- before the server stops reading for a while

function frame(integer kind, sequence bytes)
	integer n = length(bytes)
	if n < 126 then
		return {#80 + kind, n} & bytes
	elsif n < 65536 then
		return {#80 + kind, 126, floor(n / 256), remainder(n, 256)} & bytes
	end if
	return {#80 + kind, 127, 0, 0, 0, floor(n / #100000000),
		remainder(floor(n / #1000000), 256), remainder(floor(n / #10000), 256),
		remainder(floor(n / 256), 256), remainder(n, 256)} & bytes
end function

procedure wake_receivers(integer c)
	sequence events = wakers[c]
	wakers[c] = {}
	for i = 1 to length(events) do
		signal(events[i])
	end for
end procedure

-- nothing more can be sent to this visitor or come from them
procedure lose(integer c)
	if visitors[c][V_STATE] = GONE then
		return
	end if
	visitors[c][V_STATE] = GONE
	outboxes[c] = {}
	object ignored = sock:shutdown(sockets[c], sock:SD_BOTH)
	for k = length(w_sockets) to 1 by -1 do
		if equal(w_sockets[k], sockets[c]) then
			atom event = w_events[k]
			stop_watching(k)
			signal(event, 0)
		end if
	end for
	wake_receivers(c)
end procedure

-- the job that sends what a visitor could not take at once
procedure send_waiting(integer c)
	while visitors[c][V_STATE] != GONE and length(outboxes[c]) do
		sequence next = outboxes[c]
		outboxes[c] = {}
		for i = 1 to length(next) do
			if not send_all(c, next[i]) then
				lose(c)
				exit
			end if
			visitors[c][V_WAITING] -= length(next[i])
		end for
	end while
	visitors[c][V_WRITING] = 0
end procedure
constant SEND_WAITING = routine_id("send_waiting")

-- The result is 0 if the visitor is gone.
function send_frame(integer c, sequence bytes)
	if visitors[c][V_STATE] = GONE then
		return 0
	end if
	if not visitors[c][V_WRITING] then
		integer n = sock:send(sockets[c], bytes, 0, 1)
		if n = length(bytes) then
			return 1
		elsif n >= 0 then
			bytes = bytes[n + 1 .. $]
		elsif not find(n, {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN, sock:ERR_INTR}) then
			lose(c)
			return 0
		end if
		visitors[c][V_WRITING] = 1
		visitors[c][V_WAITING] = 0
		outboxes[c] = {bytes}
		visitors[c][V_WAITING] = length(bytes)
		async(SEND_WAITING, {c})
		return 1
	end if
	if visitors[c][V_WAITING] + length(bytes) > visitors[c][V_MAX_WAITING] then
		lose(c)
		return 0
	end if
	visitors[c][V_WAITING] += length(bytes)
	outboxes[c] = append(outboxes[c], bytes)
	return 1
end function

procedure say_goodbye(integer c, integer code)
	if visitors[c][V_STATE] = OPEN then
		integer ignored = send_frame(c, frame(F_CLOSE, {floor(code / 256), remainder(code, 256)}))
		if visitors[c][V_STATE] = OPEN then
			visitors[c][V_STATE] = FAREWELL
		end if
		wake_receivers(c)
	end if
end procedure

function is_text(sequence s)
	integer i = 1
	while i <= length(s) do
		if s[i] < #80 then
			i += 1
		else
			integer n = utf8_length(s, i)
			if n = 0 then
				return 0
			end if
			i += n
		end if
	end while
	return 1
end function

function unmask(sequence bytes, sequence key)
	integer n = length(bytes)
	while length(key) < n do
		key &= key
	end while
	return xor_bits(bytes, key[1 .. n])
end function

-- Whether a visitor may send this code in a close frame
function close_code_ok(integer code)
	return (code >= 1000 and code <= 1014 and not find(code, {1004, 1005, 1006}))
		or (code >= 3000 and code <= 4999)
end function

-- Read frames until the connection ends. The result is the code to close with,
-- or 0 if there is nobody to tell.
function read_frames(integer c)
	sequence buffer = pending[c], message = {}
	integer kind = 0, asked = 0, most = visitors[c][V_MAX_MESSAGE]
	pending[c] = ""
	while 1 do
		integer at = 1
		while length(buffer) - at >= 1 do
			integer first = buffer[at], second = buffer[at + 1], start = at + 2
			integer op = and_bits(first, #0F), final = first >= #80
			atom size = second - #80
			if and_bits(first, #70) or size < 0 or not find(op, {0, 1, 2, 8, 9, 10}) then
				return 1002
			elsif op >= 8 and (not final or size > 125) then
				return 1002
			elsif (op = 0 and kind = 0) or ((op = 1 or op = 2) and kind) then
				return 1002
			end if
			integer extra = 0
			if size = 126 then
				extra = 2
			elsif size = 127 then
				extra = 8
			end if
			if length(buffer) < start + extra - 1 then
				exit
			end if
			if extra then
				size = 0
				for i = start to start + extra - 1 do
					size = size * 256 + buffer[i]
				end for
				start += extra
			end if
			if op < 8 and size + length(message) > most then
				return 1009
			end if
			if length(buffer) < start + 3 + size then
				exit
			end if
			sequence bytes = ""
			if size then
				bytes = unmask(buffer[start + 4 .. start + 3 + size], buffer[start .. start + 3])
			end if
			at = start + 4 + size

			if op = F_CLOSE then
				if size = 0 then
					return 1000
				elsif size = 1 or not close_code_ok(bytes[1] * 256 + bytes[2])
						or not is_text(bytes[3 .. $]) then
					return 1002
				end if
				return bytes[1] * 256 + bytes[2]
			elsif op = F_PING then
				if visitors[c][V_STATE] = OPEN and not send_frame(c, frame(F_PONG, bytes)) then
					return 0
				end if
			elsif op != F_PONG then
				if op then
					kind = op
				end if
				message &= bytes
				if final then
					if kind = F_TEXT and not is_text(message) then
						return 1007
					end if
					if visitors[c][V_STATE] = OPEN then
						inboxes[c] = append(inboxes[c], message)
						wake_receivers(c)
					end if
					message = {}
					kind = 0
				end if
			end if
		end while
		buffer = buffer[at .. $]
		task_yield() -- or somebody who sends all the time would hold up the others

		-- Do not take more than the program can deal with.
		while visitors[c][V_STATE] = OPEN and not stopping and too_many(inboxes[c], most) do
			wait_for(after(0.02))
		end while
		if visitors[c][V_STATE] = GONE then
			return 0
		end if
		object more = read_more(c, time() + patience, visitors[c][V_STATE] = OPEN)
		if sequence(more) then
			buffer &= more
			asked = 0
		elsif more = CLOSED or asked or visitors[c][V_STATE] != OPEN then
			return 0
		elsif stopping then
			return 1001
		else
			asked = 1
			if not send_frame(c, frame(F_PING, "")) then
				return 0
			end if
		end if
	end while
end function

function too_many(sequence messages, integer most)
	if length(messages) >= MOST_MESSAGES then
		return 1
	end if
	atom size = 0
	for i = 1 to length(messages) do
		size += length(messages[i])
	end for
	return size > 2 * most
end function

procedure read_job(integer c)
	try
		integer code = read_frames(c)
		if code then
			say_goodbye(c, code)
		else
			lose(c)
		end if
	finally
		visitors[c][V_READING] = 0
	end try
end procedure
constant READ_JOB = routine_id("read_job")

-- The connection is one of these from now on, until the handler returns.
procedure serve_websocket(integer c, sequence how)
	visitors[c] = {how[U_PATH], OPEN, how[U_MAX_MESSAGE], how[U_MAX_WAITING], 1, 0, 0}
	inboxes[c] = {}
	outboxes[c] = {}
	wakers[c] = {}
	async(READ_JOB, {c})
	integer code = 1000
	try
		call_proc(how[U_HANDLER], {c, how[U_REQUEST]})
	catch problem
		report("the websocket " & how[U_PATH], problem)
		code = 1011
	end try
	if stopping and code = 1000 then
		code = 1001
	end if
	say_goodbye(c, code)
	-- Give the visitor time to take what still waits, and to say goodbye too.
	atom deadline = time() + 2
	while visitors[c][V_STATE] != GONE and time() < deadline
			and (visitors[c][V_READING] or visitors[c][V_WRITING]) do
		wait_for(after(0.01))
	end while
	if visitors[c][V_STATE] != GONE then
		object ignored = sock:shutdown(sockets[c], sock:SD_SEND)
		linger(c)
	end if
	lose(c)
	while visitors[c][V_READING] or visitors[c][V_WRITING] do
		wait_for(after(0.01))
	end while
	visitors = remove(visitors, c)
	inboxes = remove(inboxes, c)
	outboxes = remove(outboxes, c)
	wakers = remove(wakers, c)
end procedure

--**
-- waits for the next message from a visitor of a WebSocket.
--
-- Parameters:
--   # ##visitor## : an atom, which the handler got
--   # ##seconds## : an atom, how long to wait at most. By default there is no
--     limit.
--
-- Returns:
--   An **object**:
--   * a sequence of bytes, the message. Text is UTF-8.
--   * 0 if the visitor has left, or the server stops
--   * -1 if no message came in time
--
-- See Also:
--   [[:send_message]], [[:websocket]]

public function receive_message(atom visitor, atom seconds = 0)
	atom deadline = time() + seconds
	while data:has(visitors, visitor) do
		sequence waiting = inboxes[visitor]
		if length(waiting) then
			inboxes[visitor] = waiting[2 .. $]
			return waiting[1]
		elsif visitors[visitor][V_STATE] != OPEN or stopping then
			return 0
		end if
		atom left = 0
		if seconds > 0 then
			left = deadline - time()
			if left <= 0 then
				return -1
			end if
		end if
		atom event = new_event()
		wakers[visitor] = append(wakers[visitor], event)
		object ignored = wait_for(event, left)
	end while
	return 0
end function

--**
-- sends a message to a visitor of a WebSocket.
--
-- Parameters:
--   # ##visitor## : an atom, which the handler got
--   # ##message## : a sequence of bytes. Text must be UTF-8; bytes that are not are
--     replaced.
--   # ##binary## : an integer, 1 to send it as binary data. The page then gets a
--     ##Blob## or an ##ArrayBuffer## rather than a string.
--
-- Returns:
--   An **integer**, 1, or 0 if the visitor has left or the server stops.
--
-- Comments:
--   This does not wait, so 1 does not mean that the message has arrived.
--
-- Example 1:
-- <eucode>
-- while send_message(visitor, json_text(readings())) do
--     wait_for(after(0.5))
-- end while
-- </eucode>
--
-- See Also:
--   [[:send_to_all]], [[:receive_message]]

public function send_message(atom visitor, sequence message, integer binary = 0)
	if stopping or not data:has(visitors, visitor) or visitors[visitor][V_STATE] != OPEN then
		return 0
	end if
	return send_frame(visitor, message_frame(message, binary))
end function

function message_frame(sequence message, integer binary)
	if binary then
		for i = 1 to length(message) do
			if not integer(message[i]) or message[i] < 0 or message[i] > 255 then
				error:crash("send_message: element %d of the message is not a byte (0 to 255)", i)
			end if
		end for
		return frame(F_BINARY, message)
	end if
	return frame(F_TEXT, clean_text(message))
end function

--**
-- sends a message to everyone who is connected to a WebSocket.
--
-- Parameters:
--   # ##path## : a sequence, the path as it was given to [[:websocket]]
--   # ##message## : a sequence of bytes, as for [[:send_message]]
--   # ##except## : an atom, a visitor who should not get it
--   # ##binary## : an integer, 1 to send it as binary data
--
-- See Also:
--   [[:send_message]], [[:visitors_of]]

public procedure send_to_all(sequence path, sequence message, atom except = 0, integer binary = 0)
	if stopping then
		return
	end if
	sequence bytes = message_frame(message, binary), all = visitors_of(path)
	for i = 1 to length(all) do
		if all[i] != except then
			integer ignored = send_frame(all[i], bytes)
		end if
	end for
end procedure

--**
-- tells who is connected to a WebSocket.
--
-- Parameters:
--   # ##path## : a sequence, the path as it was given to [[:websocket]]
--
-- Returns:
--   A **sequence** of visitors, for [[:send_message]].
--
-- See Also:
--   [[:send_to_all]]

public function visitors_of(sequence path)
	sequence all = {}
	for c => v in visitors do
		if v[V_STATE] = OPEN and equal(v[V_PATH], path) then
			all = append(all, c)
		end if
	end for
	return all
end function

constant NO_REQUEST = {"method" => "-", "target" => "-", "newer" => 1}

-- Closing at once could throw away what was sent if more is on its way here.
procedure linger(integer c)
	atom deadline = time() + 2
	integer rest = 0
	while rest < 1000000 do
		object more = read_more(c, deadline)
		if atom(more) then
			exit
		end if
		rest += length(more)
	end while
end procedure

procedure serve_requests(integer c, sequence address)
	integer going = 1
	while going and not stopping do
		object request = read_request(c)
		atom began = time()
		if integer(request) then
			if request then
				map reply = error_reply(request)
				going = send_reply(c, reply, NO_REQUEST, 0)
				log_line(address, NO_REQUEST, request, began)
				object ignored = sock:shutdown(sockets[c], sock:SD_SEND)
				linger(c)
			end if
			exit
		end if
		request["address"] = address
		map reply = answer_and_send(c, request)
		going = reply["going"]
		log_line(address, request, reply["status"], began)
		if going and data:has(reply, "websocket") then
			serve_websocket(c, reply["websocket"])
			exit
		end if
	end while
end procedure

procedure serve_connection(integer c, sequence address)
	try
		serve_requests(c, address)
	finally
		object ignored = sock:close(sockets[c])
		sockets = remove(sockets, c)
		pending = remove(pending, c)
		begun = remove(begun, c)
		connections -= 1
	end try
end procedure
constant SERVE_CONNECTION = routine_id("serve_connection")

procedure accept_connections()
	while not stopping do
		object client = 0
		if connections < max_connections then
			client = sock:accept(listener)
		end if
		if sequence(client) then
			object ignored = sock:set_blocking(client[1], 0)
			-- or the end of a reply may wait for the visitor to confirm its start
			ignored = sock:set_option(client[1], sock:IPPROTO_TCP, sock:TCP_NODELAY, 1)
			last_connection += 1
			connections += 1
			sockets[last_connection] = client[1]
			pending[last_connection] = ""
			async(SERVE_CONNECTION, {last_connection, client[2]})
		elsif find(client, {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN}) then
			integer ignored = wait_socket(listener, sock:POLL_READ, time() + 3600, 1)
		else
			-- too many connections, or no room for more: let some go first
			wait_for(after(0.02))
		end if
	end while
	object ignored = sock:close(listener)
	listener = 0
end procedure
constant ACCEPT_CONNECTIONS = routine_id("accept_connections")

--****
-- === Running

integer has_crash_routine = 0

--**
-- starts a server and returns, so that the program can do other things as well.
--
-- Parameters:
--   # ##port## : an integer, or 0 to have the system choose one that is free
--   # ##options## : a map, as for [[:serve]]
--
-- Returns:
--   An **integer**, the port, or 0 if it cannot be used: most often another
--   program uses it already.
--
-- Comments:
--   The server works while the program waits with [[:wait_for]] or calls
--   ##task_yield##. A program has one server at a time.
--
-- Example 1:
-- <eucode>
-- if start_server(8080) = 0 then
--     puts(2, "Port 8080 is in use\n")
--     abort(1)
-- end if
-- while 1 do
--     collect_prices()
--     wait_for(after(60))
-- end while
-- </eucode>
--
-- See Also:
--   [[:serve]], [[:stop_server]]

public function start_server(integer port = 8080, neu:map options = {=>})
	if not equal(listener, 0) then
		error:crash("start_server: the server is running already")
	end if
	for name => value in options do
		if not find(name, {"address", "log", "max_body", "max_connections", "timeout"}) then
			error:crash("start_server: there is no option \"%s\"", {name})
		end if
	end for
	sequence address = data:get(options, "address", "127.0.0.1")
	log_requests = data:get(options, "log", 1)
	max_body = data:get(options, "max_body", 10 * 1024 * 1024)
	max_connections = data:get(options, "max_connections", 1000)
	patience = data:get(options, "timeout", 30)

	object s = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
	if atom(s) then
		return 0
	end if
	object ignored
	ifdef not WINDOWS then
		-- or the port could not be used for a minute after the server was stopped.
		-- On Windows this would let two programs have the same port.
		ignored = sock:set_option(s, sock:SOL_SOCKET, sock:SO_REUSEADDR, 1)
	end ifdef
	integer tries = 1
	if port = 0 then
		tries = 50
	end if
	integer ok = 0, chosen = port
	for i = 1 to tries do
		if port = 0 then
			chosen = 20000 + rand(10000)
		end if
		if sock:bind(s, address, chosen) = sock:OK then
			ok = 1
			exit
		end if
	end for
	if not ok or sock:listen(s, 511) != sock:OK then
		ignored = sock:close(s)
		return 0
	end if
	ignored = sock:set_blocking(s, 0)
	listener = s
	stopping = 0
	if not has_crash_routine then
		has_crash_routine = 1
		crash_routine(routine_id("on_crash"))
	end if
	integer own = on_job_error(REPORT_JOB)
	if own != -1 then
		on_job_error(own) -- the program has one already
	end if
	listener_job = async(ACCEPT_CONNECTIONS)
	return chosen
end function

--**
-- stops the server. Requests that are being answered are finished first, and
-- WebSockets are closed.
--
-- Comments:
--   A handler can call this too. ##serve## then returns.

public procedure stop_server()
	stopping = 1
	for c => v in visitors do
		wake_receivers(c)
	end for
	for i = length(w_idle) to 1 by -1 do
		if w_idle[i] then
			atom event = w_events[i]
			stop_watching(i)
			signal(event, 0)
		end if
	end for
end procedure

--**
-- answers requests until [[:stop_server]] is called or the program is stopped.
--
-- Parameters:
--   # ##port## : an integer. The address in a browser is then
--     ##http:~//127.0.0.1:8080##, with this number at its end.
--   # ##options## : a map
--     * ##"address"## ~=> ##"0.0.0.0"## to answer other computers too. The default
--       is ##"127.0.0.1"##, this computer only.
--     * ##"log"## ~=> 0 not to show a line for each request
--     * ##"max_body"## ~=> the most bytes that a visitor may send at once. The
--       default is 10 MB. Larger requests get a 413 reply.
--     * ##"max_connections"## ~=> how many visitors may be connected at the same
--       time. The default is 1000. More of them wait.
--     * ##"timeout"## ~=> how many seconds a visitor may take to send a request,
--       or leave a connection unused. The default is 30.
--
-- Comments:
--   The program stops with a message if the port cannot be used.
--
-- Example 1:
-- <eucode>
-- serve(8080, {"address" => "0.0.0.0", "log" => 0})
-- </eucode>
--
-- See Also:
--   [[:route]], [[:start_server]]

public procedure serve(integer port = 8080, neu:map options = {=>})
	integer used = start_server(port, options)
	if used = 0 then
		error:crash("serve: port %d cannot be used. Most often another program uses it already.", port)
	end if
	if data:get(options, "log", 1) then
		printf(1, "Listening on http://%s:%d (Ctrl+C stops it)\n",
			{data:get(options, "address", "127.0.0.1"), used})
		io:flush(1)
	end if
	wait_for_server()
end procedure

--**
-- waits until a server that [[:start_server]] started has stopped.
--
-- See Also:
--   [[:stop_server]]

public procedure wait_for_server()
	while not equal(listener, 0) or connections > 0 do
		wait_for(after(0.2))
		if is_done(listener_job) then
			wait_for(listener_job) -- has its error, if it failed
		end if
	end while
end procedure

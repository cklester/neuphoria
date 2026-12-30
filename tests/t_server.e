-- std/net/server.e: the server and its visitors are jobs of this one program,
-- which talk over real sockets
include std/async.e
include std/cmdline.e
include std/error.e
include std/filesys.e
include std/io.e
include std/json.e
include std/math.e
include std/net/server.e
include std/os.e
include std/search.e
include std/socket.e as sock
include std/unicode.e
include std/unittest.e

-- Handlers ------------------------------------------------------------------

function hello(map request)
	return "Hello, " & param(request, "name")
end function

function first(map request)
	return "first"
end function

function rest_of(map request)
	return param(request, "rest")
end function

function show(map request)
	sequence files = {}
	for i = 1 to length(request["files"]) do
		map one = request["files"][i]
		files = append(files, {one["name"], one["filename"], one["type"], utf8_decode(one["data"])})
	end for
	return json_reply({
		"method" => request["method"], "path" => request["path"], "query" => request["query"],
		"form" => request["form"], "a" => json_array(param_list(request, "a")),
		"cookies" => request["cookies"], "size" => length(request["body"]),
		"files" => json_array(files), "x" => header(request, "X-Test", "none"),
		"address" => request["address"]})
end function

-- which values of a request are text, so that JSON has them as strings
function kinds(map request)
	sequence not_text = {}
	sequence names = {"method", "path", "target", "address"}
	for i = 1 to length(names) do
		if not string(request[names[i]]) then
			not_text = append(not_text, names[i])
		end if
	end for
	names = {"params", "query", "form", "headers", "cookies"}
	for i = 1 to length(names) do
		for key => value in request[names[i]] do
			if not string(key) or not string(value) then
				not_text = append(not_text, names[i] & " " & key)
			end if
		end for
	end for
	return json_reply(json_array(not_text))
end function

function give_json(map request)
	object x = json_body(request)
	if not map(x) then
		return 400
	end if
	x["seen"] = JSON_TRUE
	return x
end function

function slow(map request)
	wait_for(after(0.3))
	return "slow"
end function

function cookies(map request)
	map reply = set_cookie(redirect_reply("/hello/x"), "a", "1; 2")
	return set_cookie(reply, "b", "x", {"max_age" => 60, "secure" => 1, "scripts" => 1, "same_site" => "Strict"})
end function

function evil_header(map request)
	return with_header(text_reply("x"), "X-A", "a\r\nX-Evil: 1")
end function

function big(map request)
	return repeat('z', 3000000)
end function

function number(map request)
	return 204
end function

function download(map request)
	return file_reply("server_site/a.txt", "my file.txt")
end function

function no_text(map request)
	return "ÿ<"
end function

function check(map request)
	if equal(request["path"], "/secret") then
		return error_reply(401)
	end if
	return request
end function

function on_error(map request, integer status, sequence message)
	return html_reply(sprintf("Sorry %d ", status) & escape_html(request["path"]), status)
end function

-- Visitors ------------------------------------------------------------------

integer port = 0

function visit()
	sock:socket s = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
	integer ok = sock:connect(s, "127.0.0.1", port)
	test_equal("connect", sock:OK, ok)
	ok = sock:set_blocking(s, 0)
	return s
end function

procedure say(sock:socket s, sequence text)
	integer at = 1
	atom stop_at = time() + 10
	while at <= length(text) and time() < stop_at do
		integer n = sock:send(s, text, 0, at)
		if n < 0 then
			exit
		end if
		at += n
		if at <= length(text) then
			wait_for(after(0.001))
		end if
	end while
end procedure

-- what comes until the server closes the connection, or `wanted` has come
function hear(sock:socket s, sequence wanted = "")
	sequence got = ""
	atom stop_at = time() + 40
	while time() < stop_at do
		object more = sock:receive(s, 0, 65536)
		if sequence(more) then
			got &= more
			if length(wanted) and match(wanted, got) then
				exit
			end if
		elsif find(more, {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN}) then
			wait_for(after(0.001))
		else
			exit
		end if
	end while
	return got
end function

-- one request on a connection of its own
function ask(sequence text)
	sock:socket s = visit()
	say(s, text)
	sequence got = hear(s)
	object ignored = sock:close(s)
	return got
end function

constant LAST = " HTTP/1.1\r\nHost: x\r\nConnection: close\r\n"

function fetch(sequence address, sequence more = "")
	return ask("GET " & address & LAST & more & "\r\n")
end function

function post(sequence address, sequence kind, sequence body)
	return ask("POST " & address & LAST & "Content-Type: " & kind &
		sprintf("\r\nContent-Length: %d\r\n\r\n", length(body)) & body)
end function

function status_of(sequence reply)
	if length(reply) < 12 then
		return reply
	end if
	return reply[10 .. 12]
end function

function body_of(sequence reply)
	integer k = match("\r\n\r\n", reply)
	if k = 0 then
		return "no body: " & reply
	end if
	return reply[k + 4 .. $]
end function

function part(sequence reply, sequence path)
	object x = json_parse(utf8_decode(body_of(reply)))
	if json_is_error(x) then
		return reply
	end if
	return json_get(x, path)
end function

-- Values and JSON -------------------------------------------------------------

test_equal("json_to_data", {"a" => {1, 2}, "b" => {"c" => 1, "d" => 0}, "e" => JSON_NULL, "f" => {}},
	json_to_data(json_parse(`{"a":[1,2],"b":{"c":true,"d":false},"e":null,"f":[]}`)))
test_equal("json_to_data, a key twice", {"a" => 2}, json_to_data(json_parse(`{"a":1,"a":2}`)))
test_equal("json_to_data, an atom", 5, json_to_data(5))
test_equal("json_from_data", `{"n":"Ann","l":["en","fr"],"t":true,"x":[1.5,2],"e":"","m":{},"z":null}`,
	json_text(json_from_data({"n" => "Ann", "l" => {"en", "fr"}, "t" => JSON_TRUE, "x" => {1.5, 2},
		"e" => "", "m" => {=>}, "z" => JSON_NULL})))
test_equal("json_from_data, lists of numbers", `[[1,2],[],[{"a":1}],[65,66],[],[-3],"AB"]`,
	json_text(json_from_data({json_array({1, 2}), json_array(), json_array({{"a" => 1}}), {65, 66}, {},
		json_array({-3}), "AB"})))
string dashes = repeat('-', 3)
test_equal("json_from_data, text from repeat()", `{"list":[45,45],"text":"---"}`,
	json_text(json_from_data({"list" => repeat('-', 2), "text" => dashes})))
test_equal("json_from_data, top level", {`[72,105]`, `"Hi"`, `[]`, `""`},
	{json_text(json_from_data({72, 105})), json_text(json_from_data("Hi")),
	 json_text(json_from_data({})), json_text(json_from_data(""))})
sequence mixed = `{"a":[72,105],"b":"Hi","c":[],"d":"","e":["x",[1]],"f":"é"}`
test_equal("JSON to data and back", mixed, json_text(json_from_data(json_to_data(json_parse(mixed)))))
test_equal("json_from_data, a tagged object", `{"a":["x",300]}`,
	json_text(json_from_data(json_object({"a"}, {{"x", 300}}))))
test_equal("escape_html", "&lt;a href=&quot;x&quot;&gt;&amp;&#39;", escape_html(`<a href="x">&'`))
test_equal("escape_html, nothing to do", "abc", escape_html("abc"))

-- Files -----------------------------------------------------------------------

object ignored = remove_directory("server_site", 1)
ignored = create_directory("server_site")
ignored = create_directory("server_site/sub")
ignored = create_directory("server_site/home")
ignored = create_directory("server_site/.git")
ignored = write_file("server_site/a.txt", "0123456789", BINARY_MODE)
ignored = write_file("server_site/home/index.html", "<h1>Home</h1>", BINARY_MODE)
ignored = write_file("server_site/sub/b&c.css", "b{}", BINARY_MODE)
ignored = write_file("server_site/.secret", "secret", BINARY_MODE)
ignored = write_file("server_site/.git/config", "secret", BINARY_MODE)
ignored = write_file("server_secret.txt", "secret", BINARY_MODE)
ignored = write_file("server_site/large.bin", repeat_pattern("0123456789abcdef", 6000), BINARY_MODE)

function repeat_pattern(sequence s, integer n)
	sequence t = ""
	for i = 1 to n do
		t &= s
	end for
	return t
end function

route("GET /hello/:name", routine_id("hello"))
route("GET /hello/first", routine_id("first"))
route("GET /rest/*rest", routine_id("rest_of"))
route("GET /show", routine_id("show"))
route("POST /show", routine_id("show"))
route("POST /json", routine_id("give_json"))
route("GET /slow", routine_id("slow"))
route("GET /cookies", routine_id("cookies"))
route("GET /kinds/:a", routine_id("kinds"))
route("POST /kinds/:a", routine_id("kinds"))
route("GET /evil", routine_id("evil_header"))
route("GET /big", routine_id("big"))
route("GET /number", routine_id("number"))
route("GET /download", routine_id("download"))
route("GET /no-text", routine_id("no_text"))
route("GET /secret", routine_id("first"))
static_files("/files", "server_site", {"list" => 1})
static_files("/", "server_site/home", {"max_age" => 60})

port = start_server(0, {"log" => 0, "max_body" => 100000, "timeout" => 2})
test_true("start_server", port > 0)

-- Routes ----------------------------------------------------------------------

sequence r = fetch("/hello/Ann")
test_equal("a route", "Hello, Ann", body_of(r))
test_equal("status", "HTTP/1.1 200 OK\r\n", r[1 .. 17])
test_true("text is not taken for a page", match("Content-Type: text/plain", r) and match("nosniff", r))
test_true("length", match("\r\nContent-Length: 10\r\n", r))
test_true("date", match("\r\nDate: ", r) and match(" GMT\r\n", r))
test_equal("a path without parameters comes first", "first", body_of(fetch("/hello/first")))
test_equal("a parameter is decoded", "Hello, J\xC3\xB6 a/b+c", body_of(fetch("/hello/J%C3%B6%20a%2Fb+c")))
test_equal("not a proper escape", "Hello, 5%", body_of(fetch("/hello/5%")))
test_equal("a parameter that is not UTF-8", "Hello, \xEF\xBF\xBD", body_of(fetch("/hello/%FF")))
test_equal("a parameter cannot be empty", "404", status_of(fetch("/hello/")))
test_equal("star", "a/b/", body_of(fetch("/rest/a/b/")))
test_equal("no route", "404", status_of(fetch("/nothing")))
r = ask("DELETE /show" & LAST & "\r\n")
test_equal("another method", "405", status_of(r))
test_true("allowed methods", match("\r\nAllow: GET, POST, HEAD, OPTIONS\r\n", r))
r = ask("OPTIONS /show" & LAST & "\r\n")
test_equal("OPTIONS", "204", status_of(r))
r = ask("HEAD /hello/Ann" & LAST & "\r\n")
test_equal("HEAD has no body", "", body_of(r))
test_true("HEAD has the length", match("Content-Length: 10\r\n", r))
r = fetch("/number")
test_true("a status number", match("HTTP/1.1 204 No Content\r\n", r) and not match("Content-Length", r))
test_equal("text is sent in UTF-8", "\xC3\xBF<", body_of(fetch("/no-text")))
test_equal("a large reply", repeat('z', 3000000), body_of(fetch("/big")))
test_true("a header cannot hold another", match("\r\nX-A: a  X-Evil: 1\r\n", fetch("/evil")))

-- Requests ----------------------------------------------------------------------

r = fetch("/show?a=1&b=x+y%26&a=2&c&=z&&d=%3Cb%3E", "Cookie: s=1; t=a%20b;u\r\nX-TEST:  yes \r\n")
test_equal("query", "x y&", part(r, {"query", "b"}))
test_equal("the last one counts", "2", part(r, {"query", "a"}))
test_equal("param_list", {JSON_ARRAY, {"1", "2"}}, part(r, {"a"}))
test_equal("a name alone", "", part(r, {"query", "c"}))
test_equal("cookie", "a b", part(r, {"cookies", "t"}))
test_equal("header()", "yes", part(r, {"x"}))
test_equal("address", "127.0.0.1", part(r, {"address"}))
test_equal("a whole address", "/show", part(fetch("http://example.org/show"), {"path"}))
test_equal("text in a request is a string", {JSON_ARRAY, {}},
	json_parse(body_of(fetch("/kinds/x?a=&b=%C3%A9", "Cookie: a=; b=1\r\nX-Empty:\r\nX-Test: yes\r\n"))))
test_equal("text in a form is a string", {JSON_ARRAY, {}}, json_parse(body_of(post("/kinds/x",
	"multipart/form-data; boundary=XX", "--XX\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n\r\n--XX--\r\n"))))

r = post("/show?a=0", "application/x-www-form-urlencoded; charset=utf-8", "a=1&n=%C3%A9+%")
test_equal("form", "é %", part(r, {"form", "n"}))
test_equal("form and query", {JSON_ARRAY, {"0", "1"}}, part(r, {"a"}))
r = post("/show", "multipart/form-data; boundary=\"XX\"",
	"before\r\n--XX\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\none\r\ntwo\r\n" &
	"--XX\r\nContent-Disposition: form-data; name=\"f\"; filename=\"C:\\dir\\x;y.png\"\r\nContent-Type: image/png\r\n\r\n\r\n--X\r\n" &
	"--XX\r\ncontent-disposition: form-data; name=empty; filename=\"\"\r\n\r\n\r\n--XX--\r\n")
test_equal("form with a file", "one\r\ntwo", part(r, {"form", "a"}))
test_equal("the file", {JSON_ARRAY, {{JSON_ARRAY, {"f", "x;y.png", "image/png", "\r\n--X"}}}}, part(r, {"files"}))
test_equal("form without an end", "400", status_of(post("/show", "multipart/form-data; boundary=XX",
	"--XX\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\none")))
test_equal("a part that ends inside its headers", "400", status_of(post("/show", "multipart/form-data; boundary=XX",
	"--XX\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n--XX--\r\n")))
test_equal("form without a boundary", "400", status_of(post("/show", "multipart/form-data", "--XX--")))

test_equal("json", `{"a":[1,3.5],"seen":true}`, body_of(post("/json", "application/json", `{"a":[1,3.5]}`)))
test_equal("json in another language", utf8_encode(`{"é":"中 😀","seen":true}`), body_of(post("/json", "application/json", utf8_encode(`{"é":"中 😀"}`))))
test_equal("bad json", "400", status_of(post("/json", "application/json", `{"a":`)))
test_equal("json with bytes that are not text", "400", status_of(post("/json", "application/json", "{\"a\":\"\xFF\"}")))

r = fetch("/cookies")
test_equal("redirect", "303", status_of(r))
test_true("redirect to", match("\r\nLocation: /hello/x\r\n", r))
test_true("a cookie", match("\r\nSet-Cookie: a=1%3B%202; Path=/; SameSite=Lax; HttpOnly\r\n", r))
test_true("another", match("\r\nSet-Cookie: b=x; Path=/; SameSite=Strict; Max-Age=60; Secure\r\n", r))

-- Connections ----------------------------------------------------------------

sock:socket s = visit()
say(s, "GET /hello/1 HTTP/1.1\r\nHost: x\r\n\r\nGET /hello/2 HTTP/1.1\r\nHost: x\r\n\r\n\r\nGET /hello/3" & LAST & "\r\n")
r = hear(s)
integer a = match("Hello, 1", r), b = match("Hello, 2", r), c = match("Hello, 3", r)
test_true("several requests at once are answered in order", a and b > a and c > b)
ignored = sock:close(s)

s = visit()
sequence slowly = "GET /hello/bytes" & LAST & "\r\n"
for i = 1 to length(slowly) do
	say(s, slowly[i .. i])
	if remainder(i, 8) = 0 then
		wait_for(after(0.001))
	end if
end for
test_equal("a request that comes byte by byte", "Hello, bytes", body_of(hear(s)))
ignored = sock:close(s)

r = ask("GET /hello/old HTTP/1.0\r\n\r\n")
test_true("HTTP/1.0 closes", match("Hello, old", r) and match("Connection: close", r))

r = ask("POST /show" & LAST & "Transfer-Encoding: chunked\r\nContent-Type: application/x-www-form-urlencoded\r\n\r\n" &
	"3;x=y\r\na=1\r\nA\r\n&n=1234567\r\n0\r\nTrailer: 1\r\n\r\n")
test_equal("chunks", "1234567", part(r, {"form", "n"}))
s = visit()
say(s, "POST /show" & LAST & "Expect: 100-continue\r\nContent-Length: 3\r\n\r\n")
test_equal("100-continue", "HTTP/1.1 100 Continue\r\n\r\n", hear(s, "\r\n\r\n"))
say(s, "abc")
test_equal("and then the reply", 3, part(hear(s), {"size"}))
ignored = sock:close(s)

atom began = time()
sequence visitors = {}
for i = 1 to 20 do
	visitors = append(visitors, async(routine_id("fetch"), {"/slow", ""}))
end for
sequence replies = wait_all(visitors)
test_true("many at the same time", time() - began < 5)
integer all_good = 1
for i = 1 to 20 do
	all_good = all_good and equal(body_of(replies[i]), "slow")
end for
test_true("each gets its reply", all_good)

-- more than there used to be places for files
visitors = {}
for i = 1 to 60 do
	visitors = append(visitors, async(routine_id("fetch"), {"/files/large.bin", ""}))
end for
replies = wait_all(visitors)
all_good = 1
sequence large = repeat_pattern("0123456789abcdef", 6000)
for i = 1 to 60 do
	all_good = all_good and equal(body_of(replies[i]), large)
end for
test_true("sixty files at the same time", all_good)

-- Two visitors send all their requests at once, so that the next one is always
-- there already. Those who come before and after them must not have to wait for all that.
sequence order = {}
function in_turn(map request)
	order = append(order, param(request, "name"))
	return "ok"
end function
route("GET /turn/:name", routine_id("in_turn"))
sequence hurry = ""
for i = 1 to 200 do
	hurry &= "GET /turn/busy HTTP/1.1\r\nHost: x\r\n\r\n"
end for
hurry &= "GET /turn/busy" & LAST & "\r\n"
visitors = {async(routine_id("fetch"), {"/turn/first", ""}), async(routine_id("ask"), {hurry}),
	async(routine_id("ask"), {hurry}), async(routine_id("fetch"), {"/turn/last", ""})}
replies = wait_all(visitors)
test_equal("all requests that came at once are answered", 402, length(find_all("busy", order)))
test_equal("and each gets its reply", 201, length(match_all("200 OK", replies[2])))
sequence places = {find("first", order), find("last", order)}
test_true(sprintf("busy visitors do not keep others waiting (places %d and %d of 404)", places),
	min(places) > 0 and max(places) < 100)

-- What is not a proper request ----------------------------------------------------

function refused(sequence text)
	return status_of(ask(text))
end function

test_equal("a few empty lines first", "200", status_of(ask("\r\n\r\nGET /hello/first" & LAST & "\r\n")))
sequence tiny = ""
for i = 1 to 20000 do
	tiny &= "\r\n"
end for
test_equal("thousands of them", "400", refused(tiny & "GET /hello/first" & LAST & "\r\n"))
tiny = ""
for i = 1 to 50000 do
	tiny &= "1\r\nx\r\n"
end for
-- another request follows right after the last chunk
atom chunks_began = time()
sequence answers = ask("POST /show HTTP/1.1\r\nHost: x\r\nTransfer-Encoding: chunked\r\n\r\n" & tiny &
	"0\r\nA-Trailer: 1\r\n\r\nGET /hello/first" & LAST & "\r\n")
test_equal("tiny chunks", "200", status_of(answers))
integer second = match("HTTP/1.1 ", answers, 10)
test_true("the request after them", second and equal("200", status_of(answers[second .. $])))
test_true("which take no time", time() - chunks_began < 10)
test_equal("nonsense", "400", refused("hello\r\n\r\n"))
test_equal("a tab in the address", "400", refused("GET /a\tb HTTP/1.1\r\nHost: x\r\n\r\n"))
test_equal("no slash", "400", refused("GET hello HTTP/1.1\r\nHost: x\r\n\r\n"))
test_equal("version", "505", refused("GET / HTTP/3.0\r\nHost: x\r\n\r\n"))
test_equal("no host", "400", refused("GET / HTTP/1.1\r\n\r\n"))
test_equal("two hosts", "400", refused("GET / HTTP/1.1\r\nHost: x\r\nHost: y\r\n\r\n"))
test_equal("a space before the colon", "400", refused("GET / HTTP/1.1\r\nHost : x\r\n\r\n"))
test_equal("a folded header", "400", refused("GET / HTTP/1.1\r\nHost: x\r\nA: b\r\n c: d\r\n\r\n"))
test_equal("a zero byte in a header", "400", refused("GET / HTTP/1.1\r\nHost: x\r\nA: b\0c\r\n\r\n"))
test_equal("a zero byte in the path", "400", refused("GET /files/a.txt%00.html" & LAST & "\r\n"))
test_equal("length and chunks", "400", refused("POST /show" & LAST & "Content-Length: 3\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n"))
test_equal("two lengths", "400", refused("POST /show" & LAST & "Content-Length: 3\r\nContent-Length: 4\r\n\r\nabcd"))
test_equal("a length that is not a number", "400", refused("POST /show" & LAST & "Content-Length: +3\r\n\r\nabc"))
test_equal("a negative length", "400", refused("POST /show" & LAST & "Content-Length: -1\r\n\r\n"))
test_equal("an unknown encoding", "501", refused("POST /show" & LAST & "Transfer-Encoding: gzip\r\n\r\n"))
test_equal("a bad chunk", "400", refused("POST /show" & LAST & "Transfer-Encoding: chunked\r\n\r\nxyz\r\n"))
test_equal("a chunk that is longer than it says", "400", refused("POST /show" & LAST & "Transfer-Encoding: chunked\r\n\r\n1\r\nab\r\n0\r\n\r\n"))
test_equal("too much", "413", refused("POST /show" & LAST & "Content-Length: 100001\r\n\r\n"))
test_equal("much too much", "413", refused("POST /show" & LAST & "Content-Length: 99999999999999\r\n\r\n"))
test_equal("too much in chunks", "413", refused("POST /show" & LAST & "Transfer-Encoding: chunked\r\n\r\nFFFFFFFF\r\n"))
test_equal("too much, and sent all the same", "413",
	refused("POST /show" & LAST & "Content-Length: 300000\r\n\r\n" & repeat('x', 300000)))
test_equal("headers without end", "431", refused("GET / HTTP/1.1\r\nHost: x\r\nA: " & repeat('a', 70000)))
-- at the same time, since the server waits for each until its time is up
replies = wait_all({
	async(routine_id("refused"), {"GET / HT"}),
	async(routine_id("refused"), {"POST /show" & LAST & "Content-Length: 5\r\n\r\nab"}),
	async(routine_id("ask"), {""})})
test_equal("half a request", "408", replies[1])
test_equal("a body that does not come", "408", replies[2])
test_equal("someone who says nothing", "", replies[3])
s = visit()
say(s, "GET /big" & LAST & "\r\n")
ignored = sock:close(s)
test_equal("goes on after someone left in the middle", "Hello, x", body_of(fetch("/hello/x")))

-- Files -----------------------------------------------------------------------

r = fetch("/files/a.txt")
test_equal("a file", "0123456789", body_of(r))
test_true("its type", match("Content-Type: text/plain", r))
a = match("ETag: ", r)
sequence tag = r[a + 6 .. match("\r\n", r, a) - 1]
r = fetch("/files/a.txt", "If-None-Match: " & tag & "\r\n")
test_true("a file that has not changed", equal(status_of(r), "304") and equal(body_of(r), ""))
r = fetch("/files/a.txt", "Range: bytes=2-4\r\n")
test_true("a part", match("\r\nContent-Range: bytes 2-4/10\r\n", r) and equal(body_of(r), "234") and equal(status_of(r), "206"))
test_equal("from the middle on", "789", body_of(fetch("/files/a.txt", "Range: bytes=7-\r\n")))
test_equal("the end", "89", body_of(fetch("/files/a.txt", "Range: bytes=-2\r\n")))
test_equal("outside", "416", status_of(fetch("/files/a.txt", "Range: bytes=10-\r\n")))
test_equal("a part that makes no sense", "0123456789", body_of(fetch("/files/a.txt", "Range: bytes=4-2\r\n")))
test_equal("a part of what has changed", "0123456789", body_of(fetch("/files/a.txt", "Range: bytes=2-4\r\nIf-Range: \"old\"\r\n")))
r = fetch("/")
test_true("index.html", equal(body_of(r), "<h1>Home</h1>") and match("max-age=60", r) and match("Content-Type: text/html", r))
r = fetch("/files/sub")
test_true("a folder needs a slash", equal(status_of(r), "301") and match("Location: /files/sub/\r\n", r))
r = fetch("/files/sub/")
test_true("a list of files", match(`<a href="./b%26c.css">b&amp;c.css</a>`, r))
test_equal("a name with an escape", "b{}", body_of(fetch("/files/sub/b%26c.css")))
test_false("hidden files are not in the list", match("secret", fetch("/files/")))
r = fetch("/download")
test_true("a download", match("attachment; filename*=UTF-8''my%20file.txt", r) and equal(body_of(r), "0123456789"))

sequence outside = {"/files/../server_secret.txt", "/files/%2e%2e/server_secret.txt",
	"/files/..%2fserver_secret.txt", "/files/sub/..%5c..%5cserver_secret.txt",
	"/files/%2E%2E%5Cserver_secret.txt", "/../server_secret.txt", "/files/.secret",
	"/files/.git/config", "/files/sub/%2e%2e/.secret", "/files/./.secret", "/files//.secret",
	"/files/a.txt/", "/files/a.txt%5c", "/files/" & repeat('a', 5000), "/files/nul", "/files/a.txt."}
for i = 1 to length(outside) do
	r = fetch(outside[i])
	test_true("not to be seen: " & outside[i], equal(status_of(r), "404") and not match("secret", body_of(r)))
end for
r = fetch("//example.org/..")
test_false("does not send anyone elsewhere", match("Location: //", r))

-- Before each, and pages for errors -------------------------------------------------

before_each(routine_id("check"))
error_pages(routine_id("on_error"))
test_equal("before_each stops a request", "401", status_of(fetch("/secret")))
test_equal("before_each lets it go on", "Hello, x", body_of(fetch("/hello/x")))
test_equal("error_pages, no route", "Sorry 404 /&lt;x&gt;", body_of(fetch("/%3Cx%3E")))
test_equal("error_pages, from a handler", "Sorry 400 /json", body_of(post("/json", "application/json", "1")))

-- The end --------------------------------------------------------------------

s = visit()
say(s, "GET /slow" & LAST & "\r\n")
sock:socket unused = visit()
wait_for(after(0.1))
stop_server()
test_equal("a request is finished before the server stops", "slow", body_of(hear(s)))
wait_for_server()
ignored = sock:close(s)
ignored = sock:close(unused)
port = start_server(port, {"log" => 0})
test_true("it can start again at the same port", port > 0)
test_equal("and works", "Hello, x", body_of(fetch("/hello/x")))
test_equal("a port that is in use", sock:ERR_ADDRINUSE, try_port(port))
stop_server()
wait_for_server()

function try_port(integer p)
	sock:socket other = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
	integer result = sock:bind(other, "127.0.0.1", p)
	ignored = sock:close(other)
	return result
end function

ignored = delete_file("server_secret.txt")
ignored = remove_directory("server_site", 1)

test_report()

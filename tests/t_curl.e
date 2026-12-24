-- std/net/curl.e and std/net/webclient.e: libcurl, HTTP and WebSockets. The
-- server is curl_server.e, on 127.0.0.1: this program starts itself again to
-- run it. Nothing here goes to the internet. Without libcurl, or without its
-- WebSockets, the tests that need them are left out.
include std/async.e
include std/cmdline.e
include std/dll.e
include std/filesys.e
include std/io.e
include std/machine.e
include std/net/curl.e
include std/net/webclient.e as web
include std/os.e
include std/pipeio.e as pipe
include std/search.e
include std/sequence.e
include std/unittest.e
include curl_server.e

ifdef not BITS64 then
	-- the libffi FFI is the 64-bit back end; the 32-bit one has none of this
	test_report()
	abort(0)
end ifdef

constant cmd = command_line()
if length(cmd) = 4 and equal(cmd[3], "--curl-test-server") then
	run_server(cmd[4])
	abort(0)
end if

-- what needs no server
test_true("an error value", web:is_error({-28, "timed out"}))
test_false("an answer is no error", web:is_error({200, {}, ""}))
test_false("a message is no error", web:is_error({WS_TEXT, "hi"}))
test_false("nothing is no error", web:is_error(0))
test_equal("receiving from a WebSocket that never was", WEB_ERR_CLOSED, first_of(web:ws_recv(99)))
ws_close(99)

function first_of(object x)
	if atom(x) then
		return x
	end if
	return x[1]
end function

if not web_available() then
	puts(1, "libcurl was not found: skipping the tests that need it\n")
	test_false("curl_has() without libcurl", curl_has())
	test_equal("http_get() without libcurl", WEB_ERR_NO_LIBRARY,
		first_of(web:http_get("http://127.0.0.1/")))
	test_equal("ws_connect() without libcurl", WEB_ERR_NO_LIBRARY,
		first_of(ws_connect("ws://127.0.0.1/")))
	test_true("web_info() without libcurl", web:is_error(web_info()))
	test_false("ws_available() without libcurl", ws_available())
	test_report()
	abort(0)
end if

constant info = web_info()
printf(1, "libcurl %s, %s, ws: %d, wss: %d\n", {info[1], info[2], ws_available(0), ws_available()})
test_true("curl_has() a function", curl_has("curl_easy_init"))
test_false("curl_has() no such function", curl_has("curl_no_such_function"))
test_true("http is there", find("http", info[3]))

-- libcurl's own table of options says which C type each one takes: see that
-- curl_setopt()'s rule, by number, agrees with it for each constant used
if curl_has("curl_easy_option_by_id") then
	sequence by_type = repeat(0, 9)
	for option = 1 to 40400 do
		atom p = curl_easy_option_by_id(option)
		if p then
			integer t = c_struct_get(p, curl_easyoption, "type")
			integer ok
			switch t do
				case CURLOT_LONG, CURLOT_VALUES then
					ok = option < 10000
				case CURLOT_OBJECT, CURLOT_STRING, CURLOT_SLIST, CURLOT_CBPTR then
					ok = option > 10000 and option < 20000
				case CURLOT_FUNCTION then
					ok = option > 20000 and option < 30000
				case CURLOT_OFF_T then
					ok = option > 30000 and option < 40000
				case CURLOT_BLOB then
					ok = option > 40000
				case else
					ok = 0
			end switch
			by_type[t + 1] += 1
			if not ok then
				test_fail(sprintf("option %d has type %d", {option, t}))
			end if
		end if
	end for
	test_false("options of every type were seen", find(0, by_type))
end if

-- start the server
constant port = free_port()
constant base = "http://127.0.0.1:" & port, ws_base = "ws://127.0.0.1:" & port
sequence start_server
ifdef EUC then
	start_server = {cmd[1]}
elsedef
	start_server = {cmd[1]} & option_switches() & {cmd[2]}
end ifdef
-- a proxy in the environment is not for this server
setenv("no_proxy", "127.0.0.1", 1)
object server = pipe:exec(build_commandline(start_server & {"--curl-test-server", port}),
	pipe:create())
test_true("the server starts", sequence(server))
object r = 0
for i = 1 to 100 do
	r = web:http_get(base & "/hello", {}, 5)
	if not web:is_error(r) then
		exit
	end if
	sleep(0.1)
end for
if web:is_error(r) then
	test_fail("no answer from the server: " & r[2])
	test_report()
	abort(0)
end if

-- HTTP ---------------------------------------------------------------------

test_equal("GET status", 200, r[HTTP_STATUS])
test_equal("GET body", "hello", r[HTTP_BODY])
test_equal("GET headers", {{"content-type", "text/plain"}, {"x-two", "one"}, {"x-two", "two"},
	{"content-length", "5"}}, r[HTTP_HEADERS])
test_equal("http_header()", "text/plain", http_header(r, "Content-TYPE"))
test_equal("http_header(), not there", 0, http_header(r, "Server"))

function echo(sequence response, sequence what)
	if web:is_error(response) then
		return response[2]
	end if
	return match(what, response[HTTP_BODY]) > 0
end function

r = web:http_get(base & "/echo", {{"X-Mine", "a: b"}, {"X-Empty", ""}, {"User-Agent", "me"}})
test_equal("GET line", 1, echo(r, "GET /echo HTTP/1.1\r\n"))
test_equal("a header sent", 1, echo(r, "\r\nX-Mine: a: b\r\n"))
test_equal("an empty header sent", 1, echo(r, "\r\nX-Empty:\r\n"))
test_equal("our User-Agent replaced", 1, echo(r, "\r\nUser-Agent: me\r\n"))
r = web:http_get(base & "/echo")
test_equal("headers of the last request are gone", 0, echo(r, "X-Mine"))
test_equal("User-Agent", 1, echo(r, "\r\nUser-Agent: Neuphoria/"))

r = web:http_post(base & "/echo", {{"name", "J. Doe & co"}, {"n", "1+1=2"}})
test_equal("POST a form", 1, echo(r, "\r\n\r\nname=J.%20Doe%20%26%20co&n=1%2B1%3D2"))
test_equal("POST a form, method", "POST", http_header(r, "X-Method"))
test_equal("POST a form, type", 1, echo(r, "\r\nContent-Type: application/x-www-form-urlencoded\r\n"))
sequence bytes = {}
for i = 0 to 255 do
	bytes &= i
end for
r = web:http_post(base & "/echo", bytes, {{"Content-Type", "application/octet-stream"}})
test_equal("POST bytes, 0 included", 1, echo(r, "\r\n\r\n" & bytes))
test_equal("POST bytes, type", 1, echo(r, "\r\nContent-Type: application/octet-stream\r\n"))
r = web:http_post(base & "/echo", {{"näme", "中 😀"}})
test_equal("POST a form in any language", 1, echo(r, "\r\n\r\nn%C3%A4me=%E4%B8%AD%20%F0%9F%98%80"))
r = web:http_post(base & "/echo", `{"a":"é中"}`, {{"Content-Type", "application/json"}})
test_equal("POST text, and a reply of no known type is bytes", 1, echo(r, "\r\n\r\n{\"a\":\"\xC3\xA9\xE4\xB8\xAD\"}"))
test_equal("its length is in bytes", 1, echo(r, "\r\nContent-Length: 13\r\n"))
r = web:http_get(base & "/echo?é=中")
test_equal("an address in any language", 1, echo(r, "/echo?%C3%A9=%E4%B8%AD "))
r = web:http_post(base & "/echo", "")
test_equal("POST nothing", 1, echo(r, "\r\nContent-Length: 0\r\n"))
r = web:http_get(base & "/echo")
test_equal("GET after POST", "GET", http_header(r, "X-Method"))
r = http_request("PUT", base & "/echo", {}, "new")
test_equal("PUT", {"PUT", 1}, {http_header(r, "X-Method"), echo(r, "\r\n\r\nnew")})
r = http_request("DELETE", base & "/echo")
test_equal("DELETE", "DELETE", http_header(r, "X-Method"))
r = http_request("HEAD", base & "/hello")
test_equal("HEAD", {200, "", "5"}, {r[HTTP_STATUS], r[HTTP_BODY], http_header(r, "Content-Length")})

r = web:http_get(base & "/bytes")
test_true("a long binary body", equal(r[HTTP_BODY], repeat_pattern(bytes, 1000)))
r = web:http_get(base & "/chunked")
test_equal("a body in chunks", "first second", r[HTTP_BODY])
r = web:http_get(base & "/empty")
test_equal("204", {204, {}, ""}, r)
r = web:http_get(base & "/missing")
test_equal("404 is an answer", {404, "nothing here"}, {r[HTTP_STATUS], r[HTTP_BODY]})

-- redirects
r = web:http_get(base & "/redirect")
test_equal("a redirect is followed", {200, "hello"}, {r[HTTP_STATUS], r[HTTP_BODY]})
test_equal("only the last answer's headers", 0, http_header(r, "X-First"))
r = web:http_post(base & "/see-other", "x=1")
test_equal("303 after POST is a GET", "GET", http_header(r, "X-Method"))
r = http_request("PUT", base & "/redirect", {}, "new")
test_equal("a redirect after PUT is the answer", {302, "/hello"},
	{r[HTTP_STATUS], http_header(r, "Location")})
test_equal("too many redirects", -CURLE_TOO_MANY_REDIRECTS, first_of(web:http_get(base & "/loop")))
test_equal("no redirect to file://", -CURLE_UNSUPPORTED_PROTOCOL,
	first_of(web:http_get(base & "/to-file")))
test_equal("no redirect to ftp://", -CURLE_UNSUPPORTED_PROTOCOL,
	first_of(web:http_get(base & "/to-ftp")))

-- errors
test_equal("no file://", -CURLE_UNSUPPORTED_PROTOCOL, first_of(web:http_get("file:///etc/passwd")))
r = web:http_get(base & "/drop")
test_equal("no answer", -CURLE_GOT_NOTHING, first_of(r))
test_true("curl's message", length(r[2]) > 0)
atom t0 = time()
r = web:http_get(base & "/slow", {}, 0.5)
test_equal("a timeout", -CURLE_OPERATION_TIMEDOUT, first_of(r))
test_true("in time", time() - t0 < 3)
r = web:http_get("http://127.0.0.1:1/", {}, 5)
test_true("nobody is there", find(first_of(r), {-CURLE_COULDNT_CONNECT, -CURLE_OPERATION_TIMEDOUT}))
test_equal("a line break in a URL", WEB_ERR_BAD_ARGUMENT,
	first_of(web:http_get(base & "/hello\r\nX: y")))
test_equal("a line break in a header", WEB_ERR_BAD_ARGUMENT,
	first_of(web:http_get(base & "/hello", {{"A", "b\r\nX: y"}})))
test_equal("a header with no value", WEB_ERR_BAD_ARGUMENT,
	first_of(web:http_get(base & "/hello", {"Accept: text/plain"})))
test_equal("a body that is neither text nor bytes", WEB_ERR_BAD_ARGUMENT,
	first_of(web:http_post(base & "/echo", {65, #110000})))
test_equal("characters that should be bytes", WEB_ERR_BAD_ARGUMENT,
	first_of(web:http_post(base & "/echo", "中", {{"Content-Type", "application/octet-stream"}})))
r = web:http_get(base & "/hello")
test_equal("a good request after bad ones", "hello", r[HTTP_BODY])

-- Requests and tasks -------------------------------------------------------

constant GET = routine_id("http_get"), DOWNLOAD = routine_id("http_download")

-- an answer's body, or the message of an error value
function body_of(object response)
	if web:is_error(response) then
		return response[2]
	end if
	return response[HTTP_BODY]
end function

function bodies_of(sequence responses)
	for i = 1 to length(responses) do
		responses[i] = body_of(responses[i])
	end for
	return responses
end function

-- the server takes half a second for each of these
t0 = time()
sequence gets = {}
for i = 1 to 8 do
	gets = append(gets, async(GET, {base & "/later", {}, 10}))
end for
test_equal("eight requests at once", repeat("later", 8), bodies_of(wait_all(gets)))
test_true("take as long as one", time() - t0 < 2.5)
gets = {async(GET, {base & "/later", {}, 10}), async(GET, {base & "/hello", {}, 10}),
	async(GET, {base & "/missing", {}, 10}), async(GET, {base & "/drop", {}, 10}),
	async(GET, {base & "/bytes", {}, 10})}
r = wait_all(gets)
test_equal("each gets its own answer", {"later", "hello", "nothing here"}, bodies_of(r[1 .. 3]))
test_equal("and its own headers", {{"content-length", "5"}}, r[1][HTTP_HEADERS])
-- which error is a matter of whether the server hangs up before the request
-- was sent
test_true("or its own error", web:is_error(r[4]))
test_equal("a long one", 256000, length(r[5][HTTP_BODY]))

-- another task goes on during a plain http_get()
integer turns = 0, turning = 1
procedure turn()
	while turning do
		turns += 1
		task_yield()
	end while
end procedure
task_schedule(task_create(routine_id("turn"), {}), {0.01, 0.01})
test_equal("a request beside a task", "later", body_of(web:http_get(base & "/later")))
turning = 0
test_true("the task had its turns", turns >= 5)
wait_for(after(0.03))

-- cancelling
atom job = async(GET, {base & "/slow", {}, 20})
wait_for(after(0.1))
t0 = time()
cancel(job)
test_true("a cancelled request", was_cancelled(wait_for(job)))
wait_for(after(0.05))
test_true("ends at once", is_alone() and time() - t0 < 2)
test_equal("the next one is not harmed", "hello", body_of(web:http_get(base & "/hello")))

-- downloads
sequence steps = {}
procedure step(atom received, atom total)
	steps = append(steps, {received, total})
end procedure
constant file = temp_file("", "t_curl-", "bin")
r = http_download(base & "/half", file, routine_id("step"), {}, 10)
test_equal("a download", {200, 100000}, {r[1], r[$]})
test_equal("the file", repeat('a', 50000) & repeat('b', 50000), read_file(file, BINARY_MODE))
test_true("progress", find({50000, 100000}, steps) > 0)
test_false("no part is left", file_exists(file & ".part"))
steps = {}
job = async(DOWNLOAD, {base & "/half", file, routine_id("step"), {}, 10})
test_equal("a download as a job", 100000, body_of(wait_for(job)))
test_true("its progress", length(steps) > 0)
r = http_download(base & "/missing", file)
test_equal("a download that is not there", {404, 0}, {r[1], r[$]})
test_equal("leaves the file alone", 100000, file_length(file))
test_false("and no part", file_exists(file & ".part"))
job = async(DOWNLOAD, {base & "/half", file, -1, {}, 10})
wait_for(after(0.1))
cancel(job)
wait_for(after(0.1))
test_false("nor does a cancelled one", file_exists(file & ".part"))
test_equal("a file that cannot be written", WEB_ERR_FILE,
	first_of(http_download(base & "/hello", dirname(file) & SLASH & "no such dir" & SLASH & "x")))
integer deleted = delete_file(file)

-- libcurl's options, by hand: each C type
atom h = curl_easy_init()
test_equal("a string option", CURLE_OK, curl_setopt(h, CURLOPT_URL, base & "/hello"))
test_equal("a long option", CURLE_OK, curl_setopt(h, CURLOPT_NOBODY, 1))
test_equal("a curl_off_t option", CURLE_OK, curl_setopt(h, CURLOPT_MAXFILESIZE_LARGE, power(2, 40)))
if find("https", info[3]) then
	integer blob_rc = curl_setopt(h, CURLOPT_CAINFO_BLOB, "not a certificate")
	test_true("a blob option", find(blob_rc,
		{CURLE_OK, CURLE_NOT_BUILT_IN, CURLE_UNKNOWN_OPTION}))
end if
test_equal("perform", CURLE_OK, curl_easy_perform(h))
test_equal("a long result", 200, curl_getinfo(h, CURLINFO_RESPONSE_CODE))
test_equal("a string result", base & "/hello", curl_getinfo(h, CURLINFO_EFFECTIVE_URL))
test_equal("no string result", 0, curl_getinfo(h, CURLINFO_REDIRECT_URL))
test_equal("a curl_off_t result", 5, curl_getinfo(h, CURLINFO_CONTENT_LENGTH_DOWNLOAD_T))
test_true("a double result", curl_getinfo(h, CURLINFO_TOTAL_TIME) > 0)
test_true("an unknown one", web:is_error(curl_getinfo(h, CURLINFO_LONG + 9999)))
curl_easy_cleanup(h)

-- WebSockets ---------------------------------------------------------------

test_equal("a WebSocket needs ws://", WEB_ERR_BAD_ARGUMENT, first_of(ws_connect(base & "/x")))

-- the next message, waiting for it
function next_message(object ws, atom seconds = 5)
	atom stop_at = time() + seconds
	object m = ws_recv(ws)
	while atom(m) and time() < stop_at do
		sleep(0.002)
		m = ws_recv(ws)
	end while
	return m
end function

function asked(object ws, sequence text)
	object e = ws_send(ws, text)
	if sequence(e) then
		return e
	end if
	return short(next_message(ws))
end function

-- a long message as its length: printing 2 MB, should a test fail, takes
-- longer than all the tests
function short(object m)
	if sequence(m) and length(m) = 2 then
		if sequence(m[2]) and length(m[2]) > 300 then
			return {m[1], sprintf("(%d bytes)", length(m[2]))}
		end if
	end if
	return m
end function

if not ws_available(0) then
	printf(1, "libcurl %s has no WebSockets: skipping their tests\n", {info[1]})
	test_equal("ws_connect() without WebSockets", WEB_ERR_NO_WEBSOCKETS,
		first_of(ws_connect(ws_base & "/ws")))
else
	object ws = ws_connect(ws_base & "/ws", {}, 5)
	test_true("ws_connect()", integer(ws))
	t0 = time()
	test_equal("nothing to receive", 0, ws_recv(ws))
	test_true("and no waiting for it", time() - t0 < 0.2)
	test_equal("text", {WS_TEXT, "hello"}, asked(ws, "hello"))
	test_equal("binary", 0, ws_send(ws, bytes, WS_BINARY))
	test_equal("binary, back", {WS_BINARY, bytes}, short(next_message(ws)))
	test_equal("an empty message", {WS_TEXT, ""}, asked(ws, "empty"))
	test_equal("a ping is answered", {WS_TEXT, "pong: are you there"}, asked(ws, "ping"))
	test_equal("fragments with a ping between", {WS_TEXT, "one two three"}, asked(ws, "fragments"))
	test_equal("the answer to that ping", {WS_TEXT, "pong: p"}, short(next_message(ws)))
	test_equal("two messages", {WS_TEXT, "a"}, asked(ws, "two"))
	test_equal("the second", {WS_BINARY, {0, 255}}, short(next_message(ws)))

	-- a frame that arrives in two parts must not make ws_recv() wait
	test_equal("ask for half a frame", 0, ws_send(ws, "half"))
	t0 = time()
	atom longest = 0
	object m = 0
	while atom(m) and time() < t0 + 5 do
		atom t1 = time()
		m = ws_recv(ws)
		if time() - t1 > longest then
			longest = time() - t1
		end if
		sleep(0.002)
	end while
	test_equal("half a frame, then the rest", {WS_TEXT, "first half, second half"}, m)
	test_true("no waiting for the rest", longest < 0.4)

	-- bigger than any buffer on the way
	sequence big = repeat_pattern("0123456789abcdef", 125000)
	test_equal("send 2 MB", 0, ws_send(ws, big, WS_BINARY, 30))
	m = next_message(ws, 30)
	test_true("2 MB back", equal(m, {WS_BINARY, big}))

	test_equal("a message that is not text", WEB_ERR_BAD_ARGUMENT, first_of(ws_send(ws, {1, #110000})))
	test_equal("characters that should be bytes", WEB_ERR_BAD_ARGUMENT, first_of(ws_send(ws, "中", WS_BINARY)))
	test_equal("text of any language", {WS_TEXT, "é中😀"}, asked(ws, "é中😀"))
	test_equal("bytes come back as bytes", 0, ws_send(ws, {#C3, #A9, 255}, WS_BINARY))
	test_equal("the bytes", {WS_BINARY, {#C3, #A9, 255}}, next_message(ws))
	test_equal("still open", {WS_TEXT, "x"}, asked(ws, "x"))

	-- two at once, and HTTP between
	object other = ws_connect(ws_base & "/greeting", {{"X-Token", "secret"}}, 5)
	test_equal("a header, and a message sent with the handshake", {WS_TEXT, "x-token=secret"},
		short(next_message(other)))
	test_equal("ws_send() to one", 0, ws_send(ws, "for one"))
	test_equal("HTTP meanwhile", "hello", http_body(base & "/hello"))
	test_equal("and to the other", {WS_TEXT, "for the other"}, asked(other, "for the other"))
	test_equal("ws_recv() from the first", {WS_TEXT, "for one"}, short(next_message(ws)))

	test_equal("the server closes", {WS_CLOSE, {4001, "bye"}}, asked(ws, "close"))
	test_equal("and stays closed", {WS_CLOSE, {4001, "bye"}}, ws_recv(ws))
	test_equal("no sending then", WEB_ERR_CLOSED, first_of(ws_send(ws, "x")))
	ws_close(ws)
	test_equal("freed", WEB_ERR_CLOSED, first_of(ws_recv(ws)))

	m = asked(other, "drop")
	test_true("the connection just ends", equal(m, {WS_CLOSE, {1006, ""}}) or web:is_error(m))
	ws_close(other)

	ws = ws_connect(ws_base & "/ws", {}, 0.5)
	test_true("connect with a short time limit", integer(ws))
	sleep(0.7)
	test_equal("the limit was for connecting only", {WS_TEXT, "late"}, asked(ws, "late"))
	t0 = time()
	ws_close(ws, 1000, "done")
	test_true("ws_close() is answered, so quick", time() - t0 < 0.9)

	r = ws_connect(ws_base & "/forbidden", {}, 5)
	test_true("the server refuses", web:is_error(r))
	r = ws_connect(ws_base & "/hello", {}, 5)
	test_true("a server that keeps no WebSockets there", web:is_error(r) or integer(r))
	if integer(r) then
		ws_close(r)
	end if

	-- beside other tasks
	integer connecting = routine_id("ws_connect"), sending = routine_id("ws_send")
	turns = 0
	turning = 1
	task_schedule(task_create(routine_id("turn"), {}), {0.01, 0.01})
	ws = ws_connect(ws_base & "/later", {}, 10)
	test_true("ws_connect() beside a task", integer(ws))
	test_true("which had its turns", turns >= 2)
	test_equal("requests while a WebSocket is open", {"hello", "later"},
		{body_of(web:http_get(base & "/hello")), body_of(web:http_get(base & "/later"))})
	test_equal("do not harm it", {WS_TEXT, "x"}, asked(ws, "x"))
	test_equal("a time limit for connecting", -CURLE_OPERATION_TIMEDOUT,
		first_of(ws_connect(ws_base & "/slow", {}, 0.3)))

	job = async(connecting, {ws_base & "/slow", {}, 20})
	wait_for(after(0.1))
	cancel(job)
	test_true("cancel connecting", was_cancelled(wait_for(job)))
	sequence both = wait_all({async(connecting, {ws_base & "/later", {}, 10}),
		async(connecting, {ws_base & "/greeting", {{"X-Token", "t"}}, 10})})
	test_true("two at once", integer(both[1]) and integer(both[2]))
	test_equal("the first", {WS_TEXT, "1"}, asked(both[1], "1"))
	test_equal("the second one", {WS_TEXT, "x-token=t"}, short(next_message(both[2])))

	-- Two tasks send while the server does not read. This is more than a
	-- connection takes without a reader.
	sequence huge = repeat('h', 12_000_000)
	test_equal("ask the server not to read", 0, ws_send(ws, "deaf"))
	job = async(sending, {ws, huge, WS_BINARY, 30})
	wait_for(after(0.02))
	atom second_job = async(sending, {ws, "small", WS_TEXT, 30})
	turns = 0
	wait_for(after(0.3))
	test_false("a message has to wait", is_done(job))
	test_false("and one behind it", is_done(second_job))
	test_true("other tasks do not", turns >= 1)
	test_equal("ws_recv() does not either", 0, ws_recv(ws))
	test_equal("the server reads again", "", body_of(web:http_get(base & "/hear")))
	test_equal("both are sent", {0, 0}, wait_all({job, second_job}))
	test_equal("one after the other", {WS_TEXT, "12000000 of 'h', and only that: 1"},
		short(next_message(ws, 30)))
	test_equal("whole", {WS_TEXT, "small"}, short(next_message(ws)))

	-- one task closes it while others send
	test_equal("again", 0, ws_send(ws, "deaf"))
	job = async(sending, {ws, huge, WS_BINARY, 30})
	wait_for(after(0.02))
	second_job = async(sending, {ws, "small", WS_TEXT, 30})
	wait_for(after(0.1))
	atom close_job = async(routine_id("ws_close"), {ws, 1000, "", 0.2})
	wait_for(after(0.05))
	test_equal("closed for the others at once", {WEB_ERR_CLOSED, WEB_ERR_CLOSED},
		{first_of(ws_recv(ws)), first_of(ws_send(ws, "x"))})
	ws_close(ws) -- nothing to do
	wait_for(close_job)
	r = wait_all({job, second_job})
	test_equal("their messages fail", {WEB_ERR_CLOSED, WEB_ERR_CLOSED},
		{first_of(r[1]), first_of(r[2])})
	test_equal("another WebSocket goes on", {WS_TEXT, "2"}, asked(both[1], "2"))

	-- a message that is cancelled half-way
	test_equal("and again", 0, ws_send(both[1], "deaf"))
	job = async(sending, {both[1], huge, WS_BINARY, 30})
	wait_for(after(0.1))
	cancel(job)
	test_true("cancel sending", was_cancelled(wait_for(job)))
	wait_for(after(0.05))
	test_equal("leaves nothing to send with", WEB_ERR_CLOSED, first_of(ws_send(both[1], "x")))
	ws_close(both[1])
	test_equal("the last one goes on", {WS_TEXT, "3"}, asked(both[2], "3"))
	t0 = time()
	ws_close(both[2])
	test_true("and is closed quickly", time() - t0 < 0.9)
	turning = 0
	wait_for(after(0.05))
	test_true("nothing is left running", is_alone())
	r = web:http_get(base & "/hear")
end if

function http_body(sequence url)
	sequence answer = web:http_get(url)
	if web:is_error(answer) then
		return answer[2]
	end if
	return answer[HTTP_BODY]
end function

r = web:http_get(base & "/quit", {}, 5)

-- Certificates: openssl, where there is one, makes a certificate that nobody
-- trusts, and serves it. -----------------------------------------------------

-- the status and the body, or the code and the message
function status_and_end(sequence response)
	return {response[1], response[$]}
end function

constant dir = temp_file("", "t_curl-", "d")
function quiet(sequence command)
	ifdef WINDOWS then
		return system_exec("cmd /c " & command & " > NUL 2> NUL", 2)
	elsedef
		return system_exec(command & " > /dev/null 2> /dev/null", 2)
	end ifdef
end function

if not find("https", info[3]) or quiet("openssl version") != 0 then
	puts(1, "no openssl program, or no https: skipping the certificate tests\n")
else
	integer made = create_directory(dir)
	sequence cert = dir & SLASH & "cert.pem", key = dir & SLASH & "key.pem",
		config = dir & SLASH & "openssl.cnf"
	integer w = 1 = write_file(config, "[req]\ndistinguished_name = dn\nx509_extensions = v3\nprompt = no\n" &
		"[dn]\nCN = t_curl.e\n[v3]\nsubjectAltName = IP:127.0.0.1\nbasicConstraints = critical,CA:TRUE\n")
	if not made or not w then
		test_fail("cannot write the configuration for openssl")
	elsif quiet("openssl req -x509 -newkey rsa:2048 -nodes -days 2 -config \"" & config &
			"\" -keyout \"" & key & "\" -out \"" & cert & "\"") != 0 then
		test_fail("openssl made no certificate")
	else
		sequence tls_port = free_port()
		-- -HTTP sends a file as it is, headers included, so that the answer has a
		-- length. The page that -www makes has none, and some versions hang up
		-- after it in a way that libcurl has to take for a truncated answer.
		w = 1 = write_file(dir & SLASH & "page", "HTTP/1.1 200 OK\r\nContent-Length: 5\r\n" &
			"Connection: close\r\n\r\nhello", BINARY_MODE)
		sequence old_dir = current_dir()
		integer moved = chdir(dir)
		object tls = pipe:exec("openssl s_server -quiet -HTTP -accept 127.0.0.1:" & tls_port &
			" -cert \"" & cert & "\" -key \"" & key & "\"", pipe:create())
		moved = chdir(old_dir)
		sequence tls_base = "https://127.0.0.1:" & tls_port & "/page"
		for i = 1 to 50 do
			r = web:http_get(tls_base, {}, 5)
			if first_of(r) != -CURLE_COULDNT_CONNECT then
				exit
			end if
			sleep(0.1)
		end for
		test_equal("a certificate nobody trusts is refused", -CURLE_PEER_FAILED_VERIFICATION,
			first_of(r))
		if ws_available() then
			test_equal("for a WebSocket too", -CURLE_PEER_FAILED_VERIFICATION,
				first_of(ws_connect("wss://127.0.0.1:" & tls_port & "/", {}, 5)))
		end if
		set_ca_file(cert)
		r = web:http_get(tls_base, {}, 5)
		test_equal("set_ca_file()", {200, "hello"}, status_and_end(r))
		r = web:http_get("https://localhost:" & tls_port & "/page", {}, 5)
		test_equal("the wrong host name is refused", -CURLE_PEER_FAILED_VERIFICATION, first_of(r))
		set_ca_file("")
		set_verify_certificates(0)
		r = web:http_get(tls_base, {}, 5)
		test_equal("set_verify_certificates(0)", {200, "hello"}, status_and_end(r))
		set_verify_certificates(1)
		r = web:http_get(tls_base, {}, 5)
		test_equal("the check is on again", -CURLE_PEER_FAILED_VERIFICATION, first_of(r))
		if sequence(tls) then
			pipe:kill(tls)
		end if
	end if
	integer gone = remove_directory(dir, 1)
end if

if sequence(server) then
	pipe:kill(server)
end if

test_report()

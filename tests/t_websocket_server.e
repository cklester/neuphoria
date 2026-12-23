-- The WebSockets of std/net/server.e. The visitors write every byte themselves,
-- so that they can also send what no browser would.
include std/async.e
include std/net/server.e
include std/net/webclient.e as web
include std/os.e
include std/rand.e
include std/search.e
include std/socket.e as sock
include std/unittest.e

-- Handlers ------------------------------------------------------------------

integer came = 0, left = 0
sequence last_param = ""

procedure echo(atom visitor, map request)
	came += 1
	while 1 do
		object message = receive_message(visitor)
		if atom(message) then
			exit
		elsif equal(message, "leave") then
			exit
		elsif equal(message, "binary") then
			integer ignored = send_message(visitor, {0, 255, 128}, 1)
		elsif equal(message, "not text") then
			integer ignored = send_message(visitor, "a\xFF")
		else
			integer ignored = send_message(visitor, message)
		end if
	end while
	left += 1
end procedure

procedure room(atom visitor, map request)
	last_param = param(request, "room")
	while 1 do
		object message = receive_message(visitor)
		if atom(message) then
			exit
		end if
		send_to_all("/room/:room", message, visitor)
	end while
end procedure

integer patient = 0
procedure impatient(atom visitor, map request)
	object message = receive_message(visitor, 0.1)
	patient = equal(message, -1)
end procedure

integer sent = 0
procedure pour(atom visitor, map request)
	while send_message(visitor, repeat('z', 10000)) do
		sent += 1
		if remainder(sent, 20) = 0 then
			task_yield()
		end if
	end while
end procedure

integer handled = 0
procedure lazy(atom visitor, map request)
	wait_for(after(0.5))
	while sequence(receive_message(visitor)) do
		handled += 1
	end while
end procedure

function page(map request)
	return "a page"
end function

function check(map request)
	if equal(request["path"], "/private") then
		return 401
	end if
	return request
end function

-- Visitors ------------------------------------------------------------------

integer port = 0
map unread = {=>} -- by socket

function hear_more(sock:socket s, atom deadline)
	while time() < deadline do
		object more = sock:receive(s, 0, 65536)
		if sequence(more) then
			unread[s] &= more
			return 1
		elsif not find(more, {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN}) then
			return 0
		end if
		wait_for(after(0.002))
	end while
	return 0
end function

procedure put(sock:socket s, sequence bytes)
	integer at = 1
	atom deadline = time() + 5
	while at <= length(bytes) and time() < deadline do
		integer n = sock:send(s, bytes, 0, at)
		if n > 0 then
			at += n
		elsif n < 0 and not find(n, {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN}) then
			return
		end if
		if at <= length(bytes) then
			wait_for(after(0.002))
		end if
	end while
end procedure

-- returns {socket, the head of the reply}
function knock(sequence path, sequence headers = "", sequence host = "", sequence method = "GET")
	object s = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
	object ignored = sock:connect(s, "127.0.0.1", port)
	ignored = sock:set_blocking(s, 0)
	unread[s] = ""
	if length(host) = 0 then
		host = sprintf("127.0.0.1:%d", port)
	end if
	put(s, method & " " & path & " HTTP/1.1\r\nHost: " & host & "\r\n" & headers & "\r\n")
	atom deadline = time() + 5
	while not match("\r\n\r\n", unread[s]) do
		if not hear_more(s, deadline) then
			exit
		end if
	end while
	integer k = match("\r\n\r\n", unread[s])
	sequence head = ""
	if k then
		sequence all = unread[s]
		head = all[1 .. k + 1]
		unread[s] = all[k + 4 .. $]
	end if
	return {s, head}
end function

constant KEY = "dGhlIHNhbXBsZSBub25jZQ=="
constant ASK = "Upgrade: websocket\r\nConnection: keep-alive, Upgrade\r\n" &
	"Sec-WebSocket-Version: 13\r\nSec-WebSocket-Key: " & KEY & "\r\n"

function status(sequence knocked)
	sequence head = knocked[2]
	object ignored = sock:close(knocked[1])
	if length(head) < 12 then
		return head
	end if
	return head[10 .. 12]
end function

function enter(sequence path)
	sequence knocked = knock(path, ASK)
	return knocked[1]
end function

-- a frame as a visitor sends it
constant MASK = {1, 200, 33, 77}
function f(integer first, sequence data)
	sequence bytes = {first}
	integer n = length(data)
	if n < 126 then
		bytes &= #80 + n
	elsif n < 65536 then
		bytes &= {#80 + 126, floor(n / 256), remainder(n, 256)}
	else
		bytes &= {#80 + 127, 0, 0, 0, 0, 0, floor(n / 65536), remainder(floor(n / 256), 256), remainder(n, 256)}
	end if
	bytes &= MASK
	for i = 1 to n do
		data[i] = xor_bits(data[i], MASK[remainder(i - 1, 4) + 1])
	end for
	return bytes & data
end function

-- the next frame as {first byte, data}, or 0 if the connection ended. The
-- server's question whether a visitor is still there is answered, as a browser does.
integer polite = 1
function hear(sock:socket s, atom seconds = 5)
	atom deadline = time() + seconds
	while 1 do
		sequence b = unread[s]
		if length(b) >= 2 then
			integer n = b[2], from = 3
			if n = 126 and length(b) >= 4 then
				n = b[3] * 256 + b[4]
				from = 5
			elsif n = 127 and length(b) >= 10 then
				n = b[8] * 65536 + b[9] * 256 + b[10]
				from = 11
			elsif n >= 126 then
				n = 1000000000
			end if
			if length(b) >= from + n - 1 then
				unread[s] = b[from + n .. $]
				if polite and b[1] = #89 then
					put(s, f(#8A, b[from .. from + n - 1]))
					continue
				end if
				return {b[1], b[from .. from + n - 1]}
			end if
		end if
		if not hear_more(s, deadline) then
			return 0
		end if
	end while
end function

-- the code with which the server closes after a visitor sent this, and
-- whether it closed the connection as well
function answer_to(sequence bytes)
	object s = enter("/echo")
	put(s, bytes)
	object got = hear(s)
	integer code = 0
	if sequence(got) and got[1] = #88 and length(got[2]) >= 2 then
		sequence data = got[2]
		code = data[1] * 256 + data[2]
		if not sequence(hear(s, 0.05)) then
			object ignored = sock:shutdown(s, sock:SD_SEND)
		end if
	elsif sequence(got) then
		code = -got[1]
	end if
	object ignored = sock:close(s)
	return code
end function

procedure wait_until_left(integer n)
	atom deadline = time() + 5
	while left < n and time() < deadline do
		wait_for(after(0.01))
	end while
end procedure

websocket("/echo", routine_id("echo"), {"max_message" => 100000})
websocket("/room/:room", routine_id("room"))
websocket("/impatient", routine_id("impatient"))
websocket("/pour", routine_id("pour"), {"max_waiting" => 300000})
websocket("/lazy", routine_id("lazy"))
websocket("/open", routine_id("echo"), {"origins" => "*"})
websocket("/listed", routine_id("echo"), {"origins" => {"https://example.com"}})
websocket("/private", routine_id("echo"))
route("GET /page", routine_id("page"))
before_each(routine_id("check"))
port = start_server(0, {"log" => 0, "timeout" => 1})
object ignored, s, t

-- Opening ---------------------------------------------------------------------

sequence knocked = knock("/echo", ASK)
test_true("the server switches", match("HTTP/1.1 101 ", knocked[2]) = 1)
test_true("the answer to the key", match("Sec-WebSocket-Accept: s3pPLMBiTxaQ9kYGzzhZRbK+xOo=\r\n", knocked[2]))
ignored = sock:close(knocked[1])
test_equal("no WebSocket asked for", "426", status(knock("/echo")))
test_equal("an old version", "426", status(knock("/echo", match_replace("13", ASK, "8"))))
test_equal("a bad key", "400", status(knock("/echo", match_replace("==", ASK, ""))))
test_equal("not a WebSocket address", "200", status(knock("/page", ASK)))
test_equal("nothing there", "404", status(knock("/nothing", ASK)))
test_equal("POST", "405", status(knock("/echo", ASK, "", "POST")))
test_equal("HEAD", "426", status(knock("/echo", ASK, "", "HEAD")))
test_equal("before_each() applies", "401", status(knock("/private", ASK)))

-- Pages of other sites ----------------------------------------------------------

function from(sequence origin, sequence path = "/echo", sequence host = "")
	return status(knock(path, ASK & "Origin: " & origin & "\r\n", host))
end function
test_equal("its own page", "101", from(sprintf("http://127.0.0.1:%d", port)))
test_equal("its own page, by name", "101", from("http://localhost:80", "/echo", "localhost:80"))
test_equal("its own page, in the network", "101", from("http://MyPC.local:80", "/echo", "mypc.local:80"))
test_equal("another site", "403", from("https://example.com"))
test_equal("another port", "403", from("http://127.0.0.1:1"))
test_equal("a file", "403", from("null"))
test_equal("a site whose name leads here", "403", from("http://evil.com:80", "/echo", "evil.com:80"))
test_equal("a name that looks like an address", "403", from("http://1.2.3.4.com", "/echo", "1.2.3.4.com"))
test_equal("open to all", "101", from("https://example.com", "/open"))
test_equal("a listed site", "101", from("https://example.com", "/listed"))
test_equal("a site that is not listed", "403", from("https://example.org", "/listed"))

-- Messages ----------------------------------------------------------------------

s = enter("/echo")
put(s, f(#81, "hello"))
test_equal("text", {#81, "hello"}, hear(s))
put(s, f(#81, ""))
test_equal("an empty message", {#81, ""}, hear(s))
put(s, f(#82, {0, 1, 255}) & f(#81, "binary"))
test_equal("bytes that are not text come back as text", {#81, {0, 1, #EF, #BF, #BD}}, hear(s))
test_equal("binary", {#82, {0, 255, 128}}, hear(s))
put(s, f(#81, "not text"))
test_equal("text is always UTF-8", {#81, "a\xEF\xBF\xBD"}, hear(s))
for n = 124 to 128 do
	put(s, f(#81, repeat('a' + n - 124, n)))
	test_equal(sprintf("%d bytes", n), {#81, repeat('a' + n - 124, n)}, hear(s))
end for
put(s, f(#81, repeat('q', 65535)) & f(#81, repeat('r', 65536)) & f(#81, repeat('s', 100000)))
test_equal("65535 bytes", {#81, repeat('q', 65535)}, hear(s))
test_equal("65536 bytes", {#81, repeat('r', 65536)}, hear(s))
test_equal("as much as is allowed", {#81, repeat('s', 100000)}, hear(s))
sequence bytes = f(#81, "drop by drop")
for i = 1 to length(bytes) do
	put(s, bytes[i .. i])
	wait_for(after(0.002))
end for
test_equal("a byte at a time", {#81, "drop by drop"}, hear(s))
put(s, f(#01, "in ") & f(#89, "you there?") & f(#00, "three ") & f(#80, "parts"))
test_equal("a ping between the parts", {#8A, "you there?"}, hear(s))
test_equal("a message in parts", {#81, "in three parts"}, hear(s))
put(s, f(#8A, "nobody asked"))
bytes = ""
for i = 1 to 3000 do
	bytes &= f(#81, sprintf("%d", i))
end for
put(s, bytes)
integer right = 0
for i = 1 to 3000 do
	right += equal({#81, sprintf("%d", i)}, hear(s))
end for
test_equal("3000 messages at once, in order", 3000, right)
put(s, f(#88, {3, 232} & "bye"))
test_equal("goodbye", {#88, {3, 232}}, hear(s))
test_equal("and the end", 0, hear(s))
ignored = sock:close(s)

knocked = {sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)}
s = knocked[1]
ignored = sock:connect(s, "127.0.0.1", port)
ignored = sock:set_blocking(s, 0)
unread[s] = ""
put(s, "GET /echo HTTP/1.1\r\nHost: x\r\n" & ASK & "\r\n" & f(#81, "early"))
while not match("\r\n\r\n", unread[s]) and hear_more(s, time() + 5) do
end while
bytes = unread[s]
unread[s] = bytes[match("\r\n\r\n", bytes) + 4 .. $]
test_equal("a message together with the request", {#81, "early"}, hear(s))
put(s, f(#81, "leave"))
test_equal("the handler returns", {#88, {3, 232}}, hear(s))
ignored = sock:close(s)

-- What breaks the rules -----------------------------------------------------------

test_equal("without a mask", 1002, answer_to({#81, 1, 'a'}))
test_equal("reserved bits", 1002, answer_to(f(#C1, "a")))
test_equal("an unknown kind", 1002, answer_to(f(#83, "a")))
test_equal("an unknown control frame", 1002, answer_to(f(#8B, "a")))
test_equal("a ping in parts", 1002, answer_to(f(#09, "a")))
test_equal("a long ping", 1002, answer_to(f(#89, repeat('a', 126))))
test_equal("a part of nothing", 1002, answer_to(f(#80, "a")))
test_equal("a message within a message", 1002, answer_to(f(#01, "a") & f(#81, "b")))
test_equal("text that is not UTF-8", 1007, answer_to(f(#81, "a\xC0\x80")))
test_equal("text that ends too soon", 1007, answer_to(f(#81, "a\xE2\x82")))
test_equal("too much", 1009, answer_to(f(#81, repeat('a', 100001))))
test_equal("too much in parts", 1009, answer_to(f(#01, repeat('a', 60000)) & f(#80, repeat('a', 60000))))
test_equal("far too much", 1009, answer_to({#81, 255, 255, 255, 255, 255, 255, 255, 255, 255}))
test_equal("goodbye without a reason", 1000, answer_to(f(#88, "")))
test_equal("goodbye with half a code", 1002, answer_to(f(#88, {3})))
test_equal("goodbye with a code nobody may send", 1002, answer_to(f(#88, {3, 237})))
test_equal("goodbye with a code of one's own", 4000, answer_to(f(#88, {15, 160})))
test_equal("goodbye with a reason that is no text", 1002, answer_to(f(#88, {3, 232, 255})))

-- Anything at all: the server must only survive it
set_rand(20261223)
for i = 1 to 150 do
	s = enter("/echo")
	bytes = rand(repeat(256, rand(60))) - 1
	if rand(2) = 1 then
		bytes = f(#80 + rand(16) - 1, bytes)
		bytes[rand(length(bytes))] = rand(256) - 1
	end if
	put(s, bytes)
	ignored = sock:close(s)
end for
s = enter("/echo")
put(s, f(#81, "still here"))
test_equal("after 150 visitors who sent rubbish", {#81, "still here"}, hear(s))
put(s, f(#88, ""))
ignored = hear(s)
ignored = sock:close(s)
wait_until_left(came)
test_equal("every handler has returned", came, left)
test_equal("and nobody is left", {}, visitors_of("/echo"))

-- Several visitors ------------------------------------------------------------------

sequence people = {}
for i = 1 to 50 do
	people = append(people, enter("/room/red%20one"))
end for
test_equal("a part of the path", "red one", last_param)
test_equal("visitors_of", 50, length(visitors_of("/room/:room")))
put(people[1], f(#81, "to all"))
right = 0
for i = 2 to 50 do
	right += equal({#81, "to all"}, hear(people[i]))
end for
test_equal("send_to_all", 49, right)
test_equal("except one", 0, hear(people[1], 0.1))
for i = 1 to 50 do -- without a goodbye
	ignored = sock:close(people[i])
end for
atom deadline = time() + 5
while length(visitors_of("/room/:room")) and time() < deadline do
	wait_for(after(0.01))
end while
test_equal("they all left", {}, visitors_of("/room/:room"))

s = enter("/impatient")
test_equal("the handler had enough", {#88, {3, 232}}, hear(s))
test_true("receive_message with a limit", patient)
ignored = sock:close(s)

-- one does not read, another does
s = enter("/pour")
t = enter("/echo")
put(t, f(#81, "meanwhile"))
test_equal("nobody waits for someone who does not read", {#81, "meanwhile"}, hear(t))
deadline = time() + 5
while length(visitors_of("/pour")) and time() < deadline do
	wait_for(after(0.01))
end while
test_equal("who is sent away", {}, visitors_of("/pour"))
ignored = sock:close(s)

-- a handler that is slower than its visitor gets everything all the same
s = enter("/lazy")
bytes = ""
for i = 1 to 5000 do
	bytes &= f(#81, "work")
end for
put(s, bytes & f(#88, ""))
deadline = time() + 5
while handled < 5000 and time() < deadline do
	wait_for(after(0.01))
end while
test_equal("a slow handler", 5000, handled)
ignored = sock:close(s)

-- Silence: "timeout" is 1 second here. t answers the server's question, s does not.
s = enter("/echo")
atom began = time()
integer asked = 0, gone = 0
polite = 0
while time() < began + 3.2 do
	object got = hear(t, 0.05)
	if equal(got, {#89, ""}) then
		asked += 1
		put(t, f(#8A, ""))
	end if
	if not gone then
		got = hear(s, 0.05)
		gone = atom(got) and length(visitors_of("/echo")) = 1
	end if
end while
polite = 1
test_true("the server asks who is silent", asked >= 2)
test_true("and lets go who does not answer", gone)
put(t, f(#81, "yes"))
test_equal("who answers can stay", {#81, "yes"}, hear(t))

-- Neuphoria's own client, where libcurl has WebSockets
if web:ws_available() then
	object w = web:ws_connect(sprintf("ws://127.0.0.1:%d/echo", port))
	test_false("ws_connect", web:is_error(w))
	ignored = web:ws_send(w, "from Neuphoria")
	object got = 0
	deadline = time() + 5
	while atom(got) and time() < deadline do
		wait_for(after(0.01))
		got = web:ws_recv(w)
	end while
	test_equal("ws_recv", {web:WS_TEXT, "from Neuphoria"}, got)
	web:ws_close(w)
end if

-- The end ------------------------------------------------------------------------

stop_server()
test_equal("the server says goodbye", {#88, {3, 233}}, hear(t))
ignored = sock:close(t)
wait_for_server()
test_equal("nothing can be sent any more", 0, send_message(1, "x"))

test_report()

-- A small HTTP and WebSocket server for t_curl.e, on 127.0.0.1 only. It is
-- one select() loop that serves every connection, so a WebSocket can stay
-- open while HTTP requests come in. It is made to misbehave on request
-- (/drop, /slow, "half"), which a real server would not be.
include std/socket.e as sock
public include free_port.e
include std/sequence.e
include std/text.e
include std/search.e
include std/base64.e as base64
include std/convert.e
include std/os.e

-- a connection's state
enum C_SOCK, C_IN, C_OUT, C_WS, C_LATER, C_LATER_AT, C_CLOSING, C_FRAGMENTS,
	C_DEAF, C_TAG
sequence conns = {}

-- A test can add to this server: on_request(path) returns the body of an answer,
-- or 0 to leave the path to this file; on_message(connection, text) returns 1
-- if it took the WebSocket message; on_tick() runs about 50 times a second.
public integer on_request = -1, on_message = -1, on_tick = -1

ifdef WINDOWS then
	constant SEND_FLAGS = 0
elsedef
	constant SEND_FLAGS = sock:MSG_NOSIGNAL
end ifdef

constant CRLF = "\r\n"

-- SHA-1, which the WebSocket handshake needs ------------------------------

function add32(atom a, atom b)
	return and_bits(a + b, #FFFFFFFF)
end function

function rol(atom x, integer n)
	x = and_bits(x, #FFFFFFFF)
	if x < 0 then
		x += #100000000
	end if
	atom hi = floor(x / power(2, 32 - n))
	atom lo = remainder(x * power(2, n), #100000000)
	return lo + hi
end function

function sha1(sequence s)
	atom h0 = #67452301, h1 = #EFCDAB89, h2 = #98BADCFE, h3 = #10325476, h4 = #C3D2E1F0
	integer n = length(s)
	s &= #80
	while remainder(length(s), 64) != 56 do
		s &= 0
	end while
	s &= {0, 0, 0, 0} & reverse(int_to_bytes(n * 8))
	for p = 1 to length(s) by 64 do
		sequence w = repeat(0, 80)
		for i = 1 to 16 do
			integer q = p + (i - 1) * 4
			w[i] = s[q] * #1000000 + s[q + 1] * #10000 + s[q + 2] * #100 + s[q + 3]
		end for
		for i = 17 to 80 do
			w[i] = rol(xor_bits(xor_bits(w[i - 3], w[i - 8]), xor_bits(w[i - 14], w[i - 16])), 1)
		end for
		atom a = h0, b = h1, c = h2, d = h3, e = h4, f, k
		for i = 1 to 80 do
			if i <= 20 then
				f = or_bits(and_bits(b, c), and_bits(not_bits(b), d))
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
			atom t = add32(rol(a, 5), f)
			t = add32(add32(add32(t, e), k), w[i])
			e = d
			d = c
			c = rol(b, 30)
			b = a
			a = t
		end for
		h0 = add32(h0, a)
		h1 = add32(h1, b)
		h2 = add32(h2, c)
		h3 = add32(h3, d)
		h4 = add32(h4, e)
	end for
	sequence r = ""
	sequence hs = {h0, h1, h2, h3, h4}
	for i = 1 to 5 do
		r &= reverse(int_to_bytes(rol(hs[i], 0)))
	end for
	return r
end function

-- HTTP ---------------------------------------------------------------------

procedure reply(integer c, sequence status, sequence headers, sequence body)
	conns[c][C_OUT] &= "HTTP/1.1 " & status & CRLF & headers &
		sprintf("Content-Length: %d", length(body)) & CRLF & CRLF & body
end procedure

function header_value(sequence head, sequence name)
	sequence lines = split(head, CRLF)
	for i = 2 to length(lines) do
		integer k = find(':', lines[i])
		if k and equal(lower(lines[i][1 .. k - 1]), lower(name)) then
			return trim(lines[i][k + 1 .. $])
		end if
	end for
	return ""
end function

-- a server's frame: not masked
function ws_frame(integer first, sequence data)
	integer n = length(data)
	if n < 126 then
		return first & n & data
	elsif n < 65536 then
		return first & 126 & floor(n / 256) & remainder(n, 256) & data
	end if
	return first & 127 & {0, 0, 0, 0} & reverse(int_to_bytes(n)) & data
end function

-- returns 0 to stop the server
function handle_request(integer c, sequence head, sequence body)
	sequence lines = split(head, CRLF)
	sequence request = split(lines[1], ' ')
	sequence method = request[1], path = request[2]

	if length(header_value(head, "Sec-WebSocket-Key")) then
		if equal(path, "/forbidden") then
			reply(c, "403 Forbidden", "", "no")
			return 1
		end if
		if equal(path, "/slow") then
			return 1 -- no answer at all
		end if
		sequence answer = "HTTP/1.1 101 Switching Protocols" & CRLF &
			"Upgrade: websocket" & CRLF & "Connection: Upgrade" & CRLF &
			"Sec-WebSocket-Accept: " &
			base64:encode(sha1(header_value(head, "Sec-WebSocket-Key") &
				"258EAFA5-E914-47DA-95CA-C5AB0DC85B11")) & CRLF & CRLF
		conns[c][C_WS] = 1
		if equal(path, "/later") then
			conns[c][C_LATER] = answer
			conns[c][C_LATER_AT] = time() + 0.5
			return 1
		end if
		conns[c][C_OUT] &= answer
		if equal(path, "/greeting") then
			-- with the handshake, in the same packet
			conns[c][C_OUT] &= ws_frame(#81, "x-token=" & header_value(head, "X-Token"))
		end if
		return 1
	end if

	if on_request >= 0 then
		object custom = call_func(on_request, {path})
		if sequence(custom) then
			reply(c, "200 OK", "Content-Type: application/json" & CRLF, custom)
			return 1
		end if
	end if

	switch path do
		case "/hello" then
			reply(c, "200 OK", "Content-Type: text/plain" & CRLF & "X-Two: one" & CRLF &
				"X-Two:  two " & CRLF, "hello")
		case "/echo", "/echo?%C3%A9=%E4%B8%AD" then
			reply(c, "200 OK", "X-Method: " & method & CRLF, head & CRLF & CRLF & body)
		case "/empty" then
			conns[c][C_OUT] &= "HTTP/1.1 204 No Content" & CRLF & CRLF
		case "/bytes" then
			sequence all = {}
			for i = 0 to 255 do
				all &= i
			end for
			reply(c, "200 OK", "", repeat_pattern(all, 1000))
		case "/chunked" then
			conns[c][C_OUT] &= "HTTP/1.1 200 OK" & CRLF & "Transfer-Encoding: chunked" & CRLF &
				CRLF & "5" & CRLF & "first" & CRLF & "7" & CRLF & " second" & CRLF & "0" & CRLF & CRLF
		case "/missing" then
			reply(c, "404 Not Found", "", "nothing here")
		case "/redirect" then
			reply(c, "302 Found", "Location: /hello" & CRLF & "X-First: yes" & CRLF, "moved")
		case "/see-other" then
			reply(c, "303 See Other", "Location: /echo" & CRLF, "")
		case "/loop" then
			reply(c, "302 Found", "Location: /loop" & CRLF, "")
		case "/to-file" then
			reply(c, "302 Found", "Location: file:///etc/passwd" & CRLF, "")
		case "/to-ftp" then
			reply(c, "302 Found", "Location: ftp://127.0.0.1/x" & CRLF, "")
		case "/later" then
			conns[c][C_LATER] = "HTTP/1.1 200 OK" & CRLF & "Content-Length: 5" & CRLF &
				CRLF & "later"
			conns[c][C_LATER_AT] = time() + 0.5
		case "/half" then
			-- a big file that stops half-way for a moment
			conns[c][C_OUT] &= "HTTP/1.1 200 OK" & CRLF & "Content-Length: 100000" & CRLF &
				CRLF & repeat('a', 50000)
			conns[c][C_LATER] = repeat('b', 50000)
			conns[c][C_LATER_AT] = time() + 0.5
		case "/hear" then
			for i = 1 to length(conns) do
				conns[i][C_DEAF] = 0
			end for
			reply(c, "200 OK", "", "")
		case "/slow" then
			-- no answer at all
		case "/drop" then
			conns[c][C_CLOSING] = 1
		case "/quit" then
			return 0
		case else
			reply(c, "400 Bad Request", "", "no such path")
	end switch
	return 1
end function

-- WebSocket ----------------------------------------------------------------

-- For the added routines: send text to one connection, or to every one with a
-- tag; set a tag; hang up on every WebSocket.
public procedure send_text(integer c, sequence text)
	conns[c][C_OUT] &= ws_frame(#81, text)
end procedure

public procedure send_tagged(sequence tag, sequence text)
	for i = 1 to length(conns) do
		if conns[i][C_WS] and equal(conns[i][C_TAG], tag) then
			send_text(i, text)
		end if
	end for
end procedure

public procedure set_tag(integer c, sequence tag)
	conns[c][C_TAG] = tag
end procedure

public procedure hang_up()
	for i = 1 to length(conns) do
		if conns[i][C_WS] then
			conns[i][C_CLOSING] = 1
		end if
	end for
end procedure

-- a whole message from the client
procedure handle_message(integer c, integer opcode, sequence data)
	if on_message >= 0 and call_func(on_message, {c, data}) then
		return
	end if
	if opcode = 1 then
		switch data do
			case "ping" then
				conns[c][C_OUT] &= ws_frame(#89, "are you there")
				return
			case "fragments" then
				-- one message in three frames, with a ping between them
				conns[c][C_OUT] &= ws_frame(#01, "one ") & ws_frame(#89, "p") &
					ws_frame(#00, "two ") & ws_frame(#80, "three")
				return
			case "half" then
				-- half a frame now, the rest later
				sequence f = ws_frame(#81, "first half, second half")
				conns[c][C_OUT] &= f[1 .. 12]
				conns[c][C_LATER] = f[13 .. $]
				conns[c][C_LATER_AT] = time() + 0.5
				return
			case "deaf" then
				-- read nothing more until a request for /hear, so that the
				-- client cannot send
				conns[c][C_DEAF] = 1
				return
			case "two" then
				conns[c][C_OUT] &= ws_frame(#81, "a") & ws_frame(#82, {0, 255})
				return
			case "empty" then
				conns[c][C_OUT] &= ws_frame(#81, "")
				return
			case "close" then
				conns[c][C_OUT] &= ws_frame(#88, {floor(4001 / 256), remainder(4001, 256)} & "bye")
				return
			case "drop" then
				conns[c][C_CLOSING] = 1
				return
		end switch
	end if
	if length(data) > 5_000_000 then
		-- too much to send back: tell what it was
		conns[c][C_OUT] &= ws_frame(#81, sprintf("%d of '%s', and only that: %d",
			{length(data), data[1], equal(data, repeat(data[1], length(data)))}))
		return
	end if
	conns[c][C_OUT] &= ws_frame(#80 + opcode, data)
end procedure

-- take the frames out of a connection's input
procedure handle_frames(integer c)
	while 1 do
		sequence s = conns[c][C_IN]
		if length(s) < 6 then
			return
		end if
		integer first = s[1], n = and_bits(s[2], 127), at = 3
		if s[2] < 128 then
			-- a client must mask its frames
			conns[c][C_CLOSING] = 1
			return
		end if
		if n = 126 then
			if length(s) < 8 then
				return
			end if
			n = s[3] * 256 + s[4]
			at = 5
		elsif n = 127 then
			if length(s) < 14 then
				return
			end if
			n = s[7] * #1000000 + s[8] * #10000 + s[9] * #100 + s[10]
			at = 11
		end if
		if length(s) < at + 3 + n then
			return
		end if
		sequence mask = s[at .. at + 3]
		sequence data = s[at + 4 .. at + 3 + n]
		conns[c][C_IN] = s[at + 4 + n .. $]
		data = xor_bits(data, head(repeat_pattern(mask, floor(n / 4) + 1), n))
		integer opcode = and_bits(first, 15)
		if opcode = 8 then
			conns[c][C_OUT] &= ws_frame(#88, data)
			conns[c][C_CLOSING] = 1
			return
		elsif opcode = 10 then
			conns[c][C_OUT] &= ws_frame(#81, "pong: " & data)
		elsif opcode = 9 then
			conns[c][C_OUT] &= ws_frame(#8A, data)
		else
			-- a frame that does not end its message, or continues one
			if opcode != 0 then
				conns[c][C_FRAGMENTS] = {opcode, ""}
			end if
			conns[c][C_FRAGMENTS][2] &= data
			if first >= 128 then
				handle_message(c, conns[c][C_FRAGMENTS][1], conns[c][C_FRAGMENTS][2])
			end if
		end if
	end while
end procedure

-- The loop -----------------------------------------------------------------

procedure drop(integer c)
	integer ignored = sock:close(conns[c][C_SOCK])
	conns = remove(conns, c)
end procedure

-- returns 0 to stop the server
function handle_input(integer c)
	if conns[c][C_WS] then
		handle_frames(c)
		return 1
	end if
	while length(conns) >= c and not conns[c][C_WS] do
		sequence s = conns[c][C_IN]
		integer e = match(CRLF & CRLF, s)
		if e = 0 then
			return 1
		end if
		sequence head = s[1 .. e - 1]
		integer n = to_number("0" & header_value(head, "Content-Length"))
		if length(s) < e + 3 + n then
			return 1
		end if
		conns[c][C_IN] = s[e + 4 + n .. $]
		if not handle_request(c, head, s[e + 4 .. e + 3 + n]) then
			return 0
		end if
	end while
	return 1
end function

-- Serve until /quit, or for two minutes at most, so that a test that dies
-- does not leave a server behind.
public procedure run_server(sequence port)
	sock:socket listener = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
	if sock:bind(listener, "127.0.0.1:" & port) != sock:OK then
		printf(2, "the test server cannot have port %s: error %d\n", {port, sock:error_code()})
		return
	end if
	if sock:listen(listener, 10) != sock:OK then
		return
	end if
	atom stop_at = time() + 120
	while time() < stop_at do
		if on_tick >= 0 then
			call_proc(on_tick, {})
		end if
		for i = length(conns) to 1 by -1 do
			if conns[i][C_CLOSING] and length(conns[i][C_OUT]) = 0 then
				drop(i)
			end if
		end for
		sequence reads = {listener}, writes = {}
		for i = 1 to length(conns) do
			if not conns[i][C_DEAF] then
				reads = append(reads, conns[i][C_SOCK])
			end if
			if conns[i][C_LATER_AT] and time() >= conns[i][C_LATER_AT] then
				conns[i][C_OUT] &= conns[i][C_LATER]
				conns[i][C_LATER_AT] = 0
			end if
			if length(conns[i][C_OUT]) then
				writes = append(writes, conns[i][C_SOCK])
			end if
		end for
		sequence ready = sock:select(reads, writes, {}, 0, 20000)
		for i = 1 to length(ready) do
			if equal(ready[i][1], listener) then
				if ready[i][2] then
					object client = sock:accept(listener)
					if sequence(client) then
						conns = append(conns, {client[1], "", "", 0, "", 0, 0, {0, ""}, 0, ""})
					end if
				end if
				continue
			end if
			integer c = 0
			for j = 1 to length(conns) do
				if equal(conns[j][C_SOCK], ready[i][1]) then
					c = j
					exit
				end if
			end for
			if c = 0 then
				continue
			end if
			if ready[i][2] then
				object data = sock:receive(conns[c][C_SOCK], 0)
				if atom(data) or length(data) = 0 then
					drop(c)
					continue
				end if
				-- take it out while it grows, or each time would copy it all
				sequence input = conns[c][C_IN]
				conns[c][C_IN] = 0
				input &= data
				conns[c][C_IN] = input
				input = ""
				if not handle_input(c) then
					return
				end if
			end if
			if length(conns[c][C_OUT]) then
				sequence some = head(conns[c][C_OUT], 16384)
				integer sent = sock:send(conns[c][C_SOCK], some, SEND_FLAGS)
				if sent < 0 then
					drop(c)
					continue
				end if
				conns[c][C_OUT] = conns[c][C_OUT][sent + 1 .. $]
			end if
			if conns[c][C_CLOSING] and length(conns[c][C_OUT]) = 0 then
				drop(c)
			end if
		end for
	end while
end procedure

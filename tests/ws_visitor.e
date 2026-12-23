-- ws_visitor.e: visitors for tests of WebSocket servers on this computer. They
-- write every byte themselves, so that they need no libcurl and can also send
-- what no browser would.
include std/async.e
include std/search.e
include std/socket.e as sock

public integer port = 0
public map unread = {=>} -- by socket

public function hear_more(sock:socket s, atom deadline)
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

public procedure put(sock:socket s, sequence bytes)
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
public function knock(sequence path, sequence headers = "", sequence host = "", sequence method = "GET")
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

public constant KEY = "dGhlIHNhbXBsZSBub25jZQ=="
public constant ASK = "Upgrade: websocket\r\nConnection: keep-alive, Upgrade\r\n" &
	"Sec-WebSocket-Version: 13\r\nSec-WebSocket-Key: " & KEY & "\r\n"

public function status(sequence knocked)
	sequence head = knocked[2]
	object ignored = sock:close(knocked[1])
	if length(head) < 12 then
		return head
	end if
	return head[10 .. 12]
end function

public function enter(sequence path)
	sequence knocked = knock(path, ASK)
	return knocked[1]
end function

-- a frame as a visitor sends it
public constant MASK = {1, 200, 33, 77}
public function f(integer first, sequence data)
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
public integer polite = 1
public function hear(sock:socket s, atom seconds = 5)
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

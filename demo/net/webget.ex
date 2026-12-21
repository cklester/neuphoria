-- webget.ex: gets a page, or listens to a WebSocket, with std/net/webclient.e.
--
--   eui webget.ex https://example.com/
--   eui webget.ex wss://example.com/feed [message to send first]
--
-- A page is written to standard output, so it can be redirected to a file.
-- With a WebSocket each message is written on a line, until the server closes
-- it or a key is pressed.
include std/net/webclient.e
include std/os.e

sequence cmd = command_line()
if length(cmd) < 3 then
	puts(2, "usage: eui webget.ex URL [message]\n")
	abort(1)
end if

procedure fail(sequence e)
	printf(2, "%s (%d)\n", {e[2], e[1]})
	abort(1)
end procedure

if match("ws", cmd[3]) = 1 then
	object ws = ws_connect(cmd[3])
	if is_error(ws) then
		fail(ws)
	end if
	if length(cmd) > 3 then
		object e = ws_send(ws, cmd[4])
		if is_error(e) then
			fail(e)
		end if
	end if
	while get_key() = -1 do
		object m = ws_recv(ws)
		if atom(m) then
			-- nothing yet: a program with a window would draw a frame here
			sleep(0.01)
		elsif is_error(m) then
			fail(m)
		elsif m[1] = WS_CLOSE then
			printf(2, "closed: %d %s\n", m[2])
			exit
		elsif m[1] = WS_TEXT then
			puts(1, m[2] & "\n")
		else
			printf(1, "(%d bytes)\n", length(m[2]))
		end if
	end while
	ws_close(ws)
else
	sequence r = http_get(cmd[3])
	if is_error(r) then
		fail(r)
	end if
	printf(2, "status %d, %d bytes\n", {r[HTTP_STATUS], length(r[HTTP_BODY])})
	puts(1, r[HTTP_BODY])
end if

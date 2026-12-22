-- free_port(): a port on 127.0.0.1 for a test's own server.
include std/socket.e as sock

-- Systems take the ports of outgoing connections from a range of their own: from
-- 32768 up on Linux, 49152 up on Windows and macOS. A server cannot have a port
-- that one of those is using, so this stays below them all, and tries the port.
public function free_port()
	for i = 1 to 100 do
		integer port = 10000 + rand(20000)
		object s = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
		if atom(s) then
			exit
		end if
		integer free = sock:bind(s, sprintf("127.0.0.1:%d", port)) = sock:OK
		object ignored = sock:close(s)
		if free then
			return sprintf("%d", port)
		end if
	end for
	puts(2, "free_port(): found none\n")
	return "0"
end function

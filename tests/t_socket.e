include std/unittest.e
include free_port.e
include std/console.e
include std/os.e
include std/socket.e as sock
include std/pipeio.e as pipe
include std/filesys.e as fs
include std/cmdline.e
ifdef WINDOWS then
	constant MAYBE_MSG_NOSIGNAL = 0
elsedef
	constant MAYBE_MSG_NOSIGNAL = MSG_NOSIGNAL
end ifdef
	
object _ = 0

test_equal("service_by_name echo", { "echo", "tcp", 7 }, service_by_name("echo", "tcp"))
test_equal("service_by_name ftp", { "ftp", "tcp", 21 }, service_by_name("ftp", "tcp"))
test_equal("service_by_name telnet", { "telnet", "tcp", 23}, service_by_name("telnet", "tcp"))
test_equal("service_by_port echo", { "echo", "tcp", 7 }, service_by_port(7, "tcp"))
test_equal("service_by_port ftp", { "ftp", "tcp", 21 }, service_by_port(21, "tcp"))
test_equal("service_by_port telnet", { "telnet", "tcp", 23}, service_by_port(23, "tcp"))

sock:socket socket = sock:create(AF_INET, SOCK_STREAM, 0)
-- Windows supports SO_DEBUG, but on Unix variants it is only supported when running as the
-- root user.
ifdef WINDOWS then
	test_equal("get_option #1", 0, get_option(socket, SOL_SOCKET, SO_DEBUG))
	test_equal("set_option #1", 1, set_option(socket, SOL_SOCKET, SO_DEBUG, 1))
	test_equal("get_option #2", 1, get_option(socket, SOL_SOCKET, SO_DEBUG))
end ifdef
-- these constants are converted in the backend should work in WINDOWS and all UNIX flavors.
test_equal("get_option #1", SOCK_STREAM, get_option(socket, SOL_SOCKET, SO_TYPE))
test_equal("get_option #2", 0, get_option(socket, SOL_SOCKET+5/5-1, SO_REUSEADDR))
test_equal("set_option #1", 1, set_option(socket, SOL_SOCKET, SO_REUSEADDR, 1))
-- An enabled boolean option is only promised to be non-zero: macOS returns
-- the option flag itself (SO_REUSEADDR = 4, SO_KEEPALIVE = 8).
test_true("get_option #3", get_option(socket, SOL_SOCKET+0.0, SO_REUSEADDR) != 0)
test_equal("get_option #4", 0, get_option(socket, SOL_SOCKET+0.0, SO_KEEPALIVE))
test_equal("set_option #2", 1, set_option(socket, SOL_SOCKET, SO_KEEPALIVE*3.1/3.1, 1))
test_true("get_option #5", get_option(socket, SOL_SOCKET, SO_KEEPALIVE*3.1/3.1) != 0)

--
-- testing both client and server in this case as the sever
-- is written in euphoria as well
--
-- new_socket, bind, listen, accept, send, receive, close_socket,
-- connect are all tested with the below test
--
sequence list = command_line()
sequence interpreter
ifdef EUC then
	-- The tests test are here to test interpreters and libraries as we do not know where the
	-- interpreter is we just quit.
	test_report()
	abort(0)
elsedef
	if compare(list[1],list[2]) != 0 then
		-- okay, let's trust the EC variable.
		interpreter = list[1]
	else
		-- It's most likely the EC variable was not defined when translating
		-- yet this is a translated application.
		interpreter = "neu"
	end if
end ifdef

sequence port = free_port() -- where nobody listens yet
object p = pipe:exec(interpreter & " " & build_commandline( option_switches() ) & 
	" ../demo/net/sock_server.ex " & port, pipe:create())
if atom(p) then
	test_fail("could not launch temporary server")
else
	integer maxwait = 10
	for i = 1 to maxwait do
		-- Give the server up to ten seconds to actually launch
		sleep(1)
		_ = sock:connect(socket, "127.0.0.1:"&port)
		if _ = 0 then
			exit
		end if
		-- on BSD and macOS, a socket that failed to connect cannot try again
		sock:close(socket)
		socket = sock:create(AF_INET, SOCK_STREAM, 0)
		if i = maxwait then
			test_fail("connect to server")
		else
			if i = 1 then
				puts(1, "waiting for server to start .. ")
			else
				puts(1, " .. ")
			end if
			sleep(2)
		end if
	end for
	puts(1, "\n")
	if _ = 0 then
		sequence send_data = "Hello, "
		test_equal("send w/o newline", length(send_data), sock:send(socket, send_data, MAYBE_MSG_NOSIGNAL))
		test_equal("receive w/o newline", send_data, sock:receive(socket, MAYBE_MSG_NOSIGNAL))
		
		send_data = "world\n"
		test_equal("send with newline", length(send_data), sock:send(socket, send_data, MAYBE_MSG_NOSIGNAL))
		test_equal("receive with newline", send_data, sock:receive(socket, MAYBE_MSG_NOSIGNAL))
		
		send_data = repeat('a', 511) & "\n"
		test_equal("send large", length(send_data), sock:send(socket, send_data, MAYBE_MSG_NOSIGNAL))
		test_equal("receive large", send_data, sock:receive(socket, MAYBE_MSG_NOSIGNAL))
		
		_ = send(socket, "quit\n", MAYBE_MSG_NOSIGNAL)
	end if

	pipe:kill(p)
end if

test_equal("close", sock:OK, sock:close(socket))

-- both ends in this program: sockets that do not wait, and poll()
procedure not_waiting()
	sock:socket server = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
	sequence address = "127.0.0.1:" & free_port()
	test_equal("poll: bind", sock:OK, sock:bind(server, address))
	test_equal("poll: listen", sock:OK, sock:listen(server, 5))
	test_equal("set_blocking", sock:OK, sock:set_blocking(server, 0))
	test_true("nobody to accept", find(sock:accept(server), {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN}))
	atom began = time()
	test_equal("poll: nothing", {}, sock:poll({server}, {POLL_READ}, 0.1))
	test_true("poll: waits", time() - began > 0.08)
	test_equal("poll: no sockets", {}, sock:poll({}, {}, 0))

	sock:socket a = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
	test_equal("poll: connect", sock:OK, sock:connect(a, address))
	test_equal("poll: someone to accept, and room to send", {1, POLL_READ, 2, POLL_WRITE},
		sock:poll({server, a}, {POLL_READ, POLL_WRITE}, 5))
	sequence client = sock:accept(server)
	sock:socket b = client[1]
	test_equal("set_blocking, the other end", sock:OK, sock:set_blocking(b, 0))
	test_true("nothing to receive", find(sock:receive(b), {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN}))

	-- flags mean the same everywhere. a waits, unless it is told not to
	test_true("MSG_DONTWAIT", find(sock:receive(a, sock:MSG_DONTWAIT), {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN}))
	test_equal("flags that are only hints", 2, sock:send(b, "xy", sock:MSG_NOSIGNAL + sock:MSG_MORE))
	test_equal("the rest of it", 2, sock:send(b, "z!"))
	test_equal("MSG_PEEK", "xy", sock:receive(a, sock:MSG_PEEK, 2))
	test_equal("MSG_WAITALL", "xyz!", sock:receive(a, sock:MSG_WAITALL, 4))
	ifdef not LINUX then
		test_equal("a flag that the system does not have", sock:ERR_OPNOTSUPP, sock:receive(a, sock:MSG_ERRQUEUE))
	end ifdef

	test_equal("send from an index", 3, sock:send(a, "abcde", 0, 3))
	test_equal("poll: something to receive", {1, POLL_READ}, sock:poll({b}, {POLL_READ}, 5))
	test_equal("receive a part", "cd", sock:receive(b, 0, 2))
	test_equal("receive the rest", "e", sock:receive(b, 0, 100000))
	test_equal("send what is no byte", sock:ERR_NOT_BYTES, sock:send(a, {1, 256}, 0, 1))
	test_equal("send a fraction", sock:ERR_NOT_BYTES, sock:send(a, {1.5}, 0, 1))
	test_equal("send nothing", 0, sock:send(a, "", 0, 1))

	-- more than the system keeps
	sequence much = repeat('x', 30_000_000)
	integer sent = sock:send(b, much, 0, 1)
	test_true("sends what there is room for", sent > 0 and sent < length(much))
	-- The system can make more room while this runs, as macOS does, so go on until it is full
	integer more = sent
	while more > 0 and sent < length(much) do
		more = sock:send(b, much, 0, sent + 1)
		sent += more
	end while
	test_equal("no more room", 0, more)

	test_equal("shutdown", sock:OK, sock:shutdown(a, sock:SD_SEND))
	test_equal("poll: the end", 1, length(sock:poll({b}, {POLL_READ}, 5)) / 2)
	test_equal("the other end has sent all", 0, sock:receive(b))
	test_true("but can still receive", sequence(sock:receive(a, 0, 10)))
	object ignored = sock:close(a)
	ignored = sock:close(b)
	ignored = sock:close(server)
end procedure
not_waiting()

procedure ticket680()
	test_false("atom not a valid socket", sock:socket( 0 ) )
	test_false("empty sequence not a valid socket", sock:socket( {} ) )
	test_false("one element sequence not a valid socket", sock:socket( {0} ) )
	test_false("three element sequence not a valid socket", sock:socket( {0,0,0} ) )
	test_false("first element sequence not a valid socket", sock:socket( {"", 0}) )
	test_false("second element sequence not a valid socket", sock:socket( {0, ""}) )
	test_true("two elements, both atoms, valid socket", sock:socket( {0,0} ) )
end procedure
ticket680()

test_report()

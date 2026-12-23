-- demo/net/chat_server.ex and its twin chat_server.neu, which should behave
-- alike: each is started here on 127.0.0.1, and two people talk through it.
include std/cmdline.e
include std/filesys.e
include std/os.e
include std/pipeio.e as pipe
include std/rand.e
include std/search.e
include std/socket.e as sock
include std/text.e
include std/unittest.e
include free_port.e

ifdef EUI then

constant cmd = command_line()

-- what came on a socket within a few seconds; "" if nothing did
function heard(sock:socket s, sequence wanted)
	sequence got = ""
	atom stop_at = time() + 5
	while time() < stop_at and not match(wanted, got) do
		object state = sock:select(s, {}, {}, 0, 50000)
		if state[1][SELECT_IS_READABLE] then
			object more = sock:receive(s, 0)
			if atom(more) then
				exit
			end if
			got &= more
		end if
	end while
	return got
end function

function connect(sequence address)
	for i = 1 to 100 do
		sock:socket s = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
		if sock:connect(s, address) = sock:OK then
			return s
		end if
		object ignored = sock:close(s)
		sleep(0.1)
	end for
	return 0
end function

procedure try_server(sequence name)
	sequence address = "127.0.0.1:" & free_port()
	sequence command = build_commandline({cmd[1]} & option_switches() &
		{"../demo/net/" & name, address})
	ifdef UNIX then
		-- or kill() would end the shell, and leave the server running
		command = "exec " & command
	end ifdef
	object server = pipe:exec(command, pipe:create())
	object ann = connect(address)
	test_true(name & " takes connections", sequence(server) and not equal(ann, 0))
	if equal(ann, 0) then
		return
	end if
	object ignored = sock:send(ann, "Ann\n")
	test_true(name & " welcomes Ann", match("Welcome to the Euphoria Chat Server Demo, Ann", heard(ann, "joined")))

	object bob = connect(address)
	ignored = sock:send(bob, "Bob\n")
	test_true(name & " welcomes Bob", match("Bob", heard(bob, "joined")))
	test_true(name & " tells Ann that Bob joined", match("Bob = joined", heard(ann, "joined")))

	ignored = sock:send(bob, "       Bob > hello\n")
	test_true(name & " passes on what Bob says", match("Bob > hello", heard(ann, "hello")))

	ignored = sock:close(bob)
	test_true(name & " tells Ann that Bob left", match("Bob = left", heard(ann, "left")))
	ignored = sock:close(ann)
	pipe:kill(server)
end procedure

try_server("chat_server.ex")
try_server("chat_server.neu")

end ifdef

test_report()

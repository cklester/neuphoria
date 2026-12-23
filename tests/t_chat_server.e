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

-- the next bytes on a socket, a number of them, or fewer if no more come
function heard_bytes(sock:socket s, integer wanted)
	sequence got = ""
	atom stop_at = time() + 5
	while time() < stop_at and length(got) < wanted do
		if length(sock:poll({s}, {sock:POLL_READ}, 0.05)) then
			object more = sock:receive(s, 0, 65536)
			if atom(more) then
				exit
			end if
			got &= more
		end if
	end while
	return got
end function

-- send it all within a few seconds, or give up and return 0
function say(sock:socket s, sequence data)
	integer from = 1
	atom stop_at = time() + 5
	object ignored = sock:set_blocking(s, 0)
	while from <= length(data) do
		integer sent = sock:send(s, data, 0, from)
		if sent > 0 then
			from += sent
		elsif time() > stop_at or (sent < 0 and
				not find(sent, {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN})) then
			return 0
		else
			ignored = sock:poll({s}, {sock:POLL_WRITE}, 0.05)
		end if
	end while
	return 1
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

-- what chat_server.neu does and its simpler twin does not
procedure try_harder(sequence address, sock:socket ann)
	-- TCP carries bytes, not messages: one can come in pieces, or several at once
	object cat = connect(address)
	object ignored = say(cat, "C")
	sleep(0.2)
	ignored = say(cat, "at\nCat > one\nCat > two\nCat > th")
	test_true("two lines at once", match("Cat = joined\nCat > one\nCat > two\n", heard(ann, "two\n")))
	sleep(0.2)
	ignored = say(cat, "ree\n")
	test_equal("a line in two pieces", "Cat > three\n", heard(ann, "\n"))

	-- someone who sends a line without an end
	for i = 1 to 50 do
		ignored = say(cat, repeat('x', 1000))
		if not ignored then
			exit
		end if
	end for
	test_true("a line without an end", match("Cat = left", heard(ann, "left")))
	ignored = sock:close(cat)

	-- someone who never reads, while a lot is said: the others must not wait
	object dan = connect(address)
	ignored = say(dan, "Dan\n")
	ignored = length(heard(ann, "joined"))
	object eve = connect(address)
	ignored = say(eve, "Eve\n")
	ignored = length(heard(ann, "joined"))
	sequence line = "Eve > " & repeat('y', 900) & "\n"
	integer lines = 0, dan_left = 0
	for i = 1 to 100 do
		sequence many = ""
		for j = 1 to 100 do
			many &= line
		end for
		ignored = say(eve, many)
		lines += 100
		sequence got = heard_bytes(ann, length(many))
		if match("Dan = left", got) then
			got &= heard_bytes(ann, length("Dan = left\n"))
			dan_left = 1
		end if
		if length(got) < length(many) then
			lines = -1
			exit
		end if
	end for
	test_equal("someone who does not read holds up nobody", 10000, lines)
	test_true("and is sent away", dan_left)

	-- people who leave without a word while they are being told things
	for i = 1 to 20 do
		object fay = connect(address)
		ignored = say(fay, "Fay\n")
		ignored = say(eve, "Eve > hey\n")
		ignored = sock:close(fay)
	end for
	ignored = say(eve, "Eve > still here\n")
	test_true("the server goes on", match("Eve > still here", heard(ann, "still here")))
	ignored = sock:close(eve)
	ignored = sock:close(dan)
end procedure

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
	if match(".neu", name) then
		try_harder(address, ann)
	end if
	ignored = sock:close(ann)
	pipe:kill(server)
end procedure

try_server("chat_server.ex")
try_server("chat_server.neu")

end ifdef

test_report()

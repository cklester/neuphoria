-- demo/raylib/chat_feed.neu, the talking part of chat.neu, against the real
-- demo/net/chat_server.neu on 127.0.0.1
include std/async.e
include std/cmdline.e
include std/os.e
include std/pipeio.e as pipe
include std/socket.e as sock
include std/unittest.e
include free_port.e
include ../demo/raylib/chat_feed.neu

test_equal("something said", {"Ann", "hello"}, read_line("Ann > hello"))
test_equal("the older client's spaces", {"Ann", "hello"}, read_line("       Ann > hello"))
test_equal("a note", {"", "Ann joined"}, read_line("       Ann = joined"))
test_equal("said, with an equals sign", {"Ann", "a = b"}, read_line("Ann > a = b"))
test_equal("said, with another arrow", {"Ann", "a > b"}, read_line("Ann > a > b"))
test_equal("anything else", {"", "Welcome"}, read_line("Welcome"))
test_equal("a name", "Ann B", clean_name("  Ann > B "))

function of(integer c, integer part)
	sequence now = chat(c)
	return now[part]
end function

-- wait for a chat to be in a state, or to have a number of lines
procedure wait_state(integer c, integer state)
	atom stop_at = time() + 5
	while of(c, STATE) != state and time() < stop_at do
		wait_for(after(0.02))
	end while
end procedure

procedure wait_lines(integer c, integer n)
	atom stop_at = time() + 5
	while length(of(c, LINES)) < n and time() < stop_at do
		wait_for(after(0.02))
	end while
end procedure

function said(integer c)
	sequence lines = of(c, LINES), s = {}
	for i = 1 to length(lines) do
		s = append(s, lines[i][WHO .. TEXT])
	end for
	return s
end function

function newest(integer c)
	sequence lines = said(c)
	return lines[$]
end function

integer c = open_chat("somewhere", "Ann")
wait_state(c, OFFLINE)
test_equal("not an address", "The server must be an address such as 127.0.0.1:5000", of(c, PROBLEM))

sequence address = "127.0.0.1:" & free_port()
c = open_chat(address, "Ann")
test_equal("it only starts to connect", CONNECTING, of(c, STATE))
wait_state(c, OFFLINE)
test_equal("no server", "There is no chat server at " & address, of(c, PROBLEM))

ifdef EUI then

constant cmd = command_line()
sequence command = build_commandline({cmd[1]} & option_switches() &
	{"../demo/net/chat_server.neu", address})
ifdef UNIX then
	command = "exec " & command -- so that kill() ends the server, not a shell
end ifdef
object server = pipe:exec(command, pipe:create())
integer ann = 0
for i = 1 to 50 do -- until the server is there
	ann = open_chat(address, "Ann")
	while of(ann, STATE) = CONNECTING do
		wait_for(after(0.02))
	end while
	if of(ann, STATE) = ONLINE then
		exit
	end if
	sleep(0.1)
end for
test_equal("online", ONLINE, of(ann, STATE))
wait_lines(ann, 2)
integer bob = open_chat(address, "Bob")
wait_lines(bob, 2)
wait_lines(ann, 3)
say(ann, "  hello  ")
say(ann, "   ")
wait_lines(bob, 3)
say(bob, "a = b > c")
wait_lines(ann, 5)
test_equal("Ann's side", {{"", "Welcome to the Euphoria Chat Server Demo, Ann"}, {"", "Ann joined"},
	{"", "Bob joined"}, {"Ann", "hello"}, {"Bob", "a = b > c"}}, said(ann))
test_equal("Bob's side", {{"", "Welcome to the Euphoria Chat Server Demo, Bob"}, {"", "Bob joined"},
	{"Ann", "hello"}, {"Bob", "a = b > c"}}, said(bob))
close_chat(bob)
wait_lines(ann, 6)
test_equal("Bob left", {"", "Bob left"}, newest(ann))
test_equal("and is offline", {OFFLINE, ""}, {of(bob, STATE), of(bob, PROBLEM)})
for i = 1 to 600 do
	say(ann, sprintf("%d", i))
end for
test_equal("only the newest lines are kept", {500, {"Ann", "600"}}, {length(said(ann)), newest(ann)})
wait_for(after(0.3))
pipe:kill(server)
wait_state(ann, OFFLINE)
test_equal("the server is gone", {OFFLINE, 1}, {of(ann, STATE), length(of(ann, PROBLEM)) > 0})
say(ann, "nobody hears this")
test_equal("nothing is said offline", {"Ann", "600"}, newest(ann))

end ifdef

test_report()

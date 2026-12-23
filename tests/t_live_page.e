-- demo/net/live.neu: the program runs, and a visitor watches and changes it
include std/async.e
include std/cmdline.e
include std/convert.e
include std/data.e as data
include std/json.e
include std/os.e
include std/pipeio.e as pipe
include std/socket.e as sock
include std/unittest.e
include free_port.e
include ws_visitor.e

ifdef EUI then

-- the next message that has this value, or an empty map
function heard_with(sock:socket s, sequence key, object value)
	atom stop_at = time() + 5
	while time() < stop_at do
		object got = hear(s)
		if atom(got) then
			exit
		end if
		map m = json_to_data(json_parse(got[2]))
		if equal(data:get(m, key, 0), value) then
			return m
		end if
	end while
	return {=>}
end function

port = to_number(free_port())
constant cmd = command_line()
sequence command = build_commandline({cmd[1]} & option_switches() &
	{"../demo/net/live.neu", sprintf("%d", port)})
ifdef UNIX then
	command = "exec " & command -- so that kill() ends the program, not a shell
end ifdef
object program = pipe:exec(command, pipe:create())
integer up = 0
for i = 1 to 100 do
	object s = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
	up = sock:connect(s, "127.0.0.1", port) = sock:OK
	object ignored = sock:close(s)
	if up then
		exit
	end if
	sleep(0.1)
end for
test_true("the program runs", up)

if up then
	sequence knocked = knock("/")
	test_true("the page", match(" 200 ", knocked[2]) and match("<title>", unread[knocked[1]]))
	object s = enter("/numbers")

	map first = heard_with(s, "effort", 25)
	test_true("the last minute comes at once", data:has(first, "history"))
	map later = heard_with(s, "tick", 1)
	later = heard_with(s, "tick", 1)
	test_true("it works", later["points"] > first["points"])
	atom estimate = 4 * later["inside"] / later["points"]
	test_true("on pi", estimate > 3 and estimate < 3.3)
	put(s, f(#81, "pause"))
	later = heard_with(s, "paused", 1)
	atom points = later["points"]
	later = heard_with(s, "tick", 1)
	later = heard_with(s, "tick", 1)
	test_equal("paused", points, later["points"])
	put(s, f(#81, "effort 60"))
	test_true("more effort", length(heard_with(s, "effort", 60)))
	put(s, f(#81, "effort x") & f(#81, "rubbish") & f(#81, "effort 99999"))
	put(s, f(#81, "start over"))
	test_true("starts over", length(heard_with(s, "points", 0)))
	put(s, f(#81, "go on"))
	test_true("goes on", length(heard_with(s, "paused", 0)))
end if
pipe:kill(program)

end ifdef

test_report()

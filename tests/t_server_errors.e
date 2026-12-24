-- std/net/server.e: a handler that fails does not stop the server. The server
-- is this program, started again, so that what it writes can be read.
include std/async.e
include std/cmdline.e
include std/error.e
include std/filesys.e
include std/io.e
include std/net/server.e
include std/os.e
include std/socket.e as sock
include std/unittest.e
include ws_visitor.e

-- The server ------------------------------------------------------------------

function price_of(sequence prices, integer which)
	return prices[which]
end function

function boom(map request)
	return sprintf("%d", price_of({1, 2, 3}, 9))
end function

function thrown(map request)
	throw("no such thing")
	return "never"
end function

function good(map request)
	return "good"
end function

function late(map request)
	wait_for(after(0.2))
	return boom(request)
end function

function bad_header(map request)
	return {"status" => 200, "headers" => {"X-Number" => {{}}}, "body" => "x"}
end function

function bad_body(map request)
	return {"status" => 200, "headers" => {=>}, "body" => 5}
end function

procedure lost()
	throw("in a lost job")
end procedure

function start_job(map request)
	async(routine_id("lost"))
	return "started"
end function

function from_job(map request)
	atom job = async(routine_id("lost"))
	return wait_for(job)
end function

function own_page(map request, integer status, sequence message)
	return html_reply(sprintf("Oh no, %d", status), status)
end function

function broken_page(map request, integer status, sequence message)
	throw("the error page is broken too")
	return 0
end function

function use_own(map request)
	error_pages(routine_id("own_page"))
	return "ok"
end function

function use_broken(map request)
	error_pages(routine_id("broken_page"))
	return "ok"
end function

function stop(map request)
	stop_server()
	return "bye"
end function

procedure talk(atom visitor, map request)
	object message = receive_message(visitor)
	message = price_of(message, 100)
end procedure

constant REPORTS = "server_errors.txt", PORT_FILE = "server_errors_port.txt"
sequence cmd = command_line()
if find("--serve", cmd) then
	crash_file("")
	route("GET /boom", routine_id("boom"))
	route("GET /thrown", routine_id("thrown"))
	route("GET /good", routine_id("good"))
	route("GET /late", routine_id("late"))
	route("GET /bad_header", routine_id("bad_header"))
	route("GET /bad_body", routine_id("bad_body"))
	route("GET /start_job", routine_id("start_job"))
	route("GET /from_job", routine_id("from_job"))
	route("GET /own", routine_id("use_own"))
	route("GET /broken", routine_id("use_broken"))
	route("GET /stop", routine_id("stop"))
	websocket("/talk", routine_id("talk"))
	integer used = start_server(0, {"log" => 0})
	write_file(PORT_FILE & ".new", sprintf("%d", used))
	rename_file(PORT_FILE & ".new", PORT_FILE)
	wait_for_server()
	abort(0)
end if

-- The visitors ------------------------------------------------------------------

object ignored = delete_file(PORT_FILE)
sequence command = cmd[1 .. 1]
ifdef not EUC then
	command &= option_switches() & cmd[2 .. 2]
end ifdef
command = build_commandline(command & {"--serve"})
ifdef WINDOWS then
	command = `start "" /b ` & command & " > NUL 2> " & REPORTS
elsedef
	command &= " > /dev/null 2> " & REPORTS & " &"
end ifdef
system(command, 2)

atom give_up = time() + 20
while port = 0 and time() < give_up do
	wait_for(after(0.05))
	object text = read_file(PORT_FILE)
	if sequence(text) then
		for i = 1 to length(text) do
			port = port * 10 + text[i] - '0'
		end for
	end if
end while
test_true("the server runs", port > 0)

-- a request on a connection that stays open: {status, body}
function ask(sock:socket s, sequence path)
	put(s, "GET " & path & " HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n")
	sequence got = ""
	atom stop_at = time() + 10
	while time() < stop_at do
		object more = sock:receive(s, 0, 65536)
		if sequence(more) then
			got &= more
			integer k = match("\r\n\r\n", got), n = match("Content-Length: ", got)
			if k and n then
				integer size = 0
				n += 16
				while got[n] >= '0' and got[n] <= '9' do
					size = size * 10 + got[n] - '0'
					n += 1
				end while
				if length(got) >= k + 3 + size then
					return {got[10 .. 12], got[k + 4 .. $]}
				end if
			end if
		elsif find(more, {sock:ERR_WOULDBLOCK, sock:ERR_AGAIN}) then
			wait_for(after(0.001))
		else
			exit
		end if
	end while
	return {"closed", got}
end function

function visit()
	sock:socket s = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
	ignored = sock:connect(s, "127.0.0.1", port)
	ignored = sock:set_blocking(s, 0)
	return s
end function

function once(sequence path)
	sock:socket s = visit()
	sequence r = ask(s, path)
	ignored = sock:close(s)
	return r
end function

-- only the status; on a connection of its own if s is 0
function code(object s, sequence path)
	sequence r
	if atom(s) then
		r = once(path)
	else
		r = ask(s, path)
	end if
	return r[1]
end function

if port then
	sock:socket s = visit()
	sequence r = ask(s, "/boom")
	test_equal("an error in a handler", "500", r[1])
	test_equal("its page tells no details", {0, 0}, {match("subscript", r[2]), match("price_of", r[2])})
	test_equal("the same connection goes on", {"200", "good"}, ask(s, "/good"))
	test_equal("throw", "500", code(s, "/thrown"))
	test_equal("a header that cannot be sent", "500", code(s, "/bad_header"))
	test_equal("a body that cannot be sent", "500", code(s, "/bad_body"))
	test_equal("and still the same connection", {"200", "good"}, ask(s, "/good"))

	-- others at the same time
	atom job = async(routine_id("code"), {0, "/late"})
	wait_for(after(0.05))
	test_equal("another visitor meanwhile", {"200", "good"}, once("/good"))
	test_equal("an error after a wait", "500", wait_for(job))
	sequence many = {}
	for i = 1 to 30 do
		many = append(many, async(routine_id("once"), {"/boom"}))
		many = append(many, async(routine_id("once"), {"/good"}))
	end for
	integer right = 0
	sequence results = wait_all(many)
	for i = 1 to 60 by 2 do
		right += equal(results[i][1], "500") and equal(results[i + 1], {"200", "good"})
	end for
	test_equal("many at once", 30, right)

	-- jobs
	test_equal("a job that nobody waits for", {"200", "started"}, ask(s, "/start_job"))
	test_equal("a job that the handler waits for", "500", code(s, "/from_job"))
	test_equal("the server goes on", {"200", "good"}, ask(s, "/good"))

	-- a WebSocket
	sock:socket w = enter("/talk")
	put(w, f(#81, "hello"))
	test_equal("a WebSocket is closed with 1011", {#88, {3, 243}}, hear(w))
	ignored = sock:close(w)
	test_equal("the server goes on after it", {"200", "good"}, ask(s, "/good"))

	-- pages of the program's own
	r = ask(s, "/own")
	test_equal("error_pages()", {"500", "Oh no, 500"}, ask(s, "/boom"))
	r = ask(s, "/broken")
	test_equal("error_pages() with an error", "500", code(s, "/boom"))
	test_equal("and no reply", "500", code(s, "/bad_body"))

	test_equal("stop", {"200", "bye"}, ask(s, "/stop"))
	ignored = sock:close(s)
	-- until the server has ended, and let go of its report
	object report = ""
	give_up = time() + 10
	while time() < give_up do
		wait_for(after(0.05))
		report = read_file(REPORTS, TEXT_MODE)
		if sequence(report) and match("error page is broken", report) then
			exit
		end if
	end while
	test_true("where: the request", match(" error in GET /boom\nsubscript value 9 is out of bounds", report) > 0)
	test_true("where: the routine", match(" in boom()\n", report) > 0)
	test_true("throw is reported", match("error in GET /thrown\nno such thing\n", report) > 0)
	test_true("a bad reply is reported", match("error in GET /bad_header, in its reply\n", report) > 0)
	test_true("a lost job is reported", match("error in a job\nin a lost job\n", report) > 0)
	test_true("a job's error is the handler's", match("error in GET /from_job\nin a lost job\n", report) > 0)
	test_true("a WebSocket is reported", match("error in the websocket /talk\n", report) > 0)
	test_true("a broken error page is reported",
		match("error in the handler of error_pages()\nthe error page is broken too\n", report) > 0)
end if
ignored = delete_file(PORT_FILE)
ignored = delete_file(REPORTS)

test_report()

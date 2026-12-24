-- demo/raylib/board_feed.neu, the parts of board.neu that need no window
include std/async.e
include std/net/webclient.e
include std/search.e
include std/socket.e as sock
include std/unittest.e
include ws_visitor.e
include ../demo/net/share.neu
include ../demo/raylib/board_feed.neu

port = keep_board(0, 0, "the page")
test_true("keep_board", port > 0)
sequence knocked = knock("/")
test_true("the page", match(" 200 ", knocked[2]))
object ignored = sock:close(knocked[1])

function until_text(sock:socket s, sequence wanted)
	while 1 do
		object got = hear(s, 3)
		if atom(got) or got[1] = #88 then
			return "nothing"
		elsif match(wanted, got[2]) then
			return got[2]
		end if
	end while
end function

procedure say(sock:socket s, sequence text)
	put(s, f(#81, text))
end procedure

-- the window that keeps the board
join_own_board("Ann")
board_do({"do" => "line", "colour" => 3, "size" => 2, "points" => {1, 2, 3, 4}})
sequence now_ = board_state()
test_equal("here", HERE, now_[1])
test_equal("a line is kept", 1, board_size())
test_equal("one's own line does not come back", {0}, board_news())

-- somebody comes later, and sees what was drawn
object bob = enter("/board")
say(bob, `{"do": "line", "colour": 1, "size": 1, "points": [5, 5]}`) -- before saying hello
say(bob, `{"do": "hello", "name": "Bob"}`)
test_true("who is there", match(`[0,"Ann"]`, until_text(bob, `"people"`)))
test_true("the drawing so far", match(`"lines":[[3,2,1,2,3,4]]`, until_text(bob, `"drawing"`)))
test_equal("nothing counts before hello", 1, board_size())

function names()
	sequence list = {}
	for who => one in board_others() do
		list = append(list, one)
	end for
	return list
end function
test_equal("Ann sees Bob", {{"Bob", -1, -1}}, names())

say(bob, `{"do": "line", "colour": 5, "size": 3, "points": [10, 20, 30, 40]}`)
say(bob, `{"do": "at", "x": 50, "y": 60}`)
say(bob, `{"do": "hello", "name": "Robert"}`)
procedure settle()
	wait_for(after(0.2))
end procedure
settle()
test_equal("Bob's line", {{5, 3, 10, 20, 30, 40}}, board_news())
test_equal("where Bob is, and a new name", {{"Robert", 50, 60}}, names())
board_do({"do" => "line", "colour" => 1, "size" => 1, "points" => {7, 8}})
test_true("Bob sees Ann's line", match(`[7,8]`, until_text(bob, `"line"`)))

-- what makes no sense changes nothing
sequence nonsense = {"", "x", "[", "[]", "5", "null", `{}`, `{"do": 5}`, `{"do": "dance"}`, `{"do": "line"}`,
	`{"do": "line", "colour": 0, "size": 1, "points": [1, 1]}`,
	`{"do": "line", "colour": 9, "size": 1, "points": [1, 1]}`,
	`{"do": "line", "colour": "red", "size": 1, "points": [1, 1]}`,
	`{"do": "line", "colour": 1.5, "size": 1, "points": [1, 1]}`,
	`{"do": "line", "colour": 1, "size": 4, "points": [1, 1]}`,
	`{"do": "line", "colour": 1, "size": 1, "points": []}`,
	`{"do": "line", "colour": 1, "size": 1, "points": [1]}`,
	`{"do": "line", "colour": 1, "size": 1, "points": [1, 2, 3]}`,
	`{"do": "line", "colour": 1, "size": 1, "points": [1, -1]}`,
	`{"do": "line", "colour": 1, "size": 1, "points": [1121, 1]}`,
	`{"do": "line", "colour": 1, "size": 1, "points": [1, 701]}`,
	`{"do": "line", "colour": 1, "size": 1, "points": [[1], 1]}`,
	`{"do": "line", "colour": 1, "size": 1, "points": {"a": 1}}`,
	`{"do": "line", "colour": 1, "size": 1, "points": 1e300}`,
	`{"do": "at", "x": -1, "y": 0}`, `{"do": "at", "x": "a", "y": 0}`, `{"do": "at"}`}
for i = 1 to length(nonsense) do
	say(bob, nonsense[i])
end for
settle()
test_equal("nonsense is not drawn", {}, board_news())
test_equal("nor kept", 3, board_size())
test_equal("nor does it move anybody", {{"Robert", 50, 60}}, names())

object cat = enter("/board")
say(cat, `{"do": "hello", "name": ["a", {"b": 1}]}`)
test_true("a name that is none", match(`"Guest `, until_text(cat, `"people"`)))
say(cat, `{"do": "clear"}`)
test_true("everyone sees it cleared", match("clear", until_text(bob, `"clear"`)))
test_equal("nothing is kept", 0, board_size())
test_equal("and the window is wiped", {0}, board_news())
ignored = sock:close(cat)
settle()
test_equal("who hangs up is gone", {{"Robert", 50, 60}}, names())

-- a large drawing
for i = 1 to 3000 do
	board_do({"do" => "line", "colour" => 1, "size" => 1, "points" => {remainder(i, 1000), 1, 2, 3}})
end for
object dan = enter("/board")
say(dan, `{"do": "hello", "name": "Dan"}`)
integer lines = 0
while lines < 3000 do
	sequence part = until_text(dan, `"drawing"`)
	if equal(part, "nothing") then
		exit
	end if
	lines += length(match_all("[1,1,", part))
end while
test_equal("a newcomer gets all of a large drawing", 3000, lines)
sequence long = {}
for i = 1 to 499 do
	long &= {i, 5}
end for
for i = 1 to 500 do
	board_do({"do" => "line", "colour" => 1, "size" => 1, "points" => long})
end for
test_true("only so much is kept", board_size() < 3500 and board_size() > 100)
ignored = sock:close(dan)
ignored = sock:close(bob)

leave_board()
test_equal("left", {AWAY, ""}, board_state())

-- another window, over the network: here it is this program too
sequence address = sprintf("127.0.0.1:%d", port)
procedure wait_state(integer wanted)
	atom stop_at = time() + 5
	while 1 do
		sequence now = board_state()
		if now[1] = wanted or time() > stop_at then
			exit
		end if
		wait_for(after(0.01))
	end while
end procedure
if ws_available(0) then
	object eve = enter("/board")
	say(eve, `{"do": "hello", "name": "Eve"}`)
	say(eve, `{"do": "clear"}`)
	say(eve, `{"do": "line", "colour": 2, "size": 2, "points": [9, 9, 8, 8]}`)
	settle()
	ignored = board_news()
	join_board(address, "Zoë")
	wait_state(HERE)
	settle()
	test_equal("joined", {HERE, ""}, board_state())
	test_equal("the drawing", {0, {2, 2, 9, 9, 8, 8}}, board_news())
	test_equal("and who is there", {{"Eve", -1, -1}}, names())
	board_do({"do" => "line", "colour" => 6, "size" => 1, "points" => {4, 4, 6, 6}})
	test_true("others see it", match("[4,4,6,6]", until_text(eve, `"line"`)))
	leave_board()
	test_true("and that they left", match("left", until_text(eve, `"left"`)))
	ignored = sock:close(eve)
end if
join_board("127.0.0.1:1", "Zoë")
wait_state(AWAY)
sequence why = board_state()
test_true("no board there", why[1] = AWAY and length(why[2]))

-- another start of the server, as when other computers may join from now on
join_own_board("Ann")
object late = enter("/board")
say(late, `{"do": "hello", "name": "Late"}`)
settle()
test_equal("somebody is there", 1, length(names()))
integer size_before = board_size()
atom started = time()
integer again = restart_page_server(port, 0)
test_equal("the same port", port, again)
test_true("it does not take long", time() - started < 5)
test_equal("those who were there are gone", {}, names())
test_equal("the drawing is still there", size_before, board_size())
late = enter("/board")
say(late, `{"do": "hello", "name": "Late"}`)
test_true("they can join again", match(`"drawing"`, until_text(late, `"drawing"`)))
ignored = sock:close(late)

-- which address others can use
test_equal("the home network first", {"192.168.50.196", "10.1.2.3", "172.31.240.1", "100.117.244.98"},
	useful_addresses({"172.31.240.1", "100.117.244.98", "127.0.0.1", "10.1.2.3", "192.168.50.196",
		"169.254.7.7", "fe80::1", "192.168.50.196", ""}))
test_equal("no network", {}, useful_addresses({"127.0.1.1"}))

test_report()

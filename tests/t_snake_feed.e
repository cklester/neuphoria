-- demo/raylib/snake_feed.neu: phones that steer the snakes of snake.neu
include std/async.e
include std/search.e
include std/socket.e as sock
include std/unittest.e
include std/net/server.e
include ws_visitor.e
include ../demo/raylib/snake_feed.neu
include ../demo/raylib/snake_world.neu

port = serve_snakes(0, 0, "the page")
test_true("serve_snakes", port > 0)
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
procedure settle()
	wait_for(after(0.2))
end procedure
function names()
	sequence list = {}, all = snakes()
	for i = 1 to length(all) do
		list = append(list, all[i].name)
	end for
	return list
end function

object ann = enter("/snake")
say(ann, `{"do": "turn", "way": 1}`)
settle()
test_equal("nobody plays before saying hello", {}, names())
say(ann, `{"do": "hello", "name": "Ann"}`)
test_true("a colour", match(`"colour":1`, until_text(ann, `"you"`)))
test_true("the first state", match(`"score":0`, until_text(ann, `"state"`)))
test_equal("she plays", {"Ann"}, names())

-- turning
sequence all_snakes = snakes()
atom id = all_snakes[1].id
place_snake(id, {500, 499, 498}, TO_RIGHT)
say(ann, `{"do": "turn", "way": 2}`)
settle()
snake one = snake_of(id)
test_equal("a turn waits for the next step", {DOWNWARDS}, one.turns)

-- what makes no sense changes nothing
sequence nonsense = {"", "x", "[", "[]", "5", "null", "{}", `{"do": 5}`, `{"do": "dance"}`, `{"do": "turn"}`,
	`{"do": "turn", "way": 4}`, `{"do": "turn", "way": -1}`, `{"do": "turn", "way": 1.5}`,
	`{"do": "turn", "way": "up"}`, `{"do": "turn", "way": [1]}`, `{"do": "turn", "way": 1e300}`}
for i = 1 to length(nonsense) do
	say(ann, nonsense[i])
end for
settle()
one = snake_of(id)
test_equal("nonsense", {DOWNWARDS}, one.turns)

-- an apple, and the phone hears of it
place_food({beside(500, DOWNWARDS), 1, 2, 3})
sequence events = step_snakes()
snake_tell()
test_true("the new score", match(`"score":1`, until_text(ann, `"score":1`)))

object bob = enter("/snake")
say(bob, `{"do": "hello", "name": ["a", 1]}`)
test_true("another colour", match(`"colour":2`, until_text(bob, `"you"`)))
test_true("behind Ann", match(`"place":2`, until_text(bob, `"state"`)))
sequence playing = names()
test_true("a name that is none", match("Player ", playing[2]))
say(bob, `{"do": "hello", "name": "  Zo\u00EB with a very long name"}`)
settle()
test_equal("another name, cut", {"Ann", "Zo" & #EB & " with a v"}, names())

-- a full game
for i = 1 to 6 do
	integer n = join_snakes(-i, "x")
end for
object cat = enter("/snake")
say(cat, `{"do": "hello", "name": "Cat"}`)
test_true("no room", match("full", until_text(cat, `"full"`)))
ignored = sock:close(ann)
settle()
playing = names()
test_equal("who hangs up is gone", 0, find("Ann", playing))
say(cat, `{"do": "hello", "name": "Cat"}`)
test_true("then there is room", match(`"colour":1`, until_text(cat, `"you"`)))
ignored = sock:close(bob)
ignored = sock:close(cat)
settle()
snake_tell()
test_equal("only the others are left", 6, length(names()))
stop_server()
wait_for_server()
test_report()

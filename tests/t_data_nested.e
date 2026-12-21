include std/unittest.e
include std/data.e

map game = {
	"players" => {
		{"name" => "Ann", "hp" => 100},
		{"name" => "Bob", "hp" => 80}
	},
	"options" => {"sound" => {"volume" => 7}}
}
map start = game

test_equal("has_in", {1, 1, 0, 0, 0, 1}, {data:has_in(game, {"players", 2}), data:has_in(game, {"players", 1, "hp"}),
	data:has_in(game, {"players", 3}), data:has_in(game, {"players", 0}), data:has_in(game, {"players", 1, "hp", 1}), data:has_in(game, {})})
test_equal("has_in, not an index", {0, 0, 0}, {data:has_in({1, 2}, {1.5}), data:has_in({1, 2}, {"a"}), data:has_in(5, {1})})
test_equal("get_in", {80, 7, 5, "none"}, {data:get_in(game, {"players", 2, "hp"}, 0), data:get_in(game, {"options", "sound", "volume"}, 5),
	data:get_in(game, {"options", "music", "volume"}, 5), data:get_in(game, {"players", -1}, "none")})
test_equal("get_in, no path", start, data:get_in(game, {}, 0))

game = data:set_in(game, {"players", 1, "hp"}, 95)
game = data:set_in(game, {"options", "music", "volume"}, 3)
test_equal("set_in", {95, 100, 3, 7}, {game["players"][1]["hp"], start["players"][1]["hp"], game["options"]["music"]["volume"], game["options"]["sound"]["volume"]})
test_equal("set_in, no path", 5, data:set_in(game, {}, 5))
test_equal("set_in, new map", {"a" => {1 => 2}}, data:set_in({=>}, {"a", 1}, 2))
test_equal("set_in, sequences", {1, {2, 9}}, data:set_in({1, {2, 3}}, {2, 2}, 9))

function heal(atom hp)
	return hp + 10
end function
constant HEAL = routine_id("heal")
test_equal("update_in", 90, data:get_in(data:update_in(start, {"players", 2, "hp"}, HEAL), {"players", 2, "hp"}, 0))
test_equal("update_in, nothing there", {"n" => {"m" => 10}}, data:update_in({=>}, {"n", "m"}, HEAL))
test_equal("update_in, otherwise", {"n" => 15}, data:update_in({=>}, {"n"}, HEAL, 5))

test_equal("remove_in, an element", {{"name" => "Bob", "hp" => 80}}, data:get_in(data:remove_in(start, {"players", 1}), {"players"}, 0))
test_equal("remove_in, an entry", {"a" => {=>}}, data:remove_in({"a" => {"b" => 1}}, {"a", "b"}))
test_equal("remove_in, nothing there", start, data:remove_in(start, {"players", 1, "mp"}))
test_equal("remove_in, no path", start, data:remove_in(start, {}))
test_equal("the start is as it was", {100, 80, {"volume" => 7}},
	{start["players"][1]["hp"], start["players"][2]["hp"], start["options"]["sound"]})

test_equal("merge", {"a" => 1, "b" => 3, "c" => 4}, data:merge({"a" => 1, "b" => 2}, {"b" => 3, "c" => 4}))
test_equal("merge replaces maps", {"s" => {"v" => 3}}, data:merge({"s" => {"on" => 1, "v" => 7}}, {"s" => {"v" => 3}}))
test_equal("merge_deep", {"s" => {"on" => 1, "v" => 3}, "t" => 2, "u" => {=>}},
	data:merge_deep({"s" => {"on" => 1, "v" => 7}, "t" => {=>}}, {"s" => {"v" => 3}, "t" => 2, "u" => {=>}}))
test_equal("pick", {{"level", 3}, {"name", "Ann"}}, data:pairs(data:pick({"name" => "Ann", "hp" => 1, "level" => 3}, {"level", "mp", "name"})))

function size(sequence word)
	return length(word)
end function
test_equal("group_by", {{2, {"to", "be"}}, {3, {"the"}}}, data:pairs(data:group_by({"to", "the", "be"}, routine_id("size"))))
test_equal("group_by, nothing", {=>}, data:group_by({}, routine_id("size")))

map was = {"name" => "Ann", "at" => {"x" => 1, "y" => 2}}
map now = {"name" => "Ann", "at" => {"x" => 5}, "hp" => 9}
test_equal("changes", {{"at", "x"} => {"from" => 1, "to" => 5}, {"at", "y"} => {"from" => 2}, {"hp"} => {"to" => 9}}, data:changes(was, now))
test_equal("changes, none", {=>}, data:changes(was, was))
test_equal("changes, a string is one value", {{"n"} => {"from" => "Ann", "to" => "Abe"}}, data:changes({"n" => "Ann"}, {"n" => "Abe"}))
test_equal("changes, in a list", {{2, "hp"} => {"from" => 80, "to" => 70}},
	data:changes({{"hp" => 1}, {"hp" => 80}}, {{"hp" => 1}, {"hp" => 70}}))
test_equal("changes, at the top", {{} => {"from" => 1, "to" => "x"}}, data:changes(1, "x"))

-- apply_changes(old, changes(old, new)) is new, for any data
integer seed = 5
function next(integer n)
	seed = remainder(seed * 1103 + 12345, 65521)
	return remainder(floor(seed / 8), n)
end function
function any_data(integer depth)
	integer kind = next(5)
	if depth = 0 or kind = 0 then
		return next(4)
	elsif kind = 1 then
		return repeat('a' + next(2), next(3))
	elsif kind = 2 then
		sequence s = {}
		for i = 1 to next(4) do
			s = append(s, any_data(depth - 1))
		end for
		return s
	end if
	map m = {=>}
	for i = 1 to next(5) do
		m[next(6)] = any_data(depth - 1)
	end for
	return m
end function
object wrong = 0
for i = 1 to 3000 do
	object a = any_data(4), b = any_data(4)
	if not equal(b, data:apply_changes(a, data:changes(a, b))) then
		wrong = {a, b}
		exit
	end if
end for
test_equal("apply_changes makes one into the other", 0, wrong)

-- two sets of changes to the same data
map mine = data:set_in(start, {"players", 1, "hp"}, 50)
map yours = data:set_in(start, {"options", "sound", "volume"}, 0)
map both = data:apply_changes(yours, data:changes(start, mine))
test_equal("put two versions together", {50, 0}, {data:get_in(both, {"players", 1, "hp"}, -1), data:get_in(both, {"options", "sound", "volume"}, -1)})

test_report()

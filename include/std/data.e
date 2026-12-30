--****
-- == Maps as Data
--
-- <<LEVELTOC level=2 depth=4>>
--
-- A map holds values under keys. It is part of the language, a value like a
-- sequence or an atom, so it needs no include file:
--
-- <eucode>
-- map player = {"name" => "Ann", "hp" => 100}
-- map before = player
-- player["hp"] -= 10
-- player["level"] = 3
-- ? player["hp"]       -- 90
-- ? before["hp"]       -- still 100
-- ? length(player)     -- 3
-- player = remove(player, "level")
-- map empty = {=>}
-- </eucode>
--
-- * Any object can be a key. Keys are the same if ##equal## says so.
-- * Reading a key that is not there is an error. Use [[:has]] or [[:get]] if it
--   might not be.
-- * Entries stay in the order in which their keys were first added.
-- * Maps with the same keys and values are ##equal##, whatever the order.
-- * ##for key => value in m do ... end for## goes through the entries, in order. It is
--   the fastest way to do that. The loop sees the map as it was at the start, even if
--   the program changes it on the way.
-- * ##map(x)## tells whether ##x## is a map. A map is not an atom or a sequence.
--
-- The routines in this file do the rest. None of them changes the map it is given.
--
-- [[:std/map.e]] has a type named ##map## as well, an older one, whose maps are
-- shared rather than copied. In a file that includes it, ##map## means that one,
-- and ##neu:map## the one described here.

namespace data

include std/error.e

-- The compiler recognizes the first two operations: see map_opcode() in
-- source/emit.e, which knows the values of these constants, but not of an enum.
constant
	M_MAP = 115,
	HAS = 1,
	GET = 2,
	KEYS = 3,
	VALUES = 4,
	PAIRS = 5,
	FROM_PAIRS = 6,
	WITH_ROOM = 9

--****
-- === Routines

--**
-- tells whether a map has a key.
--
-- Returns:
--   An **integer**, 1 if ##key## is in ##m##, else 0.
--
-- See Also:
--   [[:get]]

public function has(neu:map m, object key)
	return machine_func(M_MAP, {HAS, m, key})
end function

--**
-- reads a value that might not be there.
--
-- Returns:
--   An **object**, the value of ##key## in ##m##, or ##otherwise## if ##m## has no
--   such key.
--
-- Example 1:
-- <eucode>
-- include std/data.e
--
-- map count = {=>}
-- sequence words = {"to", "be", "or", "not", "to", "be"}
-- for i = 1 to length(words) do
--     count[words[i]] = data:get(count, words[i], 0) + 1
-- end for
-- ? count["be"] -- 2
-- </eucode>
--
-- See Also:
--   [[:has]]

public function get(neu:map m, object key, object otherwise)
	return machine_func(M_MAP, {GET, m, key, otherwise})
end function

--**
-- lists the keys of a map.
--
-- Returns:
--   A **sequence**, the keys in the order in which they were added.
--
-- See Also:
--   [[:values]], [[:pairs]]

public function keys(neu:map m)
	return machine_func(M_MAP, {KEYS, m})
end function

--**
-- lists the values of a map.
--
-- Returns:
--   A **sequence**, the values, each in the same place as its key in ##keys(m)##.
--
-- See Also:
--   [[:keys]], [[:pairs]]

public function values(neu:map m)
	return machine_func(M_MAP, {VALUES, m})
end function

--**
-- lists the entries of a map.
--
-- Returns:
--   A **sequence** of ##{key, value}## pairs, in the order in which the keys were
--   added.
--
-- Example 1:
-- <eucode>
-- ? data:pairs({"x" => 1, "y" => 2}) -- {{"x", 1}, {"y", 2}}
-- </eucode>
--
-- See Also:
--   [[:from_pairs]], [[:keys]], [[:values]]

public function pairs(neu:map m)
	return machine_func(M_MAP, {PAIRS, m})
end function

--**
-- makes a map from a list of its entries.
--
-- Parameters:
--   # ##entries## : a sequence of ##{key, value}## pairs. If a key comes twice, the
--     later value counts.
--
-- Returns:
--   A **map**.
--
-- See Also:
--   [[:pairs]]

public function from_pairs(sequence entries)
	return machine_func(M_MAP, {FROM_PAIRS, entries})
end function

--**
-- makes an empty map that has room for some number of entries.
--
-- Parameters:
--   # ##size## : how many entries to make room for
--
-- Returns:
--   A **map**, equal to ##{=>}##.
--
-- Comments:
--   A map grows by itself, so this is never needed. But filling a large map is about
--   twice as fast if there is room for all of it from the start.
--
-- Example 1:
-- <eucode>
-- map squares = data:with_room(100000)
-- for i = 1 to 100000 do
--     squares[i] = i * i
-- end for
-- </eucode>

public function with_room(integer size)
	return machine_func(M_MAP, {WITH_ROOM, size})
end function

--****
-- === Nested Data
--
-- Programs often keep all they know in maps and sequences within one another:
--
-- <eucode>
-- map game = {
--     "players" => {
--         {"name" => "Ann", "hp" => 100},
--         {"name" => "Bob", "hp" => 80}
--     },
--     "options" => {"sound" => {"volume" => 7}}
-- }
-- </eucode>
--
-- A //path// says where in such data something is. It is a sequence with a key for
-- each map on the way and an index for each sequence. ##{"players", 2, "hp"}## is the
-- 80 above. The path to something at the top has one element, as in ##{"options"}##;
-- just ##"options"## would be a path of seven characters.
--
-- Nothing here changes the data it is given. The result is new data, which shares all
-- that is the same with the old, so keeping old versions costs little.

--**
-- tells whether there is anything at a path.
--
-- Returns:
--   An **integer**, 1 if there is, else 0.
--
-- Example 1:
-- <eucode>
-- ? data:has_in(game, {"players", 2}) -- 1
-- ? data:has_in(game, {"players", 3}) -- 0
-- </eucode>
--
-- See Also:
--   [[:get_in]]

public function has_in(object x, sequence path)
	for i = 1 to length(path) do
		object key = path[i]
		if neu:map(x) then
			if not has(x, key) then
				return 0
			end if
		elsif not has_index(x, key) then
			return 0
		end if
		x = x[key]
	end for
	return 1
end function

function has_index(object x, object key)
	if sequence(x) and integer(key) then
		return key >= 1 and key <= length(x)
	end if
	return 0
end function

--**
-- reads what is at a path.
--
-- Returns:
--   An **object**, what is there, or ##otherwise## if there is nothing.
--
-- Example 1:
-- <eucode>
-- ? data:get_in(game, {"options", "sound", "volume"}, 5) -- 7
-- ? data:get_in(game, {"options", "music", "volume"}, 5) -- 5
-- </eucode>
--
-- See Also:
--   [[:has_in]], [[:set_in]]

public function get_in(object x, sequence path, object otherwise)
	for i = 1 to length(path) do
		object key = path[i]
		if neu:map(x) then
			if not has(x, key) then
				return otherwise
			end if
		elsif not has_index(x, key) then
			return otherwise
		end if
		x = x[key]
	end for
	return x
end function

function set_from(object x, sequence path, integer i, object value)
	if i > length(path) then
		return value
	end if
	object key = path[i]
	object inner = {=>}
	if neu:map(x) then
		if i < length(path) and has(x, key) then
			inner = x[key]
		end if
	elsif has_index(x, key) then
		inner = x[key]
	else
		error:crash("set_in: element %d of the path leads to nothing that can be set", i)
	end if
	x[key] = set_from(inner, path, i + 1, value)
	return x
end function

--**
-- puts a value at a path.
--
-- Returns:
--   An **object**, the data with ##value## at ##path##.
--
-- Comments:
--   Maps that are missing on the way are made. An index must be one that the sequence
--   has already.
--
-- Example 1:
-- <eucode>
-- game = data:set_in(game, {"players", 1, "hp"}, 95)
-- game = data:set_in(game, {"options", "music", "volume"}, 3)
-- </eucode>
--
--   To change a variable of your own where the path is known, an assignment does it in
--   place, which is faster: ##game["players"][1]["hp"] = 95##.
--
-- See Also:
--   [[:get_in]], [[:update_in]], [[:remove_in]]

public function set_in(object x, sequence path, object value)
	return set_from(x, path, 1, value)
end function

--**
-- changes what is at a path with a function.
--
-- Parameters:
--   # ##x## : the data
--   # ##path## : where to change it
--   # ##fn## : the routine_id of a function that takes the old value and returns the
--     new one
--   # ##otherwise## : the old value to give the function if there is nothing at the
--     path. The default is 0.
--
-- Returns:
--   An **object**, the data with the change.
--
-- Example 1:
-- <eucode>
-- function heal(atom hp)
--     return hp + 10
-- end function
-- game = data:update_in(game, {"players", 2, "hp"}, routine_id("heal"))
-- </eucode>
--
-- See Also:
--   [[:set_in]]

public function update_in(object x, sequence path, integer fn, object otherwise = 0)
	return set_from(x, path, 1, call_func(fn, {get_in(x, path, otherwise)}))
end function

function remove_from(object x, sequence path, integer i)
	object key = path[i]
	if i = length(path) then
		return remove(x, key)
	end if
	x[key] = remove_from(x[key], path, i + 1)
	return x
end function

--**
-- removes what is at a path: an entry of a map, or an element of a sequence.
--
-- Returns:
--   An **object**, the data without it. If there is nothing at the path, that is the
--   data as it was.
--
-- Example 1:
-- <eucode>
-- game = data:remove_in(game, {"players", 1}) -- Bob is now the first player
-- </eucode>
--
-- See Also:
--   [[:set_in]]

public function remove_in(object x, sequence path)
	if length(path) = 0 or not has_in(x, path) then
		return x
	end if
	return remove_from(x, path, 1)
end function

--**
-- puts the entries of two maps in one.
--
-- Returns:
--   A **map**, with the entries of ##a## and ##b##. If both have a key, the value is
--   from ##b##.
--
-- Example 1:
-- <eucode>
-- constant defaults = {"width" => 80, "color" => 1}
-- map options = data:merge(defaults, {"color" => 0}) -- {"width" => 80, "color" => 0}
-- </eucode>
--
-- See Also:
--   [[:merge_deep]]

public function merge(neu:map a, neu:map b)
	for key => value in b do
		a[key] = value
	end for
	return a
end function

--**
-- puts the entries of two maps in one, and does the same with maps inside them.
--
-- Returns:
--   A **map**, as from [[:merge]], but where both ##a## and ##b## have a map under a
--   key, those two are merged as well.
--
-- Example 1:
-- <eucode>
-- ? data:merge_deep({"sound" => {"on" => 1, "volume" => 7}}, {"sound" => {"volume" => 3}})
-- -- {"sound" => {"on" => 1, "volume" => 3}}
-- </eucode>

public function merge_deep(neu:map a, neu:map b)
	for key => value in b do
		object old = get(a, key, 0)
		if neu:map(old) and neu:map(value) then
			a[key] = merge_deep(old, value)
		else
			a[key] = value
		end if
	end for
	return a
end function

--**
-- takes only some of the entries of a map.
--
-- Returns:
--   A **map**, with those of the keys in ##wanted## that ##m## has, in the order of
--   ##wanted##.
--
-- Example 1:
-- <eucode>
-- ? data:pick({"name" => "Ann", "hp" => 100, "level" => 3}, {"name", "level"})
-- -- {"name" => "Ann", "level" => 3}
-- </eucode>

public function pick(neu:map m, sequence wanted)
	neu:map found = {=>}
	for i = 1 to length(wanted) do
		if has(m, wanted[i]) then
			found[wanted[i]] = m[wanted[i]]
		end if
	end for
	return found
end function

--**
-- sorts the elements of a sequence into groups.
--
-- Parameters:
--   # ##items## : the sequence
--   # ##fn## : the routine_id of a function that takes an element and returns the key
--     of its group
--
-- Returns:
--   A **map**, with a sequence of elements for each key.
--
-- Example 1:
-- <eucode>
-- function size(sequence word)
--     return length(word)
-- end function
-- ? data:group_by({"to", "the", "be"}, routine_id("size"))
-- -- {2 => {"to", "be"}, 3 => {"the"}}
-- </eucode>

public function group_by(sequence items, integer fn)
	neu:map places = {=>}, groups = {=>}
	sequence found = {}, keys_found = {}
	for i = 1 to length(items) do
		object key = call_func(fn, {items[i]})
		if not has(places, key) then
			found = append(found, {})
			keys_found = append(keys_found, key)
			places[key] = length(found)
		end if
		integer place = places[key]
		found[place] = append(found[place], items[i])
	end for
	for i = 1 to length(found) do
		groups[keys_found[i]] = found[i]
	end for
	return groups
end function

-- is there a map or a sequence in s, so that it is more than a string or a list of numbers?
function is_nested(sequence s)
	for i = 1 to length(s) do
		if not atom(s[i]) then
			return 1
		end if
	end for
	return 0
end function

function find_changes(sequence path, object old, object new)
-- {{path, change}, ...}: a map of them all would be copied for each one that is added
	sequence found = {}
	if equal(old, new) then
		return found
	end if
	if neu:map(old) and neu:map(new) then
		for key => value in old do
			if has(new, key) then
				if not equal(value, new[key]) then
					found &= find_changes(append(path, key), value, new[key])
				end if
			else
				found = append(found, {append(path, key), {"from" => value}})
			end if
		end for
		for key => value in new do
			if not has(old, key) then
				found = append(found, {append(path, key), {"to" => value}})
			end if
		end for
		return found
	end if
	if sequence(old) and sequence(new) then
		if length(old) = length(new) and is_nested(old) and is_nested(new) then
			for i = 1 to length(old) do
				if not equal(old[i], new[i]) then
					found &= find_changes(append(path, i), old[i], new[i])
				end if
			end for
			return found
		end if
	end if
	return {{path, {"from" => old, "to" => new}}}
end function

--**
-- finds what is different between two versions of some data.
--
-- Returns:
--   A **map**, with an entry for each change. The key is the path to it. The value is a
--   map with what was there under ##"from"## and what is there now under ##"to"##. Only
--   ##"to"## is there if it was added, and only ##"from"## if it was removed.
--
-- Comments:
--   A string or a list of numbers is one value: if it is different, all of it is one
--   change. So is a sequence that has a different length now.
--
-- Example 1:
-- <eucode>
-- map before = {"name" => "Ann", "at" => {"x" => 1, "y" => 2}}
-- map now = {"name" => "Ann", "at" => {"x" => 5}, "hp" => 9}
-- ? data:changes(before, now)
-- -- {{"at", "x"} => {"from" => 1, "to" => 5},
-- --  {"at", "y"} => {"from" => 2},
-- --  {"hp"}      => {"to" => 9}}
-- </eucode>
--
-- See Also:
--   [[:apply_changes]]

public function changes(object old, object new)
	sequence found = find_changes({}, old, new)
	neu:map result = {=>}
	for i = 1 to length(found) do
		result[found[i][1]] = found[i][2]
	end for
	return result
end function

-- makes list[first .. last] in x, which is where element i of their paths belongs. All of
-- those for one element that follow each other are made together, as each change of x
-- alone would copy it.
function apply_part(object x, sequence list, integer first, integer last, integer i)
	while first <= last do
		sequence path = list[first][1]
		neu:map change = list[first][2]
		integer next = first + 1
		if length(path) < i then
			if has(change, "to") then
				x = change["to"]
			end if
		else
			object key = path[i]
			integer there
			if neu:map(x) then
				there = has(x, key)
			else
				there = has_index(x, key)
			end if
			if length(path) > i and there then
				while next <= last and length(list[next][1]) > i and equal(list[next][1][i], key) do
					next += 1
				end while
				object inner = x[key]
				x[key] = 0
				x[key] = apply_part(inner, list, first, next - 1, i + 1)
			elsif has(change, "to") then
				if length(path) = i and there then
					x[key] = change["to"]
				else
					x = set_from(x, path, i, change["to"])
				end if
			elsif there then
				x = remove(x, key)
			end if
		end if
		first = next
	end while
	return x
end function

--**
-- makes the changes that [[:changes]] found.
--
-- Returns:
--   An **object**, the data with the changes.
--
-- Comments:
--   ##apply_changes(old, changes(old, new))## equals ##new##. The data can be another
--   version, too: that is a way to put together what two parts of a program did to the
--   same data.
--
-- Example 1:
-- <eucode>
-- -- mine and yours both began as start
-- object both = data:apply_changes(yours, data:changes(start, mine))
-- </eucode>

public function apply_changes(object x, neu:map found)
	sequence list = {}
	for path => change in found do
		list = append(list, {path, change})
	end for
	return apply_part(x, list, 1, length(list), 1)
end function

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
-- and ##eu:map## the one described here.

namespace data

-- The compiler recognizes the first two operations: see map_opcode() in
-- source/emit.e, which knows the values of these constants, but not of an enum.
constant
	M_MAP = 114,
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

public function has(eu:map m, object key)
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

public function get(eu:map m, object key, object otherwise)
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

public function keys(eu:map m)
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

public function values(eu:map m)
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

public function pairs(eu:map m)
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

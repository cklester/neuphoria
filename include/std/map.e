--****
-- # Maps that are changed in place
--
-- A map keeps values under keys. Keys and values can be anything: numbers, texts, or other
-- sequences.
--
-- The language has maps of its own, and for most programs they are the better choice: see
-- [the kinds of values](../language/values.md) and [`std/data.e`]. Those of this library differ in
-- one thing. After `b = a`, both variables have **the same map**, so a change to one is a change to
-- the other. That is also so for a map that you give to a routine. Use [`copy`] for a separate one.
--
-- ```
-- map ages = new()
-- put(ages, "Ann", 31)
-- put(ages, "Bo", 27)
-- ? get(ages, "Ann")      -- 31
-- ? size(ages)            -- 2
-- ```
--
-- A map keeps its keys in the order in which you added them.
--
-- `compare` and `remove` are also names of built-in routines. Write `map:compare` and `map:remove`
-- for those of this library.

namespace map

include std/hash.e
include std/datetime.e
include std/error.e
include std/eumem.e
include std/get.e
include std/io.e
include std/math.e
include std/pretty.e
include std/primes.e
include std/search.e
include std/serialize.e
include std/sort.e
include std/stats.e as stats
include std/text.e
include std/types.e
include std/console.e
include euphoria/info.e

-- A map is a handle from eumem:malloc(), and eumem:ram_space[handle] is a built-in
-- map (eu:map). So all variables with the same handle see each other's changes,
-- unlike built-in maps, which are copied when they are changed.

constant
	M_MAP = 115, -- as in std/data.e
	HAS = 1,
	GET = 2,
	KEYS = 3,
	VALUES = 4,
	PAIRS = 5,
	WITH_ROOM = 9,
	MAP_AT_PLACE = 11


--****
-- ## What put can do
--
-- See the table of [`put`].

public enum
	PUT,
	ADD,
	SUBTRACT,
	MULTIPLY,
	DIVIDE,
	APPEND,
	CONCAT,
	LEAVE

--****
-- ## The type

--**
-- A variable of this type holds a map.
--
-- Example:
-- ```
-- map ages = new()
-- ? map(ages)      -- 1
-- ? map({})        -- 0
-- ```
--
-- See Also:
-- [`new`]

public type map( object m )
	return machine_func( M_MAP, { MAP_AT_PLACE, eumem:ram_space, m } )
end type

-- put() and remove() do what the type does themselves, without type_check, because
-- a call to a type takes a good part of their time. If it isn't a map, this gives
-- the usual error. (Translated programs don't call types that only look.)
procedure not_a_map( map the_map_p )
end procedure

--****
-- ## Routines

--**
-- Makes a number from any value. The same value always gives the same number.
--
-- Parameters:
-- - `key_p`: the value
-- - `max_hash_p`: the largest number that you want
--
-- Returns:
-- An integer from 1 to `max_hash_p`.
--
-- See Also:
-- [`hash`]

public function calc_hash(object key_p, integer max_hash_p)
	integer ret_

    ret_ = eu:hash(key_p, stdhash:HSIEH30)
	return remainder(ret_, max_hash_p) + 1 -- 1-based

end function

--**
-- Deprecated:
-- Does nothing, and gives 0.
public function threshold(integer new_value_p = 0)
	return 0
end function
	
--**
-- Deprecated:
-- Does nothing, and gives 0.
public function type_of(map the_map_p)
	return 0
end function
	
--**
-- Deprecated:
-- Does nothing: a map takes care of its own storage.

public procedure rehash( map the_map_p, integer requested_size_p = 0 )
end procedure


--**
-- Makes an empty map.
--
-- Parameters:
-- - `initial_size_p`: how many keys you expect. It makes filling a large map faster. The map can
--   have more
--
-- Example:
-- ```
-- map ages = new()
-- ? size(ages)      -- 0
-- ```
--
-- See Also:
-- [`new_from_kvpairs`], [`new_from_string`], [`copy`], [`load_map`]

public function new( integer initial_size_p = 0 )
	return eumem:malloc( machine_func( M_MAP, { WITH_ROOM, initial_size_p } ) )
end function



--**
-- Gives back a map, or makes an empty one if the value is not a map.
--
-- Parameters:
-- - `the_map_p`: a map, or anything else
-- - `initial_size_p`: how many keys you expect in a new one
--
-- See Also:
-- [`new`]

public function new_extra(object the_map_p, integer initial_size_p = 8)
	if map(the_map_p) then
		return the_map_p
	else
		return new(initial_size_p)
	end if
end function

--**
-- Compares two maps.
--
-- Parameters:
-- - `map_1_p`, `map_2_p`: the maps
-- - `scope_p`: what to compare: `'k'` for the keys, `'v'` for the values, or `'d'` for both
--
-- Returns:
-- - 0 if it is one and the same map
-- - 1 if they are two maps with the same content
-- - -1 if they differ
--
-- The order of the keys does not matter. Write `map:compare`, as [`compare`](search.md#compare) is
-- built in.
--
-- Example:
-- ```
-- map a = new_from_kvpairs({{"x", 1}, {"y", 2}})
-- map b = new_from_kvpairs({{"y", 2}, {"x", 1}})
-- ? map:compare(a, b)      -- 1
-- ? map:compare(a, a)      -- 0
-- ```
--
-- See Also:
-- [`copy`]

public function compare(map map_1_p, map map_2_p, integer scope_p = 'd')
	sequence data_set_1_
	sequence data_set_2_

	if map_1_p = map_2_p then
		return 0
	end if
	
	switch scope_p do
		case 'v', 'V' then
			data_set_1_ = stdsort:sort(values(map_1_p))
			data_set_2_ = stdsort:sort(values(map_2_p))
			
		case 'k', 'K' then
			data_set_1_ = keys(map_1_p, 1)
			data_set_2_ = keys(map_2_p, 1)
			
		case else
			data_set_1_ = {eumem:ram_space[map_1_p]}
			data_set_2_ = {eumem:ram_space[map_2_p]}

	end switch
				
	if equal(data_set_1_, data_set_2_) then
		return 1
	end if
	
	return -1
	
end function

--**
-- Says whether a map has a key.
--
-- Parameters:
-- - `the_map_p`: the map
-- - `key`: the key
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- map ages = new_from_kvpairs({{"Ann", 31}})
-- ? has(ages, "Ann")      -- 1
-- ? has(ages, "Cy")       -- 0
-- ```
--
-- See Also:
-- [`get`]

public function has( map the_map_p, object key )
	return machine_func( M_MAP, { HAS, eumem:ram_space[the_map_p], key } )
end function

--**
-- Gives the value under a key.
--
-- Parameters:
-- - `the_map_p`: the map
-- - `key`: the key
-- - `default`: what you get if the map does not have it
--
-- Example:
-- ```
-- map ages = new_from_kvpairs({{"Ann", 31}})
-- ? get(ages, "Ann")         -- 31
-- ? get(ages, "Cy")          -- 0
-- ? get(ages, "Cy", -1)      -- -1
-- ```
--
-- See Also:
-- [`has`], [`put`], [`nested_get`]

public function get( map the_map_p, object key, object default = 0 )
	return machine_func( M_MAP, { GET, eumem:ram_space[the_map_p], key, default } )
end function

--**
-- Gives a value from a map inside a map.
--
-- Parameters:
-- - `the_map_p`: the outer map
-- - `the_keys_p`: a sequence with the key for each level
-- - `default_value_p`: what you get if one of the keys is not there
--
-- Example:
-- ```
-- map people = new()
-- nested_put(people, {"Canada", "Toronto"}, 2794356)
-- ? nested_get(people, {"Canada", "Toronto"})         -- 2794356
-- ? nested_get(people, {"Canada", "Ottawa"}, -1)      -- -1
-- ```
--
-- See Also:
-- [`nested_put`], [`get`]

public function nested_get( map the_map_p, sequence the_keys_p, object default_value_p = 0)
	for i = 1 to length( the_keys_p ) - 1 do
		object val_ = get( the_map_p, the_keys_p[1], 0 )

		if not map( val_ ) then
			-- not a map
			return default_value_p
		else
			the_map_p = val_
			the_keys_p = the_keys_p[2..$]
		end if
	end for

	return get( the_map_p, the_keys_p[1], default_value_p )
end function

--**
-- Puts a value under a key, or changes the one that is there.
--
-- Parameters:
-- - `the_map_p`: the map
-- - `key`: the key
-- - `val`: the value
-- - `op`: what to do. See the table
-- - `deprecated`: not used
--
-- | `op` | If the key is there | If it is not |
-- | --- | --- | --- |
-- | `PUT` | The new value takes the place of the old one | Adds it |
-- | `LEAVE` | Nothing changes | Adds it |
-- | `ADD` | Adds the number to the old one | Adds the key, with this number |
-- | `SUBTRACT` | Takes the number from the old one | Adds the key, with this number: 3, not -3 |
-- | `MULTIPLY`, `DIVIDE` | Multiplies or divides the old number | The program stops |
-- | `APPEND` | Adds one element to the old sequence | Adds the key, with `{val}` |
-- | `CONCAT` | Adds all elements to the old sequence, as `&` does | Adds the key, with this value |
--
-- Example:
-- ```
-- map count = new()
-- for word in {"red", "blue", "red"} do
--     put(count, word, 1, ADD)
-- end for
-- ? pairs(count)                     -- {{"red", 2}, {"blue", 1}}
--
-- map lists = new()
-- put(lists, "odd", 1, APPEND)
-- put(lists, "odd", 3, APPEND)
-- ? get(lists, "odd")                -- {1, 3}
-- ```
--
-- See Also:
-- [`get`], [`nested_put`], [`remove`](#remove)

without type_check
public procedure put( map the_map_p, object key, object val, object op = PUT, object deprecated = 0 )
	ifdef not EUC then
		if not machine_func( M_MAP, { MAP_AT_PLACE, eumem:ram_space, the_map_p } ) then
			not_a_map( the_map_p )
		end if
	end ifdef
	object old

	if equal( op, PUT ) then
		eumem:ram_space[the_map_p][key] = val

	elsif not machine_func( M_MAP, { HAS, eumem:ram_space[the_map_p], key } ) then
		switch op do
			case ADD, SUBTRACT, CONCAT, LEAVE then
				eumem:ram_space[the_map_p][key] = val
			case APPEND then
				eumem:ram_space[the_map_p][key] = { val }
			case MULTIPLY, DIVIDE then
				error:crash("Inappropriate initial operation given to map.e:put()")
			case else
				error:crash("Unknown operation given to map.e:put()")
		end switch

	else
		switch op do
			case ADD then
				eumem:ram_space[the_map_p][key] += val
			case SUBTRACT then
				eumem:ram_space[the_map_p][key] -= val
			case MULTIPLY then
				eumem:ram_space[the_map_p][key] *= val
			case DIVIDE then
				eumem:ram_space[the_map_p][key] /= val
			case APPEND, CONCAT then
				-- With old as its only reference, the sequence can grow in place.
				old = eumem:ram_space[the_map_p][key]
				eumem:ram_space[the_map_p][key] = 0
				if op = APPEND then
					old = append( old, val )
				else
					old &= val
				end if
				eumem:ram_space[the_map_p][key] = old
			case LEAVE then
				-- as it is
			case else
				error:crash("Unknown operation given to map.e:put()")
		end switch
	end if
end procedure
with type_check


--**
-- Puts a value in a map inside a map. It makes the inner maps that are not there yet.
--
-- Parameters:
-- - `the_map_p`: the outer map
-- - `the_keys_p`: a sequence with the key for each level
-- - `the_value_p`: the value
-- - `operation_p`: what to do, as for [`put`]
-- - `deprecated_trigger_p`: not used
--
-- Example:
-- ```
-- map people = new()
-- nested_put(people, {"Canada", "Toronto"}, 2794356)
-- nested_put(people, {"Canada", "Ottawa"}, 1017449)
-- ? size(people)                                   -- 1
-- ? keys(get(people, "Canada"))                    -- {"Toronto", "Ottawa"}
-- ```
--
-- See Also:
-- [`nested_get`], [`put`]

public procedure nested_put( map the_map_p, sequence the_keys_p, object the_value_p,
			integer operation_p = PUT, object deprecated_trigger_p = 0)
	atom temp_map_

	if length( the_keys_p ) = 1 then
		put( the_map_p, the_keys_p[1], the_value_p, operation_p )
	else
		temp_map_ = new_extra( get( the_map_p, the_keys_p[1] ) )
		nested_put( temp_map_, the_keys_p[2..$], the_value_p, operation_p )
		put( the_map_p, the_keys_p[1], temp_map_, PUT )
	end if
end procedure

--**
-- Takes a key and its value out of a map. Nothing happens if the key is not there.
--
-- Parameters:
-- - `the_map_p`: the map
-- - `key`: the key
--
-- Write `map:remove`, as [`remove`](sequence.md#remove) is built in.
--
-- Example:
-- ```
-- map ages = new_from_kvpairs({{"Ann", 31}, {"Bo", 27}})
-- map:remove(ages, "Ann")
-- ? keys(ages)      -- {"Bo"}
-- ```
--
-- See Also:
-- [`clear`], [`put`]
without type_check
public procedure remove( map the_map_p, object key )
	ifdef not EUC then
		if not machine_func( M_MAP, { MAP_AT_PLACE, eumem:ram_space, the_map_p } ) then
			not_a_map( the_map_p )
		end if
	end ifdef
	object entries = eumem:ram_space[the_map_p]
	-- This keeps the value until the end: if it has a clean-up routine, that
	-- must not run while the map is out of its place.
	object old = machine_func( M_MAP, { GET, entries, key, 0 } )
	-- With entries as its only reference, the map is changed in place.
	eumem:ram_space[the_map_p] = 0
	entries = eu:remove( entries, key )
	eumem:ram_space[the_map_p] = entries
end procedure
with type_check

--**
-- Empties a map.
--
-- Parameters:
-- - `the_map_p`: the map
--
-- Example:
-- ```
-- map ages = new_from_kvpairs({{"Ann", 31}, {"Bo", 27}})
-- clear(ages)
-- ? size(ages)      -- 0
-- ```
--
-- See Also:
-- [`remove`](#remove), [`new`]

public procedure clear( map the_map_p )
	eumem:ram_space[the_map_p] = {=>}
end procedure

--**
-- Gives the number of keys in a map.
--
-- Parameters:
-- - `the_map_p`: the map
--
-- Example:
-- ```
-- ? size(new_from_kvpairs({{"Ann", 31}, {"Bo", 27}}))      -- 2
-- ```

public function size( map the_map_p )
	return length( eumem:ram_space[the_map_p] )
end function

public enum
	NUM_ENTRIES,
	NUM_IN_USE,
	NUM_BUCKETS,
	LARGEST_BUCKET,
	SMALLEST_BUCKET,
	AVERAGE_BUCKET,
	STDEV_BUCKET

--**
-- Deprecated:
-- Tells how a map was stored in Euphoria 4. Use [`size`] for the number of keys.

public function statistics(map the_map_p)
	integer entries = length( eumem:ram_space[the_map_p] )
	integer bucket = entries != 0
	return { entries, entries, entries, bucket, bucket, bucket, 0 }
end function

--**
-- Gives all keys of a map.
--
-- Parameters:
-- - `the_map_p`: the map
-- - `sorted_result`: 1 to sort them. With 0 they come in the order in which you added them
--
-- Example:
-- ```
-- map ages = new_from_kvpairs({{"Bo", 27}, {"Ann", 31}})
-- ? keys(ages)         -- {"Bo", "Ann"}
-- ? keys(ages, 1)      -- {"Ann", "Bo"}
-- ```
--
-- See Also:
-- [`values`], [`pairs`], [`has`]

public function keys( map the_map_p, integer sorted_result = 0 )
	sequence keys = machine_func( M_MAP, { KEYS, eumem:ram_space[the_map_p] } )
	if sorted_result then
		return stdsort:sort( keys )
	end if
	return keys
end function

--**
-- Gives all values of a map, or those under some of the keys.
--
-- Parameters:
-- - `the_map`: the map
-- - `keys`: a sequence of keys. Leave it out for all values, in the order in which you added the keys
-- - `default_values`: what you get for a key that is not there: a number for all of them, or a
--   sequence with one for each. If that is too short, its last one counts for the rest
--
-- Example:
-- ```
-- map ages = new_from_kvpairs({{"Bo", 27}, {"Ann", 31}})
-- ? values(ages)                            -- {27, 31}
-- ? values(ages, {"Ann", "Cy"})             -- {31, 0}
-- ? values(ages, {"Ann", "Cy"}, -1)         -- {31, -1}
-- ```
--
-- See Also:
-- [`get`], [`keys`], [`pairs`]

public function values( map the_map, object keys=0, object default_values=0 )
	if sequence(keys) then
		if atom(default_values) then
			default_values = repeat(default_values, length(keys))
		elsif length(default_values) < length(keys) then
			default_values &= repeat(default_values[$], length(keys) - length(default_values))
		end if

		for i = 1 to length(keys) do
			keys[i] = get(the_map, keys[i], default_values[i])
		end for

		return keys
	end if

	return machine_func( M_MAP, { VALUES, eumem:ram_space[the_map] } )
end function

--**
-- Gives all keys of a map with their values.
--
-- Parameters:
-- - `the_map`: the map
-- - `sorted_result`: 1 to sort them by key. With 0 they come in the order in which you added them
--
-- Returns:
-- A sequence of `{key, value}`.
--
-- Example:
-- ```
-- map ages = new_from_kvpairs({{"Bo", 27}, {"Ann", 31}})
-- ? pairs(ages)         -- {{"Bo", 27}, {"Ann", 31}}
-- ? pairs(ages, 1)      -- {{"Ann", 31}, {"Bo", 27}}
-- ```
--
-- See Also:
-- [`keys`], [`values`], [`new_from_kvpairs`], [`for_each`]

public function pairs( map the_map, integer sorted_result = 0 )
	sequence pairs = machine_func( M_MAP, { PAIRS, eumem:ram_space[the_map] } )
	if sorted_result then
		return stdsort:sort( pairs )
	end if
	return pairs
end function

--**
-- Deprecated:
-- Does nothing: a map takes care of its own storage.

public procedure optimize(map the_map_p, integer deprecated_max_p = 0, atom deprecated_grow_p = 0)
	rehash( the_map_p )
end procedure

--**
-- Reads a map from a file.
--
-- Parameters:
-- - `input_file_name`: the name of the file, or the number of one that is open for reading. That one
--   stays open
--
-- Returns:
-- The map, or a number below 0: -1 if it cannot open the file, or -2 if the file is not right.
--
-- It reads both kinds that [`save_map`] writes. You can also write a text file yourself: see there.
--
-- Example:
-- ```
-- object settings = load_map("settings.txt")
-- if not map(settings) then
--     settings = new() -- no such file yet
-- end if
-- ```
--
-- See Also:
-- [`save_map`], [`new_from_string`]

public function load_map(object input_file_name)
	integer file_handle
	integer start
	object line_in
	object logical_line
	integer has_comment
	integer delim_pos
	object data_value
	object data_key
	sequence conv_res
	atom new_map
	sequence line_conts =   ",${"

	if sequence(input_file_name) then
		file_handle = open(input_file_name, "rb")
	else
		file_handle = input_file_name
	end if

	if file_handle = -1 then
		return -1
	end if

	new_map = new()
	start = io:where(file_handle)

	-- Look for a non-printable byte in the first 10 bytes. If none are found
	-- then this is a text-formated file otherwise it is a 'raw' saved file.

	for i = 1 to 10 do
		delim_pos = getc(file_handle)
		if delim_pos = -1 then
			exit
		end if

		if delim_pos >= 248 then
			exit -- the start of raw data, and never a part of UTF-8
		end if
		if delim_pos < 128 and not t_print(delim_pos) then
	    	if not t_space(delim_pos) then
	    		exit
	    	end if
	    end if

	    delim_pos = -1
	end for

	if delim_pos = -1 then
	-- A text format file
		if sequence(input_file_name) then
			close(file_handle)
			file_handle = open(input_file_name, "r")
		else
			io:seek(file_handle, start)
		end if

		while sequence(logical_line) with entry do
			logical_line = search:match_replace({-2}, logical_line, "\\#3D")
			logical_line = search:match_replace({-3}, logical_line, "\\#23")
			logical_line = search:match_replace({-4}, logical_line, "\\#24")
			logical_line = search:match_replace({-5}, logical_line, "\\#2C")
			logical_line = search:match_replace({-6}, logical_line, "\\-")
			delim_pos = find('=', logical_line)
			if delim_pos > 0 then
				data_key = text:trim(logical_line[1..delim_pos-1])
				if length(data_key) > 0 then
					data_key = search:match_replace("\\#2C", data_key, ",")
					data_key = search:match_replace("\\#24", data_key, "$")
					data_key = search:match_replace("\\#22", data_key, "\"")
					data_key = search:match_replace("\\#3D", data_key, "=")
					data_key = search:match_replace("\\#23", data_key, "#")
					data_key = search:match_replace("\\-", data_key, "-")
					if length(data_key) and not t_alpha(data_key[1]) then
						conv_res = stdget:value(data_key,,stdget:GET_LONG_ANSWER)
						if conv_res[1] = stdget:GET_SUCCESS then
							if conv_res[3] = length(data_key) then
								data_key = conv_res[2]
							end if
						end if
					end if

					data_value = text:trim(logical_line[delim_pos+1..$])
					if length(data_value) > 1 and data_value[1] = '\"' and data_value[$] = '\"' then
					    data_value = data_value[2..$-1]
					end if
					data_value = search:match_replace("\\#2C", data_value, ",")
					data_value = search:match_replace("\\#24", data_value, "$")
					data_value = search:match_replace("\\#22", data_value, "\"")
					data_value = search:match_replace("\\#3D", data_value, "=")
					data_value = search:match_replace("\\#23", data_value, "#")
					data_value = search:match_replace("\\-", data_value, "-")
					conv_res = stdget:value(data_value,,stdget:GET_LONG_ANSWER)
					if conv_res[1] = stdget:GET_SUCCESS then
						if conv_res[3] = length(data_value) then
							data_value = conv_res[2]
						end if
					end if

					put(new_map, data_key, data_value)
				end if
			end if
		entry
			logical_line = -1
			while sequence(line_in) with entry do

				if atom(logical_line) then
					logical_line = ""
				end if
				
				has_comment = match("--", line_in)

				if has_comment != 0 then
					line_in = text:trim(line_in[1..has_comment-1])
				else
					line_in = text:trim(line_in)
				end if

				logical_line &= line_in

				if length(line_in) then
					if not find(line_in[$], line_conts) then
						-- This line is not being continued.

						-- Remove any ",$" combinations.
						logical_line = search:match_replace(`",$"`, logical_line, "")
						logical_line = search:match_replace(`,$`, logical_line, "")
						exit
					end if
				end if
			entry
				line_in = gets(file_handle)
                integer in_quote = 0, last_in = -1, cur_in = -1
                if not equal(line_in, -1) then
                    for i = 1 to length(line_in) do
                        cur_in = line_in[i]
                        if cur_in = '"' then
                            in_quote = not in_quote
                        elsif in_quote then
                            if cur_in = '=' then
                                cur_in = -2 
                            elsif cur_in = '#' then
                                cur_in = -3 
                            elsif cur_in = '$' then
                                cur_in = -4
                            elsif cur_in = ',' then
                                cur_in = -5
                            elsif cur_in = '-' and last_in = '-' then
                                cur_in = -6
                                line_in[i-1] = -6
                            end if
                        end if
                        line_in[i] = cur_in
                        last_in = cur_in
                    end for
                end if
			end while
		end while
	else
		io:seek(file_handle, start)
		integer good = 0
		line_in = serialize:deserialize_quietly(file_handle) -- {1, the value} or {0}
		-- Saved Map Format version 1 and 2
		if line_in[1] and sequence(line_in[2]) and length(line_in[2]) > 1 and find(line_in[2][1], {1, 2}) then
			data_key   = serialize:deserialize_quietly(file_handle)
			data_value = serialize:deserialize_quietly(file_handle)
			if data_key[1] and data_value[1] then
				data_key = data_key[2]
				data_value = data_value[2]
				good = sequence(data_key) and sequence(data_value) and length(data_key) = length(data_value)
			end if
		end if
		if not good then
			if sequence(input_file_name) then
				close(file_handle)
			end if
			return -2
		end if
		for i = 1 to length(data_key) do
			put(new_map, data_key[i], data_value[i])
		end for
	end if

	if sequence(input_file_name) then
		close(file_handle)
	end if

	optimize(new_map)

	return new_map
end function

public enum
	SM_TEXT,
	SM_RAW

--**
-- Writes a map to a file, for [`load_map`].
--
-- Parameters:
-- - `the_map_`: the map
-- - `file_name_p`: the name of the file, or the number of one that is open for writing. That one stays
--   open
-- - `type_`: `SM_TEXT` for a text that people can read and change, or `SM_RAW` for a file that is
--   smaller and faster
--
-- Returns:
-- The number of keys, or -1 if it failed.
--
-- `SM_TEXT` keeps 15 digits of a number, so 1/3 comes back a little different. `SM_RAW` keeps all
-- of it. Neither can save a map inside a map.
--
-- A text file has a line for each key. This is one that you could write yourself:
--
-- ```text
-- -- a line can have a comment
-- name = "Ann"
-- colours = {"red",
--     "green"}
-- size = 12
-- ```
--
-- - A key that begins with a letter needs no quotation marks.
-- - A line that ends with a `,` or a `{` goes on in the next one.
-- - `",$` at the end of a line, and a `"` at the start of the next, make one long text.
--
-- Example:
-- ```
-- map ages = new_from_kvpairs({{"Ann", 31}, {"Bo", 27}})
-- ? save_map(ages, "ages.txt")             -- 2
-- map again = load_map("ages.txt")
-- ? map:compare(ages, again)               -- 1
-- ```
--
-- See Also:
-- [`load_map`], [`save_data`], [`serialize`]

public function save_map(map the_map_, object file_name_p, integer type_ = SM_TEXT)
	integer result_
	sequence keys_
	sequence values_
	
	keys_ = keys(the_map_)
	values_ = values(the_map_)
	
	if type_ = SM_RAW then
		result_ = io:write_file(file_name_p, serialize:serialize({
				2, -- saved map version
				datetime:format(now_gmt(), "%Y%m%d%H%M%S" ), -- date of this saved map
				info:version_string()}) -- Euphoria version
				& serialize:serialize(keys_)
				& serialize:serialize(values_), io:BINARY_MODE)
	else
		for i = 1 to length(keys_) do
			keys_[i] = pretty:pretty_sprint(keys_[i], {2,0,1,0,"%d","%.15g",32,127,1,0})
			keys_[i] = search:match_replace("#", keys_[i], "\\#23")
			keys_[i] = search:match_replace("\"", keys_[i], "\\#22")
			keys_[i] = search:match_replace("$", keys_[i], "\\#24")
			keys_[i] = search:match_replace(",", keys_[i], "\\#2C")
			keys_[i] = search:match_replace("=", keys_[i], "\\#3D")
			keys_[i] = search:match_replace("-", keys_[i], "\\-")
			values_[i] = pretty:pretty_sprint(values_[i], {2,0,1,0,"%d","%.15g",32,127,1,0})
			values_[i] = search:match_replace("#", values_[i], "\\#23")
			values_[i] = search:match_replace("\"", values_[i], "\\#22")
			values_[i] = search:match_replace("$", values_[i], "\\#24")
			values_[i] = search:match_replace(",", values_[i], "\\#2C")
			values_[i] = search:match_replace("=", values_[i], "\\#3D")
			values_[i] = search:match_replace("-", values_[i], "\\-")
				
			keys_[i] &= " = " & values_[i]
		end for
		result_ = io:write_lines(file_name_p, keys_)
	end if
	
	if result_ = -1 then
		return -1
	end if
	return length(keys_)
end function

--**
-- Makes a copy of a map, or adds what is in one map to another.
--
-- Parameters:
-- - `source_map`: the map to copy
-- - `dest_map`: a map to add it to. Leave it out for a new map
-- - `put_operation`: what to do with a key that is in both, as for [`put`]
--
-- Returns:
-- The new map, or `dest_map`.
--
-- Example:
-- ```
-- map a = new_from_kvpairs({{"x", 1}, {"y", 2}})
-- map b = copy(a)
-- put(b, "x", 100)
-- ? get(a, "x")                  -- 1
--
-- copy(a, b, ADD)
-- ? pairs(b)                     -- {{"x", 101}, {"y", 4}}
-- ```
--
-- See Also:
-- [`new`], [`put`]

public function copy(map source_map, object dest_map=0, integer put_operation = PUT)
	if map(dest_map) then
		-- Copies the contents of one map to another map.
		sequence kv = pairs( source_map )
		for i = 1 to length( kv ) do
			put( dest_map, kv[i][1], kv[i][2], put_operation )
		end for
		return dest_map
	else
		-- (they share the entries until one of them is changed)
		return eumem:malloc( eumem:ram_space[source_map] )
	end if
end function

--**
-- Makes a map from a sequence of keys and values.
--
-- Parameters:
-- - `kv_pairs`: a sequence of `{key, value}`. It skips those with another length
--
-- Example:
-- ```
-- map ages = new_from_kvpairs({{"Ann", 31}, {"Bo", 27}})
-- ? get(ages, "Bo")      -- 27
-- ```
--
-- See Also:
-- [`pairs`], [`new_from_string`]

public function new_from_kvpairs(sequence kv_pairs)
	object new_map
	
	new_map = new( floor(7 * length(kv_pairs) / 2) )
	for i = 1 to length(kv_pairs) do
		if length(kv_pairs[i]) = 2 then
			put(new_map, kv_pairs[i][1], kv_pairs[i][2])
		end if
	end for
	
	return new_map	
end function

--**
-- Makes a map from a text with lines such as `name = value`.
--
-- Parameters:
-- - `kv_string`: the text, as [`keyvalues`] takes it
--
-- The values are texts, numbers too.
--
-- Example:
-- ```
-- map settings = new_from_string("name = Ann, size = 12\ncolour = \"dark red\"")
-- ? get(settings, "size")        -- "12"
-- ? get(settings, "colour")      -- "dark red"
-- ```
--
-- See Also:
-- [`keyvalues`], [`new_from_kvpairs`], [`load_map`]

public function new_from_string(sequence kv_string)
	return new_from_kvpairs( text:keyvalues (kv_string) )
end function

--**
-- Calls a function of yours for each key in a map. A loop with [`pairs`] is often simpler.
--
-- Parameters:
-- - `source_map`: the map
-- - `user_rid`: the function. It gets the key, the value, `user_data` and a number, and returns 0 to go
--   on. Anything else ends it
-- - `user_data`: something to give to the function
-- - `in_sorted_order`: 1 to go through the keys in order
-- - `signal_boundary`: 1 to let the number tell where it is. See below
--
-- Returns:
-- 0, or what the function returned to end it.
--
-- The number is 1 for the first key, 2 for the second, and so on. With `signal_boundary`, it has a
-- minus for the last one. The function is then also called once for an empty map, with 0.
--
-- It goes through the map as it was at the start, so the function may change it.
--
-- Example:
-- ```
-- function show(object key, object val, object data, integer nr)
--     printf(1, "%d. %s is %d\n", {nr, key, val})
--     return 0
-- end function
--
-- map ages = new_from_kvpairs({{"Bo", 27}, {"Ann", 31}})
-- for_each(ages, show, 0, 1)
-- ```
--
-- See Also:
-- [`pairs`]

public function for_each(map source_map, routine user_rid, object user_data = 0, 
			integer in_sorted_order = 0, integer signal_boundary = 0)
	sequence lKV
	object lRes
	integer progress_code
	
	lKV = pairs(source_map, in_sorted_order)	
	if length(lKV) = 0 and signal_boundary != 0 then
		return call_func(user_rid, {0,0,user_data,0} )
	end if
	
	for i = 1 to length(lKV) do
		if i = length(lKV) and signal_boundary then
			progress_code = -i
		else
			progress_code = i
		end if
	
		lRes = call_func(user_rid, {lKV[i][1], lKV[i][2], user_data, progress_code})
		if not equal(lRes, 0) then
			return lRes
		end if
	end for
	
	return 0
end function

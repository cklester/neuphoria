-- std/map.e as it was before maps were part of the language.
--
-- The compiler uses std/map.e, and is first run by an interpreter that may be
-- older than built-in maps: an early Neuphoria or Euphoria 4.1.0. So the makefile
-- puts source/bootstrap before the include folder for that step. Nothing else uses
-- this but the tests, which check that std/map.e still does the same.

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

enum
	MAP_SIZE,
	MAP_SLOTS,
	MAP_MAX,
	MAP_USED, -- slots that are not EMPTY: live entries plus REMOVED ones
	$

enum
	SLOT_HASH,
	SLOT_KEY,
	SLOT_VALUE,
	$


public enum
	PUT,
	ADD,
	SUBTRACT,
	MULTIPLY,
	DIVIDE,
	APPEND,
	CONCAT,
	LEAVE

enum type EMPTY_KEY
	EMPTY = -2,
	REMOVED,
	$
end type

constant
	EMPTY_SLOT   = { EMPTY, 0, 0 },
	REMOVED_SLOT = { REMOVED, 0, 0 },
	$

ifdef BITS32 then
	constant DEFAULT_HASH = HSIEH30
elsedef
	constant DEFAULT_HASH = HSIEH30
end ifdef

function hash( object x )
	return eu:hash( x, DEFAULT_HASH )
end function

public type map( object m )
	if not atom( m ) then
		return 0
	end if
	if length( eumem:ram_space ) < m then
		return 0
	end if
	if m < 1 then
		return 0
	end if
	if length( eumem:ram_space[m] ) != MAP_USED then
		return 0
	end if
	if not atom( eumem:ram_space[m][MAP_SIZE] ) then
		return 0
	end if
	if not sequence( eumem:ram_space[m][MAP_SLOTS] ) then
		return 0
	end if
	if not atom( eumem:ram_space[m][MAP_MAX] ) then
		return 0
	end if
	return 1
end type

constant
	DEFAULT_SIZE  = 8,
	$

function new_map_seq( integer size )
	integer slots = DEFAULT_SIZE * 2
	if size <= DEFAULT_SIZE then
		size = DEFAULT_SIZE
	else
		size = floor( size * 1.5 )
		while slots < size do
			-- TODO: check for overflow
			slots *= 2
		end while
	end if
	return { 0, repeat( EMPTY_SLOT, slots ), floor( size * 2/3 ), 0 }
end function

public function calc_hash(object key_p, integer max_hash_p)
	integer ret_

    ret_ = eu:hash(key_p, stdhash:HSIEH30)
	return remainder(ret_, max_hash_p) + 1 -- 1-based

end function

public function threshold(integer new_value_p = 0)
	return 0
end function
	
public function type_of(map the_map_p)
	return 0
end function
	
public procedure rehash( map the_map_p, integer requested_size_p = 0 )
	eumem:ram_space[the_map_p] = rehash_seq( eumem:ram_space[the_map_p], requested_size_p )
end procedure

public function new( integer initial_size_p = DEFAULT_SIZE )
	return eumem:malloc( new_map_seq( initial_size_p ) )
end function

-- Returns the index of key's slot or, if it is not in the map, of the slot to
-- put it in: the first REMOVED one passed on the way, else the EMPTY one that
-- ended the search. Once perturb is 0, x * 5 + 1 goes through every slot, and
-- put() always leaves some EMPTY, so the search ends.
function lookup( object key, integer hashval = hash( key ), sequence slots )
	integer mask = length( slots ) - 1
	integer index = and_bits( hashval, mask ) -- 0-based
	integer perturb = hashval
	integer removed_slot = 0
	while 1 do
		sequence slot = slots[index + 1]
		integer this_hash = slot[SLOT_HASH]
		if this_hash = hashval then
			if equal( slot[SLOT_KEY], key ) then
				return index + 1
			end if
		elsif this_hash = EMPTY then
			if removed_slot then
				return removed_slot
			end if
			return index + 1
		elsif this_hash = REMOVED and removed_slot = 0 then
			removed_slot = index + 1
		end if
		perturb = floor( perturb / 32 )
		index = and_bits( mask, index * 5 + 1 + perturb )
	end while
end function

function rehash_seq( sequence old_map, integer size = 0 )
	integer old_size = old_map[MAP_SIZE]
	integer index

	if size = 0 then
		if old_size > 50_000 then
			size = old_size * 2
		else
			size = old_size * 4
		end if
	elsif size < old_size then
		size = old_size
		if size < DEFAULT_SIZE then
			size = DEFAULT_SIZE
		end if
	end if

	sequence new_map = new_map_seq( size )
	sequence slots = new_map[MAP_SLOTS]
	new_map[MAP_SLOTS] = 0
	new_map[MAP_SIZE] = old_size
	new_map[MAP_USED] = old_size

	sequence old_slots = old_map[MAP_SLOTS]
	for i = 1 to length( old_slots ) do
		sequence old_slot = old_slots[i]
		integer old_hash = old_slot[SLOT_HASH]
		if old_hash >= 0 then
			index = lookup( old_slot[SLOT_KEY], old_hash, slots )
			slots[index] = old_slot
		end if
	end for
	new_map[MAP_SLOTS] = slots
	return new_map
end function

public function new_extra(object the_map_p, integer initial_size_p = 8)
	if map(the_map_p) then
		return the_map_p
	else
		return new(initial_size_p)
	end if
end function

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
			data_set_1_ = pairs(map_1_p, 1)
			data_set_2_ = pairs(map_2_p, 1)

	end switch
				
	if equal(data_set_1_, data_set_2_) then
		return 1
	end if
	
	return -1
	
end function

public function has( map the_map_p, object key )
	integer hashval = hash( key )
	sequence slots = eumem:ram_space[the_map_p][MAP_SLOTS]
	integer index = lookup( key, hashval, slots )

	return hashval = slots[index][SLOT_HASH]
end function

public function get( map the_map_p, object key, object default = 0 )
	integer hashval = hash( key )
	sequence slots = eumem:ram_space[the_map_p][MAP_SLOTS]
	integer index = lookup( key, hashval, slots )
	sequence slot = slots[index]
	if hashval = slot[SLOT_HASH] then
		return slot[SLOT_VALUE]
	end if
	return default
end function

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

public procedure put( map the_map_p, object key, object val, object op = PUT, object deprecated = 0 )
	integer hashval = hash( key )
	sequence the_map_seq = eumem:ram_space[the_map_p]
	eumem:ram_space[the_map_p] = 0
	sequence slots = the_map_seq[MAP_SLOTS]

	integer index = lookup( key, hashval, slots )
	integer old_hash = slots[index][SLOT_HASH]

	if old_hash < 0 then
		-- adding to the map, so check how full it is. REMOVED slots count too:
		-- they make searches longer, and rehashing clears them out.
		if the_map_seq[MAP_USED] > the_map_seq[MAP_MAX] then
			slots = {}
			the_map_seq = rehash_seq( the_map_seq )
			slots = the_map_seq[MAP_SLOTS]
			index = lookup( key, hashval, slots )
			old_hash = slots[index][SLOT_HASH]
		end if
		the_map_seq[MAP_SIZE] += 1
		if old_hash = EMPTY then
			the_map_seq[MAP_USED] += 1
		end if
	end if

	the_map_seq[MAP_SLOTS] = 0

	switch op do
		case PUT then
			slots[index] = { hashval, key, val }
		case ADD then
			if old_hash < 0 then
				slots[index] = { hashval, key, val }
			else
				slots[index] = { hashval, key, val + slots[index][SLOT_VALUE] }
			end if
		case SUBTRACT then
			if old_hash < 0 then
				slots[index] = { hashval, key, val }
			else
				slots[index] = { hashval, key, slots[index][SLOT_VALUE] - val }
			end if

		case MULTIPLY then
			if old_hash < 0 then
				error:crash("Inappropriate initial operation given to map.e:put()")
			else
				slots[index] = { hashval, key, val * slots[index][SLOT_VALUE] }
			end if

		case DIVIDE then
			if old_hash < 0 then
				error:crash("Inappropriate initial operation given to map.e:put()")
			else
				slots[index] = { hashval, key, slots[index][SLOT_VALUE] / val }
			end if

		case APPEND then
			if old_hash < 0 then
				slots[index] = { hashval, key, {val} }
			else
				slots[index] = { hashval, key, append( slots[index][SLOT_VALUE], val ) }
			end if

		case CONCAT then
			if old_hash < 0 then
				slots[index] = { hashval, key, val }
			else
				slots[index] = { hashval, key, slots[index][SLOT_VALUE] & val }
			end if

		case LEAVE then
			if old_hash < 0 then
				slots[index] = { hashval, key, val }
			end if
		case else
			error:crash("Unknown operation given to map.e:put()")
			
	end switch

	the_map_seq[MAP_SLOTS] = slots
	eumem:ram_space[the_map_p] = the_map_seq
end procedure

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

public procedure remove( map the_map_p, object key )
	integer hashval = hash( key )
	sequence slots = eumem:ram_space[the_map_p][MAP_SLOTS]

	integer index = lookup( key, hashval, slots )
	if hashval = slots[index][SLOT_HASH] then
		slots = {}
		eumem:ram_space[the_map_p][MAP_SLOTS][index] = REMOVED_SLOT
		eumem:ram_space[the_map_p][MAP_SIZE] -= 1
	end if
end procedure

public procedure clear( map the_map_p )
	eumem:ram_space[the_map_p][MAP_SLOTS] = repeat( EMPTY_SLOT, length( eumem:ram_space[the_map_p][MAP_SLOTS] ) )
	eumem:ram_space[the_map_p][MAP_SIZE]  = 0
	eumem:ram_space[the_map_p][MAP_USED]  = 0
end procedure

public function size( map the_map_p )
	return eumem:ram_space[the_map_p][MAP_SIZE]
end function

public enum
	NUM_ENTRIES,
	NUM_IN_USE,
	NUM_BUCKETS,
	LARGEST_BUCKET,
	SMALLEST_BUCKET,
	AVERAGE_BUCKET,
	STDEV_BUCKET

public function statistics(map the_map_p)
	sequence statistic_set_
	sequence lengths_
	integer length_
	sequence temp_map_
	
	temp_map_ = eumem:ram_space[the_map_p]
	sequence slots = temp_map_[MAP_SLOTS]
	statistic_set_ = repeat( 0, STDEV_BUCKET )

	statistic_set_[NUM_ENTRIES] = length( slots )
	
	map hashes = new()
	
	for i = 1 to length( slots ) do
		sequence slot = slots[i]
		if slot[SLOT_HASH] != -1 then
			put( hashes, slot[SLOT_HASH], 1, ADD )
		end if
	end for
	sequence buckets = values( hashes )
	if length( buckets ) then
		statistic_set_[NUM_BUCKETS]     = length( buckets )
		statistic_set_[NUM_IN_USE]      = length( buckets )
		statistic_set_[SMALLEST_BUCKET] = 1
		statistic_set_[LARGEST_BUCKET]  = 1
		statistic_set_[STDEV_BUCKET]    = 0
		statistic_set_[AVERAGE_BUCKET]  = 1
	end if
	
	return statistic_set_
end function

public function keys( map the_map_p, integer sorted_result = 0 )
	sequence slots = eumem:ram_space[the_map_p][MAP_SLOTS]
	sequence keys = repeat( 0, eumem:ram_space[the_map_p][MAP_SIZE] )
	integer kx = 0
	for i = 1 to length( slots ) do
		if slots[i][SLOT_HASH] >= 0 then
			kx += 1
			keys[kx] = slots[i][SLOT_KEY]
			if kx = length( keys ) then
				exit
			end if
		end if
	end for
	if sorted_result then
		return stdsort:sort( keys )
	end if
	return keys
end function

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

	sequence slots = eumem:ram_space[the_map][MAP_SLOTS]
	sequence values = repeat( 0, eumem:ram_space[the_map][MAP_SIZE] )
	integer vx = 0
	for i = 1 to length( slots ) do
		if slots[i][SLOT_HASH] >= 0 then
			vx += 1
			values[vx] = slots[i][SLOT_VALUE]
			if vx = length( values ) then
				exit
			end if
		end if
	end for
	return values
end function

public function pairs( map the_map, integer sorted_result = 0 )
	sequence slots = eumem:ram_space[the_map][MAP_SLOTS]
	sequence pairs = repeat( 0, eumem:ram_space[the_map][MAP_SIZE] )
	integer px = 0
	for i = 1 to length( slots ) do
		if slots[i][SLOT_HASH] >= 0 then
			px += 1
			pairs[px] = { slots[i][SLOT_KEY], slots[i][SLOT_VALUE] }
			if px = length( pairs ) then
				exit
			end if
		end if
	end for
	if sorted_result then
		return stdsort:sort( pairs )
	end if
	return pairs
end function

public procedure optimize(map the_map_p, integer deprecated_max_p = 0, atom deprecated_grow_p = 0)
	rehash( the_map_p )
end procedure

public function load_map(object input_file_name)
	integer file_handle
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

	new_map = new(DEFAULT_SIZE) -- Assume a small map initially.

	-- Look for a non-printable byte in the first 10 bytes. If none are found
	-- then this is a text-formated file otherwise it is a 'raw' saved file.

	for i = 1 to 10 do
		delim_pos = getc(file_handle)
		if delim_pos = -1 then
			exit
		end if

		if not t_print(delim_pos) then
	    	if not t_space(delim_pos) then
	    		exit
	    	end if
	    end if

	    delim_pos = -1
	end for

	if delim_pos = -1 then
	-- A text format file
		close(file_handle)
		file_handle = open(input_file_name, "r")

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
					if not t_alpha(data_key[1]) then
						conv_res = stdget:value(data_key,,stdget:GET_LONG_ANSWER)
						if conv_res[1] = stdget:GET_SUCCESS then
							if conv_res[3] = length(data_key) then
								data_key = conv_res[2]
							end if
						end if
					end if

					data_value = text:trim(logical_line[delim_pos+1..$])
					if data_value[1] = '\"' and data_value[$] = '\"' then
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
		io:seek(file_handle, 0)
		line_in  = serialize:deserialize(file_handle)
		if atom(line_in) then
			-- failed to decode the file.
			return -2
		end if

		if length(line_in) > 1 then
			switch line_in[1] do
				case 1, 2 then
					-- Saved Map Format version 1 and 2
					data_key   = serialize:deserialize(file_handle)
					data_value =  serialize:deserialize(file_handle)

					for i = 1 to length(data_key) do
						put(new_map, data_key[i], data_value[i])
					end for
				case else
					return -2
			end switch
		else
			-- Bad file format
			return -2
		end if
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

public function save_map(map the_map_, object file_name_p, integer type_ = SM_TEXT)
	integer file_handle_ = -2
	sequence keys_
	sequence values_
	
	if sequence(file_name_p) then
		if type_ = SM_TEXT then
			file_handle_ = open(file_name_p, "w")
		else
			file_handle_ = open(file_name_p, "wb")
		end if
	else
		file_handle_ = file_name_p
	end if
	
	if file_handle_ < 0 then
		return -1
	end if
	
	keys_ = keys(the_map_)
	values_ = values(the_map_)
	
	if type_ = SM_RAW then
		puts(file_handle_, serialize:serialize({
				2, -- saved map version
				datetime:format(now_gmt(), "%Y%m%d%H%M%S" ), -- date of this saved map
				info:version_string()} -- Euphoria version
			 	))	
		puts(file_handle_, serialize:serialize(keys_))
		puts(file_handle_, serialize:serialize(values_))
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
				
			printf(file_handle_, "%s = %s\n", {keys_[i], values_[i]})
		end for
	end if
	
	if sequence(file_name_p) then
		close(file_handle_)
	end if
	
	return length(keys_)
end function

public function copy(map source_map, object dest_map=0, integer put_operation = PUT)
	if map(dest_map) then
		-- Copies the contents of one map to another map.
		sequence kv = pairs( source_map )
		for i = 1 to length( kv ) do
			put( dest_map, kv[i][1], kv[i][2], put_operation )
		end for
		return dest_map
	else
		atom temp_map = eumem:malloc()

	 	eumem:ram_space[temp_map] = eumem:ram_space[source_map]

		return temp_map
	end if
end function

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

public function new_from_string(sequence kv_string)
	return new_from_kvpairs( text:keyvalues (kv_string) )
end function

public function for_each(map source_map, integer user_rid, object user_data = 0, 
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

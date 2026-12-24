--****
-- == From EDS to a Store
--
-- <<LEVELTOC level=2 depth=4>>
--
-- Copies the records of a [[:Euphoria Database (EDS)]] to a store of
-- ##std/store.e##: see [[:Keeping Values by Name]].

namespace store_eds

include std/eds.e
include std/error.e
include std/seqops.e as seqops
include std/store.e

-- EDS does not keep what was a string, so go by what is in it
function with_strings(object x)
	if not sequence(x) then
		return x
	end if
	integer text = length(x) > 0
	for i = 1 to length(x) do
		if sequence(x[i]) then
			x[i] = with_strings(x[i])
			text = 0
		elsif not integer(x[i]) or x[i] > #10FFFF or (x[i] >= #D800 and x[i] <= #DFFF)
				or (x[i] < ' ' and not find(x[i], "\t\r\n")) then
			text = 0
		end if
	end for
	if text then
		return seqops:to_string(x)
	end if
	return x
end function

--**
-- copies all records of one table of an EDS database to a store.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--   # ##file## : a sequence, the name of the EDS database
--   # ##table## : a sequence, the name of a table in it
--   # ##strings## : an integer. With 1, the default, a list that can be a text becomes
--     a string: see below. With 0 every sequence stays a list.
--
-- Returns:
--   An **integer**, the number of records.
--
-- Errors:
--   Stops the program if there is no such database or table.
--
-- Comments:
--   * The EDS database is only read, and stays as it is.
--   * A record takes the place of what the store has under the same key.
--     If two tables have the same keys, use a store for each.
--   * The records are copied all together or not at all, unless the program called
--     [[:store_begin]] itself.
--   * EDS keeps a string as a list of numbers. With ##strings##, a list becomes a string
--     if it is not empty and has only characters, but no control characters except tabs
--     and the ends of lines. So a list such as ##{72, 105}## becomes ##"Hi"##, which is
--     equal to it. If your data has lists of numbers like that, use 0.
--   * Text that Euphoria 4 stored with accents is in UTF-8 bytes. It is copied as it is:
--     use [[:utf8_decode]] on it.
--
-- Example 1:
-- <eucode>
-- atom s = store_open("friends.store")
-- printf(1, "%d copied\n", store_from_eds(s, "friends.edb", "people"))
-- </eucode>
--
-- See Also:
--   [[:store_open]], [[:db_table_list]]

public function store_from_eds(atom s, sequence file, sequence table, integer strings = 1)
	-- the program may be using a database itself
	sequence was_db = db_current(), was_table = db_current_table()
	integer opened = 0, count = 0
	if db_select(file) != DB_OK then
		if db_open(file, DB_LOCK_READ_ONLY) != DB_OK then
			error:crash("store_from_eds: cannot open %s, or it is not an EDS database", {file})
		end if
		opened = 1
	end if
	object problem = 0
	try
		if db_select_table(table) != DB_OK then
			error:crash("store_from_eds: %s has no table named %s", {file, table})
		end if
		count = db_table_size()
		integer whole = not store_in_group(s)
		if whole then
			store_begin(s)
		end if
		try
			for i = 1 to count do
				object key = db_record_key(i), value = db_record_data(i)
				if strings then
					key = with_strings(key)
					value = with_strings(value)
				end if
				store_put(s, key, value)
			end for
			if whole then
				store_commit(s)
			end if
		catch e
			if whole and store_in_group(s) then
				store_rollback(s)
			end if
			throw(e["value"])
		end try
	catch e
		problem = e
	end try
	if opened then
		db_close()
	end if
	if length(was_db) and db_select(was_db) = DB_OK and length(was_table) then
		integer ignored = db_select_table(was_table)
	end if
	if map(problem) then
		throw(problem["value"])
	end if
	return count
end function

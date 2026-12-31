--****
-- == Keeping Values by Name
--
-- <<LEVELTOC level=2 depth=4>>
--
-- A **store** is a file that keeps values, each under a key. It is like a
-- [[:map]] that is still there the next time the program runs:
--
-- <eucode>
-- include std/store.e
--
-- atom s = store_open("settings.db")
-- store_put(s, "name", "Ann")
-- store_put(s, "window", {800, 600})
--
-- puts(1, store_get(s, "name") & '\n')            -- Ann
-- ? store_get(s, "window")                        -- {800,600}
-- ? store_get(s, "volume", 50)                    -- 50, for there is none yet
-- store_close(s)
-- </eucode>
--
-- * **A value** can be anything: a number, a string, a sequence with sequences in
--   it, a map. It comes back as it was: a string as a string, and a list as a list.
-- * **A key** is a number, a string or a sequence, such as ##{"user", 7}##. Keys are
--   the same if they are ##equal()##, as in a map.
-- * **Every change is saved at once.** If the program stops in the middle of
--   something, the file is not damaged. If the power fails, the last few changes can
--   be lost, but not the file.
-- * **Two programs** can use the same store. If one is changing it, the other
--   waits, up to 5 seconds.
--
-- To search by something other than the key, use a database: see
-- [[:SQLite Databases]]. A store is an SQLite database too, with one table, ##store##,
-- so other programs that read SQLite can open it. Numbers and strings are stored as
-- they are, and any other value as the bytes of [[:serialize]].
--
-- === Errors
--
-- If something goes wrong, such as a full disk or a file that is not a store, the
-- program stops with a message that says what and where. A program that has to go
-- on uses ##try##:
--
-- <eucode>
-- atom s = 0
-- try
--     s = store_open(name)
-- catch e
--     puts(1, "Cannot open it: " & e["message"] & '\n')
-- end try
-- </eucode>
--
-- === Good to Know
--
-- * **Many changes** are several times as fast between [[:store_begin]] and
--   [[:store_commit]], and then they are made all together or not at all.
-- * While a store is open, there are two more files beside it, with ##-wal## and
--   ##-shm## at the end of their names. They belong to it, and are gone after
--   [[:store_close]]. To copy a store, close it first.
-- * Keep a store on a disk of the computer itself. It is not safe to have several
--   computers use one on a shared network drive.
-- * A program made with ##neuc## that uses this file has SQLite in it, which makes it
--   about 2.5 MB.
--
-- === Routines

namespace store

include std/data.e as data
include std/error.e
include std/seqops.e as seqops
include std/serialize.e
include std/sqlite.e

-- What is in the file, version 1:
--
-- create table store (key primary key not null, original, value)
--
-- key       a number, or the text of a string, or of a list that equals one, or
--           the serialize() of another sequence without its marks of strings.
--           So keys that are equal() have the same one.
-- original  the serialize() of the key, if key does not tell what it was
-- value     a number or a text, or the serialize() of anything else
constant
	APPLICATION = #4E655374, -- "NeSt", to know a store by
	VERSION = 1

-- a store is the number of its database, and this has the rest
map stores = {=>}

function must(sequence who, sequence file, object result)
	if sqlite_is_error(result) then
		error:crash("%s: %s: %s", {who, file, result[3]})
	end if
	return result
end function

function parts_of(sequence who, object s)
	if atom(s) and data:has(stores, s) then
		return stores[s]
	end if
	error:crash("%s: this store is not open", {who})
end function

-- Can this be a text in SQLite? Half of a surrogate pair is no character.
function is_plain(sequence x)
	for i = 1 to length(x) do
		if not integer(x[i]) then
			return 0
		elsif x[i] >= #D800 then
			if x[i] <= #DFFF or x[i] > #10FFFF then
				return 0
			end if
		elsif x[i] < 0 then
			return 0
		end if
	end for
	return 1
end function

-- key with lists in place of strings, so that equal keys have the same bytes
function without_marks(sequence who, object key)
	if atom(key) then
		if key = 0 then
			return 0 -- also for -0.0
		end if
		return key
	elsif not sequence(key) then
		error:crash("%s: a key cannot have a map or a routine in it", {who})
	end if
	sequence list = repeat(0, length(key))
	for i = 1 to length(key) do
		list[i] = without_marks(who, key[i])
	end for
	return list
end function

function key_in_file(sequence who, object key)
	if atom(key) then
		if key = 0 then
			return 0
		end if
		return key
	elsif sequence(key) and is_plain(key) then
		return seqops:to_string(key)
	end if
	return sqlite_blob(serialize(without_marks(who, key)))
end function

function from_file(object x)
	if sequence(x) and length(x) = 2 and equal(x[1], SQL_BLOB) then
		x = deserialize(x[2])
		return x[1]
	end if
	return x
end function

procedure make_store(object db, sequence file)
	must("store_open", file, sqlite_begin(db))
	-- another program may just have done it
	if must("store_open", file, sqlite_value(db, "select count(*) from sqlite_master")) = 0 then
		must("store_open", file, sqlite_exec(db, sprintf("""
			create table store (key primary key not null, original, value);
			pragma application_id = %d;
			pragma user_version = %d;
			""", {APPLICATION, VERSION})))
	end if
	must("store_open", file, sqlite_commit(db))
end procedure

--**
-- opens a store, and makes the file if there is none.
--
-- Parameters:
--   # ##file## : a sequence, the name of the file, or ##":memory:"## for a store
--     that is in memory only and is gone when it is closed
--
-- Returns:
--   An **atom**, a number that stands for the store.
--
-- Errors:
--   Stops the program if the file cannot be opened, or is something else than a
--   store.
--
-- See Also:
--   [[:store_close]], [[:store_get]], [[:store_put]]

public function store_open(sequence file)
	object db = sqlite_open(file)
	if sqlite_is_error(db) then
		error:crash("store_open: %s", {db[3]}) -- it names the file
	end if
	try
		if must("store_open", file, sqlite_value(db, "select count(*) from sqlite_master")) = 0 then
			make_store(db, file)
		end if
		if must("store_open", file, sqlite_value(db, "pragma application_id")) != APPLICATION then
			error:crash("store_open: %s: this is a database, but not a store", {file})
		elsif must("store_open", file, sqlite_value(db, "pragma user_version")) > VERSION then
			error:crash("store_open: %s: a newer version of Neuphoria made this store", {file})
		end if
		-- Then a change does not wait for the disk, and is still safe. If it is not
		-- possible now, the store works without it.
		if not equal(must("store_open", file, sqlite_value(db, "pragma journal_mode")), "wal") then
			object ignored = sqlite_value(db, "pragma journal_mode = wal")
		end if
		stores[db] = {
			"file" => file,
			"get" => must("store_open", file, sqlite_prepare(db, "select value from store where key = ?")),
			"has" => must("store_open", file, sqlite_prepare(db, "select 1 from store where key = ?")),
			"put" => must("store_open", file, sqlite_prepare(db,
				"insert into store values (?, ?, ?) on conflict (key) do update set value = excluded.value")),
			"delete" => must("store_open", file, sqlite_prepare(db, "delete from store where key = ?"))
		}
	catch e
		sqlite_close(db)
		throw(e["value"])
	end try
	return db
end function

--**
-- closes a store.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--
-- Comments:
--   Changes after a [[:store_begin]] without a [[:store_commit]] are undone.
--
-- See Also:
--   [[:store_open]]

public procedure store_close(atom s)
	map parts = parts_of("store_close", s)
	stores = remove(stores, s)
	sqlite_close(s)
end procedure

--****
-- === Values

--**
-- keeps a value under a key, in place of the one that was there.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--   # ##key## : an object: a number, a string or a sequence, without maps in it
--   # ##value## : any object
--
-- Example 1:
-- <eucode>
-- store_put(s, "colours", {"red", "blue"})
-- store_put(s, {"user", 7}, {"name" => "Ann", "age" => 31})
-- </eucode>
--
-- See Also:
--   [[:store_get]], [[:store_delete]]

public procedure store_put(atom s, object key, object value)
	map parts = parts_of("store_put", s)
	object k = key_in_file("store_put", key), original = SQL_NULL, result
	if sequence(key) and not (string(key) and string(k)) then
		original = sqlite_blob(serialize(key))
	end if
	if atom(value) or string(value) then
		result = sqlite_run(parts["put"], {k, original, value})
		if not sqlite_is_error(result) then
			return
		elsif result[2] != SQLITE_MISMATCH then
			must("store_put", parts["file"], result)
		end if
		-- NaN, or a string with half of a surrogate pair
	end if
	must("store_put", parts["file"], sqlite_run(parts["put"],
		{k, original, sqlite_blob(serialize(value))}))
end procedure

--**
-- returns the value under a key.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--   # ##key## : an object
--   # ##otherwise## : an object to return if there is no such key. The default is 0.
--
-- Returns:
--   An **object**, the value, or ##otherwise##.
--
-- Example 1:
-- <eucode>
-- integer visits = store_get(s, "visits") + 1
-- store_put(s, "visits", visits)
-- printf(1, "You were here %d times\n", visits)
-- </eucode>
--
-- See Also:
--   [[:store_put]], [[:store_has]]

public function store_get(atom s, object key, object otherwise = 0)
	map parts = parts_of("store_get", s)
	sequence rows = must("store_get", parts["file"],
		sqlite_all(parts["get"], {key_in_file("store_get", key)}))
	if length(rows) = 0 then
		return otherwise
	end if
	return from_file(rows[1][1])
end function

--**
-- tells whether there is a value under a key.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--   # ##key## : an object
--
-- Returns:
--   An **integer**, 1 or 0.
--
-- See Also:
--   [[:store_get]], [[:store_keys]]

public function store_has(atom s, object key)
	map parts = parts_of("store_has", s)
	return length(must("store_has", parts["file"],
		sqlite_all(parts["has"], {key_in_file("store_has", key)})))
end function

--**
-- takes a key and its value out.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--   # ##key## : an object
--
-- Returns:
--   An **integer**, 1, or 0 if there was no such key.
--
-- See Also:
--   [[:store_put]], [[:store_clear]]

public function store_delete(atom s, object key)
	map parts = parts_of("store_delete", s)
	return must("store_delete", parts["file"],
		sqlite_run(parts["delete"], {key_in_file("store_delete", key)}))
end function

--**
-- takes everything out.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--
-- See Also:
--   [[:store_delete]]

public procedure store_clear(atom s)
	map parts = parts_of("store_clear", s)
	must("store_clear", parts["file"], sqlite_exec(s, "delete from store"))
end procedure

--**
-- returns the number of keys.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--
-- Returns:
--   An **integer**.

public function store_size(atom s)
	map parts = parts_of("store_size", s)
	return must("store_size", parts["file"], sqlite_value(s, "select count(*) from store"))
end function

--**
-- returns the keys.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--   # ##starts_with## : a sequence. If it is not empty, only the keys that are text
--     and start with it are returned.
--
-- Returns:
--   A **sequence**: first the numbers, in order, then the text, in the order of
--   ##compare()##, and then other sequences, in no order that means something.
--
-- Example 1:
-- <eucode>
-- store_put(s, "user:bo", 27)
-- store_put(s, "user:ann", 31)
-- store_put(s, "visits", 5)
-- ? store_keys(s)           -- {"user:ann","user:bo","visits"}
-- ? store_keys(s, "user:")  -- {"user:ann","user:bo"}
-- </eucode>
--
-- See Also:
--   [[:store_has]], [[:store_size]]

public function store_keys(atom s, sequence starts_with = "")
	map parts = parts_of("store_keys", s)
	sequence file = parts["file"], keys = {}
	object list
	if length(starts_with) = 0 then
		list = must("store_keys", file, sqlite_prepare(s,
			"select key, original from store order by key"))
	else
		if not is_plain(starts_with) then
			return {}
		end if
		-- they are together, for the keys are in order
		list = must("store_keys", file, sqlite_prepare(s,
			"select key, original from store where key >= ? order by key"))
		must("store_keys", file, sqlite_bind(list, {starts_with}))
	end if
	while 1 do
		object row = must("store_keys", file, sqlite_next(list))
		if atom(row) then
			exit
		end if
		if length(starts_with) and (not string(row[1])
				or not equal(head(row[1], length(starts_with)), starts_with)) then
			exit
		end if
		if equal(row[2], SQL_NULL) then
			keys = append(keys, row[1])
		else
			keys = append(keys, from_file(row[2]))
		end if
	end while
	sqlite_finalize(list)
	return keys
end function

--****
-- === Several Changes Together
--
-- The changes between [[:store_begin]] and [[:store_commit]] are made all together or
-- not at all, even if the program stops in the middle:
--
-- <eucode>
-- store_begin(s)
-- store_put(s, "ann", store_get(s, "ann") - 50)
-- store_put(s, "bo", store_get(s, "bo") + 50)
-- store_commit(s)
-- </eucode>
--
-- Other programs cannot change the store in between, so finish soon.

--**
-- starts a group of changes.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--
-- Errors:
--   Stops the program if a group was started already.
--
-- See Also:
--   [[:store_commit]], [[:store_rollback]]

public procedure store_begin(atom s)
	map parts = parts_of("store_begin", s)
	must("store_begin", parts["file"], sqlite_begin(s))
end procedure

--**
-- ends a group of changes and keeps them.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--
-- See Also:
--   [[:store_begin]], [[:store_rollback]]

public procedure store_commit(atom s)
	map parts = parts_of("store_commit", s)
	must("store_commit", parts["file"], sqlite_commit(s))
end procedure

--**
-- ends a group of changes and undoes them.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--
-- See Also:
--   [[:store_begin]], [[:store_commit]]

public procedure store_rollback(atom s)
	map parts = parts_of("store_rollback", s)
	must("store_rollback", parts["file"], sqlite_rollback(s))
end procedure

--**
-- tells whether a group of changes was started and is not ended.
--
-- Parameters:
--   # ##s## : a store from [[:store_open]]
--
-- Returns:
--   An **integer**, 1 or 0.
--
-- See Also:
--   [[:store_begin]]

public function store_in_group(atom s)
	map parts = parts_of("store_in_group", s)
	return sqlite_in_transaction(s)
end function

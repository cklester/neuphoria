-- std/store.e and std/store_eds.e
include std/store.e
include std/store_eds.e
include std/eds.e
include std/filesys.e
include std/io.e
include std/os.e
include std/rand.e
include std/sequence.e
include std/sqlite.e
include std/unittest.e

constant FILE = "t_store.tmp", EDB = "t_store_tmp.edb"

procedure remove_files()
	sequence names = {FILE, FILE & "-journal", FILE & "-wal", FILE & "-shm", EDB}
	for i = 1 to length(names) do
		if file_exists(names[i]) then
			delete_file(names[i])
		end if
	end for
end procedure

-- what the program would stop with, or ""
function message(sequence name, sequence args)
	try
		if find(name, {"store_put", "store_close", "store_begin", "store_commit"}) then
			call_proc(routine_id(name), args)
		else
			object ignored = call_func(routine_id(name), args)
		end if
	catch e
		return e["message"]
	end try
	return ""
end function

procedure stops(sequence name, sequence mention, sequence got)
	test_true(name & ": says " & mention & ", not " & got, match(mention, got) != 0)
end procedure

-- equal, and the same marks of strings
function same(object a, object b)
	if not equal(a, b) or string(a) != string(b) then
		return 0
	end if
	if sequence(a) and not string(a) then
		for i = 1 to length(a) do
			if not same(a[i], b[i]) then
				return 0
			end if
		end for
	end if
	return 1
end function

remove_files()
atom s = store_open(FILE)

-- Values, before and after closing -------------------------------------------

atom infinity = 1e308 * 10
constant VALUES = {0, 1, -1, 255, 1.5, -0.1, 1/3, 1e300, 5e-324, infinity, -infinity, power(2, 61), power(2, 62), -power(2, 62),
	power(2, 70), 4611686018427387903, -4611686018427387904,
	"", {}, "Hi", {72, 105}, "é 中 😀", "a\0b", {0}, {-3}, {-7, {1, 2}}, {-6, 1, "x"}, {55296}, 55296 & "ab",
	{"Ann", {31, {1.5, 2}}, ""}, {{}, {{}}}, repeat('x', 100000), repeat(7, 1000), "it's \"it\"; drop table store"}
for i = 1 to length(VALUES) do
	store_put(s, {"value", i}, VALUES[i])
	store_put(s, {"in a key", VALUES[i]}, i)
end for
map person = {"name" => "Ann", "tags" => {"a", {1, 2}}, 7 => {=>}}
store_put(s, "map", person)

procedure check_values(sequence when)
	for i = 1 to length(VALUES) do
		sequence name = sprintf("value %d, %s", {i, when})
		test_true(name, same(VALUES[i], store_get(s, {"value", i}, "none")))
	end for
	-- the two that are equal are one key, and the last one counts
	test_equal("equal keys, " & when, {21, 21}, {store_get(s, {"in a key", "Hi"}), store_get(s, {"in a key", {72, 105}})})
	test_equal("a map, " & when, person, store_get(s, "map"))
	test_true("strings in a map, " & when, string(data_in(store_get(s, "map"), "name")))
end procedure

function data_in(map m, object key)
	return m[key]
end function

check_values("still open")
store_close(s)
test_false("nothing is left beside it", file_exists(FILE & "-wal") or file_exists(FILE & "-shm"))
s = store_open(FILE)
check_values("opened again")

-- NaN is not equal to anything
store_put(s, "nan", infinity - infinity)
object nan = store_get(s, "nan", "none")
test_true("NaN", atom(nan) and equal(sprintf("%g", infinity - infinity), sprintf("%g", nan)))

-- Keys ----------------------------------------------------------------------

store_clear(s)
test_equal("clear", 0, store_size(s))
test_equal("no such key", 0, store_get(s, "x"))
test_equal("no such key, otherwise", "none", store_get(s, "x", "none"))
store_put(s, "x", 0)
test_equal("0 is a value", 0, store_get(s, "x", "none"))
test_equal("has", {1, 0}, {store_has(s, "x"), store_has(s, "y")})
test_equal("delete", {1, 0, 0}, {store_delete(s, "x"), store_delete(s, "x"), store_has(s, "x")})

store_put(s, 6 / 2, "three")
test_equal("3 and 3.0", "three", store_get(s, 3))
test_equal("3 and a text", "none", store_get(s, "3", "none"))
store_put(s, 0, "zero")
test_equal("0 and -0.0", "zero", store_get(s, -1 / infinity))
store_put(s, "", "empty")
test_equal("empty text and empty list", "empty", store_get(s, {}))
store_put(s, "user:bo", 1)
store_put(s, "user:ann", 2)
store_put(s, "userx", 3)
store_put(s, "use", 4)
store_put(s, "ünser", 5)
store_put(s, -1.5, 6)
store_put(s, {"user:", 7}, 7)
store_put(s, {800, 600}, 8)
test_equal("keys, in order", {-1.5, 0, 3, "", "use", "user:ann", "user:bo", "userx", "ünser", {800, 600}, {"user:", 7}},
	store_keys(s))
sequence keys = store_keys(s)
test_true("a list stays a list", not string(keys[10]) and string(keys[6]) and string(keys[11][1]))
test_equal("keys that start with", {"user:ann", "user:bo"}, store_keys(s, "user:"))
test_equal("keys that start with, none", {}, store_keys(s, "v"))
test_equal("keys that start with, to the end", {"ünser"}, store_keys(s, "ü"))
test_equal("size", 11, store_size(s))

-- Errors ----------------------------------------------------------------------

stops("a map as a key", "store_put: a key cannot have a map or a routine in it", message("store_put", {s, person, 1}))
stops("a map in a key", "store_get: a key cannot have a map or a routine in it", message("store_get", {s, {1, person}, 1}))
stops("no such folder", "store_open: cannot open no/such/file: ", message("store_open", {"no/such/file"}))
stops("not a store", "store_open: cannot open t_store.e: file is not a database", message("store_open", {"t_store.e"}))
stops("not open", "store_get: this store is not open", message("store_get", {-1, "x", 0}))
stops("commit without begin", "store_commit: " & FILE, message("store_commit", {s}))
store_close(s)
stops("closed", "store_put: this store is not open", message("store_put", {s, "x", 0}))
stops("closed twice", "store_close: this store is not open", message("store_close", {s}))

object db = sqlite_must(sqlite_open(FILE))
test_equal("other programs can read it", "three", sqlite_value(db, "select value from store where key = 3"))
sqlite_must(sqlite_exec(db, "pragma user_version = 2"))
stops("a newer version", "a newer version of Neuphoria", message("store_open", {FILE}))
sqlite_must(sqlite_exec(db, "pragma application_id = 5"))
sqlite_close(db)
stops("another database", "a database, but not a store", message("store_open", {FILE}))
remove_files()

-- Groups of changes -----------------------------------------------------------

s = store_open(FILE)
atom two = store_open(FILE)
store_put(s, "a", 1)
test_equal("two at once", 1, store_get(two, "a"))
store_begin(s)
test_equal("in a group", {1, 0}, {store_in_group(s), store_in_group(two)})
stops("begin twice", "store_begin: ", message("store_begin", {s}))
store_put(s, "a", 2)
test_equal("not to be seen yet", {2, 1}, {store_get(s, "a"), store_get(two, "a")})
store_rollback(s)
test_equal("undone", 1, store_get(s, "a"))
store_begin(s)
store_put(s, "a", 3)
store_put(s, "b", 4)
store_commit(s)
test_equal("kept", {3, 4}, {store_get(two, "a"), store_get(two, "b")})
store_begin(s)
store_put(s, "a", 5)
store_close(s)
test_equal("closed without commit", 3, store_get(two, "a"))
store_close(two)
remove_files()

-- The same as a map, whatever is done -----------------------------------------

function some_key()
	switch rand(6) do
		case 1 then return rand(8)
		case 2 then return rand(8) / 2
		case 3 then return repeat('a', rand(3)) & rand(3)
		case 4 then return sprintf("k%d", rand(8))
		case 5 then return {sprintf("k%d", rand(3)), rand(3)}
		case else return {{rand(2)}, rand(4) / 2}
	end switch
end function

set_rand(2026)
map model = {=>}
s = store_open(":memory:")
integer wrong = 0
for i = 1 to 4000 do
	object key = some_key()
	if rand(3) = 1 then
		if store_delete(s, key) != data_has(model, key) then
			wrong += 1
		end if
		model = remove(model, key)
	else
		object value = {i, some_key()}
		store_put(s, key, value)
		model[key] = value
	end if
	key = some_key()
	object expected = 0
	if data_has(model, key) then
		expected = model[key]
	end if
	if not equal(store_get(s, key), expected) then
		wrong += 1
	end if
end for
test_equal("as a map does", 0, wrong)
map found = {=>}
keys = store_keys(s)
for i = 1 to length(keys) do
	found[keys[i]] = store_get(s, keys[i])
end for
test_equal("the same in the end", model, found)
test_equal("the same size", length(keys), store_size(s))

function data_has(map m, object key)
	for k => v in m do
		if equal(k, key) then
			return 1
		end if
	end for
	return 0
end function

-- From EDS ----------------------------------------------------------------------

function last_key(sequence keys)
	return keys[$]
end function

store_clear(s)
test_equal("make an EDS database", DB_OK, db_create(EDB))
test_equal("and a table", {DB_OK, DB_OK}, {db_create_table("people"), db_create_table("other")})
integer ignored = db_select_table("people")
ignored = db_insert("Ann", {"Ann Smith\n", {31, 1.5}, {1, 2}, {}})
ignored = db_insert(7, "seven")
ignored = db_select_table("other")
test_equal("copy", 2, store_from_eds(s, EDB, "people"))
test_equal("the table is as it was", "other", db_current_table())
object ann = store_get(s, "Ann")
test_equal("a record", {"Ann Smith\n", {31, 1.5}, {1, 2}, {}}, ann)
test_equal("what is a string", {1, 0, 0, 0}, {string(ann[1]), string(ann[2]), string(ann[3]), string(ann[4])})
test_true("a key that is a string", string(last_key(store_keys(s))))
ignored = store_from_eds(s, EDB, "people", 0)
test_false("no strings", string(store_get(s, 7)))
stops("no such table", "has no table named none", message("store_from_eds", {s, EDB, "none", 1}))
db_close()
test_equal("copy from one that is not open", 2, store_from_eds(s, EDB, "people"))
test_equal("it is closed again", "", db_current())
stops("no such database", "cannot open none.edb", message("store_from_eds", {s, "none.edb", "people", 1}))
test_equal("no group is left open", 0, store_in_group(s))
store_close(s)

remove_files()
test_report()

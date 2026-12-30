-- Files that are damaged or cut off, and a disk that is full: an error or an error code, and
-- never a wrong value, a hang, or data that is lost without a word.
include std/unittest.e
include std/eds.e
include std/filesys.e
include std/get.e
include std/image.e
include std/io.e
include std/map.e as map
include std/net/common.e
include std/net/url.e as url
include std/serialize.e

constant FILE = "bad_input.tmp"

function message(integer r, sequence args)
	try
		object x = call_func(r, args)
		return {"no error", x}
	catch e
		return e["message"]
	end try
end function

procedure put_file(sequence bytes)
	integer ok = write_file(FILE, bytes, BINARY_MODE)
end procedure

-- deserialize ---------------------------------------------------------------

constant DAMAGED = "deserialize: the data is damaged, or its end is missing"

function read_all(sequence bytes)
	return deserialize(bytes)
end function
constant READ_ALL = routine_id("read_all")

function read_serialized()
	integer fn = open(FILE, "rb", 1)
	return deserialize(fn)
end function
constant READ_SERIALIZED = routine_id("read_serialized")

sequence data = {1, -7, 300, 70000, 1e10, 2.5, 1e300, "text", {}, {"a" => {1, 2}}, repeat(3, 300)}
sequence bytes = serialize(data)
test_equal("undamaged", {data, length(bytes) + 1}, deserialize(bytes))
integer wrong = 0
for i = 0 to length(bytes) - 1 do
	put_file(bytes[1 .. i])
	if not equal(message(READ_ALL, {bytes[1 .. i]}), DAMAGED)
			or not equal(message(READ_SERIALIZED, {}), DAMAGED)
			or not equal(load(FILE), {0}) then
		wrong += 1
	end if
end for
test_equal("each shorter part of it is an error", 0, wrong)
-- a sequence that says it has four billion elements
bytes = serialize(repeat(1000, 300))
bytes[2 .. 5] = #FF
test_equal("a length that is too large", DAMAGED, message(READ_ALL, {bytes}))
put_file(bytes)
test_equal("the same in a file", DAMAGED, message(READ_SERIALIZED, {}))
test_equal("and with load()", {0}, load(FILE))

function nested(integer depth)
	object x = 1
	for i = 1 to depth do
		x = {x}
	end for
	return x
end function

function write_it(object x)
	return serialize(x)
end function

test_equal("1024 deep", nested(1024), deserialize(serialize(nested(1024)))[1])
test_equal("1025 deep", "serialize: sequences are more than 1024 deep in each other",
	message(routine_id("write_it"), {nested(1025)}))
bytes = serialize(nested(1000))
bytes = repeat(bytes[1], 200000) & bytes -- the first two bytes are: a short sequence, 1
for i = 2 to 200000 by 2 do
	bytes[i] = 1
end for
test_equal("data that is too deep", "deserialize: sequences are more than 1024 deep in each other",
	message(READ_ALL, {bytes}))
test_equal("value(), 1024 deep", {GET_SUCCESS, nested(1024)}, value(repeat('{', 1024) & '1' & repeat('}', 1024)))
test_equal("value(), 100,000 deep", GET_FAIL, value(repeat('{', 100000))[1])
test_equal("value(), after that", {GET_SUCCESS, {{1}}}, value("{{1}}"))

-- maps in files -------------------------------------------------------------

map:map m = map:new()
map:put(m, "name", "Ann")
map:put(m, 7, {1, 2.5})
test_equal("save_map, raw", 2, save_map(m, FILE, SM_RAW))
bytes = read_file(FILE, BINARY_MODE)
wrong = 0
for i = 11 to length(bytes) - 1 do
	put_file(bytes[1 .. i])
	if not equal(load_map(FILE), -2) then
		wrong += 1
	end if
end for
test_equal("each shorter part of a raw map", 0, wrong)
put_file("a =\n= 5\n =\nb = 2\n")
m = load_map(FILE)
test_equal("a text map with no value", {"", 2}, {map:get(m, "a"), map:get(m, "b")})

-- pictures ------------------------------------------------------------------

sequence picture = {repeat({1, 2, 3}, 16), repeat(repeat(5, 20), 10)}
test_equal("save_bitmap", BMP_SUCCESS, save_bitmap(picture, FILE))
test_equal("read_bitmap", picture, read_bitmap(FILE))
bytes = read_file(FILE, BINARY_MODE)
wrong = 0
for i = 0 to length(bytes) - 1 do
	put_file(bytes[1 .. i])
	if sequence(read_bitmap(FILE)) then
		wrong += 1
	end if
end for
test_equal("each shorter part of a picture", 0, wrong)
-- the width is in the bytes from 19 on, the height in those from 23, and then come 2 for the
-- number of planes and 2 for the bits of each pixel
sequence bad = bytes
bad[19 .. 22] = #7F
put_file(bad)
test_equal("a width of two billion", BMP_UNEXPECTED_EOF, read_bitmap(FILE))
bad = bytes
bad[29] = 3
put_file(bad)
test_equal("3 bits for each pixel", BMP_UNSUPPORTED_FORMAT, read_bitmap(FILE))

-- addresses -----------------------------------------------------------------

test_equal("a port", 8080, url:parse("http://a.b:8080/")[url:URL_PORT])
test_equal("a port that is no number", 0, url:parse("http://a.b:x/")[url:URL_PORT])
test_equal("a port that is too large", 0, url:parse("http://a.b:65536/")[url:URL_PORT])
test_equal("no address", {"", 80}, parse_ip_address("", 80))

-- databases -----------------------------------------------------------------

constant BASE = "bad_input.edb"
integer ok = delete_file(BASE)
test_equal("db_create", DB_OK, db_create(BASE))
test_equal("db_create_table", DB_OK, db_create_table("t"))
for i = 1 to 50 do
	ok = db_insert(i, repeat('x', i))
end for
db_close()
bytes = read_file(BASE, BINARY_MODE)

function read_database()
	if db_open(BASE) != DB_OK then
		return "not opened"
	end if
	sequence tables = db_table_list()
	for i = 1 to length(tables) do
		if db_select_table(tables[i]) = DB_OK then
			for j = 1 to db_table_size() do
				object x = {db_record_key(j), db_record_data(j)}
			end for
		end if
	end for
	return "read"
end function
constant READ_DATABASE = routine_id("read_database")

object result = message(READ_DATABASE, {})
test_equal("an undamaged database", {"no error", "read"}, result)
db_close()
wrong = 0
integer reported = 0
atom began = time()
for i = 1 to 60 do
	bad = bytes[1 .. floor(length(bytes) * i / 61)]
	if i > 40 then
		bad = bytes
		bad[i * 29 .. i * 29 + 7] = #FF
	end if
	ok = write_file(BASE, bad, BINARY_MODE)
	result = message(READ_DATABASE, {})
	if match("is damaged", result) then
		reported += 1
	elsif not equal(result, {"no error", "read"}) and not equal(result, {"no error", "not opened"}) then
		wrong += 1
	end if
	result = db_get_errors()
	db_close()
end for
test_equal("damaged databases", 0, wrong)
test_true("most of those are reported", reported > 30)
test_true("and none takes long", time() - began < 30)

-- One error must not make the next database look empty.
ok = write_file(BASE, bytes, BINARY_MODE)
ok = db_open(BASE)
object ignored = db_record_key(1) -- no table is selected: an error
test_equal("a database after an error", {"t"}, db_table_list())
ignored = db_get_errors()
test_equal("db_insert without a table", DB_FATAL_FAIL, db_insert(1, 2))
ignored = db_get_errors()
test_equal("db_select_table without a name", DB_OPEN_FAIL, db_select_table(""))
ignored = db_get_errors()
test_equal("db_compress", DB_OK, db_compress())
test_equal("the table after that", DB_OK, db_select_table("t"))
test_equal("its size", 50, db_table_size())
test_equal("a record", repeat('x', 50), db_record_data(50))
db_close()
ok = delete_file(BASE)

-- a disk that is full -------------------------------------------------------
--
-- Linux has a file for that. On Windows, a part of a file that is locked does.

integer holder = -1, has_full = 0
sequence full = FILE
ifdef LINUX then
	full = "/dev/full"
	has_full = 1
elsifdef WINDOWS then
	has_full = 1
end ifdef

procedure fill()
	ifdef WINDOWS then
		if holder != -1 then
			close(holder)
		end if
		put_file(repeat('x', 100))
		holder = open(FILE, "ub")
		test_true("the lock", lock_file(holder, LOCK_EXCLUSIVE, {51, 100000000}))
	end ifdef
end procedure

function writes(sequence mode, integer how)
	integer fn = open(full, mode, 1) -- closed at the end, after an error too
	if how = 1 then
		puts(fn, repeat('y', 100000))
	elsif how = 2 then
		for i = 1 to 20000 do
			printf(fn, "%d\n", i)
		end for
	elsif how = 3 then
		print(fn, repeat(5, 100000))
	elsif how = 4 then
		puts(fn, repeat('y', 200)) -- still in memory
		flush(fn)
	elsif how = 5 then
		puts(fn, repeat('y', 200))
		close(fn)
		return "closed"
	elsif how = 6 then
		puts(fn, repeat('y', 200))
		integer x = seek(fn, 0)
	end if
	close(fn)
	return "all written"
end function

if has_full then
	sequence names = {"puts", "printf", "print", "flush", "close", "seek"}
	sequence modes = {"w", "wb"}
	for i = 1 to length(names) do
		for j = 1 to 2 do
			if not equal(names[i], "seek") or not equal(full, "/dev/full") then
				fill()
				result = message(routine_id("writes"), {modes[j], i})
				test_equal("a full disk: " & names[i] & ", " & modes[j], 1,
					match("could not write to the file: ", result))
			end if
		end for
	end for

	-- the error comes once: then the file can be closed
	fill()
	integer fn = open(full, "wb")
	integer errors = 0
	try
		puts(fn, repeat('y', 100000))
	catch e
		errors += 1
	end try
	try
		close(fn)
	catch e
		errors += 1
	end try
	test_equal("one error", 1, errors)

	fill()
	test_equal("write_file", -1, write_file(full, repeat('y', 200)))
	fill()
	test_equal("write_file, much", -1, write_file(full, repeat('y', 200000), BINARY_MODE))
	fill()
	test_equal("write_lines", -1, write_lines(full, repeat("a line", 100)))
	ifdef LINUX then
		test_equal("append_lines", -1, append_lines(full, repeat("a line", 100)))
	end ifdef
	fill()
	test_equal("dump", 0, dump(repeat(1000, 100), full))
	m = map:new()
	for i = 1 to 100 do
		map:put(m, i, i)
	end for
	fill()
	test_equal("save_map", -1, save_map(m, full))
	fill()
	test_equal("save_map, raw", -1, save_map(m, full, SM_RAW))
	fill()
	test_equal("save_bitmap", BMP_WRITE_FAILED, save_bitmap(picture, full))
	ifdef WINDOWS then
		close(holder)
	end ifdef
end if

-- reading and writing one file, which a failure to read must not disturb
put_file("abcdef")
integer both = open(FILE, "ub")
for i = 1 to 7 do
	ok = getc(both)
end for
ok = seek(both, 2)
puts(both, "XY")
ok = seek(both, 0)
test_equal("a file to read and write", "abXYef\n", gets(both)) -- gets() adds the line end
close(both)

ok = delete_file(FILE)
test_report()

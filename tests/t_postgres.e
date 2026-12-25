-- std/postgres.e. Most of this needs a server: the environment variable NEU_POSTGRES has the
-- address of a database where the tests may do what they like, such as
-- postgres://postgres@localhost/postgres. Without it only the rest is tested.
include std/postgres.e
include std/async.e
include std/data.e
include std/json.e
include std/math.e
include std/unittest.e

-- the message of the error that calling this routine makes
function message(sequence name, sequence args)
	try
		object ignored = call_func(routine_id(name), args)
	catch e
		return e["message"]
	end try
	return "no error"
end function

procedure stops(sequence name, sequence mention, sequence got)
	test_true($"{name}: says {mention}, not {got}", match(mention, got) != 0)
end procedure

-- x is an error value with this code, and its message mentions this
procedure bad(sequence name, object x, sequence code, sequence mention = "")
	test_true(name & ": is an error", pg_is_error(x))
	if pg_is_error(x) then
		test_equal(name & ": code", code, x[2])
		if length(mention) then
			stops(name, mention, x[3])
		end if
	end if
end procedure

------------------------------------------------------------------ without a server

test_false("no error: a number", pg_is_error(5))
test_false("no error: a row", pg_is_error({1, 2, 3}))
test_true("an error", pg_is_error({SQL_ERROR, "42601", "x"}))
test_equal("must", {1}, pg_must({1}))
stops("must with an error", "PostgreSQL: oh [code 42601]", message("pg_must", {{SQL_ERROR, "42601", "oh"}}))
stops("not a database", "pg_exec: the first argument is not a database", message("pg_exec", {"x", "", {}}))
stops("a made-up number", "pg_exec: this database is not open", message("pg_exec", {5, "", {}}))
stops("an error value", "pg_query: this is an error, not a database: oh",
	message("pg_query", {{SQL_ERROR, "42601", "oh"}, "", {}, 0}))

object address = getenv("NEU_POSTGRES")
if pg_available() then
	test_true("a version", length(pg_library_version()) > 2)
	bad("nobody there", pg_open("postgres://localhost:1/x", 20), PG_CANNOT_CONNECT)
	bad("a bad address", pg_open("postgres://localhost:x/y"), PG_CANNOT_CONNECT, "port")
	bad("a bad option", pg_open("host=localhost nonsense=1"), PG_CANNOT_CONNECT, "nonsense")
	stops("a timeout", "negative", message("pg_open", {"", -1}))
else
	bad("no library", pg_open("postgres://localhost/x"), PG_NO_LIBRARY, "libpq")
	test_equal("no version", "", pg_library_version())
	test_true("NEU_POSTGRES needs libpq", atom(address))
end if

if atom(address) then
	test_report()
	abort(0)
end if

------------------------------------------------------------------ exec and query

atom db = pg_must(pg_open(address))
test_true("open", db > 0)
test_true("server version", length(pg_version(db)) > 2)

-- tables that are gone at the end
test_equal("create", 0, pg_exec(db, """
	create temporary table friend (id int generated always as identity primary key,
		name text not null, age int check (age > 0), nick text unique);
	create temporary table pet (name text, owner int references friend)
"""))
test_equal("a notice is no error", 0, pg_exec(db, "create temporary table if not exists friend (id int)"))
test_equal("insert", 1, pg_exec(db, "insert into friend (name, age) values (?, ?)", {"Ann", 31}))
test_equal("insert two", 2, pg_exec(db, "insert into friend (name, age) values ('Bo', 27), ('Cy', 45)"))
test_equal("query", {{"Ann", 31}, {"Cy", 45}},
	pg_query(db, "select name, age from friend where age > ? order by name", {30}))
test_equal("no rows", {}, pg_query(db, "select * from friend where age > 100"))
test_equal("maps", {{"name" => "Bo", "twice" => 54}},
	pg_query(db, "select name, age * 2 as twice from friend where id = 2", {}, SQL_MAPS))
test_equal("value", 3, pg_value(db, "select count(*) from friend"))
test_equal("value of no row", SQL_NULL, pg_value(db, "select age from friend where id = 99"))
test_equal("another value of no row", -1, pg_value(db, "select age from friend where id = ?", {99}, -1))
test_equal("returning", 4, pg_value(db, "insert into friend (name) values (?) returning id", {"Di"}))
test_equal("update", 4, pg_exec(db, "update friend set name = name"))
test_equal("select changes nothing", 0, pg_exec(db, "select * from friend"))
test_equal("several statements", 2,
	pg_exec(db, "insert into friend (name) values ('Ed'); select 1; delete from friend where name = 'Ed';"))
test_equal("nothing", 0, pg_exec(db, ""))
test_equal("nothing to ask", {}, pg_query(db, " -- nothing"))
test_equal("no columns", {{}, {}}, pg_query(db, "select from friend limit 2"))

------------------------------------------------------------------ values

function same(object x, sequence kind)
	return pg_value(db, $"select ?::{kind}", {x})
end function

for x in {0, 1, -1, 32767, -2147483648, 2147483648, 999999999999999, 1000000000000000, 4611686018427387903, -4611686018427387904} do
	test_equal($"bigint {x}", x, same(x, "bigint"))
end for
for x in {0.1, -2.5, 1/3, 1e-300, 1.7976931348623157e308, 5e-324, 1e15, 123456789.123456789, 5.0} do
	-- not test_equal(), which allows a small difference
	test_true(sprintf("float8 %.17g", x), equal(x, same(x, "float8")))
	test_true(sprintf("prepared float8 %.17g", x), equal({{x}}, pg_all(pg_prepare(db, "select ?::float8"), {x})))
end for
test_equal("integers have a type", 1, integer(same(5.0, "int")))
atom infinity = 1e308 * 10
test_equal("infinity", {infinity, -infinity}, {same(infinity, "float8"), same(-infinity, "float8")})
atom nan = same(infinity - infinity, "float8")
test_true("NaN", nan != nan)
test_equal("numeric", 1234.56, pg_value(db, "select 1234.56"))
test_equal("beyond an integer", 9223372036854775807.0, pg_value(db, "select 9223372036854775807"))
test_equal("every digit", "123456789012345678901234567890.12345", pg_value(db, "select 123456789012345678901234567890.12345::text"))
test_equal("true and false", {{1, 0}}, pg_query(db, "select true, false"))
test_equal("bool from a number", {{1, 0}}, pg_query(db, "select ?::bool, ?::bool", {1, 0}))
for x in {"", "a", "Zoë 中文 😀", `it's "quoted" \ back`, "line\nline\ttab", "NULL", "$1 ? :x"} do
	test_equal("text " & x, x, same(x, "text"))
end for
test_equal("a list of characters is a text", "aaa", same(repeat('a', 3), "text"))
test_equal("null", SQL_NULL, same(SQL_NULL, "int"))
test_equal("null text", SQL_NULL, same(SQL_NULL, "text"))
sequence all_bytes = {}
for i = 0 to 255 do
	all_bytes &= i
end for
test_equal("bytes", pg_blob(all_bytes), same(pg_blob(all_bytes), "bytea"))
test_equal("no bytes", pg_blob({}), same(pg_blob({}), "bytea"))
pg_must(pg_exec(db, "set bytea_output = escape"))
test_equal("bytes in the older form", pg_blob(all_bytes), same(pg_blob(all_bytes), "bytea"))
pg_must(pg_exec(db, "reset bytea_output"))
test_equal("list of numbers", {1, -2, SQL_NULL}, same(pg_list({1, -2, SQL_NULL}), "int[]"))
test_equal("list of decimals", {1, 2.5}, same(pg_list({1, 2.5}), "float8[]"))
sequence texts = {"", "a,b", `x"y\z`, "NULL", "{}", " é ", SQL_NULL}
test_equal("list of texts", texts, same(pg_list(texts), "text[]"))
test_equal("empty list", {}, same(pg_list({}), "text[]"))
test_equal("list of bools", {1, 0}, pg_value(db, "select '{t,f}'::bool[]"))
test_equal("list of lists", {{1, 2}, {3, 4}}, pg_value(db, "select '{{1,2},{3,4}}'::int[]"))
test_equal("list with bounds", {7, 8}, pg_value(db, "select '[0:1]={7,8}'::int[]"))
test_equal("list of bytes", {pg_blob({1, 92}), pg_blob({})}, pg_value(db, `select array['\x015c'::bytea, '']`))
test_equal("any", {{"Ann"}, {"Cy"}},
	pg_query(db, "select name from friend where name = any(?) order by name", {pg_list({"Ann", "Cy", "Zed"})}))
test_equal("date", "2026-12-25", same("2026-12-25", "date"))
test_equal("jsonb", {"a" => {1, 2}}, json_to_data(json_parse(same(`{"a": [1, 2]}`, "jsonb"))))

------------------------------------------------------------------ parameters

test_equal("names", {{7, "x", 7}}, pg_query(db, "select :a::int, :b, :a", {"a" => 7, "b" => "x", "unused" => 1}))
test_equal("numbers", {{2, 1, 2}}, pg_query(db, "select $2::int, $1::int, $2", {1, 2}))
test_equal("not parameters", {{"?", "it's ? :a", "?", 5, "$1"}}, pg_query(db, """
	select '?', 'it''s ? :a', $$?$$, ?::int /* ? /* ? */ ? */, $x_1$$1$x_1$ -- ? $1
	""", {5}))
test_equal("escapes", {{`a'?`, 1}}, pg_query(db, `select E'a\'?', ?::int`, {1}))
test_equal("no escapes", {{`a\`, 1}}, pg_query(db, `select 'a\', ?::int`, {1}))
test_equal("a name with ?", {{"?" => 1}}, pg_query(db, `select ?::int as "?"`, {1}, SQL_MAPS))
test_equal("??", {{1, 0}}, pg_query(db, `select '{"a": 1}'::jsonb ?? 'a', '{"a": 1}'::jsonb ?? ?`, {"b"}))
test_equal("a slice", {2, 3}, pg_value(db, "select ('{1,2,3}'::int[])[2:3]", {=>}))
bad("too few", pg_query(db, "select ?, ?", {1}), PG_BAD_PARAMETER, "has 2 parameters, but 1 value was given")
bad("too many", pg_query(db, "select 1", {1, 2}), PG_BAD_PARAMETER, "has 0 parameters, but 2 values were given")
bad("both kinds", pg_query(db, "select ?, $1", {1}), PG_SYNTAX_ERROR, "both ? and $1")
bad("a name that is not there", pg_query(db, "select :a", {"b" => 1}), PG_BAD_PARAMETER, ":a is not in the map")
bad("an atom", pg_query(db, "select 1", 5), PG_BAD_PARAMETER, "not a sequence or a map")
bad("a map in it", pg_query(db, "select ?", {{"a" => 1}}), PG_BAD_PARAMETER, "is a map")
bad("a list in it", pg_query(db, "select ?", {{"a", "b"}}), PG_BAD_PARAMETER, "use pg_list()")
bad("an error in it", pg_query(db, "select ?", {{SQL_ERROR, "1", "x"}}), PG_BAD_PARAMETER, "is an error value")
bad("a bad blob", pg_query(db, "select ?", {pg_blob({256})}), PG_BAD_PARAMETER, "not a byte")
bad("a bad list", pg_query(db, "select ?", {pg_list({{"a"}})}), PG_BAD_PARAMETER, "is a list")
bad("character 0", pg_query(db, "select ?", {"a\0b"}), PG_BAD_PARAMETER, "character 0")
bad("character 0 in the SQL", pg_query(db, "select 1\0"), PG_SYNTAX_ERROR, "character 0")

------------------------------------------------------------------ errors

bad("syntax", pg_query(db, "selct 1"), PG_SYNTAX_ERROR, `near "selct"`)
bad("two statements", pg_query(db, "select 1; select 2"), PG_SYNTAX_ERROR, "multiple commands")
bad("no table", pg_exec(db, "delete from nowhere"), PG_NO_TABLE, "nowhere")
bad("no column", pg_query(db, "select nothing from friend"), PG_NO_COLUMN, "nothing")
bad("not null", pg_exec(db, "insert into friend (name) values (?)", {SQL_NULL}), PG_NOT_NULL, "name")
bad("check", pg_exec(db, "insert into friend (name, age) values ('x', 0)"), PG_CHECK, "age")
bad("foreign key", pg_exec(db, "insert into pet values ('Rex', 99)"), PG_FOREIGN_KEY, "(owner)=(99)")
pg_must(pg_exec(db, "update friend set nick = 'q' where id = 1"))
bad("unique", pg_exec(db, "update friend set nick = 'q' where id = 2"), PG_UNIQUE, "(nick)=(q)")
bad("a wrong value", pg_query(db, "select ?::int", {"x"}), PG_BAD_VALUE, `"x"`)
bad("copy out", pg_exec(db, "copy friend to stdout"), "0A000", "copy")
bad("copy out, as a query", pg_query(db, "copy friend to stdout"), "0A000", "copy")
bad("copy in", pg_exec(db, "copy friend from stdin"), "0A000", "copy")
bad("an error after rows", pg_query(db, "select 1 / (3 - g) from generate_series(1, 5) g"), "22012", "division by zero")
bad("no database", pg_open(address & "_not_there_"), PG_NO_DATABASE, "_not_there_")
object wrong = pg_open(address & "?password=wrong")
if pg_is_error(wrong) then
	bad("a wrong password", wrong, PG_WRONG_PASSWORD, "password")
else -- this server does not ask for one
	pg_close(wrong)
end if
test_equal("it still works", 1, pg_value(db, "select 1"))

------------------------------------------------------------------ transactions

test_equal("begin", 0, pg_begin(db))
test_equal("in it", 1, pg_in_transaction(db))
bad("begin again", pg_begin(db), "25001")
test_equal("delete", 4, pg_exec(db, "delete from friend"))
test_equal("rollback", 0, pg_rollback(db))
test_equal("not in it", 0, pg_in_transaction(db))
test_equal("undone", 4, pg_value(db, "select count(*) from friend"))
bad("commit nothing", pg_commit(db), "25P01")
pg_must(pg_begin(db))
test_equal("delete one", 1, pg_exec(db, "delete from friend where id = 4"))
test_equal("commit", 0, pg_commit(db))
test_equal("kept", 3, pg_value(db, "select count(*) from friend"))
pg_must(pg_begin(db))
pg_must(pg_exec(db, "delete from friend"))
bad("a mistake in it", pg_exec(db, "selct"), PG_SYNTAX_ERROR)
bad("another", pg_value(db, "select 1"), PG_FAILED_TRANSACTION)
test_equal("still in it", 1, pg_in_transaction(db))
bad("commit after a mistake", pg_commit(db), PG_FAILED_TRANSACTION, "nothing was kept")
test_equal("over", 0, pg_in_transaction(db))
test_equal("nothing was deleted", 3, pg_value(db, "select count(*) from friend"))

------------------------------------------------------------------ prepared statements

atom q = pg_must(pg_prepare(db, "select g, 'row ' || g as t from generate_series(1, ?) g"))
test_equal("columns", {"g", "t"}, pg_columns(q))
test_equal("all", {{1, "row 1"}, {2, "row 2"}}, pg_all(q, {2}))
test_equal("all as maps", {{"g" => 1, "t" => "row 1"}}, pg_all(q, {1}, SQL_MAPS))
bad("next without values", pg_next(q), PG_BAD_PARAMETER, "pg_bind()")
bad("bind too many", pg_bind(q, {1, 2}), PG_BAD_PARAMETER)
test_equal("bind", 0, pg_bind(q, {3}))
test_equal("next", {1, "row 1"}, pg_next(q))
test_equal("another statement in between", 5, pg_value(db, "select 5"))
test_equal("next as a map", {"g" => 2, "t" => "row 2"}, pg_next(q, SQL_MAPS))
test_equal("the last", {3, "row 3"}, pg_next(q))
test_equal("the end", {0, 0}, {pg_next(q), pg_next(q)})
pg_must(pg_bind(q, {100000}))
test_equal("start a long one", {1, "row 1"}, pg_next(q))
test_equal("not in a transaction while reading", 0, pg_in_transaction(db))
pg_must(pg_bind(q, {1}))
test_equal("start again", {{1, "row 1"}, 0}, {pg_next(q), pg_next(q)})
integer sum = 0
pg_must(pg_bind(q, {5000}))
while 1 do
	object row = pg_must(pg_next(q))
	if atom(row) then
		exit
	end if
	sum += row[1]
end while
test_equal("one at a time", 12502500, sum)
atom other = pg_must(pg_prepare(db, "select name from friend where id > :id order by id"))
pg_must(pg_bind(other, {"id" => 1}))
pg_must(pg_bind(q, {2}))
test_equal("two at the same time", {{1, "row 1"}, {"Bo"}, {2, "row 2"}, {"Cy"}, 0, 0},
	{pg_next(q), pg_next(other), pg_next(q), pg_next(other), pg_next(q), pg_next(other)})
bad("a sequence for names", pg_all(other, {1}), PG_BAD_PARAMETER, "must be in a map")
bad("a map for ?", pg_all(q, {"a" => 1}), PG_BAD_PARAMETER, "prepared for a sequence")
atom failing = pg_must(pg_prepare(db, "select 1 / (3 - g) from generate_series(1, 5) g"))
test_equal("before an error", {{0}, {1}}, {pg_next(failing), pg_next(failing)})
bad("an error while reading", pg_next(failing), "22012")
test_equal("after it", 0, pg_next(failing))
atom add = pg_must(pg_prepare(db, "insert into friend (name, age) values (?, ?)"))
test_equal("run", {1, 1}, {pg_run(add, {"Flo", 5}), pg_run(add, {"Gus", 6})})
test_equal("columns of an insert", {}, pg_columns(add))
bad("run with an error", pg_run(add, {"Hal", 0}), PG_CHECK)
bad("prepare with an error", pg_prepare(db, "selct"), PG_SYNTAX_ERROR)
stops("a statement as a database", "pg_exec: this is a statement, not a database", message("pg_exec", {add, "", {}}))
stops("a database as a statement", "pg_run: this is a database, not a statement", message("pg_run", {db, {}}))
pg_finalize(add)
stops("finalized", "pg_run: this statement is not open", message("pg_run", {add, {}}))

------------------------------------------------------------------ tasks

integer ticks = 0, ticking = 1
procedure tick()
	while ticking do
		ticks += 1
		wait_for(after(0.02))
	end while
end procedure
atom clock = async(routine_id("tick"))

function slow(atom connection, integer n, atom seconds)
	return pg_value(connection, "select ?::int from pg_sleep(?)", {n, seconds})
end function

atom second = pg_must(pg_open(address))
atom began = time()
sequence jobs = {async(routine_id("slow"), {db, 1, 0.5}), async(routine_id("slow"), {second, 2, 0.5})}
test_equal("two connections", {1, 2}, wait_all(jobs))
atom took = time() - began
test_true($"at the same time: {took %.2f} s", took < 0.95)
test_true($"others run meanwhile: {ticks}", ticks > 5)
jobs = {}
for i = 1 to 20 do
	jobs &= async(routine_id("slow"), {db, i, 0.005})
end for
test_equal("20 jobs with one connection", 210, math:sum(wait_all(jobs)))

atom long = async(routine_id("slow"), {db, 1, 30}), waits = async(routine_id("slow"), {db, 2, 0}),
	next = async(routine_id("slow"), {db, 3, 0})
wait_for(after(0.2))
began = time()
try
	pg_close(db)
	test_fail("close while it works")
catch e
	stops("close while it works", "another task is using", e["message"])
end try
cancel(waits)
cancel(long)
test_equal("the next has its turn", 3, wait_for(next))
test_true("a cancelled statement stops", time() - began < 5)
test_equal("the connection is good", 4, pg_value(db, "select 4"))

test_equal("timeout", 0, pg_timeout(db, 0.1))
bad("too slow", slow(db, 1, 10), PG_CANCELLED)
test_equal("no timeout", 0, pg_timeout(db, 0))
stops("a negative timeout", "negative", message("pg_timeout", {db, -1}))

ticking = 0
wait_for(clock)

-- without other tasks
test_equal("alone", 9, slow(db, 9, 0.1))

------------------------------------------------------------------ much, and the end

sequence big = repeat('x', 3000000)
big[$] = 'é'
test_equal("a big text", big, same(big, "text"))
sequence rows = pg_query(db, "select g, g / 4.0::float8, 'text ' || g from generate_series(1, 5000) g")
test_equal("many rows", {5000, {5000, 1250, "text 5000"}}, {length(rows), rows[$]})

integer pid = pg_value(second, "select pg_backend_pid()")
test_equal("end the other connection", 1, pg_value(db, "select pg_terminate_backend(?)", {pid}))
wait_for(after(0.3))
object lost = pg_query(second, "select 1")
test_true("it is lost", pg_is_error(lost) and find(lost[2], {"57P01", PG_DISCONNECTED}))
bad("and stays so", pg_query(second, "select 1"), PG_DISCONNECTED)
pg_close(second)

pg_close(db)
stops("closed", "pg_exec: this database is not open", message("pg_exec", {db, "", {}}))
stops("its statement", "pg_next: this statement is not open", message("pg_next", {q, 0}))
test_report()

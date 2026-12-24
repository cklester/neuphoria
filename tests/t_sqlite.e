-- std/sqlite.e, and the runtime behind it (source/be_sqlite.c)
include std/sqlite.e
include std/async.e
include std/filesys.e
include std/io.e
include std/json.e
include std/math.e
include std/search.e
include std/sequence.e
include std/task.e
include std/unittest.e

-- x is an error value with this code, and its message mentions this
procedure bad(sequence name, object x, integer code, sequence mention = "")
	test_true(name & ": is an error", sqlite_is_error(x))
	if sqlite_is_error(x) then
		test_equal(name & ": code", code, x[2])
		if length(mention) then
			test_true(name & ": says " & mention & ", not " & x[3], match(mention, x[3]) != 0)
		end if
	end if
end procedure

constant FILE = "t_sqlite.tmp.db"

procedure remove_files()
	sequence names = {FILE, FILE & "-journal", FILE & "-wal", FILE & "-shm"}
	for i = 1 to length(names) do
		if file_exists(names[i]) then
			delete_file(names[i])
		end if
	end for
end procedure

remove_files()
test_equal("version", "3.", head(sqlite_version(), 2))

object db = sqlite_open(":memory:")
test_true("open in memory", atom(db) and db > 0)

------------------------------------------------------------------ exec and query

test_equal("create", 0, sqlite_exec(db, "create table friend (id integer primary key, name text, age int)"))
test_equal("nothing inserted yet", 0, sqlite_last_id(db))
test_equal("insert", 1, sqlite_exec(db, "insert into friend (name, age) values (?, ?)", {"Ann", 31}))
test_equal("last id", 1, sqlite_last_id(db))
test_equal("insert two", 2, sqlite_exec(db, "insert into friend (name, age) values ('Bo', 27), ('Cy', 45)"))
test_equal("last id of two", 3, sqlite_last_id(db))
test_equal("changes", 2, sqlite_changes(db))

test_equal("query", {{"Ann", 31}, {"Cy", 45}},
	sqlite_query(db, "select name, age from friend where age > ? order by name", {30}))
test_equal("no rows", {}, sqlite_query(db, "select * from friend where age > 100"))
test_equal("rows as maps", {{"name" => "Bo", "twice" => 54}},
	sqlite_query(db, "select name, age * 2 as twice from friend where id = 2", {}, SQL_MAPS))
test_equal("maps, the same name twice", {{"a" => 2}}, sqlite_query(db, "select 1 as a, 2 as a", {}, SQL_MAPS))
sequence rows = sqlite_query(db, "select id, name from friend order by id", {}, SQL_MAPS)
test_equal("several maps", {"Ann", "Bo", "Cy"}, {rows[1]["name"], rows[2]["name"], rows[3]["name"]})
rows[1]["name"] = "changed"
test_equal("maps are values of their own", "Bo", rows[2]["name"])

test_equal("value", 3, sqlite_value(db, "select count(*) from friend"))
test_equal("value of no rows", SQL_NULL, sqlite_value(db, "select age from friend where id = 9"))
test_equal("value, default", -1, sqlite_value(db, "select age from friend where id = ?", {9}, -1))
bad("value, error", sqlite_value(db, "select agee from friend"), SQLITE_ERROR, "agee")

test_equal("update", 2, sqlite_exec(db, "update friend set age = age + 1 where age > 30"))
test_equal("update of nothing", 0, sqlite_exec(db, "update friend set age = 1 where id = 9"))
test_equal("create counts as none", 0, sqlite_exec(db, "create table other (x)"))
test_equal("several statements", 3,
	sqlite_exec(db, "insert into other values (1); insert into other values (2), (3); -- the end\n"))
test_equal("delete all", 3, sqlite_exec(db, "delete from other"))
test_equal("query that inserts", {{4}}, sqlite_query(db, "insert into other values (4) returning x"))
test_equal("changes of a query", 1, sqlite_changes(db))
test_equal("exec ignores rows", 0, sqlite_exec(db, "select * from friend"))
test_equal("exec of nothing", 0, sqlite_exec(db, "  -- just a comment"))

------------------------------------------------------------------ parameters

test_equal("named", {{1, "x", 1}}, sqlite_query(db, "select :a, @b, $a", {"a" => 1, "b" => "x"}))
test_equal("named, with the colon", {{1}}, sqlite_query(db, "select :a", {":a" => 1}))
test_equal("a map may have more", {{1}}, sqlite_query(db, "select :a", {"a" => 1, "z" => 2}))
test_equal("named, in a sequence", {{1, 2, 1}}, sqlite_query(db, "select :a, :b, :a", {1, 2}))
test_equal("numbered", {{"b", "a"}}, sqlite_query(db, "select ?2, ?1", {"a", "b"}))
test_equal("a quote does no harm", "x'); drop table friend; --",
	sqlite_value(db, "select ?", {"x'); drop table friend; --"}))

bad("too few", sqlite_query(db, "select ?, ?", {1}), SQLITE_RANGE, "2 parameters, but 1 value was given")
bad("too many", sqlite_exec(db, "delete from friend where name = ?", "Ann"), SQLITE_RANGE,
	"1 parameter, but 3 values were given")
bad("none given", sqlite_exec(db, "delete from friend where name = ?"), SQLITE_RANGE, "0 values were given")
bad("not in the map", sqlite_query(db, "select :a, :b", {"a" => 1}), SQLITE_MISMATCH, "parameter 2 (:b)")
bad("no name", sqlite_query(db, "select ?", {"a" => 1}), SQLITE_MISMATCH, "without a name")
bad("a number", sqlite_query(db, "select ?", 5), SQLITE_MISMATCH, "a number")
bad("map as a value", sqlite_query(db, "select ?", {{"a" => 1}}), SQLITE_MISMATCH, "json_text")
bad("nested sequence", sqlite_query(db, "select ?", {{"ab", "cd"}}), SQLITE_MISMATCH, "not a character")
bad("beyond the last character", sqlite_query(db, "select ?", {{#110000}}), SQLITE_MISMATCH, "not a character")
bad("error as a value", sqlite_query(db, "select ?", {{SQL_ERROR, 1, "x"}}), SQLITE_MISMATCH, "error value")
bad("unknown tag", sqlite_query(db, "select ?", {{-99}}), SQLITE_MISMATCH, "negative")
bad("blob with no bytes", sqlite_query(db, "select ?", {{SQL_BLOB, {300}}}), SQLITE_MISMATCH, "blob")

------------------------------------------------------------------ values

sqlite_must(sqlite_exec(db, "create table v (x)"))

-- x comes back as it was, and SQLite has it as this type
procedure keeps(sequence name, object x, sequence kind)
	sqlite_must(sqlite_exec(db, "delete from v"))
	sqlite_must(sqlite_exec(db, "insert into v values (?)", {x}))
	test_equal(name, {{x, kind}}, sqlite_query(db, "select x, typeof(x) from v"))
end procedure

keeps("zero", 0, "integer")
keeps("negative", -42, "integer")
keeps("more than 32 bits", 5_000_000_000, "integer")
keeps("more than 53 bits", 9_007_199_254_740_993, "integer")
keeps("largest integer", 4611686018427387903, "integer")
keeps("smallest integer", -4611686018427387904, "integer")
keeps("fraction", 0.1, "real")
keeps("small", 5e-324, "real")
keeps("large", 1.7976931348623157e308, "real")
keeps("large whole number", 1e300, "real")
keeps("infinity", PINF, "real")
keeps("minus infinity", MINF, "real")
keeps("whole after arithmetic", 7.5 * 2, "integer")
keeps("NULL", SQL_NULL, "null")
keeps("text", "abc", "text")
keeps("empty text", "", "text")
keeps("other languages", "naïve привет 日本語 € 😀", "text")
keeps("the last character", {#10FFFF, #80, #7FF, #800, #FFFF}, "text")
keeps("text with a zero", {'a', 0, 'b'}, "text")
keeps("digits stay text", "123", "text")
keeps("long text", repeat('x', 1_000_000), "text")
keeps("blob", sqlite_blob({0, 255, 128}), "blob")
keeps("empty blob", sqlite_blob({}), "blob")

test_equal("NULL is JSON's null", JSON_NULL, SQL_NULL)
test_equal("rows to JSON", `[{"a":1,"b":null}]`,
	json_text(json_from_data(sqlite_query(db, "select 1 as a, null as b", {}, SQL_MAPS))))
test_equal("euro sign has one character", 1, sqlite_value(db, "select length(?)", {"€"}))
test_equal("UTF-8 in the file", {SQL_BLOB, {#C3, #A9, #F0, #9F, #98, #80}}, sqlite_value(db, "select cast(? as blob)", {"é😀"}))
test_equal("text that is not valid", {'a', #FF, #E9}, sqlite_value(db, "select cast(x'61FFC3A9' as text)"))
test_equal("real column", {{5, "real"}}, sqlite_query(db, "select cast(5 as real), typeof(cast(5 as real))"))
test_equal("bytes as numbers with a fraction part of 0", "AB", sqlite_value(db, "select ?", {{130 / 2, 132 / 2}}))
bad("NaN", sqlite_exec(db, "insert into v values (?)", {PINF - PINF}), SQLITE_MISMATCH, "NaN")
bad("not UTF-8", sqlite_exec(db, "insert into v values (?)", {{'a', -1}}), SQLITE_MISMATCH, "element that is not a character")
bad("half a pair", sqlite_exec(db, "insert into v values (?)", {{#D83D}}), SQLITE_MISMATCH, "not a character")

-- integers of 64 bits
test_equal("beyond an integer", 9223372036854775807.0, sqlite_value(db, "select 9223372036854775807"))
test_equal("below an integer", -9223372036854775808.0, sqlite_value(db, "select -9223372036854775807 - 1"))
sqlite_must(sqlite_exec(db, "delete from v"))
sqlite_must(sqlite_exec(db, "insert into v values (cast(? as integer))", {"9223372036854775807"}))
test_equal("every digit", {{"9223372036854775807", "integer"}},
	sqlite_query(db, "select cast(x as text), typeof(x) from v"))

------------------------------------------------------------------ prepared statements

object add = sqlite_prepare(db, "insert into other values (?)")
test_true("prepare", atom(add) and add != db)
sqlite_must(sqlite_exec(db, "delete from other"))
for i = 1 to 5 do
	test_equal(sprintf("run %d", i), 1, sqlite_run(add, {i * i}))
end for
test_equal("no columns", {}, sqlite_columns(add))
bad("run, too few", sqlite_run(add), SQLITE_RANGE)
sqlite_finalize(add)

object q = sqlite_prepare(db, "select x, x + 1 as more from other where x > :low order by x")
test_equal("columns", {"x", "more"}, sqlite_columns(q))
test_equal("all", {{16, 17}, {25, 26}}, sqlite_all(q, {9}))
test_equal("all again", {{25, 26}}, sqlite_all(q, {"low" => 16}))
test_equal("all, maps", {{"x" => 25, "more" => 26}}, sqlite_all(q, {16}, SQL_MAPS))
test_equal("next after all", 0, sqlite_next(q))
test_equal("bind", 0, sqlite_bind(q, {9}))
test_equal("next 1", {16, 17}, sqlite_next(q))
test_equal("next 2, a map", {"x" => 25, "more" => 26}, sqlite_next(q, SQL_MAPS))
test_equal("next, at the end", 0, sqlite_next(q))
test_equal("next, still at the end", 0, sqlite_next(q))
test_equal("bind again", 0, sqlite_bind(q, {16}))
test_equal("next after bind", {25, 26}, sqlite_next(q))

-- a table can change while a statement for it is prepared
object star = sqlite_prepare(db, "select * from other where x = 1")
test_equal("before", {{"x" => 1}}, sqlite_all(star, {}, SQL_MAPS))
sqlite_must(sqlite_exec(db, "alter table other add column y default 'new'"))
test_equal("after", {{"x" => 1, "y" => "new"}}, sqlite_all(star, {}, SQL_MAPS))

bad("prepare, bad SQL", sqlite_prepare(db, "select * from missing"), SQLITE_ERROR, "no such table: missing")
bad("prepare two", sqlite_prepare(db, "select 1; select 2"), SQLITE_MISUSE, "more than one")
bad("prepare none", sqlite_prepare(db, " ; -- nothing"), SQLITE_MISUSE, "no statement")
test_equal("one with a comment after it", {{1}}, sqlite_query(db, "/* one */ select 1; -- that is all"))
bad("exec two with parameters", sqlite_exec(db, "select ?; select ?", {1, 2}), SQLITE_MISUSE, "more than one")

------------------------------------------------------------------ errors

bad("syntax", sqlite_exec(db, "selct 1"), SQLITE_ERROR, `near "selct": syntax error (line 1, column 1)`)
bad("syntax, later", sqlite_exec(db, "select 1;\nselect 2;\n  selct 3"), SQLITE_ERROR, "(line 3, column 3)")
bad("double quotes are for names", sqlite_query(db, `select "text"`), SQLITE_ERROR, "no such column")
bad("SQL with a zero", sqlite_exec(db, "select 1" & 0 & "x"), SQLITE_MISMATCH, "zero byte")
bad("SQL that is not text", sqlite_exec(db, {"select 1"}), SQLITE_MISMATCH, "element 1 of the SQL")
bad("SQL with half a pair", sqlite_exec(db, "select '" & #D800 & "'"), SQLITE_MISMATCH, "element 9 of the SQL is not a character")
bad("columns are characters", sqlite_exec(db, "select '€' selct 1"), SQLITE_ERROR, "(line 1, column 18)")
test_equal("UTF-8 in names", {{"é" => 1}}, sqlite_query(db, `select 1 as "é"`, {}, SQL_MAPS))
test_equal("UTF-8 in a parameter's name", {{1}}, sqlite_query(db, "select :é", {"é" => 1}))
test_equal("not an error", 0, sqlite_is_error({{1, 2, 3}}))
test_equal("not an error either", 0, sqlite_is_error(SQL_NULL))
test_equal("must", {{1}}, sqlite_must(sqlite_query(db, "select 1")))

sqlite_must(sqlite_exec(db, """
	create table parent (id integer primary key, code text unique not null, n int check (n > 0));
	create table child (parent int references parent(id));
	insert into parent values (1, 'a', 1);
"""))
bad("primary key", sqlite_exec(db, "insert into parent values (1, 'b', 1)"), SQLITE_CONSTRAINT_PRIMARYKEY, "parent.id")
bad("unique", sqlite_exec(db, "insert into parent values (2, 'a', 1)"), SQLITE_CONSTRAINT_UNIQUE, "parent.code")
bad("not null", sqlite_exec(db, "insert into parent values (2, null, 1)"), SQLITE_CONSTRAINT_NOTNULL, "parent.code")
bad("check", sqlite_exec(db, "insert into parent values (2, 'b', 0)"), SQLITE_CONSTRAINT_CHECK, "n > 0")
bad("foreign key", sqlite_exec(db, "insert into child values (9)"), SQLITE_CONSTRAINT_FOREIGNKEY)
test_equal("the short code", SQLITE_CONSTRAINT, and_bits(SQLITE_CONSTRAINT_UNIQUE, 255))
bad("a prepared statement", sqlite_run(sqlite_prepare(db, "insert into parent values (1, 'b', 1)")),
	SQLITE_CONSTRAINT_PRIMARYKEY)
bad("in the middle of the rows", sqlite_query(db,
	"select abs(x) from (select 1 as x union all select -9223372036854775807 - 1)"), SQLITE_ERROR, "overflow")

------------------------------------------------------------------ transactions

test_equal("no transaction", 0, sqlite_in_transaction(db))
test_equal("begin", 0, sqlite_begin(db))
test_equal("in a transaction", 1, sqlite_in_transaction(db))
sqlite_must(sqlite_exec(db, "delete from friend"))
test_equal("inside", 0, sqlite_value(db, "select count(*) from friend"))
bad("begin twice", sqlite_begin(db), SQLITE_ERROR, "within a transaction")
test_equal("rollback", 0, sqlite_rollback(db))
test_equal("rolled back", 3, sqlite_value(db, "select count(*) from friend"))
sqlite_must(sqlite_begin(db))
sqlite_must(sqlite_exec(db, "delete from friend where id = 3"))
test_equal("commit", 0, sqlite_commit(db))
test_equal("committed", 2, sqlite_value(db, "select count(*) from friend"))
bad("commit without begin", sqlite_commit(db), SQLITE_ERROR, "no transaction")

------------------------------------------------------------------ what is built in

sqlite_must(sqlite_exec(db, "create virtual table note using fts5(body)"))
sqlite_must(sqlite_exec(db, "insert into note values ('the quick fox'), ('a slow snail')"))
test_equal("full-text search", {{"the quick fox"}}, sqlite_query(db, "select body from note where note match 'quick'"))
test_equal("JSON", 2, sqlite_value(db, "select json_extract(?, '$.a[1]')", {`{"a":[1,2]}`}))
test_equal("mathematics", 3, sqlite_value(db, "select sqrt(9)"))

------------------------------------------------------------------ files

bad("no such file", sqlite_open(FILE, SQL_EXISTING), SQLITE_CANTOPEN, FILE)
test_false("it was not made", file_exists(FILE))
bad("no such folder", sqlite_open("no/such/folder/x.db"), SQLITE_CANTOPEN, "cannot open no/such/folder/x.db")
bad("no name", sqlite_open(""), SQLITE_CANTOPEN, "empty")

object f = sqlite_open(FILE)
sqlite_must(sqlite_exec(f, "create table t (x); insert into t values (1)"))
sqlite_must(sqlite_begin(f))
sqlite_must(sqlite_exec(f, "insert into t values (2)"))

object g = sqlite_open(FILE, SQL_EXISTING)
sqlite_timeout(g, 0)
bad("busy", sqlite_begin(g), SQLITE_BUSY, "locked")
test_equal("others do not see it yet", 1, sqlite_value(g, "select count(*) from t"))
sqlite_must(sqlite_commit(f))
test_equal("now they do", 2, sqlite_value(g, "select count(*) from t"))

sqlite_must(sqlite_begin(f))
sqlite_must(sqlite_exec(f, "insert into t values (3)"))
sqlite_close(f)
test_equal("close undoes what was not committed", 2, sqlite_value(g, "select count(*) from t"))

object r = sqlite_open(FILE, SQL_READ_ONLY)
test_equal("read only, read", {{1}, {2}}, sqlite_query(r, "select x from t"))
bad("read only, write", sqlite_exec(r, "insert into t values (3)"), SQLITE_READONLY, "readonly")

-- a statement does not keep the file from closing
object left = sqlite_prepare(g, "select x from t")
test_equal("first row", {1}, sqlite_next(left))
sqlite_close(g)
sqlite_close(r)
test_true("the file is free", delete_file(FILE))

write_file(FILE, repeat_pattern("this is not a database. ", 100))
bad("not a database", sqlite_open(FILE), SQLITE_NOTADB, "not a database")
remove_files()

------------------------------------------------------------------ in a task

object from_job = 0
function job(object where)
	-- a task has a stack of its own, and this query needs a good deal of it
	return sqlite_query(where, "with recursive c(n) as (select 1 union all select n + 1 from c where n < 1000) " &
		"select sum(n), max(n), " & repeat_pattern("(", 40) & "1" & repeat_pattern(")", 40) & " from c")
end function
from_job = wait_for(async(routine_id("job"), {db}))
test_equal("in a task", {{500500, 1000, 1}}, from_job)

------------------------------------------------------------------ many

sqlite_must(sqlite_exec(db, "create table many (n int, s text)"))
sqlite_must(sqlite_begin(db))
object ins = sqlite_must(sqlite_prepare(db, "insert into many values (?, ?)"))
for i = 1 to 5000 do
	sqlite_must(sqlite_run(ins, {i, sprintf("row %d", i)}))
end for
sqlite_must(sqlite_commit(db))
rows = sqlite_query(db, "select n, s from many order by n")
test_equal("many rows", 5000, length(rows))
test_equal("the last", {5000, "row 5000"}, rows[$])

sequence open = {}
for i = 1 to 100 do
	open &= sqlite_prepare(db, sprintf("select %d", i))
end for
test_equal("many statements", {{77}}, sqlite_all(open[77]))
sqlite_finalize(open[50])
object again = sqlite_prepare(db, "select 'new'")
test_not_equal("a number is not used again", open[50], again)

------------------------------------------------------------------ mistakes in the program

ifdef EUC then
	-- translated programs cannot have a try yet
elsedef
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
		test_true(name & ": says " & mention & ", not " & got, match(mention, got) != 0)
	end procedure

	object other = sqlite_open(":memory:")
	object orphan = sqlite_prepare(other, "select 1")
	sqlite_close(other)
	stops("closed database", "sqlite_exec: this database is not open", message("sqlite_exec", {other, "select 1", {}}))
	stops("statement of it", "sqlite_next: this statement is not open", message("sqlite_next", {orphan, 0}))
	stops("finalized statement", "not open", message("sqlite_run", {add, {1}}))
	stops("statement as a database", "is a statement, not a database", message("sqlite_query", {q, "select 1", {}, 0}))
	stops("database as a statement", "is a database, not a statement", message("sqlite_all", {db, {}, 0}))
	stops("a number", "the first argument is not a database", message("sqlite_last_id", {-5}))
	stops("a made-up number", "not open", message("sqlite_last_id", {5}))
	stops("a map", "the first argument is not a database", message("sqlite_last_id", {{"a" => 1}}))
	stops("an error value", "this is an error, not a database: cannot open no/such/x",
		message("sqlite_exec", {sqlite_open("no/such/x"), "select 1", {}}))
	stops("a wrong mode", "SQL_READ_ONLY", message("sqlite_open", {":memory:", 9}))
	stops("must", "SQLite: near \"selct\"", message("sqlite_must", {sqlite_exec(db, "selct")}))
	test_equal("the database still works", {{1}}, sqlite_query(db, "select 1"))
end ifdef

sqlite_close(db)
test_report()

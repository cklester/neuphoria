--****
-- == SQLite Databases
--
-- <<LEVELTOC level=2 depth=4>>
--
-- [[https://sqlite.org/|SQLite]] keeps a whole SQL database in one file, with
-- no server to install or start. It is part of Neuphoria, so there is nothing
-- to download either. A program made with ##neuc## has SQLite inside it if it
-- uses this file, and only then.
--
-- <eucode>
-- include std/sqlite.e
--
-- object db = sqlite_open("friends.db")
-- if sqlite_is_error(db) then
--     puts(2, db[3] & '\n')
--     abort(1)
-- end if
--
-- sqlite_must(sqlite_exec(db, "create table if not exists friend (name text, age int)"))
-- sqlite_must(sqlite_exec(db, "insert into friend values (?, ?)", {"Ann", 31}))
--
-- sequence rows = sqlite_must(sqlite_query(db, "select name, age from friend where age > ?", {30}))
-- for i = 1 to length(rows) do
--     printf(1, "%s is %d\n", rows[i])
-- end for
-- sqlite_close(db)
-- </eucode>
--
-- === Values
--
-- |= SQLite     |= Neuphoria |
-- | INTEGER     | an integer |
-- | REAL        | an atom |
-- | TEXT        | text: a sequence of characters |
-- | BLOB        | ##{SQL_BLOB, bytes}##, from [[:sqlite_blob]] |
-- | NULL        | ##SQL_NULL## |
--
-- * **Compare with** ##equal()##. ##SQL_NULL## is a sequence, so that it is
--   never mistaken for 0 or an empty text: write ##if equal(v, SQL_NULL) then##.
--   It is the same as ##JSON_NULL## of ##std/json.e##.
-- * Text is in every language: SQLite stores it as UTF-8, and a program does not
--   notice. Bytes that are not text, such as a picture, are a blob.
-- * A number with an integer's value is stored as an integer, however it was
--   worked out, so 6/2 is stored as 3. In a column declared ##real## SQLite
--   makes it a REAL. Either way it comes back equal to what was stored.
-- * An integer in SQLite has 64 bits, and one in Neuphoria 63. An INTEGER
--   beyond about 4.6e18 comes back as the nearest atom, which has about 16 digits.
--   To have every digit, use text: ##select cast(id as text)## to read, and
--   ##cast(? as integer)## with the digits as text to write.
--
-- === Parameters
--
-- Give values to a statement as parameters, not by putting them in the SQL
-- text. Then a quote in a name does no harm, and nobody can slip SQL of their
-- own into your program.
--
-- Each ##?## in the SQL takes the next value of a sequence. A name such as
-- ##:age## takes its value from a map:
--
-- <eucode>
-- sqlite_exec(db, "insert into friend values (?, ?)", {"Ann", 31})
-- sqlite_exec(db, "insert into friend values (:name, :age)", {"name" => "Bo", "age" => 27})
-- </eucode>
--
-- One text is a sequence with that text in it: ##{"Ann"}##, not ##"Ann"##,
-- which would be three numbers.
--
-- === Errors
--
-- A function that can fail returns an **error value** when it does:
-- ##{SQL_ERROR, code, message}##. [[:sqlite_is_error]] tells it from a
-- result. ##message## says in English what went wrong, and where in the SQL if that
-- is the trouble. ##code## is one of SQLite's
-- [[https://sqlite.org/rescode.html|result codes]].
--
-- [[:sqlite_must]] is for a program that cannot go on without the result: it
-- stops the program with the message if there was an error, and otherwise returns the
-- result. Use one or the other. A call whose result is ignored fails in silence.
--
-- A mistake in the program itself, such as using a database after closing it,
-- always stops the program.
--
-- === Good to Know
--
-- * **Speed:** each change outside a transaction waits for the disk. To make
--   many, put them between [[:sqlite_begin]] and [[:sqlite_commit]]: that is
--   hundreds of times faster.
-- * **Foreign keys** are enforced, which SQLite by itself does not do unless
--   asked. ##pragma foreign_keys = off## turns that off for a database.
-- * In SQL, text goes between single quotes. Double quotes are for names of
--   tables and columns only.
-- * Full-text search (FTS5), JSON and the mathematical functions are
--   included. Loading extensions is not.
-- * SQLite holds up the whole program while it works, and not just the task that
--   called it.
--
-- === Constants

namespace sqlite

include std/error.e

-- The work is done in source/be_sqlite.c, which has the same numbers. neuc looks
-- for M_SQLITE, to put SQLite in the programs that use it: always call
-- machine_func() with this constant itself.
constant M_SQLITE = 120

enum
	DO_OPEN, DO_CLOSE, DO_EXEC, DO_QUERY, DO_PREPARE, DO_FINALIZE, DO_BIND,
	DO_NEXT, DO_RUN, DO_ALL, DO_COLUMNS, DO_LAST_ID, DO_CHANGES,
	DO_IN_TRANSACTION, DO_TIMEOUT, DO_VERSION

constant NO_LIMIT = 0

-- What is called SQL_ here, not SQLITE_, is not particular to SQLite: it is
-- meant to serve for other databases too.

--****
-- Values:

public constant
	--** the first element of an error value
	SQL_ERROR = -6,
	--** the first element of a blob
	SQL_BLOB = -7,
	--** the value NULL
	SQL_NULL = {-3}

--****
-- What a row looks like:

public constant
	--** a sequence of the values, in the order of the columns
	SQL_ROWS = 0,
	--** a map from the names of the columns to the values
	SQL_MAPS = 1

--****
-- How to open a database:

public constant
	--** to read and write, making the file if there is none
	SQL_CREATE = 1,
	--** to read and write; it is an error if there is no such file
	SQL_EXISTING = 2,
	--** only to read
	SQL_READ_ONLY = 3

--****
-- Some of the codes in an error value. The codes above 255 are more exact
-- forms of others: ##and_bits(code, 255)## is ##SQLITE_CONSTRAINT## for each
-- of the ##SQLITE_CONSTRAINT_~## codes.

public constant
	--** an error in the SQL, or a table or column that does not exist
	SQLITE_ERROR = 1,
	--** another program, or another connection, is using the database
	SQLITE_BUSY = 5,
	--** another statement of this connection is using the table
	SQLITE_LOCKED = 6,
	--** the database was opened only to read, or its file cannot be written
	SQLITE_READONLY = 8,
	--** the file is damaged
	SQLITE_CORRUPT = 11,
	--** the disk is full
	SQLITE_FULL = 13,
	--** the file cannot be opened
	SQLITE_CANTOPEN = 14,
	--** a change would break a rule of the table
	SQLITE_CONSTRAINT = 19,
	--** a value cannot be stored
	SQLITE_MISMATCH = 20,
	--** no statement, or more than one, where one is needed
	SQLITE_MISUSE = 21,
	--** too many or too few parameters
	SQLITE_RANGE = 25,
	--** the file is not a database
	SQLITE_NOTADB = 26,
	--** a ##check## failed
	SQLITE_CONSTRAINT_CHECK = 275,
	--** a foreign key refers to a row that does not exist
	SQLITE_CONSTRAINT_FOREIGNKEY = 787,
	--** a ##not null## column would be NULL
	SQLITE_CONSTRAINT_NOTNULL = 1299,
	--** a primary key exists already
	SQLITE_CONSTRAINT_PRIMARYKEY = 1555,
	--** a value of a ##unique## column exists already
	SQLITE_CONSTRAINT_UNIQUE = 2067

--****
-- === Opening and Closing

--**
-- opens a database.
--
-- Parameters:
--   # ##file## : a sequence, the name of the file, or ##":memory:"##
--     for a database that is in memory only and is gone when it is closed
--   # ##mode## : ##SQL_CREATE## (the default), ##SQL_EXISTING## or
--     ##SQL_READ_ONLY##
--
-- Returns:
--   An **object**, a number that stands for the database, or an error value.
--
-- Comments:
--   If another program is changing the database, a statement waits up to 5
--   seconds for it. See [[:sqlite_timeout]].
--
-- Example 1:
-- <eucode>
-- object db = sqlite_open("friends.db", SQL_EXISTING)
-- if sqlite_is_error(db) then
--     puts(2, db[3] & '\n')
--     -- cannot open friends.db: unable to open database file
-- end if
-- </eucode>
--
-- See Also:
--   [[:sqlite_close]], [[:sqlite_must]]

public function sqlite_open(sequence file, integer mode = SQL_CREATE)
	return machine_func(M_SQLITE, {DO_OPEN, file, mode})
end function

--**
-- closes a database, and its prepared statements with it.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--
-- Comments:
--   A transaction that was not committed is undone.
--
-- See Also:
--   [[:sqlite_open]]

public procedure sqlite_close(object db)
	object ignored = machine_func(M_SQLITE, {DO_CLOSE, db})
end procedure

--**
-- sets how long to wait for a database that another program is changing.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--   # ##seconds## : an atom, the longest time to wait. It is 5 at first. With 0
--     a statement fails at once, with ##SQLITE_BUSY##.
--
-- Comments:
--   The whole program waits, not just one task. A server with many visitors is
--   better off with a short time.

public procedure sqlite_timeout(object db, atom seconds)
	object ignored = machine_func(M_SQLITE, {DO_TIMEOUT, db, floor(seconds * 1000)})
end procedure

--**
-- tells which version of SQLite this is.
--
-- Returns:
--   A **sequence**, such as ##"3.55.0"##.

public function sqlite_version()
	return machine_func(M_SQLITE, {DO_VERSION})
end function

--****
-- === Errors and Special Values

--**
-- tells whether a result is an error value.
--
-- Parameters:
--   # ##x## : any object
--
-- Returns:
--   An **integer**, 1 if ##x## is ##{SQL_ERROR, code, message}##, else 0.
--
-- Example 1:
-- <eucode>
-- object n = sqlite_exec(db, "insert into friend (id, name) values (?, ?)", {7, "Ann"})
-- if sqlite_is_error(n) then
--     if n[2] = SQLITE_CONSTRAINT_PRIMARYKEY then
--         puts(1, "There is a friend with that number already.\n")
--     else
--         puts(1, n[3] & '\n')
--     end if
-- end if
-- </eucode>
--
-- See Also:
--   [[:sqlite_must]]

public function sqlite_is_error(object x)
	if sequence(x) and length(x) = 3 and equal(x[1], SQL_ERROR) then
		return 1
	end if
	return 0
end function

--**
-- stops the program if a result is an error value.
--
-- Parameters:
--   # ##x## : any object, the result of one of the other functions
--
-- Returns:
--   An **object**, ##x## itself, if it is not an error value.
--
-- Comments:
--   The program stops as it does for [[:crash]], so ##try## and ##catch##
--   can deal with it. The message has the code in it.
--
-- Example 1:
-- <eucode>
-- atom db = sqlite_must(sqlite_open("friends.db"))
-- sqlite_must(sqlite_exec(db, "delete from friend where age < 18"))
-- </eucode>
--
-- See Also:
--   [[:sqlite_is_error]]

public function sqlite_must(object x)
	if sqlite_is_error(x) then
		error:crash("SQLite: %s [code %d]", {x[3], x[2]})
	end if
	return x
end function

--**
-- makes a blob, to store bytes that are not text.
--
-- Parameters:
--   # ##bytes## : a sequence of integers from 0 to 255
--
-- Returns:
--   A **sequence**, ##{SQL_BLOB, bytes}##. A blob in a row has this form too: its
--   bytes are ##value[2]##.
--
-- Example 1:
-- <eucode>
-- sqlite_exec(db, "insert into picture values (?, ?)", {"cat.png", sqlite_blob(read_file("cat.png", BINARY_MODE))})
-- object cat = sqlite_value(db, "select data from picture where name = ?", {"cat.png"})
-- write_file("copy.png", cat[2], BINARY_MODE)
-- </eucode>

public function sqlite_blob(sequence bytes)
	return {SQL_BLOB, bytes}
end function

--****
-- === Running SQL

--**
-- runs SQL that returns no rows.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--   # ##sql## : a sequence, the SQL. Without parameters it can have several
--     statements, with a semicolon after each.
--   # ##params## : an object, the values of the parameters: a sequence or a map
--
-- Returns:
--   An **object**, the number of rows that were inserted, updated or deleted, or an
--   error value.
--
-- Comments:
--   * If one of several statements fails, those before it stay done, and those after
--     it do not run. Use a transaction to have all or nothing.
--   * Rows that triggers and foreign keys change are not counted.
--   * If the SQL does return rows, they are ignored.
--
-- Example 1:
-- <eucode>
-- integer n = sqlite_must(sqlite_exec(db, "update friend set age = age + 1 where name = ?", {"Ann"}))
-- printf(1, "%d changed\n", n)
-- </eucode>
--
-- See Also:
--   [[:sqlite_query]], [[:sqlite_run]], [[:sqlite_last_id]]

public function sqlite_exec(object db, sequence sql, object params = {})
	return machine_func(M_SQLITE, {DO_EXEC, db, sql, params})
end function

--**
-- runs a query and returns all its rows.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--   # ##sql## : a sequence, one SQL statement
--   # ##params## : an object, the values of the parameters: a sequence or a map
--   # ##form## : ##SQL_ROWS## (the default) or ##SQL_MAPS##
--
-- Returns:
--   A **sequence** of rows, which is empty if there are none, or an error value.
--   A row is a sequence of values, or a map if ##form## is ##SQL_MAPS##.
--
-- Comments:
--   * To go through more rows than fit in memory, use [[:sqlite_prepare]] and
--     [[:sqlite_next]].
--   * In a map, if two columns have the same name, the last one counts. Name them with
--     ##as## in the SQL.
--
-- Example 1:
-- <eucode>
-- ? sqlite_query(db, "select 1, 2.5 union select 3, 4.5")
-- -- {{1, 2.5}, {3, 4.5}}
-- </eucode>
--
-- Example 2:
-- <eucode>
-- sequence rows = sqlite_must(sqlite_query(db, "select * from friend", {}, SQL_MAPS))
-- for i = 1 to length(rows) do
--     puts(1, rows[i]["name"] & '\n')
-- end for
-- </eucode>
--
-- See Also:
--   [[:sqlite_value]], [[:sqlite_exec]], [[:sqlite_all]]

public function sqlite_query(object db, sequence sql, object params = {}, integer form = SQL_ROWS)
	return machine_func(M_SQLITE, {DO_QUERY, db, sql, params, form, NO_LIMIT})
end function

--**
-- runs a query and returns one value: the first column of the first row.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--   # ##sql## : a sequence, one SQL statement
--   # ##params## : an object, the values of the parameters: a sequence or a map
--   # ##default## : an object to return if there are no rows
--
-- Returns:
--   An **object**, the value, or ##default##, or an error value.
--
-- Example 1:
-- <eucode>
-- ? sqlite_value(db, "select count(*) from friend")
-- object age = sqlite_value(db, "select age from friend where name = ?", {"Zoe"}, -1)
-- </eucode>
--
-- See Also:
--   [[:sqlite_query]]

public function sqlite_value(object db, sequence sql, object params = {}, object default = SQL_NULL)
	object rows = machine_func(M_SQLITE, {DO_QUERY, db, sql, params, SQL_ROWS, 1})
	if sqlite_is_error(rows) then
		return rows
	elsif length(rows) = 0 or length(rows[1]) = 0 then
		return default
	end if
	return rows[1][1]
end function

--**
-- returns the row id of the last row that was inserted.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--
-- Returns:
--   An **atom**. It is the value of the column that is the ##integer primary
--   key##, if the table has one, or 0 if nothing was inserted yet.
--
-- Example 1:
-- <eucode>
-- sqlite_must(sqlite_exec(db, "create table note (id integer primary key, body text)"))
-- sqlite_must(sqlite_exec(db, "insert into note (body) values (?)", {"Buy milk"}))
-- ? sqlite_last_id(db)  -- 1
-- </eucode>

public function sqlite_last_id(object db)
	return machine_func(M_SQLITE, {DO_LAST_ID, db})
end function

--**
-- returns the number of rows that the last ##insert##, ##update## or ##delete##
-- changed.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--
-- Returns:
--   An **integer**.
--
-- Comments:
--   [[:sqlite_exec]] and [[:sqlite_run]] return this number themselves. This is for
--   changes made with [[:sqlite_query]] or [[:sqlite_next]].

public function sqlite_changes(object db)
	return machine_func(M_SQLITE, {DO_CHANGES, db})
end function

--****
-- === Transactions
--
-- The changes in a transaction are made all together or not at all, even if the
-- power fails in the middle.
--
-- <eucode>
-- sqlite_must(sqlite_begin(db))
-- object a = sqlite_exec(db, "update account set money = money - 50 where name = 'Ann'")
-- object b = sqlite_exec(db, "update account set money = money + 50 where name = 'Bo'")
-- if sqlite_is_error(a) or sqlite_is_error(b) then
--     sqlite_must(sqlite_rollback(db))
-- else
--     sqlite_must(sqlite_commit(db))
-- end if
-- </eucode>

--**
-- starts a transaction.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--
-- Returns:
--   An **object**, 0, or an error value: ##SQLITE_BUSY## if another program
--   is still changing the database after the time of [[:sqlite_timeout]].
--
-- Comments:
--   * This is SQL's ##begin immediate##: it makes sure at once that this program can
--     make changes, and not halfway through. To only read, from a database that
--     does not change meanwhile, use ##sqlite_exec(db, "begin")##.
--   * Transactions do not nest. SQL's ##savepoint## does.
--
-- See Also:
--   [[:sqlite_commit]], [[:sqlite_rollback]], [[:sqlite_in_transaction]]

public function sqlite_begin(object db)
	return sqlite_exec(db, "begin immediate")
end function

--**
-- ends a transaction and keeps its changes.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--
-- Returns:
--   An **object**, 0, or an error value. After an error the transaction may still
--   be open: [[:sqlite_in_transaction]] tells.
--
-- See Also:
--   [[:sqlite_begin]], [[:sqlite_rollback]]

public function sqlite_commit(object db)
	return sqlite_exec(db, "commit")
end function

--**
-- ends a transaction and undoes its changes.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--
-- Returns:
--   An **object**, 0, or an error value.
--
-- See Also:
--   [[:sqlite_begin]], [[:sqlite_commit]]

public function sqlite_rollback(object db)
	return sqlite_exec(db, "rollback")
end function

--**
-- tells whether a transaction is open.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--
-- Returns:
--   An **integer**, 1 or 0.
--
-- Comments:
--   A few errors, such as a full disk, make SQLite undo the transaction by itself.

public function sqlite_in_transaction(object db)
	return machine_func(M_SQLITE, {DO_IN_TRANSACTION, db})
end function

--****
-- === Prepared Statements
--
-- SQLite reads SQL and works out a plan before it runs it. A prepared statement
-- does that once, however often it runs with other values. It is also the way to get
-- rows one at a time.
--
-- <eucode>
-- atom add = sqlite_must(sqlite_prepare(db, "insert into friend values (?, ?)"))
-- sqlite_must(sqlite_begin(db))
-- for i = 1 to length(friends) do
--     sqlite_must(sqlite_run(add, friends[i]))
-- end for
-- sqlite_must(sqlite_commit(db))
-- sqlite_finalize(add)
-- </eucode>

--**
-- prepares one SQL statement.
--
-- Parameters:
--   # ##db## : a database from [[:sqlite_open]]
--   # ##sql## : a sequence, one SQL statement
--
-- Returns:
--   An **object**, a number that stands for the statement, or an error value.
--
-- See Also:
--   [[:sqlite_run]], [[:sqlite_all]], [[:sqlite_bind]], [[:sqlite_next]],
--   [[:sqlite_finalize]]

public function sqlite_prepare(object db, sequence sql)
	return machine_func(M_SQLITE, {DO_PREPARE, db, sql})
end function

--**
-- lets go of a prepared statement.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sqlite_prepare]]
--
-- Comments:
--   [[:sqlite_close]] does this for all statements of the database.

public procedure sqlite_finalize(object stmt)
	object ignored = machine_func(M_SQLITE, {DO_FINALIZE, stmt})
end procedure

--**
-- runs a prepared statement that returns no rows.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sqlite_prepare]]
--   # ##params## : an object, the values of the parameters: a sequence or a map
--
-- Returns:
--   An **object**, the number of rows that were inserted, updated or deleted, or an
--   error value.
--
-- See Also:
--   [[:sqlite_exec]]

public function sqlite_run(object stmt, object params = {})
	return machine_func(M_SQLITE, {DO_RUN, stmt, params})
end function

--**
-- runs a prepared query and returns all its rows.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sqlite_prepare]]
--   # ##params## : an object, the values of the parameters: a sequence or a map
--   # ##form## : ##SQL_ROWS## (the default) or ##SQL_MAPS##
--
-- Returns:
--   A **sequence** of rows, or an error value, as from [[:sqlite_query]].

public function sqlite_all(object stmt, object params = {}, integer form = SQL_ROWS)
	return machine_func(M_SQLITE, {DO_ALL, stmt, params, form, NO_LIMIT})
end function

--**
-- gives a prepared query its values, so that [[:sqlite_next]] returns its first
-- row next.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sqlite_prepare]]
--   # ##params## : an object, the values of the parameters: a sequence or a map
--
-- Returns:
--   An **object**, 0, or an error value.
--
-- Comments:
--   A query without parameters does not need this, except to start again.

public function sqlite_bind(object stmt, object params = {})
	return machine_func(M_SQLITE, {DO_BIND, stmt, params})
end function

--**
-- returns the next row of a prepared query.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sqlite_prepare]]
--   # ##form## : ##SQL_ROWS## (the default) or ##SQL_MAPS##
--
-- Returns:
--   An **object**: a row, as from [[:sqlite_query]], or 0 after the last one, or
--   an error value.
--
-- Comments:
--   A query that is not at its end can keep other programs from changing the
--   database. To stop early, call [[:sqlite_bind]] or [[:sqlite_finalize]].
--
-- Example 1:
-- <eucode>
-- atom stmt = sqlite_must(sqlite_prepare(db, "select name, age from friend where age > ?"))
-- sqlite_must(sqlite_bind(stmt, {30}))
-- while 1 do
--     object row = sqlite_must(sqlite_next(stmt))
--     if atom(row) then
--         exit
--     end if
--     printf(1, "%s is %d\n", row)
-- end while
-- sqlite_finalize(stmt)
-- </eucode>

public function sqlite_next(object stmt, integer form = SQL_ROWS)
	return machine_func(M_SQLITE, {DO_NEXT, stmt, form})
end function

--**
-- returns the names of the columns of a prepared query.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sqlite_prepare]]
--
-- Returns:
--   A **sequence** of names. It is empty if the statement returns no rows.
--
-- Example 1:
-- <eucode>
-- atom stmt = sqlite_must(sqlite_prepare(db, "select name, age * 2 as twice from friend"))
-- ? sqlite_columns(stmt)  -- {"name", "twice"}
-- </eucode>

public function sqlite_columns(object stmt)
	return machine_func(M_SQLITE, {DO_COLUMNS, stmt})
end function

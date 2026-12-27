--****
-- == SQLite or PostgreSQL
--
-- <<LEVELTOC level=2 depth=4>>
--
-- One way to use both databases: the same program keeps its data in a file, with SQLite, or on
-- a server, with PostgreSQL. Which one depends only on the name that [[:sql_open]] is given.
--
-- <eucode>
-- include std/sql.e
--
-- object db = sql_must(sql_open("friends.db"))      -- SQLite, or
-- -- object db = sql_must(sql_open("postgres://ann@localhost/shop"))
--
-- sql_must(sql_exec(db, "create table if not exists friend (name text, age int)"))
-- sql_must(sql_exec(db, "insert into friend values (?, ?)", {"Ann", 31}))
-- for row in sql_must(sql_query(db, "select name, age from friend where age > ?", {30})) do
--     puts(1, $"{row[1]} is {row[2]}\n")
-- end for
-- sql_close(db)
-- </eucode>
--
-- Values, parameters with ##?## or ##:name##, and error values are as in [[:SQLite Databases]]
-- and [[:PostgreSQL Databases]], which tell more. PostgreSQL needs its library libpq.
--
-- A program made with ##neuc## that uses this file has SQLite in it. One that only needs one
-- of the two databases is better off with ##std/sqlite.e## or ##std/postgres.e##.
--
-- === What Differs
--
-- The functions are the same for both databases, but their SQL is not in all things:
--
-- |= For                     |= SQLite                  |= PostgreSQL |
-- | a number for each row    | ##id integer primary key## | ##id int generated always as identity primary key## |
-- | the time now, as text    | ##datetime('now')##      | ##now()::text## |
-- | bytes                    | ##blob##                 | ##bytea## |
-- | find a word in any case  | ##body like '%milk%'##   | ##body ilike '%milk%'## |
-- | the number of a row that was not inserted | is used again | is skipped |
-- | a transaction in which a statement failed | goes on | can only be undone |
--
-- * [[:sql_kind]] tells which database it is, for the few places where that matters.
-- * To learn the number of a new row, end the ##insert## with ##returning id## and use
--   [[:sql_value]]: both databases know that.
-- * ##on conflict ... do update##, ##with##, window functions and ##limit ... offset## are the same.
-- * SQLite stores any kind of value in any column. PostgreSQL wants the column's own type:
--   a text where a number belongs is an error.
-- * While PostgreSQL works, other tasks run. SQLite holds them up.
--
-- === Constants

namespace sql

include std/error.e
include std/postgres.e
include std/search.e
include std/sqlite.e

public include std/sqlcommon.e -- SQL_NULL and the like

--****
-- Which database it is:

public constant
	SQL_SQLITE = 1,
	SQL_POSTGRES = 2

--****
-- What went wrong, from [[:sql_problem]]:

public enum
	--** something else
	SQL_OTHER,
	--** a value of a ##unique## column or primary key exists already
	SQL_UNIQUE,
	--** a foreign key refers to a row that does not exist
	SQL_FOREIGN_KEY,
	--** a ##not null## column would be NULL
	SQL_NOT_NULL,
	--** a ##check## failed
	SQL_CHECK,
	--** another program is in the way: try the transaction again
	SQL_TRY_AGAIN,
	--** the database cannot be opened, or the connection to it is lost
	SQL_CANNOT_CONNECT

-- A database here is {SQL_SQLITE, number} or {SQL_POSTGRES, number}, and so is a statement.

function kind(object x, sequence who)
	if sql_is_error(x) then
		error:crash("%s: this is an error, not a database or statement: %s", {who, x[3]})
	elsif not sequence(x) or length(x) != 2 or not find(x[1], {SQL_SQLITE, SQL_POSTGRES}) then
		error:crash("%s: the first argument is not a database or statement of std/sql.e", {who})
	end if
	return x[1]
end function

--****
-- === Opening and Closing

--**
-- opens a database.
--
-- Parameters:
--   # ##name## : a sequence. If it begins with ##postgres:~//## or ##postgresql:~//##, it is the
--     address of a PostgreSQL database (see [[:pg_open]]). Otherwise it is the name of the file of
--     an SQLite database, which is made if there is none (see [[:sqlite_open]]).
--
-- Returns:
--   An **object** that stands for the database, or an error value.
--
-- Example 1:
-- <eucode>
-- object place = getenv("DATABASE_URL")
-- if atom(place) then
--     place = "shop.db"
-- end if
-- object db = sql_must(sql_open(place))
-- </eucode>
--
-- See Also:
--   [[:sql_close]], [[:sql_must]]

public function sql_open(sequence name)
	object x
	integer which = SQL_SQLITE
	if begins("postgres://", name) or begins("postgresql://", name) then
		which = SQL_POSTGRES
		x = pg_open(name)
	else
		x = sqlite_open(name)
	end if
	if sql_is_error(x) then
		return x
	end if
	return {which, x}
end function

--**
-- closes a database, and its prepared statements with it. A transaction that was not
-- committed is undone.
--
-- Parameters:
--   # ##db## : a database from [[:sql_open]]

public procedure sql_close(object db)
	if kind(db, "sql_close") = SQL_SQLITE then
		sqlite_close(db[2])
	else
		pg_close(db[2])
	end if
end procedure

--**
-- tells which database it is.
--
-- Parameters:
--   # ##db## : a database from [[:sql_open]]
--
-- Returns:
--   An **integer**, ##SQL_SQLITE## or ##SQL_POSTGRES##.
--
-- Example 1:
-- <eucode>
-- sequence number = "integer primary key"
-- if sql_kind(db) = SQL_POSTGRES then
--     number = "int generated always as identity primary key"
-- end if
-- sql_must(sql_exec(db, $"create table if not exists note (id {number}, body text)"))
-- </eucode>

public function sql_kind(object db)
	return kind(db, "sql_kind")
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
--   An **integer**, 1 if ##x## is ##{SQL_ERROR, code, message}##, else 0. The code is SQLite's or
--   PostgreSQL's own. [[:sql_problem]] is the same for both.
--
-- See Also:
--   [[:sql_must]], [[:sql_problem]]

public function sql_is_error(object x)
	return sqlite_is_error(x)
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
--   can deal with it.
--
-- See Also:
--   [[:sql_is_error]]

public function sql_must(object x)
	if sql_is_error(x) and sequence(x[2]) then
		return pg_must(x)
	end if
	return sqlite_must(x)
end function

--**
-- tells what kind of error it is, in the same way for both databases.
--
-- Parameters:
--   # ##x## : an error value
--
-- Returns:
--   An **integer**, one of the constants above, such as ##SQL_UNIQUE##. 0 if ##x## is not an
--   error value.
--
-- Example 1:
-- <eucode>
-- object n = sql_exec(db, "insert into friend (id, name) values (?, ?)", {7, "Ann"})
-- if sql_problem(n) = SQL_UNIQUE then
--     puts(1, "There is a friend with that number already.\n")
-- else
--     sql_must(n)
-- end if
-- </eucode>

public function sql_problem(object x)
	if not sql_is_error(x) then
		return 0
	end if
	object code = x[2]
	if sequence(code) then
		switch code do
			case PG_UNIQUE then
				return SQL_UNIQUE
			case PG_FOREIGN_KEY then
				return SQL_FOREIGN_KEY
			case PG_NOT_NULL then
				return SQL_NOT_NULL
			case PG_CHECK then
				return SQL_CHECK
			case PG_TRY_AGAIN, PG_DEADLOCK then
				return SQL_TRY_AGAIN
			case PG_WRONG_PASSWORD, PG_NO_DATABASE, PG_NO_LIBRARY then
				return SQL_CANNOT_CONNECT
		end switch
		-- 08: the connection. 57P: the server is stopping, or not ready yet
		if begins("08", code) or begins("57P", code) then
			return SQL_CANNOT_CONNECT
		end if
		return SQL_OTHER
	end if
	switch code do
		case SQLITE_CONSTRAINT_UNIQUE, SQLITE_CONSTRAINT_PRIMARYKEY then
			return SQL_UNIQUE
		case SQLITE_CONSTRAINT_FOREIGNKEY then
			return SQL_FOREIGN_KEY
		case SQLITE_CONSTRAINT_NOTNULL then
			return SQL_NOT_NULL
		case SQLITE_CONSTRAINT_CHECK then
			return SQL_CHECK
	end switch
	switch and_bits(code, 255) do
		case SQLITE_BUSY, SQLITE_LOCKED then
			return SQL_TRY_AGAIN
		case SQLITE_CANTOPEN, SQLITE_NOTADB then
			return SQL_CANNOT_CONNECT
	end switch
	return SQL_OTHER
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

public function sql_blob(sequence bytes)
	return {SQL_BLOB, bytes}
end function

--****
-- === Running SQL

--**
-- runs SQL that returns no rows.
--
-- Parameters:
--   # ##db## : a database from [[:sql_open]]
--   # ##sql## : a sequence, the SQL. Without parameters it can have several
--     statements, with a semicolon after each.
--   # ##params## : an object, the values of the parameters: a sequence or a map
--
-- Returns:
--   An **object**, the number of rows that were inserted, updated or deleted, or an
--   error value.
--
-- Comments:
--   If one of several statements fails, SQLite keeps what those before it did, and PostgreSQL
--   does not. In a transaction both undo it.
--
-- See Also:
--   [[:sql_query]], [[:sql_value]], [[:sql_run]]

public function sql_exec(object db, sequence sql, object params = {})
	if kind(db, "sql_exec") = SQL_SQLITE then
		return sqlite_exec(db[2], sql, params)
	end if
	return pg_exec(db[2], sql, params)
end function

--**
-- runs a query and returns all its rows.
--
-- Parameters:
--   # ##db## : a database from [[:sql_open]]
--   # ##sql## : a sequence, one SQL statement
--   # ##params## : an object, the values of the parameters: a sequence or a map
--   # ##form## : ##SQL_ROWS## (the default) or ##SQL_MAPS##
--
-- Returns:
--   A **sequence** of rows, which is empty if there are none, or an error value.
--   A row is a sequence of values, or a map if ##form## is ##SQL_MAPS##.
--
-- Example 1:
-- <eucode>
-- for row in sql_must(sql_query(db, "select * from friend", {}, SQL_MAPS)) do
--     puts(1, $"{row["name"]} is {row["age"]}\n")
-- end for
-- </eucode>
--
-- See Also:
--   [[:sql_value]], [[:sql_exec]], [[:sql_all]]

public function sql_query(object db, sequence sql, object params = {}, integer form = SQL_ROWS)
	if kind(db, "sql_query") = SQL_SQLITE then
		return sqlite_query(db[2], sql, params, form)
	end if
	return pg_query(db[2], sql, params, form)
end function

--**
-- runs a query and returns one value: the first column of the first row.
--
-- Parameters:
--   # ##db## : a database from [[:sql_open]]
--   # ##sql## : a sequence, one SQL statement
--   # ##params## : an object, the values of the parameters: a sequence or a map
--   # ##default## : an object to return if there are no rows
--
-- Returns:
--   An **object**, the value, or ##default##, or an error value.
--
-- Example 1:
-- <eucode>
-- ? sql_value(db, "select count(*) from friend")
-- object id = sql_must(sql_value(db, "insert into note (body) values (?) returning id", {"Buy milk"}))
-- </eucode>
--
-- See Also:
--   [[:sql_query]]

public function sql_value(object db, sequence sql, object params = {}, object default = SQL_NULL)
	if kind(db, "sql_value") = SQL_SQLITE then
		return sqlite_value(db[2], sql, params, default)
	end if
	return pg_value(db[2], sql, params, default)
end function

--****
-- === Transactions
--
-- The changes in a transaction are made all together or not at all, even if the
-- power fails in the middle. After an error in one, call [[:sql_rollback]]: PostgreSQL does
-- nothing else until then.

--**
-- starts a transaction.
--
-- Parameters:
--   # ##db## : a database from [[:sql_open]]
--
-- Returns:
--   An **object**, 0, or an error value.
--
-- Example 1:
-- <eucode>
-- sql_must(sql_begin(db))
-- object a = sql_exec(db, "update account set money = money - 50 where name = 'Ann'")
-- object b = sql_exec(db, "update account set money = money + 50 where name = 'Bo'")
-- if sql_is_error(a) or sql_is_error(b) then
--     sql_must(sql_rollback(db))
-- else
--     sql_must(sql_commit(db))
-- end if
-- </eucode>
--
-- See Also:
--   [[:sql_commit]], [[:sql_rollback]], [[:sql_in_transaction]]

public function sql_begin(object db)
	if kind(db, "sql_begin") = SQL_SQLITE then
		return sqlite_begin(db[2])
	end if
	return pg_begin(db[2])
end function

--**
-- ends a transaction and keeps its changes.
--
-- Parameters:
--   # ##db## : a database from [[:sql_open]]
--
-- Returns:
--   An **object**, 0, or an error value.
--
-- See Also:
--   [[:sql_begin]], [[:sql_rollback]]

public function sql_commit(object db)
	if kind(db, "sql_commit") = SQL_SQLITE then
		return sqlite_commit(db[2])
	end if
	return pg_commit(db[2])
end function

--**
-- ends a transaction and undoes its changes.
--
-- Parameters:
--   # ##db## : a database from [[:sql_open]]
--
-- Returns:
--   An **object**, 0, or an error value.
--
-- See Also:
--   [[:sql_begin]], [[:sql_commit]]

public function sql_rollback(object db)
	if kind(db, "sql_rollback") = SQL_SQLITE then
		return sqlite_rollback(db[2])
	end if
	return pg_rollback(db[2])
end function

--**
-- tells whether a transaction is open.
--
-- Parameters:
--   # ##db## : a database from [[:sql_open]]
--
-- Returns:
--   An **integer**, 1 or 0.

public function sql_in_transaction(object db)
	if kind(db, "sql_in_transaction") = SQL_SQLITE then
		return sqlite_in_transaction(db[2])
	end if
	return pg_in_transaction(db[2])
end function

--****
-- === Prepared Statements
--
-- A prepared statement is quicker if it runs many times with other values. It is also the way
-- to get rows one at a time.

--**
-- prepares one SQL statement.
--
-- Parameters:
--   # ##db## : a database from [[:sql_open]]
--   # ##sql## : a sequence, one SQL statement
--
-- Returns:
--   An **object** that stands for the statement, or an error value.
--
-- Example 1:
-- <eucode>
-- object add = sql_must(sql_prepare(db, "insert into friend values (?, ?)"))
-- sql_must(sql_begin(db))
-- for friend in friends do
--     sql_must(sql_run(add, friend))
-- end for
-- sql_must(sql_commit(db))
-- sql_finalize(add)
-- </eucode>
--
-- See Also:
--   [[:sql_run]], [[:sql_all]], [[:sql_bind]], [[:sql_next]], [[:sql_finalize]]

public function sql_prepare(object db, sequence sql)
	object x
	if kind(db, "sql_prepare") = SQL_SQLITE then
		x = sqlite_prepare(db[2], sql)
	else
		x = pg_prepare(db[2], sql)
	end if
	if sql_is_error(x) then
		return x
	end if
	return {db[1], x}
end function

--**
-- lets go of a prepared statement. [[:sql_close]] does this for all of them.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sql_prepare]]

public procedure sql_finalize(object stmt)
	if kind(stmt, "sql_finalize") = SQL_SQLITE then
		sqlite_finalize(stmt[2])
	else
		pg_finalize(stmt[2])
	end if
end procedure

--**
-- runs a prepared statement that returns no rows.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sql_prepare]]
--   # ##params## : an object, the values of the parameters: a sequence or a map
--
-- Returns:
--   An **object**, the number of rows that were changed, or an error value.
--
-- See Also:
--   [[:sql_exec]]

public function sql_run(object stmt, object params = {})
	if kind(stmt, "sql_run") = SQL_SQLITE then
		return sqlite_run(stmt[2], params)
	end if
	return pg_run(stmt[2], params)
end function

--**
-- runs a prepared query and returns all its rows.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sql_prepare]]
--   # ##params## : an object, the values of the parameters: a sequence or a map
--   # ##form## : ##SQL_ROWS## (the default) or ##SQL_MAPS##
--
-- Returns:
--   A **sequence** of rows, or an error value, as from [[:sql_query]].

public function sql_all(object stmt, object params = {}, integer form = SQL_ROWS)
	if kind(stmt, "sql_all") = SQL_SQLITE then
		return sqlite_all(stmt[2], params, form)
	end if
	return pg_all(stmt[2], params, form)
end function

--**
-- gives a prepared query its values, so that [[:sql_next]] returns its first
-- row next.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sql_prepare]]
--   # ##params## : an object, the values of the parameters: a sequence or a map
--
-- Returns:
--   An **object**, 0, or an error value.

public function sql_bind(object stmt, object params = {})
	if kind(stmt, "sql_bind") = SQL_SQLITE then
		return sqlite_bind(stmt[2], params)
	end if
	return pg_bind(stmt[2], params)
end function

--**
-- returns the next row of a prepared query.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sql_prepare]]
--   # ##form## : ##SQL_ROWS## (the default) or ##SQL_MAPS##
--
-- Returns:
--   An **object**: a row, as from [[:sql_query]], or 0 after the last one, or
--   an error value.
--
-- Example 1:
-- <eucode>
-- object stmt = sql_must(sql_prepare(db, "select name, age from friend where age > ?"))
-- sql_must(sql_bind(stmt, {30}))
-- while 1 do
--     object row = sql_must(sql_next(stmt))
--     if atom(row) then
--         exit
--     end if
--     puts(1, $"{row[1]} is {row[2]}\n")
-- end while
-- sql_finalize(stmt)
-- </eucode>

public function sql_next(object stmt, integer form = SQL_ROWS)
	if kind(stmt, "sql_next") = SQL_SQLITE then
		return sqlite_next(stmt[2], form)
	end if
	return pg_next(stmt[2], form)
end function

--**
-- returns the names of the columns of a prepared query.
--
-- Parameters:
--   # ##stmt## : a statement from [[:sql_prepare]]
--
-- Returns:
--   A **sequence** of names. It is empty if the statement returns no rows.

public function sql_columns(object stmt)
	if kind(stmt, "sql_columns") = SQL_SQLITE then
		return sqlite_columns(stmt[2])
	end if
	return pg_columns(stmt[2])
end function

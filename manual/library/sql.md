<!-- Made from include/std/sql.e by source/make_library.neu: change the comments there -->
# SQLite or PostgreSQL

```euphoria
include std/sql.e
```

Its namespace is `sql`.

With it you also have [`std/sqlcommon.e`].

One way to use both databases: the same program keeps its data in a file, with SQLite, or on
a server, with PostgreSQL. Which one depends only on the name that [`sql_open`] is given.

```euphoria
include std/sql.e

object db = sql_must(sql_open("friends.db"))      -- SQLite, or
-- object db = sql_must(sql_open("postgres://ann@localhost/shop"))

sql_must(sql_exec(db, "create table if not exists friend (name text, age int)"))
sql_must(sql_exec(db, "insert into friend values (?, ?)", {"Ann", 31}))
for row in sql_must(sql_query(db, "select name, age from friend where age > ?", {30})) do
    puts(1, $"{row[1]} is {row[2]}\n")
end for
sql_close(db)
```

Values, parameters with `?` or `:name`, and error values are as in [SQLite databases]
and [PostgreSQL databases], which tell more. PostgreSQL needs its library libpq.

A program made with `neuc` that uses this file has SQLite in it. One that only needs one
of the two databases is better off with `std/sqlite.e` or `std/postgres.e`.

- [What Differs](#what-differs)
- [Constants](#constants)
- [Opening and Closing](#opening-and-closing): [`sql_open`](#sql_open), [`sql_close`](#sql_close), [`sql_kind`](#sql_kind)
- [Errors and Special Values](#errors-and-special-values): [`sql_is_error`](#sql_is_error), [`sql_must`](#sql_must), [`sql_problem`](#sql_problem), [`sql_blob`](#sql_blob)
- [Running SQL](#running-sql): [`sql_exec`](#sql_exec), [`sql_query`](#sql_query), [`sql_value`](#sql_value)
- [Transactions](#transactions): [`sql_begin`](#sql_begin), [`sql_commit`](#sql_commit), [`sql_rollback`](#sql_rollback), [`sql_in_transaction`](#sql_in_transaction)
- [Prepared Statements](#prepared-statements): [`sql_prepare`](#sql_prepare), [`sql_finalize`](#sql_finalize), [`sql_run`](#sql_run), [`sql_all`](#sql_all), [`sql_bind`](#sql_bind), [`sql_next`](#sql_next), [`sql_columns`](#sql_columns)

## What Differs

The functions are the same for both databases, but their SQL is not in all things:

| For | SQLite | PostgreSQL |
| --- | --- | --- |
| a number for each row | `id integer primary key` | `id int generated always as identity primary key` |
| the time now, as text | `datetime('now')` | `now()::text` |
| bytes | `blob` | `bytea` |
| find a word in any case | `body like '%milk%'` | `body ilike '%milk%'` |
| the number of a row that was not inserted | is used again | is skipped |
| a transaction in which a statement failed | goes on | can only be undone |

- [`sql_kind`] tells which database it is, for the few places where that matters.
- To learn the number of a new row, end the `insert` with `returning id` and use
  [`sql_value`]: both databases know that.
- `on conflict ... do update`, `with`, window functions and `limit ... offset` are the same.
- SQLite stores any kind of value in any column. PostgreSQL wants the column's own type:
  a text where a number belongs is an error.
- While PostgreSQL works, other tasks run. SQLite holds them up.

## Constants

Which database it is:

`SQL_SQLITE`, `SQL_POSTGRES`

What went wrong, from [`sql_problem`]:

| Name | Meaning |
| --- | --- |
| `SQL_OTHER` | Something else |
| `SQL_UNIQUE` | A value of a `unique` column or primary key exists already |
| `SQL_FOREIGN_KEY` | A foreign key refers to a row that does not exist |
| `SQL_NOT_NULL` | A `not null` column would be NULL |
| `SQL_CHECK` | A `check` failed |
| `SQL_TRY_AGAIN` | Another program is in the way: try the transaction again |
| `SQL_CANNOT_CONNECT` | The database cannot be opened, or the connection to it is lost |

## Opening and Closing

### sql_open

```euphoria
function sql_open(sequence name)
```

Opens a database.

**Parameters:**

- `name`: a sequence. If it begins with `postgres://` or `postgresql://`, it is the
  address of a PostgreSQL database (see [`pg_open`]). Otherwise it is the name of the file of
  an SQLite database, which is made if there is none (see [`sqlite_open`]).

**Returns:** An object that stands for the database, or an error value.

**Example:**

```euphoria
object place = getenv("DATABASE_URL")
if atom(place) then
    place = "shop.db"
end if
object db = sql_must(sql_open(place))
```

**See also:** [`sql_close`], [`sql_must`]

### sql_close

```euphoria
procedure sql_close(object db)
```

Closes a database, and its prepared statements with it. A transaction that was not
committed is undone.

**Parameters:**

- `db`: a database from [`sql_open`]

### sql_kind

```euphoria
function sql_kind(object db)
```

Tells which database it is.

**Parameters:**

- `db`: a database from [`sql_open`]

**Returns:** An integer, `SQL_SQLITE` or `SQL_POSTGRES`.

**Example:**

```euphoria
sequence number = "integer primary key"
if sql_kind(db) = SQL_POSTGRES then
    number = "int generated always as identity primary key"
end if
sql_must(sql_exec(db, $"create table if not exists note (id {number}, body text)"))
```

## Errors and Special Values

### sql_is_error

```euphoria
function sql_is_error(object x)
```

Tells whether a result is an error value.

**Parameters:**

- `x`: any object

**Returns:** An integer, 1 if `x` is `{SQL_ERROR, code, message}`, else 0. The code is SQLite's or
PostgreSQL's own. [`sql_problem`] is the same for both.

**See also:** [`sql_must`], [`sql_problem`]

### sql_must

```euphoria
function sql_must(object x)
```

Stops the program if a result is an error value.

**Parameters:**

- `x`: any object, the result of one of the other functions

**Returns:** An object, `x` itself, if it is not an error value.

The program stops as it does for [`crash`], so `try` and `catch`
can deal with it.

**See also:** [`sql_is_error`]

### sql_problem

```euphoria
function sql_problem(object x)
```

Tells what kind of error it is, in the same way for both databases.

**Parameters:**

- `x`: an error value

**Returns:** An integer, one of the constants above, such as `SQL_UNIQUE`. 0 if `x` is not an
error value.

**Example:**

```euphoria
object n = sql_exec(db, "insert into friend (id, name) values (?, ?)", {7, "Ann"})
if sql_problem(n) = SQL_UNIQUE then
    puts(1, "There is a friend with that number already.\n")
else
    sql_must(n)
end if
```

### sql_blob

```euphoria
function sql_blob(sequence bytes)
```

Makes a blob, to store bytes that are not text.

**Parameters:**

- `bytes`: a sequence of integers from 0 to 255

**Returns:** A sequence, `{SQL_BLOB, bytes}`. A blob in a row has this form too: its
bytes are `value[2]`.

## Running SQL

### sql_exec

```euphoria
function sql_exec(object db, sequence sql, object params = {})
```

Runs SQL that returns no rows.

**Parameters:**

- `db`: a database from [`sql_open`]
- `sql`: a sequence, the SQL. Without parameters it can have several
  statements, with a semicolon after each.
- `params`: an object, the values of the parameters: a sequence or a map

**Returns:** An object, the number of rows that were inserted, updated or deleted, or an
error value.

If one of several statements fails, SQLite keeps what those before it did, and PostgreSQL
does not. In a transaction both undo it.

**See also:** [`sql_query`], [`sql_value`], [`sql_run`]

### sql_query

```euphoria
function sql_query(object db, sequence sql, object params = {}, integer form = SQL_ROWS)
```

Runs a query and returns all its rows.

**Parameters:**

- `db`: a database from [`sql_open`]
- `sql`: a sequence, one SQL statement
- `params`: an object, the values of the parameters: a sequence or a map
- `form`: `SQL_ROWS` (the default) or `SQL_MAPS`

**Returns:** A sequence of rows, which is empty if there are none, or an error value.
A row is a sequence of values, or a map if `form` is `SQL_MAPS`.

**Example:**

```euphoria
for row in sql_must(sql_query(db, "select * from friend", {}, SQL_MAPS)) do
    puts(1, $"{row["name"]} is {row["age"]}\n")
end for
```

**See also:** [`sql_value`], [`sql_exec`], [`sql_all`]

### sql_value

```euphoria
function sql_value(object db, sequence sql, object params = {}, object default = SQL_NULL)
```

Runs a query and returns one value: the first column of the first row.

**Parameters:**

- `db`: a database from [`sql_open`]
- `sql`: a sequence, one SQL statement
- `params`: an object, the values of the parameters: a sequence or a map
- `default`: an object to return if there are no rows

**Returns:** An object, the value, or `default`, or an error value.

**Example:**

```euphoria
? sql_value(db, "select count(*) from friend")
object id = sql_must(sql_value(db, "insert into note (body) values (?) returning id", {"Buy milk"}))
```

**See also:** [`sql_query`]

## Transactions

The changes in a transaction are made all together or not at all, even if the
power fails in the middle. After an error in one, call [`sql_rollback`]: PostgreSQL does
nothing else until then.

### sql_begin

```euphoria
function sql_begin(object db)
```

Starts a transaction.

**Parameters:**

- `db`: a database from [`sql_open`]

**Returns:** An object, 0, or an error value.

**Example:**

```euphoria
sql_must(sql_begin(db))
object a = sql_exec(db, "update account set money = money - 50 where name = 'Ann'")
object b = sql_exec(db, "update account set money = money + 50 where name = 'Bo'")
if sql_is_error(a) or sql_is_error(b) then
    sql_must(sql_rollback(db))
else
    sql_must(sql_commit(db))
end if
```

**See also:** [`sql_commit`], [`sql_rollback`], [`sql_in_transaction`]

### sql_commit

```euphoria
function sql_commit(object db)
```

Ends a transaction and keeps its changes.

**Parameters:**

- `db`: a database from [`sql_open`]

**Returns:** An object, 0, or an error value.

**See also:** [`sql_begin`], [`sql_rollback`]

### sql_rollback

```euphoria
function sql_rollback(object db)
```

Ends a transaction and undoes its changes.

**Parameters:**

- `db`: a database from [`sql_open`]

**Returns:** An object, 0, or an error value.

**See also:** [`sql_begin`], [`sql_commit`]

### sql_in_transaction

```euphoria
function sql_in_transaction(object db)
```

Tells whether a transaction is open.

**Parameters:**

- `db`: a database from [`sql_open`]

**Returns:** An integer, 1 or 0.

## Prepared Statements

A prepared statement is quicker if it runs many times with other values. It is also the way
to get rows one at a time.

### sql_prepare

```euphoria
function sql_prepare(object db, sequence sql)
```

Prepares one SQL statement.

**Parameters:**

- `db`: a database from [`sql_open`]
- `sql`: a sequence, one SQL statement

**Returns:** An object that stands for the statement, or an error value.

**Example:**

```euphoria
object add = sql_must(sql_prepare(db, "insert into friend values (?, ?)"))
sql_must(sql_begin(db))
for friend in friends do
    sql_must(sql_run(add, friend))
end for
sql_must(sql_commit(db))
sql_finalize(add)
```

**See also:** [`sql_run`], [`sql_all`], [`sql_bind`], [`sql_next`], [`sql_finalize`]

### sql_finalize

```euphoria
procedure sql_finalize(object stmt)
```

Lets go of a prepared statement. [`sql_close`] does this for all of them.

**Parameters:**

- `stmt`: a statement from [`sql_prepare`]

### sql_run

```euphoria
function sql_run(object stmt, object params = {})
```

Runs a prepared statement that returns no rows.

**Parameters:**

- `stmt`: a statement from [`sql_prepare`]
- `params`: an object, the values of the parameters: a sequence or a map

**Returns:** An object, the number of rows that were changed, or an error value.

**See also:** [`sql_exec`]

### sql_all

```euphoria
function sql_all(object stmt, object params = {}, integer form = SQL_ROWS)
```

Runs a prepared query and returns all its rows.

**Parameters:**

- `stmt`: a statement from [`sql_prepare`]
- `params`: an object, the values of the parameters: a sequence or a map
- `form`: `SQL_ROWS` (the default) or `SQL_MAPS`

**Returns:** A sequence of rows, or an error value, as from [`sql_query`].

### sql_bind

```euphoria
function sql_bind(object stmt, object params = {})
```

Gives a prepared query its values, so that [`sql_next`] returns its first
row next.

**Parameters:**

- `stmt`: a statement from [`sql_prepare`]
- `params`: an object, the values of the parameters: a sequence or a map

**Returns:** An object, 0, or an error value.

### sql_next

```euphoria
function sql_next(object stmt, integer form = SQL_ROWS)
```

Returns the next row of a prepared query.

**Parameters:**

- `stmt`: a statement from [`sql_prepare`]
- `form`: `SQL_ROWS` (the default) or `SQL_MAPS`

**Returns:** An object: a row, as from [`sql_query`], or 0 after the last one, or
an error value.

**Example:**

```euphoria
object stmt = sql_must(sql_prepare(db, "select name, age from friend where age > ?"))
sql_must(sql_bind(stmt, {30}))
while 1 do
    object row = sql_must(sql_next(stmt))
    if atom(row) then
        exit
    end if
    puts(1, $"{row[1]} is {row[2]}\n")
end while
sql_finalize(stmt)
```

### sql_columns

```euphoria
function sql_columns(object stmt)
```

Returns the names of the columns of a prepared query.

**Parameters:**

- `stmt`: a statement from [`sql_prepare`]

**Returns:** A sequence of names. It is empty if the statement returns no rows.

[PostgreSQL databases]: postgres.md#postgresql-databases
[SQLite databases]: sqlite.md#sqlite-databases
[`crash`]: error.md#crash
[`pg_open`]: postgres.md#pg_open
[`sql_all`]: #sql_all
[`sql_begin`]: #sql_begin
[`sql_bind`]: #sql_bind
[`sql_close`]: #sql_close
[`sql_commit`]: #sql_commit
[`sql_exec`]: #sql_exec
[`sql_finalize`]: #sql_finalize
[`sql_in_transaction`]: #sql_in_transaction
[`sql_is_error`]: #sql_is_error
[`sql_kind`]: #sql_kind
[`sql_must`]: #sql_must
[`sql_next`]: #sql_next
[`sql_open`]: #sql_open
[`sql_prepare`]: #sql_prepare
[`sql_problem`]: #sql_problem
[`sql_query`]: #sql_query
[`sql_rollback`]: #sql_rollback
[`sql_run`]: #sql_run
[`sql_value`]: #sql_value
[`sqlite_open`]: sqlite.md#sqlite_open
[`std/sqlcommon.e`]: sqlcommon.md

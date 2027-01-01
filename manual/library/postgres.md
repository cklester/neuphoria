<!-- Made from include/std/postgres.e by source/make_library.neu: change the comments there -->
# PostgreSQL databases

```euphoria
include std/postgres.e
```

Its namespace is `postgres`.

With it you also have [`std/sqlcommon.e`].

[PostgreSQL](https://www.postgresql.org/) is a database server, which many
programs on many computers can use at the same time. The functions here are like those
of [SQLite databases]. To write one program for both, use
[SQLite or PostgreSQL].

This file uses PostgreSQL's own C library, **libpq**, which is not part of Neuphoria:

- Linux: the package is called `libpq5` or `postgresql-libs`.
- macOS: `brew install libpq`, or [Postgres.app](https://postgresapp.com/).
- Windows: the [installer](https://www.postgresql.org/download/windows/) of PostgreSQL
  brings it. Its "Command Line Tools" are enough. A `libpq.dll` next to your program or
  on the PATH works too.

Without libpq a program that includes this file still starts: [`pg_available`] returns
0, and [`pg_open`] an error value.

```euphoria
include std/postgres.e

object db = pg_open("postgres://ann:secret@localhost/shop")
if pg_is_error(db) then
    puts(2, db[3] & '\n')
    abort(1)
end if

pg_must(pg_exec(db, "create table if not exists friend (name text, age int)"))
pg_must(pg_exec(db, "insert into friend values (?, ?)", {"Ann", 31}))

for row in pg_must(pg_query(db, "select name, age from friend where age > ?", {30})) do
    puts(1, $"{row[1]} is {row[2]}\n")
end for
pg_close(db)
```

- [Values](#values)
- [Parameters](#parameters)
- [Errors](#errors)
- [Tasks](#tasks)
- [Constants](#constants)
- [Opening and Closing](#opening-and-closing): [`pg_available`](#pg_available), [`pg_library`](#pg_library), [`pg_open`](#pg_open), [`pg_close`](#pg_close), [`pg_timeout`](#pg_timeout), [`pg_version`](#pg_version), [`pg_library_version`](#pg_library_version)
- [Errors and Special Values](#errors-and-special-values): [`pg_is_error`](#pg_is_error), [`pg_must`](#pg_must), [`pg_blob`](#pg_blob), [`pg_list`](#pg_list)
- [Running SQL](#running-sql): [`pg_exec`](#pg_exec), [`pg_query`](#pg_query), [`pg_value`](#pg_value)
- [Transactions](#transactions): [`pg_begin`](#pg_begin), [`pg_commit`](#pg_commit), [`pg_rollback`](#pg_rollback), [`pg_in_transaction`](#pg_in_transaction)
- [Prepared Statements](#prepared-statements): [`pg_prepare`](#pg_prepare), [`pg_finalize`](#pg_finalize), [`pg_run`](#pg_run), [`pg_all`](#pg_all), [`pg_bind`](#pg_bind), [`pg_next`](#pg_next), [`pg_columns`](#pg_columns)

## Values

| PostgreSQL | Neuphoria |
| --- | --- |
| smallint, integer, bigint | an integer |
| real, double precision, numeric | an atom |
| boolean | 1 or 0 |
| text, varchar, char | text: a sequence of characters |
| bytea | `{SQL_BLOB, bytes}`, from [`pg_blob`] |
| a list of these, such as `integer[]` | a sequence; to give one, use [`pg_list`] |
| NULL | `SQL_NULL` |
| anything else: dates, uuid, json and so on | text, as PostgreSQL writes it |

- **Compare with** `equal()`. `SQL_NULL` is a sequence, so that it is
  never mistaken for 0 or an empty text: write `if equal(v, SQL_NULL) then`.
- An atom has about 16 digits. For every digit of a longer `numeric`, get it as text:
  `select price::text`.
- [`json_parse`] reads a `json` or `jsonb` value, and [`json_text`] makes the text to
  store in one.

## Parameters

Give values to a statement as parameters, not by putting them in the SQL
text. Then a quote in a name does no harm, and nobody can slip SQL of their
own into your program.

Each `?` in the SQL takes the next value of a sequence. `$1`, `$2` and so on, as
PostgreSQL has them, take a value by its number. A name such as `:age` takes its value
from a map:

```euphoria
pg_exec(db, "insert into friend values (?, ?)", {"Ann", 31})
pg_exec(db, "insert into friend values (:name, :age)", {"name" => "Bo", "age" => 27})
```

- One text is a sequence with that text in it: `{"Ann"}`, not `"Ann"`,
  which would be three numbers.
- PostgreSQL works out the type of a parameter from what is around it. Where it cannot,
  it says so, or takes it for text, as in `select ?`. Then write the type:
  `select ?::int`.
- PostgreSQL has operators with a question mark, for `jsonb`. Write it twice:
  `where data ?? 'name'`.

## Errors

A function that can fail returns an **error value** when it does:
`{SQL_ERROR, code, message}`. [`pg_is_error`] tells it from a
result. `message` says what went wrong. `code` is a text of five characters, one of
PostgreSQL's [error codes](https://www.postgresql.org/docs/current/errcodes-appendix.html).

[`pg_must`] is for a program that cannot go on without the result: it
stops the program with the message if there was an error, and otherwise returns the
result. Use one or the other. A call whose result is ignored fails in silence.

A mistake in the program itself, such as using a database after closing it,
always stops the program.

## Tasks

While a statement waits for the server, other tasks run (see [Jobs in the background]). A
connection does one statement at a time, so tasks that use the same one take turns. For
real speed, and whenever a task has a transaction, give each task a connection of its own.

If a job is cancelled while it waits for a statement, the statement is cancelled as well, and
its error value has the code `PG_CANCELLED`.

## Constants

Some of the codes in an error value:

| Name | Meaning |
| --- | --- |
| `PG_NO_LIBRARY` | libpq was not found. (This code is not one of PostgreSQL's.) |
| `PG_CANNOT_CONNECT` | The server cannot be reached, or did not answer in time |
| `PG_DISCONNECTED` | The connection to the server is lost |
| `PG_WRONG_PASSWORD` | Wrong name or password |
| `PG_NO_DATABASE` | There is no such database |
| `PG_SYNTAX_ERROR` | The SQL is not right |
| `PG_NO_TABLE` | There is no such table |
| `PG_NO_COLUMN` | There is no such column |
| `PG_BAD_VALUE` | A value has the wrong form for its type |
| `PG_BAD_PARAMETER` | Too many or too few parameters, or one that cannot be stored |
| `PG_NOT_NULL` | A `not null` column would be NULL |
| `PG_FOREIGN_KEY` | A foreign key refers to a row that does not exist |
| `PG_UNIQUE` | A value of a `unique` column or primary key exists already |
| `PG_CHECK` | A `check` failed |
| `PG_FAILED_TRANSACTION` | A statement of this transaction failed before, so it can only be undone |
| `PG_TRY_AGAIN` | Two transactions got in each other's way: do this one again |
| `PG_DEADLOCK` | Two transactions waited for each other: do this one again |
| `PG_CANCELLED` | The statement was cancelled, or took longer than [`pg_timeout`] allows |

## Opening and Closing

### pg_available

```euphoria
function pg_available()
```

Tells whether libpq was found, so that databases can be opened.

**Returns:** An integer, 1 if it was, else 0.

**See also:** [`pg_library`]

### pg_library

```euphoria
function pg_library(sequence file)
```

Tells where libpq is, if it is not in one of the usual places.

**Parameters:**

- `file`: a sequence, the name of the library, with its path

**Returns:** An integer, 1 if it can be used, else 0.

Call this before all else. Once libpq was found, it stays the same.

### pg_open

```euphoria
function pg_open(sequence address, atom timeout = 30)
```

Connects to a database.

**Parameters:**

- `address`: a sequence: where the server and the database are, and who you are. It has
  one of the two forms of
  [libpq](https://www.postgresql.org/docs/current/libpq-connect.html#LIBPQ-CONNSTRING):
  `"postgres://name:password@host:5432/database"` or
  `"host=localhost dbname=shop user=ann"`
- `timeout`: an atom, the most seconds to wait for the server, or 0 for no limit

**Returns:** An object, a number that stands for the database, or an error value.

- What the address leaves out comes from the environment variables of PostgreSQL, such as
  `PGHOST` and `PGUSER`. So does all of it if it is `""`.
- Do not put a password in the program. Keep it in the environment variable
  `PGPASSWORD`, or in PostgreSQL's
  [password file](https://www.postgresql.org/docs/current/libpq-pgpass.html).
- In an address that starts with `postgres://`, a character such as `@` or `/` in a
  password is written as `%40` or `%2F`: see `url:encode`.
- The connection is encrypted if the server can do that. Over the internet, demand it, and
  that it is the right server: add `?sslmode=verify-full` to the address.
- Finding the address of a host by its name holds up other tasks.

**Example:**

```euphoria
object db = pg_open("postgres://ann@localhost/shop")
if pg_is_error(db) then
    puts(2, db[3] & '\n')
    abort(1)
end if
```

**See also:** [`pg_close`], [`pg_must`]

### pg_close

```euphoria
procedure pg_close(object db)
```

Closes a database, and its prepared statements with it.

**Parameters:**

- `db`: a database from [`pg_open`]

A transaction that was not committed is undone.

**See also:** [`pg_open`]

### pg_timeout

```euphoria
function pg_timeout(object db, atom seconds)
```

Sets how long a statement may take.

**Parameters:**

- `db`: a database from [`pg_open`]
- `seconds`: an atom, the longest time, or 0 for no limit, as it is at first

**Returns:** An object, 0, or an error value.

A statement that takes longer is stopped, and returns an error value with the code
`PG_CANCELLED`.

### pg_version

```euphoria
function pg_version(object db)
```

Tells which version of PostgreSQL the server has.

**Parameters:**

- `db`: a database from [`pg_open`]

**Returns:** A sequence, such as `"17.2"`.

### pg_library_version

```euphoria
function pg_library_version()
```

Tells which version of libpq was found.

**Returns:** A sequence, such as `"17.2"`, or `""` if there is none.

## Errors and Special Values

### pg_is_error

```euphoria
function pg_is_error(object x)
```

Tells whether a result is an error value.

**Parameters:**

- `x`: any object

**Returns:** An integer, 1 if `x` is `{SQL_ERROR, code, message}`, else 0.

**Example:**

```euphoria
object n = pg_exec(db, "insert into friend (id, name) values (?, ?)", {7, "Ann"})
if pg_is_error(n) then
    if equal(n[2], PG_UNIQUE) then
        puts(1, "There is a friend with that number already.\n")
    else
        puts(1, n[3] & '\n')
    end if
end if
```

**See also:** [`pg_must`]

### pg_must

```euphoria
function pg_must(object x)
```

Stops the program if a result is an error value.

**Parameters:**

- `x`: any object, the result of one of the other functions

**Returns:** An object, `x` itself, if it is not an error value.

The program stops as it does for [`crash`], so `try` and `catch`
can deal with it. The message has the code in it.

**Example:**

```euphoria
atom db = pg_must(pg_open("postgres://ann@localhost/shop"))
pg_must(pg_exec(db, "delete from friend where age < 18"))
```

**See also:** [`pg_is_error`]

### pg_blob

```euphoria
function pg_blob(sequence bytes)
```

Makes a blob, to store bytes that are not text.

**Parameters:**

- `bytes`: a sequence of integers from 0 to 255

**Returns:** A sequence, `{SQL_BLOB, bytes}`. A `bytea` value in a row has this form too: its
bytes are `value[2]`.

### pg_list

```euphoria
function pg_list(sequence elements)
```

Makes a list to give to a statement as one value.

**Parameters:**

- `elements`: a sequence of numbers, texts and `SQL_NULL`

**Returns:** A sequence, `{SQL_LIST, elements}`. In a row that you get, a list is just a
sequence.

**Example:**

```euphoria
sequence rows = pg_must(pg_query(db, "select * from friend where name = any(?)",
    {pg_list({"Ann", "Bo"})}))
```

## Running SQL

### pg_exec

```euphoria
function pg_exec(object db, sequence sql, object params = {})
```

Runs SQL that returns no rows.

**Parameters:**

- `db`: a database from [`pg_open`]
- `sql`: a sequence, the SQL. Without parameters it can have several
  statements, with a semicolon after each.
- `params`: an object, the values of the parameters: a sequence or a map

**Returns:** An object, the number of rows that were inserted, updated or deleted, or an
error value.

- If one of several statements fails, none of them is done, unless they have transactions of
  their own.
- If the SQL does return rows, they are ignored.

**Example:**

```euphoria
integer n = pg_must(pg_exec(db, "update friend set age = age + 1 where name = ?", {"Ann"}))
puts(1, $"{n} changed\n")
```

**See also:** [`pg_query`], [`pg_run`]

### pg_query

```euphoria
function pg_query(object db, sequence sql, object params = {}, integer form = SQL_ROWS)
```

Runs a query and returns all its rows.

**Parameters:**

- `db`: a database from [`pg_open`]
- `sql`: a sequence, one SQL statement
- `params`: an object, the values of the parameters: a sequence or a map
- `form`: `SQL_ROWS` (the default) or `SQL_MAPS`

**Returns:** A sequence of rows, which is empty if there are none, or an error value.
A row is a sequence of values, or a map if `form` is `SQL_MAPS`.

- To go through more rows than fit in memory, use [`pg_prepare`] and
  [`pg_next`].
- In a map, if two columns have the same name, the last one counts. Name them with
  `as` in the SQL.

**Example:**

```euphoria
for row in pg_must(pg_query(db, "select * from friend", {}, SQL_MAPS)) do
    puts(1, $"{row["name"]} is {row["age"]}\n")
end for
```

**See also:** [`pg_value`], [`pg_exec`], [`pg_all`]

### pg_value

```euphoria
function pg_value(object db, sequence sql, object params = {}, object default = SQL_NULL)
```

Runs a query and returns one value: the first column of the first row.

**Parameters:**

- `db`: a database from [`pg_open`]
- `sql`: a sequence, one SQL statement
- `params`: an object, the values of the parameters: a sequence or a map
- `default`: an object to return if there are no rows

**Returns:** An object, the value, or `default`, or an error value.

This is also how to learn the number that PostgreSQL gave to a new row: end the `insert`
with `returning id`.

**Example:**

```euphoria
pg_must(pg_exec(db, """
    create table note (id int generated always as identity primary key, body text)"""))
? pg_value(db, "insert into note (body) values (?) returning id", {"Buy milk"})  -- 1
? pg_value(db, "select count(*) from note")  -- 1
```

**See also:** [`pg_query`]

## Transactions

The changes in a transaction are made all together or not at all, even if the
power fails in the middle.

```euphoria
pg_must(pg_begin(db))
object a = pg_exec(db, "update account set money = money - 50 where name = 'Ann'")
object b = pg_exec(db, "update account set money = money + 50 where name = 'Bo'")
if pg_is_error(a) or pg_is_error(b) then
    pg_must(pg_rollback(db))
else
    pg_must(pg_commit(db))
end if
```

Once a statement in a transaction fails, PostgreSQL refuses all others until
[`pg_rollback`]. (SQLite goes on.)

### pg_begin

```euphoria
function pg_begin(object db)
```

Starts a transaction.

**Parameters:**

- `db`: a database from [`pg_open`]

**Returns:** An object, 0, or an error value.

Transactions do not nest: this is an error value while one is open. SQL's `savepoint`
does.

**See also:** [`pg_commit`], [`pg_rollback`], [`pg_in_transaction`]

### pg_commit

```euphoria
function pg_commit(object db)
```

Ends a transaction and keeps its changes.

**Parameters:**

- `db`: a database from [`pg_open`]

**Returns:** An object, 0, or an error value. If a statement in the transaction failed, nothing is
kept, and the error value has the code `PG_FAILED_TRANSACTION`.

Either way the transaction is over.

**See also:** [`pg_begin`], [`pg_rollback`]

### pg_rollback

```euphoria
function pg_rollback(object db)
```

Ends a transaction and undoes its changes.

**Parameters:**

- `db`: a database from [`pg_open`]

**Returns:** An object, 0, or an error value.

**See also:** [`pg_begin`], [`pg_commit`]

### pg_in_transaction

```euphoria
function pg_in_transaction(object db)
```

Tells whether a transaction is open.

**Parameters:**

- `db`: a database from [`pg_open`]

**Returns:** An integer, 1 or 0. It is 1 for a transaction that has failed, too.

## Prepared Statements

PostgreSQL reads SQL and works out a plan before it runs it. A prepared statement
does that once, however often it runs with other values. It is also the way to get
rows one at a time.

```euphoria
atom add = pg_must(pg_prepare(db, "insert into friend values (?, ?)"))
pg_must(pg_begin(db))
for friend in friends do
    pg_must(pg_run(add, friend))
end for
pg_must(pg_commit(db))
pg_finalize(add)
```

### pg_prepare

```euphoria
function pg_prepare(object db, sequence sql)
```

Prepares one SQL statement.

**Parameters:**

- `db`: a database from [`pg_open`]
- `sql`: a sequence, one SQL statement

**Returns:** An object, a number that stands for the statement, or an error value.

- The SQL has either names such as `:age`, or `?`, or `$1`.
- PostgreSQL works out the types of the parameters now. If one stands for a whole number, a
  value such as 2.5 is an error later.

**See also:** [`pg_run`], [`pg_all`], [`pg_bind`], [`pg_next`],
[`pg_finalize`]

### pg_finalize

```euphoria
procedure pg_finalize(object stmt)
```

Lets go of a prepared statement.

**Parameters:**

- `stmt`: a statement from [`pg_prepare`]

[`pg_close`] does this for all statements of the database.

### pg_run

```euphoria
function pg_run(object stmt, object params = {})
```

Runs a prepared statement that returns no rows.

**Parameters:**

- `stmt`: a statement from [`pg_prepare`]
- `params`: an object, the values of the parameters: a sequence or a map

**Returns:** An object, the number of rows that were inserted, updated or deleted, or an
error value.

**See also:** [`pg_exec`]

### pg_all

```euphoria
function pg_all(object stmt, object params = {}, integer form = SQL_ROWS)
```

Runs a prepared query and returns all its rows.

**Parameters:**

- `stmt`: a statement from [`pg_prepare`]
- `params`: an object, the values of the parameters: a sequence or a map
- `form`: `SQL_ROWS` (the default) or `SQL_MAPS`

**Returns:** A sequence of rows, or an error value, as from [`pg_query`].

### pg_bind

```euphoria
function pg_bind(object stmt, object params = {})
```

Gives a prepared query its values, so that [`pg_next`] returns its first
row next.

**Parameters:**

- `stmt`: a statement from [`pg_prepare`]
- `params`: an object, the values of the parameters: a sequence or a map

**Returns:** An object, 0, or an error value.

A query without parameters does not need this, except to start again.

### pg_next

```euphoria
function pg_next(object stmt, integer form = SQL_ROWS)
```

Returns the next row of a prepared query.

**Parameters:**

- `stmt`: a statement from [`pg_prepare`]
- `form`: `SQL_ROWS` (the default) or `SQL_MAPS`

**Returns:** An object: a row, as from [`pg_query`], or 0 after the last one, or
an error value.

Rows come from the server as they are needed. If the connection is used for something else
before the last one, the rest is fetched into memory first. So to change something for each
of a great many rows, use a second connection.

**Example:**

```euphoria
atom stmt = pg_must(pg_prepare(db, "select name, age from friend where age > ?"))
pg_must(pg_bind(stmt, {30}))
while 1 do
    object row = pg_must(pg_next(stmt))
    if atom(row) then
        exit
    end if
    puts(1, $"{row[1]} is {row[2]}\n")
end while
pg_finalize(stmt)
```

### pg_columns

```euphoria
function pg_columns(object stmt)
```

Returns the names of the columns of a prepared query.

**Parameters:**

- `stmt`: a statement from [`pg_prepare`]

**Returns:** A sequence of names, which is empty if the statement returns no rows, or an error value.

**Example:**

```euphoria
atom stmt = pg_must(pg_prepare(db, "select name, age * 2 as twice from friend"))
? pg_columns(stmt)  -- {"name", "twice"}
```

[Jobs in the background]: async.md#jobs-in-the-background
[SQLite databases]: sqlite.md#sqlite-databases
[SQLite or PostgreSQL]: sql.md#sqlite-or-postgresql
[`crash`]: error.md#crash
[`json_parse`]: json.md#json_parse
[`json_text`]: json.md#json_text
[`pg_all`]: #pg_all
[`pg_available`]: #pg_available
[`pg_begin`]: #pg_begin
[`pg_bind`]: #pg_bind
[`pg_blob`]: #pg_blob
[`pg_close`]: #pg_close
[`pg_commit`]: #pg_commit
[`pg_exec`]: #pg_exec
[`pg_finalize`]: #pg_finalize
[`pg_in_transaction`]: #pg_in_transaction
[`pg_is_error`]: #pg_is_error
[`pg_library`]: #pg_library
[`pg_list`]: #pg_list
[`pg_must`]: #pg_must
[`pg_next`]: #pg_next
[`pg_open`]: #pg_open
[`pg_prepare`]: #pg_prepare
[`pg_query`]: #pg_query
[`pg_rollback`]: #pg_rollback
[`pg_run`]: #pg_run
[`pg_timeout`]: #pg_timeout
[`pg_value`]: #pg_value
[`std/sqlcommon.e`]: sqlcommon.md

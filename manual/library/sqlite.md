<!-- Made from include/std/sqlite.e by source/make_library.neu: change the comments there -->
# SQLite databases

```euphoria
include std/sqlite.e
```

Its namespace is `sqlite`.

With it you also have [`std/sqlcommon.e`].

[SQLite](https://sqlite.org/) keeps a whole SQL database in one file, with
no server to install or start. It is part of Neuphoria, so there is nothing
to download either. A program made with `neuc` has SQLite inside it if it
uses this file, and only then. [SQLite or PostgreSQL] has the same functions for a
database on a server too.

```euphoria
include std/sqlite.e

object db = sqlite_open("friends.db")
if sqlite_is_error(db) then
    puts(2, db[3] & '\n')
    abort(1)
end if

sqlite_must(sqlite_exec(db, "create table if not exists friend (name text, age int)"))
sqlite_must(sqlite_exec(db, "insert into friend values (?, ?)", {"Ann", 31}))

sequence rows = sqlite_must(sqlite_query(db, "select name, age from friend where age > ?", {30}))
for i = 1 to length(rows) do
    printf(1, "%s is %d\n", rows[i])
end for
sqlite_close(db)
```

- [Values](#values)
- [Parameters](#parameters)
- [Errors](#errors)
- [Good to know](#good-to-know)
- [Constants](#constants)
- [Opening and closing](#opening-and-closing): [`sqlite_open`](#sqlite_open), [`sqlite_close`](#sqlite_close), [`sqlite_timeout`](#sqlite_timeout), [`sqlite_version`](#sqlite_version)
- [Errors and special values](#errors-and-special-values): [`sqlite_is_error`](#sqlite_is_error), [`sqlite_must`](#sqlite_must), [`sqlite_blob`](#sqlite_blob)
- [Running SQL](#running-sql): [`sqlite_exec`](#sqlite_exec), [`sqlite_query`](#sqlite_query), [`sqlite_value`](#sqlite_value), [`sqlite_last_id`](#sqlite_last_id), [`sqlite_changes`](#sqlite_changes)
- [Transactions](#transactions): [`sqlite_begin`](#sqlite_begin), [`sqlite_commit`](#sqlite_commit), [`sqlite_rollback`](#sqlite_rollback), [`sqlite_in_transaction`](#sqlite_in_transaction)
- [Prepared statements](#prepared-statements): [`sqlite_prepare`](#sqlite_prepare), [`sqlite_finalize`](#sqlite_finalize), [`sqlite_run`](#sqlite_run), [`sqlite_all`](#sqlite_all), [`sqlite_bind`](#sqlite_bind), [`sqlite_next`](#sqlite_next), [`sqlite_columns`](#sqlite_columns)

## Values

| SQLite | Neuphoria |
| --- | --- |
| INTEGER | an integer |
| REAL | an atom |
| TEXT | text: a sequence of characters |
| BLOB | `{SQL_BLOB, bytes}`, from [`sqlite_blob`] |
| NULL | `SQL_NULL` |

- **Compare with** `equal()`. `SQL_NULL` is a sequence, so that it is
  never mistaken for 0 or an empty text: write `if equal(v, SQL_NULL) then`.
  It is the same as `JSON_NULL` of `std/json.e`.
- Text is in every language: SQLite stores it as UTF-8, and a program does not
  notice. Bytes that are not text, such as a picture, are a blob.
- A number with an integer's value is stored as an integer, however it was
  worked out, so 6/2 is stored as 3. In a column declared `real` SQLite
  makes it a REAL. Either way it comes back equal to what was stored.
- An integer in SQLite has 64 bits, and one in Neuphoria 63. An INTEGER
  beyond about 4.6e18 comes back as the nearest atom, which has about 16 digits.
  To have every digit, use text: `select cast(id as text)` to read, and
  `cast(? as integer)` with the digits as text to write.

## Parameters

Give values to a statement as parameters, not by putting them in the SQL
text. Then a quote in a name does no harm, and nobody can slip SQL of their
own into your program.

Each `?` in the SQL takes the next value of a sequence. A name such as
`:age` takes its value from a map:

```euphoria
sqlite_exec(db, "insert into friend values (?, ?)", {"Ann", 31})
sqlite_exec(db, "insert into friend values (:name, :age)", {"name" => "Bo", "age" => 27})
```

One text is a sequence with that text in it: `{"Ann"}`, not `"Ann"`,
which would be three numbers.

## Errors

A function that can fail returns an **error value** when it does:
`{SQL_ERROR, code, message}`. [`sqlite_is_error`] tells it from a
result. `message` says in English what went wrong, and where in the SQL if that
is the trouble. `code` is one of SQLite's
[result codes](https://sqlite.org/rescode.html).

[`sqlite_must`] is for a program that cannot go on without the result: it
stops the program with the message if there was an error, and otherwise returns the
result. Use one or the other. A call whose result is ignored fails in silence.

A mistake in the program itself, such as using a database after closing it,
always stops the program.

## Good to know

- **Speed:** each change outside a transaction waits for the disk. To make
  many, put them between [`sqlite_begin`] and [`sqlite_commit`]: that is
  hundreds of times faster.
- **Foreign keys** are enforced, which SQLite by itself does not do unless
  asked. `pragma foreign_keys = off` turns that off for a database.
- In SQL, text goes between single quotes. Double quotes are for names of
  tables and columns only.
- Full-text search (FTS5), JSON and the mathematical functions are
  included. Loading extensions is not.
- SQLite holds up the whole program while it works, and not just the task that
  called it.

## Constants

How to open a database:

| Name | Meaning |
| --- | --- |
| `SQL_CREATE` | To read and write, making the file if there is none |
| `SQL_EXISTING` | To read and write; it is an error if there is no such file |
| `SQL_READ_ONLY` | Only to read |

Some of the codes in an error value. The codes above 255 are more exact
forms of others: `and_bits(code, 255)` is `SQLITE_CONSTRAINT` for each
of the `SQLITE_CONSTRAINT_...` codes.

| Name | Meaning |
| --- | --- |
| `SQLITE_ERROR` | An error in the SQL, or a table or column that does not exist |
| `SQLITE_BUSY` | Another program, or another connection, is using the database |
| `SQLITE_LOCKED` | Another statement of this connection is using the table |
| `SQLITE_READONLY` | The database was opened only to read, or its file cannot be written |
| `SQLITE_CORRUPT` | The file is damaged |
| `SQLITE_FULL` | The disk is full |
| `SQLITE_CANTOPEN` | The file cannot be opened |
| `SQLITE_CONSTRAINT` | A change would break a rule of the table |
| `SQLITE_MISMATCH` | A value cannot be stored |
| `SQLITE_MISUSE` | No statement, or more than one, where one is needed |
| `SQLITE_RANGE` | Too many or too few parameters |
| `SQLITE_NOTADB` | The file is not a database |
| `SQLITE_CONSTRAINT_CHECK` | A `check` failed |
| `SQLITE_CONSTRAINT_FOREIGNKEY` | A foreign key refers to a row that does not exist |
| `SQLITE_CONSTRAINT_NOTNULL` | A `not null` column would be NULL |
| `SQLITE_CONSTRAINT_PRIMARYKEY` | A primary key exists already |
| `SQLITE_CONSTRAINT_UNIQUE` | A value of a `unique` column exists already |

## Opening and closing

### sqlite_open

```euphoria
function sqlite_open(sequence file, integer mode = SQL_CREATE)
```

Opens a database.

**Parameters:**

- `file`: the name of the file, or `":memory:"`
  for a database that is in memory only and is gone when it is closed
- `mode`: `SQL_CREATE` (the default), `SQL_EXISTING` or
  `SQL_READ_ONLY`

**Returns:** An **object**, a number that stands for the database, or an error value.

If another program is changing the database, a statement waits up to 5
seconds for it. See [`sqlite_timeout`].

**Example:**

```euphoria
object db = sqlite_open("friends.db", SQL_EXISTING)
if sqlite_is_error(db) then
    puts(2, db[3] & '\n')
    -- cannot open friends.db: unable to open database file
end if
```

**See also:** [`sqlite_close`], [`sqlite_must`]

### sqlite_close

```euphoria
procedure sqlite_close(object db)
```

Closes a database, and its prepared statements with it.

**Parameters:**

- `db`: a database from [`sqlite_open`]

A transaction that was not committed is undone.

**See also:** [`sqlite_open`]

### sqlite_timeout

```euphoria
procedure sqlite_timeout(object db, atom seconds)
```

Sets how long to wait for a database that another program is changing.

**Parameters:**

- `db`: a database from [`sqlite_open`]
- `seconds`: the longest time to wait. It is 5 at first. With 0
  a statement fails at once, with `SQLITE_BUSY`.

The whole program waits, not just one task. A server with many visitors is
better off with a short time.

### sqlite_version

```euphoria
function sqlite_version()
```

Tells which version of SQLite this is.

**Returns:** A **sequence**, such as `"3.55.0"`.

## Errors and special values

### sqlite_is_error

```euphoria
function sqlite_is_error(object x)
```

Tells whether a result is an error value.

**Parameters:**

- `x`: any object

**Returns:** An **integer**, 1 if `x` is `{SQL_ERROR, code, message}`, else 0.

**Example:**

```euphoria
object n = sqlite_exec(db, "insert into friend (id, name) values (?, ?)", {7, "Ann"})
if sqlite_is_error(n) then
    if n[2] = SQLITE_CONSTRAINT_PRIMARYKEY then
        puts(1, "There is a friend with that number already.\n")
    else
        puts(1, n[3] & '\n')
    end if
end if
```

**See also:** [`sqlite_must`]

### sqlite_must

```euphoria
function sqlite_must(object x)
```

Stops the program if a result is an error value.

**Parameters:**

- `x`: any object, the result of one of the other functions

**Returns:** An **object**, `x` itself, if it is not an error value.

The program stops as it does for [`crash`], so `try` and `catch`
can deal with it. The message has the code in it.

**Example:**

```euphoria
atom db = sqlite_must(sqlite_open("friends.db"))
sqlite_must(sqlite_exec(db, "delete from friend where age < 18"))
```

**See also:** [`sqlite_is_error`]

### sqlite_blob

```euphoria
function sqlite_blob(sequence bytes)
```

Makes a blob, to store bytes that are not text.

**Parameters:**

- `bytes`: a sequence of integers from 0 to 255

**Returns:** A **sequence**, `{SQL_BLOB, bytes}`. A blob in a row has this form too: its
bytes are `value[2]`.

**Example:**

```euphoria
include std/io.e

sequence bytes = read_file("cat.png", BINARY_MODE)
sqlite_must(sqlite_exec(db, "insert into picture values (?, ?)", {"cat.png", sqlite_blob(bytes)}))
object cat = sqlite_must(sqlite_value(db, "select data from picture where name = ?", {"cat.png"}))
write_file("copy.png", cat[2], BINARY_MODE)
```

## Running SQL

### sqlite_exec

```euphoria
function sqlite_exec(object db, sequence sql, object params = {})
```

Runs SQL that returns no rows.

**Parameters:**

- `db`: a database from [`sqlite_open`]
- `sql`: the SQL. Without parameters it can have several
  statements, with a semicolon after each.
- `params`: the values of the parameters: a sequence or a map

**Returns:** An **object**, the number of rows that were inserted, updated or deleted, or an
error value.

- If one of several statements fails, those before it stay done, and those after
  it do not run. Use a transaction to have all or nothing.
- Rows that triggers and foreign keys change are not counted.
- If the SQL does return rows, they are ignored.

**Example:**

```euphoria
integer n = sqlite_must(sqlite_exec(db, "update friend set age = age + 1 where name = ?", {"Ann"}))
printf(1, "%d changed\n", n)
```

**See also:** [`sqlite_query`], [`sqlite_run`], [`sqlite_last_id`]

### sqlite_query

```euphoria
function sqlite_query(object db, sequence sql, object params = {}, integer form = SQL_ROWS)
```

Runs a query and returns all its rows.

**Parameters:**

- `db`: a database from [`sqlite_open`]
- `sql`: one SQL statement
- `params`: the values of the parameters: a sequence or a map
- `form`: `SQL_ROWS` (the default) or `SQL_MAPS`

**Returns:** A **sequence** of rows, which is empty if there are none, or an error value.
A row is a sequence of values, or a map if `form` is `SQL_MAPS`.

- To go through more rows than fit in memory, use [`sqlite_prepare`] and
  [`sqlite_next`].
- In a map, if two columns have the same name, the last one counts. Name them with
  `as` in the SQL.

**Example:**

```euphoria
? sqlite_query(db, "select 1, 2.5 union select 3, 4.5")
-- {{1, 2.5}, {3, 4.5}}
```

**Example:**

```euphoria
sequence rows = sqlite_must(sqlite_query(db, "select * from friend", {}, SQL_MAPS))
for i = 1 to length(rows) do
    puts(1, rows[i]["name"] & '\n')
end for
```

**See also:** [`sqlite_value`], [`sqlite_exec`], [`sqlite_all`]

### sqlite_value

```euphoria
function sqlite_value(object db, sequence sql, object params = {}, object default = SQL_NULL)
```

Runs a query and returns one value: the first column of the first row.

**Parameters:**

- `db`: a database from [`sqlite_open`]
- `sql`: one SQL statement
- `params`: the values of the parameters: a sequence or a map
- `default`: an object to return if there are no rows

**Returns:** An **object**, the value, or `default`, or an error value.

**Example:**

```euphoria
? sqlite_value(db, "select count(*) from friend")
object age = sqlite_value(db, "select age from friend where name = ?", {"Zoe"}, -1)
```

**See also:** [`sqlite_query`]

### sqlite_last_id

```euphoria
function sqlite_last_id(object db)
```

Returns the row id of the last row that was inserted.

**Parameters:**

- `db`: a database from [`sqlite_open`]

**Returns:** An **atom**. It is the value of the column that is the `integer primary key`, if the
table has one, or 0 if nothing was inserted yet.

**Example:**

```euphoria
sqlite_must(sqlite_exec(db, "create table note (id integer primary key, body text)"))
sqlite_must(sqlite_exec(db, "insert into note (body) values (?)", {"Buy milk"}))
? sqlite_last_id(db)  -- 1
```

### sqlite_changes

```euphoria
function sqlite_changes(object db)
```

Returns the number of rows that the last `insert`, `update` or `delete`
changed.

**Parameters:**

- `db`: a database from [`sqlite_open`]

**Returns:** An **integer**.

[`sqlite_exec`] and [`sqlite_run`] return this number themselves. This is for
changes made with [`sqlite_query`] or [`sqlite_next`].

## Transactions

The changes in a transaction are made all together or not at all, even if the
power fails in the middle.

```euphoria
sqlite_must(sqlite_begin(db))
object a = sqlite_exec(db, "update account set money = money - 50 where name = 'Ann'")
object b = sqlite_exec(db, "update account set money = money + 50 where name = 'Bo'")
if sqlite_is_error(a) or sqlite_is_error(b) then
    sqlite_must(sqlite_rollback(db))
else
    sqlite_must(sqlite_commit(db))
end if
```

### sqlite_begin

```euphoria
function sqlite_begin(object db)
```

Starts a transaction.

**Parameters:**

- `db`: a database from [`sqlite_open`]

**Returns:** An **object**, 0, or an error value: `SQLITE_BUSY` if another program
is still changing the database after the time of [`sqlite_timeout`].

- This is SQL's `begin immediate`: it makes sure at once that this program can
  make changes, and not halfway through. To only read, from a database that
  does not change meanwhile, use `sqlite_exec(db, "begin")`.
- Transactions do not nest. SQL's `savepoint` does.

**See also:** [`sqlite_commit`], [`sqlite_rollback`], [`sqlite_in_transaction`]

### sqlite_commit

```euphoria
function sqlite_commit(object db)
```

Ends a transaction and keeps its changes.

**Parameters:**

- `db`: a database from [`sqlite_open`]

**Returns:** An **object**, 0, or an error value. After an error the transaction may still
be open: [`sqlite_in_transaction`] tells.

**See also:** [`sqlite_begin`], [`sqlite_rollback`]

### sqlite_rollback

```euphoria
function sqlite_rollback(object db)
```

Ends a transaction and undoes its changes.

**Parameters:**

- `db`: a database from [`sqlite_open`]

**Returns:** An **object**, 0, or an error value.

**See also:** [`sqlite_begin`], [`sqlite_commit`]

### sqlite_in_transaction

```euphoria
function sqlite_in_transaction(object db)
```

Tells whether a transaction is open.

**Parameters:**

- `db`: a database from [`sqlite_open`]

**Returns:** An **integer**, 1 or 0.

A few errors, such as a full disk, make SQLite undo the transaction by itself.

## Prepared statements

SQLite reads SQL and works out a plan before it runs it. A prepared statement
does that once, however often it runs with other values. It is also the way to get
rows one at a time.

```euphoria
atom add = sqlite_must(sqlite_prepare(db, "insert into friend values (?, ?)"))
sqlite_must(sqlite_begin(db))
for i = 1 to length(friends) do
    sqlite_must(sqlite_run(add, friends[i]))
end for
sqlite_must(sqlite_commit(db))
sqlite_finalize(add)
```

### sqlite_prepare

```euphoria
function sqlite_prepare(object db, sequence sql)
```

Prepares one SQL statement.

**Parameters:**

- `db`: a database from [`sqlite_open`]
- `sql`: one SQL statement

**Returns:** An **object**, a number that stands for the statement, or an error value.

**See also:** [`sqlite_run`], [`sqlite_all`], [`sqlite_bind`], [`sqlite_next`],
[`sqlite_finalize`]

### sqlite_finalize

```euphoria
procedure sqlite_finalize(object stmt)
```

Lets go of a prepared statement.

**Parameters:**

- `stmt`: a statement from [`sqlite_prepare`]

[`sqlite_close`] does this for all statements of the database.

### sqlite_run

```euphoria
function sqlite_run(object stmt, object params = {})
```

Runs a prepared statement that returns no rows.

**Parameters:**

- `stmt`: a statement from [`sqlite_prepare`]
- `params`: the values of the parameters: a sequence or a map

**Returns:** An **object**, the number of rows that were inserted, updated or deleted, or an
error value.

**See also:** [`sqlite_exec`]

### sqlite_all

```euphoria
function sqlite_all(object stmt, object params = {}, integer form = SQL_ROWS)
```

Runs a prepared query and returns all its rows.

**Parameters:**

- `stmt`: a statement from [`sqlite_prepare`]
- `params`: the values of the parameters: a sequence or a map
- `form`: `SQL_ROWS` (the default) or `SQL_MAPS`

**Returns:** A **sequence** of rows, or an error value, as from [`sqlite_query`].

### sqlite_bind

```euphoria
function sqlite_bind(object stmt, object params = {})
```

Gives a prepared query its values, so that [`sqlite_next`] returns its first
row next.

**Parameters:**

- `stmt`: a statement from [`sqlite_prepare`]
- `params`: the values of the parameters: a sequence or a map

**Returns:** An **object**, 0, or an error value.

A query without parameters does not need this, except to start again.

### sqlite_next

```euphoria
function sqlite_next(object stmt, integer form = SQL_ROWS)
```

Returns the next row of a prepared query.

**Parameters:**

- `stmt`: a statement from [`sqlite_prepare`]
- `form`: `SQL_ROWS` (the default) or `SQL_MAPS`

**Returns:** An **object**: a row, as from [`sqlite_query`], or 0 after the last one, or
an error value.

A query that is not at its end can keep other programs from changing the
database. To stop early, call [`sqlite_bind`] or [`sqlite_finalize`].

**Example:**

```euphoria
atom stmt = sqlite_must(sqlite_prepare(db, "select name, age from friend where age > ?"))
sqlite_must(sqlite_bind(stmt, {30}))
while 1 do
    object row = sqlite_must(sqlite_next(stmt))
    if atom(row) then
        exit
    end if
    printf(1, "%s is %d\n", row)
end while
sqlite_finalize(stmt)
```

### sqlite_columns

```euphoria
function sqlite_columns(object stmt)
```

Returns the names of the columns of a prepared query.

**Parameters:**

- `stmt`: a statement from [`sqlite_prepare`]

**Returns:** A **sequence** of names. It is empty if the statement returns no rows.

**Example:**

```euphoria
atom stmt = sqlite_must(sqlite_prepare(db, "select name, age * 2 as twice from friend"))
? sqlite_columns(stmt)  -- {"name", "twice"}
```

[SQLite or PostgreSQL]: sql.md#sqlite-or-postgresql
[`crash`]: error.md#crash
[`sqlite_all`]: #sqlite_all
[`sqlite_begin`]: #sqlite_begin
[`sqlite_bind`]: #sqlite_bind
[`sqlite_blob`]: #sqlite_blob
[`sqlite_close`]: #sqlite_close
[`sqlite_commit`]: #sqlite_commit
[`sqlite_exec`]: #sqlite_exec
[`sqlite_finalize`]: #sqlite_finalize
[`sqlite_in_transaction`]: #sqlite_in_transaction
[`sqlite_is_error`]: #sqlite_is_error
[`sqlite_last_id`]: #sqlite_last_id
[`sqlite_must`]: #sqlite_must
[`sqlite_next`]: #sqlite_next
[`sqlite_open`]: #sqlite_open
[`sqlite_prepare`]: #sqlite_prepare
[`sqlite_query`]: #sqlite_query
[`sqlite_rollback`]: #sqlite_rollback
[`sqlite_run`]: #sqlite_run
[`sqlite_timeout`]: #sqlite_timeout
[`sqlite_value`]: #sqlite_value
[`std/sqlcommon.e`]: sqlcommon.md

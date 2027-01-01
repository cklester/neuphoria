# Keeping data

A program forgets everything when it ends. What should still be there the next time has to go into a file. Neuphoria has several ways to do that:

| You want to keep | Use |
| --- | --- |
| settings, scores, anything you find by its name | a [store](#a-store) |
| many things of the same kind, to search and sort | a [database](#a-database) with SQLite |
| data that several computers use at once | a [database on a server](#a-database-on-a-server) |
| a few values that people or other programs also read | a file with JSON: `std/json.e` |
| text | a [file][files] |

Whichever you take, keep a copy of data that matters somewhere else.

## A store

A store is a file that keeps values, each under a key. It is like a map that is still there the next time:

```euphoria
include std/store.e

atom s = store_open("settings.db")
store_put(s, "name", "Ann")
store_put(s, "window", {800, 600})

puts(1, store_get(s, "name") & "\n")   -- Ann
? store_get(s, "window")               -- {800,600}
? store_get(s, "volume", 50)           -- 50, because there is none yet
store_close(s)
```

- The file is made if it does not exist.
- A value can be a number, a string, a sequence or a map. It comes back as it was.
- Each change is saved at once.

With many changes, put [store_begin] before them and [store_commit] after them. That is several times as fast, and either all of them are saved or none. [store_delete] removes a value, and [store_keys] lists the keys.

## A database

A store finds a value by its key only. To ask questions, such as "which products cost less than 20?", use a database. It keeps its data in tables with rows and columns, and you talk to it in a language of its own, SQL.

SQLite is a database in a single file. It is part of Neuphoria, so there is nothing to install:

```euphoria
include std/sql.e

object db = sql_must(sql_open("shop.db"))
sql_must(sql_exec(db, "create table if not exists product (name text, price real)"))
sql_must(sql_exec(db, "insert into product values (?, ?)", {"Hammer", 15.95}))
sql_must(sql_exec(db, "insert into product values (?, ?)", {"Saw", 25.95}))

for p in sql_must(sql_query(db, "select * from product where price < ?", {20}, SQL_MAPS)) do
    puts(1, $"{p.name}: {p.price %.2f}\n")     -- Hammer: 15.95
end for

? sql_value(db, "select count(*) from product")
sql_close(db)
```

- [sql_exec] makes a change, [sql_query] returns rows, and [sql_value] returns one value.
- With `SQL_MAPS` each row is a map. Without it, a row is a sequence of values.
- [sql_must] stops the program if something went wrong, and says what. Without it, you get an error value, which you can test with [sql_is_error].
- **Write `?` in the SQL for each value, and give the values after it.** Never put them into the text of the SQL yourself. If a name has a quote in it, the SQL would break, and somebody could use that to delete your data.

Programs in other languages can read these files too. The site of SQLite [explains its SQL][SQL].

If your program only ever uses SQLite, you can also take `std/sqlite.e`. It has the same routines with names such as `sqlite_open`, and a few more.

## A database on a server

If several computers use the same data, put it on a server with PostgreSQL. In the program only the name changes:

```euphoria
object db = sql_must(sql_open("postgres://ann@localhost/shop"))
```

PostgreSQL is a program of its own that you have to install, and your program needs its library, libpq. The SQL of the two differs in a few things, which are listed at the start of `include/std/sql.e`.

## EDS, the database of Euphoria

Older programs keep their data in files that end in `.edb`. They were made with the Euphoria Database System, EDS. These programs still work, with `std/eds.e`. For a new program, use a store: it does the same, can be larger than 2 GB, and is safe if the program stops in the middle of a change.

In such a file there are tables. Each has records with a key and some data:

```euphoria
include std/eds.e

if db_create("parts.edb") != DB_OK or db_create_table("parts") != DB_OK then
    puts(2, "Cannot make parts.edb\n")
    abort(1)
end if
db_insert(134525, {"hammer", 15.95, 500})
db_insert(134526, {"saw", 25.95, 100})

for i = 1 to db_table_size() do
    ? db_record_key(i)                 -- 134525, then 134526
end for
? db_fetch_record(134526)
db_close()
```

To open a file that exists, use [db_open] and then [db_select_table].

To move a table to a store, use [store_from_eds]. The old file stays as it is:

```euphoria
include std/store.e
include std/store_eds.e

atom parts = store_open("parts.db")
printf(1, "%d copied\n", store_from_eds(parts, "parts.edb", "parts"))    -- 2 copied
store_close(parts)
```

[db_open]: ../library/eds.md#db_open
[db_select_table]: ../library/eds.md#db_select_table
[files]: ../library/io.md
[SQL]: https://www.sqlite.org/lang.html
[sql_exec]: ../library/sql.md#sql_exec
[sql_is_error]: ../library/sql.md#sql_is_error
[sql_must]: ../library/sql.md#sql_must
[sql_query]: ../library/sql.md#sql_query
[sql_value]: ../library/sql.md#sql_value
[store_begin]: ../library/store.md#store_begin
[store_commit]: ../library/store.md#store_commit
[store_delete]: ../library/store.md#store_delete
[store_from_eds]: ../library/store_eds.md#store_from_eds
[store_keys]: ../library/store.md#store_keys

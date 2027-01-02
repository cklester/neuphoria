<!-- Made from include/std/eds.e by source/make_library.neu: change the comments there -->
# The Euphoria database, EDS

```euphoria
include std/eds.e
```

Its namespace is `eds`.

**For a new program, use a store or SQLite instead:** see [Keeping values by name] and
[SQLite databases]. Their files can be larger than 2 GB, and stay whole if the program stops in the
middle of a change. EDS is here for programs that have such databases. [`store_from_eds`] copies
one to a store.

An EDS database is one file, with tables in it. A table has records, and each record is a key with
some data. Both can be any number or sequence. A key is in a table only once.

```euphoria
include std/eds.e

if db_create("parts") != DB_OK or db_create_table("prices") != DB_OK then
    puts(2, "The database cannot be made\n")
    abort(1)
end if
db_insert("saw", {25.95, "red"})
db_insert("hammer", {15.95, "black"})

? db_table_size()          -- 2
? db_find_key("hammer")    -- 1
? db_record_data(1)        -- {15.95,"black"}
db_close()
```

- There is one **current database**, and in it one **current table**. All routines work on these.
  [`db_select`] and [`db_select_table`] choose others.
- Records are in the order of their keys, and have numbers from 1. The number of a record changes
  when one before it is added or deleted.
- Text comes back as a list of numbers. It is equal to the string that you stored, but `string(x)`
  is 0 for it.
- A map cannot be stored. Use a store for that, or [`serialize`] it first.
- A file can be 2 GB at most.

- [Results](#results)
- [Ways to open a database](#ways-to-open-a-database)
- [Kinds of errors](#kinds-of-errors)
- [The parts of a connection](#the-parts-of-a-connection)
- [Options for db_connect](#options-for-db_connect)
- [Errors](#errors): [`db_fatal_id`](#db_fatal_id)
- [Looking for trouble](#looking-for-trouble): [`db_get_errors`](#db_get_errors), [`db_dump`](#db_dump), [`check_free_list`](#check_free_list)
- [Databases](#databases): [`db_connect`](#db_connect), [`db_create`](#db_create), [`db_open`](#db_open), [`db_select`](#db_select), [`db_current`](#db_current), [`db_close`](#db_close)
- [Tables](#tables): [`db_select_table`](#db_select_table), [`db_current_table`](#db_current_table), [`db_create_table`](#db_create_table), [`db_delete_table`](#db_delete_table), [`db_clear_table`](#db_clear_table), [`db_rename_table`](#db_rename_table), [`db_table_list`](#db_table_list)
- [Records](#records): [`db_find_key`](#db_find_key), [`db_insert`](#db_insert), [`db_delete_record`](#db_delete_record), [`db_replace_data`](#db_replace_data), [`db_table_size`](#db_table_size), [`db_record_data`](#db_record_data), [`db_fetch_record`](#db_fetch_record), [`db_record_key`](#db_record_key)
- [Size and speed](#size-and-speed): [`db_compress`](#db_compress), [`db_cache_clear`](#db_cache_clear), [`db_set_caching`](#db_set_caching)
- [Places of records](#places-of-records): [`db_replace_recid`](#db_replace_recid), [`db_record_recid`](#db_record_recid), [`db_get_recid`](#db_get_recid)

## Results

What most of the functions return. Everything but `DB_OK` is an error:

| Name | Meaning |
| --- | --- |
| `DB_OK` | It worked |
| `DB_OPEN_FAIL` | The database, or the table, cannot be opened |
| `DB_EXISTS_ALREADY` | There is one with that name or key already |
| `DB_LOCK_FAIL` | The file cannot be locked: another program uses it |
| `DB_BAD_NAME` | The name of a table is not a text |
| `DB_FATAL_FAIL` | Something else. [`db_get_errors`] tells more. |

## Ways to open a database

| Name | Meaning |
| --- | --- |
| `DB_LOCK_NO` | To read and write, without a lock. Only good if no other program uses the file. |
| `DB_LOCK_SHARED` | Only to read. Others can read too, but not write. On Windows it locks the file, as `DB_LOCK_EXCLUSIVE` does. |
| `DB_LOCK_EXCLUSIVE` | To read and write. Others cannot use the file. |
| `DB_LOCK_READ_ONLY` | Only to read, without a lock |

## Kinds of errors

The numbers that [`db_get_errors`] gives:

| Name | Meaning |
| --- | --- |
| `MISSING_END` | Not used any more |
| `NO_DATABASE` | There is no current database |
| `BAD_SEEK` | A place in the file cannot be reached |
| `NO_TABLE` | There is no such table, or no current one |
| `DUP_TABLE` | There is a table with that name already |
| `BAD_RECNO` | There is no record with that number |
| `INSERT_FAILED` | A record cannot be added |
| `LAST_ERROR_CODE` | Not used |
| `BAD_FILE` | The file cannot be written |
| `BAD_TABLE_NAME` | The name of a table is not a text |

## The parts of a connection

`db_connect(name, , CONNECTION)` returns a path and a list. These are the places in that list:

| Name | Meaning |
| --- | --- |
| `CONNECT_LOCK` | The way to open it |
| `CONNECT_TABLES` | How many tables to make room for |
| `CONNECT_FREE` | How many free places to make room for |

## Options for db_connect

| Name | Meaning |
| --- | --- |
| `DISCONNECT` | In place of the options: forget the name |
| `LOCK_METHOD` | One of the [ways to open a database](#ways-to-open-a-database) |
| `INIT_TABLES` | For a new database: how many tables to make room for, 5 if you do not say |
| `INIT_FREE` | For a new database: how many free places in the file to make room for |
| `CONNECTION` | In place of the options: return what the name stands for |

## Errors

Functions return a code if they fail. Procedures cannot, and do nothing. Both keep a note of the
error, which [`db_get_errors`] returns. To stop at once instead, or to write a log, set
[`db_fatal_id`].

A file that is damaged stops the program with an error, and so does [`db_close`] if the disk is
full. Use `try` if your program has to go on.

### db_fatal_id

```euphoria
object db_fatal_id
```

A procedure of yours that is called for each error, such as the number of a record that does not
exist. It gets one argument, a text that says what is wrong. Without one, the errors are only kept
for [`db_get_errors`].

**Example:**

```euphoria
procedure stop(sequence message)
    puts(2, message & "\n")
    abort(1)
end procedure

db_fatal_id = stop
```

## Looking for trouble

### db_get_errors

```euphoria
function db_get_errors(integer clearing = 1)
```

Lists the errors since the last time that you called this.

**Parameters:**

- `clearing`: with 0, the errors stay in the list. The default is 1.

**Returns:** A **sequence**, which is empty if there were none. Each error is
`{code, message, routine, arguments}`, where `code` is one of the
[kinds of errors](#kinds-of-errors).

**Example:**

```euphoria
db_delete_record(55)
for e in db_get_errors() do
    printf(2, "%s: %s\n", {e[3], e[2]})     -- db_delete_record: bad record number
end for
```

### db_dump

```euphoria
procedure db_dump(object file_id, integer low_level_too = 0)
```

Writes all that is in the current database as text, for a person to read.

**Parameters:**

- `file_id`: the name of a file, or the number of one that is open, such as 1 for the screen
- `low_level_too`: with 1, every byte of the database is written as well. That is only of use if you
  know how the file is built.

**Example:**

```euphoria
if db_open("parts", DB_LOCK_READ_ONLY) = DB_OK then
    db_dump("parts.txt")
    db_close()
end if
```

### check_free_list

```euphoria
procedure check_free_list()
```

Looks for damage in the list of free places in the current database. The program stops with an
error if it finds any. It was made to test EDS itself.

## Databases

### db_connect

```euphoria
function db_connect(sequence dbalias, sequence path="", sequence dboptions = {})
```

Gives a database a short name, which also stands for the way to open it. Use the name in
[`db_create`], [`db_open`] and [`db_select`] from then on.

**Parameters:**

- `dbalias`: the short name
- `path`: the file. `.edb` is added if the name has no extension.
- `dboptions`: a list of `{option, value}`, or a text such as `"init_tables=1,lock_method=2"`.
  Instead of these, `CONNECTION` asks what the name stands for, and `DISCONNECT` forgets it.

**Returns:** `DB_OK`, or `DB_OPEN_FAIL` if the name is taken already, or is not known. With `CONNECTION`, a
**sequence**: `{path, {lock method, tables, free places}}`.

This does not open or make the file, and does not look whether it is there.

**Example:**

```euphoria
db_connect("parts", "/home/ann/data/parts-2027.edb", {{LOCK_METHOD, DB_LOCK_READ_ONLY}})
if db_open("parts") = DB_OK then
    puts(1, db_current() & "\n")     -- /home/ann/data/parts-2027.edb
end if
```

### db_create

```euphoria
function db_create(sequence path, integer lock_method = DB_LOCK_NO, integer init_tables = DEF_INIT_TABLES, integer init_free = DEF_INIT_FREE)
```

Makes a new database, which becomes the current one.

**Parameters:**

- `path`: the file. `.edb` is added if the name has no extension.
- `lock_method`: `DB_LOCK_NO`, the default, or `DB_LOCK_EXCLUSIVE` to keep other programs out
- `init_tables`: how many tables to make room for. There can be more later.
- `init_free`: how many free places in the file to make room for. There can be more later.

**Returns:** `DB_OK`, or an error. `DB_EXISTS_ALREADY` means that there is such a file. It is left as it is.

**See also:** [`db_open`], [`db_create_table`]

### db_open

```euphoria
function db_open(sequence path, integer lock_method = DB_LOCK_NO)
```

Opens a database, which becomes the current one. It has no current table yet: call
[`db_select_table`] next.

**Parameters:**

- `path`: the file. `.edb` is added if the name has no extension.
- `lock_method`: one of the [ways to open a database](#ways-to-open-a-database). The default is
  `DB_LOCK_NO`.

**Returns:** `DB_OK`, or an error: `DB_OPEN_FAIL` if there is no such database, or `DB_LOCK_FAIL` if another
program has locked it. Then try again a little later.

- If several programs use the database, let all of them use `DB_LOCK_EXCLUSIVE`. Without locks they
  damage it. Keep it open only as long as you need it.
- A database that this program has open already becomes the current one again, as with [`db_select`]. One
  [`db_close`] closes it. With another `lock_method` than the first time you get `DB_LOCK_FAIL`.
- To change a database that was opened only to read stops the program with an error.

**Example:**

```euphoria
include std/os.e

integer result = db_open("parts", DB_LOCK_EXCLUSIVE)
for i = 1 to 10 do
    if result != DB_LOCK_FAIL then
        exit
    end if
    sleep(1)
    result = db_open("parts", DB_LOCK_EXCLUSIVE)
end for
if result != DB_OK then
    puts(2, "The database cannot be opened\n")
    abort(1)
end if
```

**See also:** [`db_close`], [`db_select`]

### db_select

```euphoria
function db_select(sequence path, integer lock_method = -1)
```

Makes another open database the current one.

**Parameters:**

- `path`: the file, as you gave it to [`db_open`] or [`db_create`]
- `lock_method`: if you give this, and the database is not open yet, it is opened

**Returns:** `DB_OK`, or `DB_OPEN_FAIL` if the database is not open, or another error of [`db_open`].

After this there is no current table. Call [`db_select_table`].

### db_current

```euphoria
function db_current()
```

Tells which database is the current one.

**Returns:** A **sequence**, the whole path of its file, or `""` if there is none.

### db_close

```euphoria
procedure db_close()
```

Closes the current database and ends its lock. After this there is no current database, also if
others are open. If none is open, nothing happens.

**Errors:** It is an error if not everything could be written, because the disk is full for example. The
database is closed all the same.

## Tables

### db_select_table

```euphoria
function db_select_table(sequence name)
```

Makes a table of the current database the current one.

**Parameters:**

- `name`: the name of the table. Capitals count.

**Returns:** `DB_OK`, or `DB_OPEN_FAIL` if there is no such table.

**Example:**

```euphoria
if db_select_table("prices") != DB_OK then
    puts(2, "There is no table with prices\n")
end if
```

### db_current_table

```euphoria
function db_current_table()
```

Tells which table is the current one.

**Returns:** A **sequence**, its name, or `""` if there is none.

### db_create_table

```euphoria
function db_create_table(sequence name, integer init_records = DEF_INIT_RECORDS)
```

Makes a new table in the current database. It becomes the current table.

**Parameters:**

- `name`: the name of the table
- `init_records`: how many records to make room for. There can be more later.

**Returns:** `DB_OK`, or an error: `DB_EXISTS_ALREADY`, or `DB_BAD_NAME` if the name is not a text.

### db_delete_table

```euphoria
procedure db_delete_table(sequence name)
```

Deletes a table with all its records.

**Parameters:**

- `name`: the name of the table. If there is none with that name, nothing happens.

If it was the current table, there is no current table after this.

### db_clear_table

```euphoria
procedure db_clear_table(sequence name, integer init_records = DEF_INIT_RECORDS)
```

Deletes all records of a table. The table itself stays.

**Parameters:**

- `name`: the name of the table. If there is none with that name, nothing happens.
- `init_records`: how many records to make room for

### db_rename_table

```euphoria
procedure db_rename_table(sequence name, sequence new_name)
```

Gives a table of the current database another name.

**Parameters:**

- `name`: the name that it has
- `new_name`: the new name

**Errors:** Nothing changes if there is no such table, if there is one with the new name already, or if the new name
is not a text:
[`db_get_errors`] tells.

### db_table_list

```euphoria
function db_table_list()
```

Lists the tables of the current database.

**Returns:** A **sequence** with their names.

**Example:**

```euphoria
for name in db_table_list() do
    printf(1, "%s: %d records\n", {name, db_table_size(name)})
end for
```

## Records

All these routines have a last parameter, `table_name`. If you give it, that table becomes the
current one first.

### db_find_key

```euphoria
function db_find_key(object key, object table_name=current_table_name)
```

Finds a record by its key.

**Parameters:**

- `key`: the key

**Returns:** An **integer**:

- above 0: the number of the record
- below 0: there is no such key. With the sign changed, it is the number that a record with this key
  would have.
- 0: an error, such as no current table

This is fast in a large table too. With it you can also find all keys in a range.

**Example:**

```euphoria
include std/math.e

-- all names that start with M
integer first = db_find_key("M"), after = db_find_key("N")
for i = abs(first) to abs(after) - 1 do
    puts(1, db_record_key(i) & "\n")
end for
```

**See also:** [`db_fetch_record`], [`db_record_data`]

### db_insert

```euphoria
function db_insert(object key, object data, object table_name=current_table_name)
```

Adds a record.

**Parameters:**

- `key`: the key, a number or a sequence
- `data`: what to keep under it, a number or a sequence

**Returns:** `DB_OK`, or an error: `DB_EXISTS_ALREADY` if the table has the key already, or `DB_FATAL_FAIL` if
there is no such table.

**Example:**

```euphoria
if db_insert("saw", {25.95, "red"}) = DB_EXISTS_ALREADY then
    db_replace_data(db_find_key("saw"), {25.95, "red"})
end if
```

**See also:** [`db_replace_data`]

### db_delete_record

```euphoria
procedure db_delete_record(integer key_location, object table_name=current_table_name)
```

Deletes a record. The ones after it get a number that is one less.

**Parameters:**

- `key_location`: the number of the record. If there is none, nothing happens, and
  [`db_get_errors`] tells.

**Example:**

```euphoria
integer n = db_find_key("saw")
if n > 0 then
    db_delete_record(n)
end if
```

### db_replace_data

```euphoria
procedure db_replace_data(integer key_location, object data, object table_name=current_table_name)
```

Puts other data in a record. Its key stays.

**Parameters:**

- `key_location`: the number of the record. If there is none, nothing happens, and
  [`db_get_errors`] tells.
- `data`: the new data

**See also:** [`db_insert`], [`db_find_key`]

### db_table_size

```euphoria
function db_table_size(object table_name=current_table_name)
```

Counts the records of a table.

**Returns:** An **integer**, or -1 if there is no such table or no current one.

### db_record_data

```euphoria
function db_record_data(integer key_location, object table_name=current_table_name)
```

Returns the data of a record.

**Parameters:**

- `key_location`: the number of the record, such as from [`db_find_key`]

**Returns:** The **data**. After an error, such as a record that does not exist, it is -1, and
[`db_get_errors`] tells more.

### db_fetch_record

```euphoria
function db_fetch_record(object key, object table_name=current_table_name)
```

Returns the data of the record with a key.

**Parameters:**

- `key`: the key

**Returns:** The **data**. If there is no such key, it is the number below 0 that [`db_find_key`] gives, and after
an error 0.

Use this only if your data is always a sequence. Otherwise you cannot tell the data from such a
number: use [`db_find_key`] and [`db_record_data`].

**Example:**

```euphoria
object saw = db_fetch_record("saw")
if sequence(saw) then
    printf(1, "It costs %.2f\n", saw[1])
end if
```

### db_record_key

```euphoria
function db_record_key(integer key_location, object table_name=current_table_name)
```

Returns the key of a record.

**Parameters:**

- `key_location`: the number of the record

**Returns:** The **key**. After an error, such as a record that does not exist, it is -1, and
[`db_get_errors`] tells more.

**Example:**

```euphoria
for i = 1 to db_table_size() do
    printf(1, "%s costs %.2f\n", {db_record_key(i), db_record_data(i)[1]})
end for
```

## Size and speed

### db_compress

```euphoria
function db_compress()
```

Makes the file of the current database smaller. Records that were deleted leave free places in it.
They are used again for new records, but the file does not shrink by itself.

**Returns:** `DB_OK`, or an error, and then the database is as it was.

- The records are copied to a new file, which takes the place of the old one. So the disk needs room
  for both.
- The old file is kept in the system's folder for temporary files. Delete it there if you do not
  want it.
- After this there is no current table, and the numbers of [`db_get_recid`] are no longer good. The
  database is open without a lock.

### db_cache_clear

```euphoria
procedure db_cache_clear()
```

Forgets the places of the records that are kept in memory. That only saves memory: they are read
from the file again when they are needed.

### db_set_caching

```euphoria
function db_set_caching(atom new_setting)
```

Tells whether to keep the places of the records of other tables in memory. That makes
[`db_select_table`] faster for a table that was the current one before.

**Parameters:**

- `new_setting`: 1, as it is at first, or 0

**Returns:** An **integer**, the setting until now.

## Places of records

### db_replace_recid

```euphoria
procedure db_replace_recid(integer recid, object data)
```

Puts other data in a record.

**Parameters:**

- `recid`: from [`db_get_recid`]. It is not checked: a wrong number damages the database.
- `data`: the new data

### db_record_recid

```euphoria
function db_record_recid(integer recid)
```

Returns the key and the data of a record.

**Parameters:**

- `recid`: from [`db_get_recid`]. It is not checked: a wrong number gives nonsense or an error.

**Returns:** A **sequence**, `{key, data}`.

### db_get_recid

```euphoria
function db_get_recid(object key, object table_name=current_table_name)
```

Finds the place of a record in the file, its **recid**. It is a quick way to come back to the same
record: it needs no search and no current table.

**Parameters:**

- `key`: the key

**Returns:** An **integer**: the recid, -1 if there is no such key, or 0 after an error.

A recid is good until the record is deleted, or [`db_compress`] is called.

**Example:**

```euphoria
integer id = db_get_recid("saw")
if id > 0 then
    sequence saw = db_record_recid(id)     -- the key and the data
    saw[2][1] *= 1.1
    db_replace_recid(id, saw[2])
end if
```

[Keeping values by name]: store.md#keeping-values-by-name
[SQLite databases]: sqlite.md#sqlite-databases
[`db_close`]: #db_close
[`db_compress`]: #db_compress
[`db_create_table`]: #db_create_table
[`db_create`]: #db_create
[`db_fatal_id`]: #db_fatal_id
[`db_fetch_record`]: #db_fetch_record
[`db_find_key`]: #db_find_key
[`db_get_errors`]: #db_get_errors
[`db_get_recid`]: #db_get_recid
[`db_insert`]: #db_insert
[`db_open`]: #db_open
[`db_record_data`]: #db_record_data
[`db_replace_data`]: #db_replace_data
[`db_select_table`]: #db_select_table
[`db_select`]: #db_select
[`serialize`]: serialize.md#serialize
[`store_from_eds`]: store_eds.md#store_from_eds

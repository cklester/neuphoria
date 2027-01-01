<!-- Made from include/std/eds.e by source/make_library.neu: change the comments there -->
# Euphoria Database (EDS)

```euphoria
include std/eds.e
```

Its namespace is `eds`.

**For a new program, use SQLite instead:** see [SQLite databases]. It is part of
Neuphoria too, has no 2 GB limit, and other programs can read its files. EDS stays,
so that programs that have EDS databases keep working.

- [Error Status Constants](#error-status-constants)
- [Lock Type Constants](#lock-type-constants)
- [Error Code Constants](#error-code-constants)
- [Indexes for Connection Option Structure.](#indexes-for-connection-option-structure)
- [Database Connection Options](#database-connection-options)
- [Variables](#variables): [`db_fatal_id`](#db_fatal_id)
- [Routines](#routines): [`db_get_errors`](#db_get_errors), [`db_dump`](#db_dump), [`check_free_list`](#check_free_list)
- [Managing Databases](#managing-databases): [`db_connect`](#db_connect), [`db_create`](#db_create), [`db_open`](#db_open), [`db_select`](#db_select), [`db_close`](#db_close)
- [Managing Tables](#managing-tables): [`db_select_table`](#db_select_table), [`db_current_table`](#db_current_table), [`db_create_table`](#db_create_table), [`db_delete_table`](#db_delete_table), [`db_clear_table`](#db_clear_table), [`db_rename_table`](#db_rename_table), [`db_table_list`](#db_table_list)
- [Managing Records](#managing-records): [`db_find_key`](#db_find_key), [`db_insert`](#db_insert), [`db_delete_record`](#db_delete_record), [`db_replace_data`](#db_replace_data), [`db_table_size`](#db_table_size), [`db_record_data`](#db_record_data), [`db_fetch_record`](#db_fetch_record), [`db_record_key`](#db_record_key), [`db_compress`](#db_compress), [`db_current`](#db_current), [`db_cache_clear`](#db_cache_clear), [`db_set_caching`](#db_set_caching), [`db_replace_recid`](#db_replace_recid), [`db_record_recid`](#db_record_recid), [`db_get_recid`](#db_get_recid)

## Error Status Constants

| Name | Meaning |
| --- | --- |
| `DB_OK` | Database is OK, not error has occurred. |
| `DB_OPEN_FAIL` | The database could not be opened. |
| `DB_EXISTS_ALREADY` | The database could not be created, it already exists. |
| `DB_LOCK_FAIL` | A lock could not be gained on the database. |
| `DB_BAD_NAME` | An invalid name suppled when creating a table. |
| `DB_FATAL_FAIL` | A fatal error has occurred. |

## Lock Type Constants

| Name | Meaning |
| --- | --- |
| `DB_LOCK_NO` | Do not lock the file. |
| `DB_LOCK_SHARED` | Open the database with read-only access but allow others to update it. |
| `DB_LOCK_EXCLUSIVE` | Open the database with read and write access. |
| `DB_LOCK_READ_ONLY` | Open the database with read-only access and ignore others updating it |

## Error Code Constants

| Name | Meaning |
| --- | --- |
| `MISSING_END` | Missing 0 terminator |
| `NO_DATABASE` | current_db is not set |
| `BAD_SEEK` | `io:seek` failed. |
| `NO_TABLE` | No table was found. |
| `DUP_TABLE` | This table already exists. |
| `BAD_RECNO` | Unknown key_location index was supplied. |
| `INSERT_FAILED` | Could not insert a new record. |
| `LAST_ERROR_CODE` | Last error code |
| `BAD_FILE` | Bad file |

## Indexes for Connection Option Structure.

| Name | Meaning |
| --- | --- |
| `CONNECT_LOCK` | Locking method |
| `CONNECT_TABLES` | Initial number of tables to create |
| `CONNECT_FREE` | Initial number of free pointers to create |

## Database Connection Options

| Name | Meaning |
| --- | --- |
| `DISCONNECT` | Disconnect a connected database |
| `LOCK_METHOD` | Locking method to use |
| `INIT_TABLES` | The initial number of tables to reserve space for when creating a database. |
| `INIT_FREE` | The initial number of free space pointers to reserve space for when creating a database. |
| `CONNECTION` | Fetch the details about the alias |

## Variables

### db_fatal_id

```euphoria
object db_fatal_id
```

This is an *Exception handler*.

Set this to a procedure that
will be called whenever the library detects a serious error. Your procedure
will be passed a single text string that describes the error. It may also
call [`db_get_errors`] to get more detail about the cause of the error.

## Routines

### db_get_errors

```euphoria
function db_get_errors(integer clearing = 1)
```

Fetches the most recent set of errors recorded by the library.

**Parameters:**

- `clearing`: if zero the set of errors is not reset, otherwise
  it will be cleared out. The default is to clear the set.

**Returns:** A sequence, each element is a set of four fields.

- Error Code.
- Error Text.
- Name of library routine that recorded the error.
- Parameters passed to that routine.

- A number of library routines can detect errors. If the routine is a
  function, it usually returns an error code. However, procedures that
  detect an error can not do that. Instead, they record the error details
  and you can query that after calling the library routine.
- Both functions and procedures that detect errors record the details
  in the `Last Error Set`, which is fetched by this function.

**Example:**

```euphoria
db_replace_data(recno, new_data)
errs = db_get_errors()
if length(errs) != 0 then
    display_errors(errs)
    abort(1)
end if
```

### db_dump

```euphoria
procedure db_dump(object file_id, integer low_level_too = 0)
```

Prints the current database in readable form to file `fn`.

**Parameters:**

- `fn`: the destination file for printing the current Euphoria database;
- `low_level_too`: a boolean. If *true*, a byte-by-byte binary dump
  is presented as well; otherwise this step is skipped. If omitted,
  *false* is assumed.

**Errors:** If the current database is not defined, an error will occur.

- All records in all tables are shown.
- If low_level_too is non-zero,
  then a low-level byte-by-byte dump is also shown. The low-level
  dump will only be meaningful to someone who is familiar
  with the internal format of a Euphoria database.

**Example:**

```euphoria
if db_open("mydata", DB_LOCK_SHARED) != DB_OK then
    puts(2, "Couldn't open the database!\n")
    abort(1)
end if
fn = open("db.txt", "w")
db_dump(fn) -- Simple output
db_dump("lowlvl_db.txt", 1) -- Full low-level dump created.
```

### check_free_list

```euphoria
procedure check_free_list()
```

Detects corruption of the free list in a Euphoria database.

This is a debug routine used by RDS to detect corruption of the free list.
Users do not normally call this.

## Managing Databases

### db_connect

```euphoria
function db_connect(sequence dbalias, sequence path="", sequence dboptions = {})
```

Defines a symbolic name for a database and its default attributes.

**Parameters:**

- `dbalias`: a sequence. This is the symbolic name that the database can
  be referred to by.
- `path`: a sequence, the path to the file that will contain the database.
- `dboptions`: a sequence. Contains the set of attributes for the database.
  The default is `{}` meaning it will use the various EDS default values.

**Returns:** An integer, status code, either `DB_OK` if creation successful or anything else on an error.

- This does not create or open a database. It only associates a symbolic name with
  a database path. This name can then be used in the calls to `db_create`, `db_open`,
  and `db_select` instead of the physical database name.
- If the file in the path does not have an extention, `".edb"` will be added automatically.
- The `dboptions` can contain any of the options detailed below. These can be
  given as a single string of the form `"option=value, option=value, ..."` or as
  as sequence containing option-value pairs, `{ {option,value}, {option,value}, ... }`

**  Note:** The options can be in any order.
- The options are:
  - `LOCK_METHOD`: an integer specifying which type of access can be granted to the database.
    This must be one of `DB_LOCK_NO`, `DB_LOCK_EXCLUSIVE`,
    `DB_LOCK_SHARDED` or `DB_LOCK_READ_ONLY`.
  - `INIT_TABLES`: an integer giving the initial number of tables to
    reserve space for. The default is 5 and the minimum is 1.
  - `INIT_FREE`: an integer giving the initial amount of free space pointers to
    reserve space for. The default is 5 and the minimum is 0.
- If a symbolic name has already been defined for a database, you can get it's
  full path and options by calling this function with `dboptions` set to `CONNECTION`.
  The returned value is a sequence of two elements. The first is the full path name
  and the second is a list of the option values. These options are indexed by
  `[CONNECT_LOCK]`, `[CONNECT_TABLES]`, and `[CONNECT_FREE]`.
- If a symbolic name has already been defined for a database, you remove the
  symbolic name by calling this function with `dboptions` set to `DISCONNECT`.

**Example 1:**

```euphoria
db_connect("myDB", "/usr/data/myapp/customer.edb", {{LOCK_METHOD,DB_LOCK_NO},
                                                            {INIT_TABLES,1}})
db_open("myDB")
```

**Example 2:**

```euphoria
db_connect("myDB", "/usr/data/myapp/customer.edb",
                          sprintf("init_tables=1,lock_method=%d",DB_LOCK_NO))
db_open("myDB")
```

**Example 3:**

```euphoria
db_connect("myDB", "/usr/data/myapp/customer.edb",
                          sprintf("init_tables=1,lock_method=%d",DB_LOCK_NO))
db_connect("myDB",,CONNECTION) --> {"/usr/data/myapp/customer.edb", {0,1,1}}
db_connect("myDB",,DISCONNECT) -- The name 'myDB' is removed from EDS.
```

**See also:** [`db_create`], [`db_open`], [`db_select`]

### db_create

```euphoria
function db_create(sequence path, integer lock_method = DB_LOCK_NO, integer init_tables = DEF_INIT_TABLES, integer init_free = DEF_INIT_FREE)
```

Creates a new database given a file path and a lock method.

**Parameters:**

- `path`: a sequence, the path to the file that will contain the database.
- `lock_method`: an integer specifying which type of access can be
  granted to the database. The value of `lock_method`
  can be either `DB_LOCK_NO` (no lock) or
  `DB_LOCK_EXCLUSIVE` (exclusive lock).
- `init_tables`: an integer giving the initial number of tables to
  reserve space for. The default is `5` and the minimum is `1` .
- `init_free`: an integer giving the initial amount of free space pointers to
  reserve space for. The default is `5` and the minimum is `0` .

**Returns:** An integer, status code, either `DB_OK` if creation successful or anything else on an error.

On success, the newly created database
becomes the **current database** to which
all other database operations will apply.

If the file in the path does not have an extention, `.edb` will be added automatically.

A version number is stored in the database file so future
versions of the database software can recognize the format, and
possibly read it and deal with it in some way.

If the database already exists, it will not be overwritten.
`db_create` will return `DB_EXISTS_ALREADY`.

**Example:**

```euphoria
if db_create("mydata", DB_LOCK_NO) != DB_OK then
    puts(2, "Couldn't create the database!\n")
    abort(1)
end if
```

**See also:** [`db_open`], [`db_select`]

### db_open

```euphoria
function db_open(sequence path, integer lock_method = DB_LOCK_NO)
```

Opens an existing Euphoria database.

**Parameters:**

- `path`: a sequence, the path to the file containing the database
- `lock_method`: an integer specifying which sort of access can
  be granted to the database. The types of lock that you can use are:
  - `DB_LOCK_NO`: (no lock) -- The default
  - `DB_LOCK_SHARED`: (shared lock for read-only access)
  - `DB_LOCK_EXCLUSIVE`: (for read and write access).

**Returns:** An integer, status code, either `DB_OK` if creation successful or anything else on an error.

The return codes are:

```euphoria
public constant
    DB_OK = 0          -- success
    DB_OPEN_FAIL = -1  -- could not open the file
    DB_LOCK_FAIL = -3  -- could not lock the file in the
                       -- manner requested
```

`DB_LOCK_SHARED` is only supported on Unix platforms. It allows you to read the database,
but not write anything to it. If you request `DB_LOCK_SHARED` on Windows it will be
treated as if you had asked for `DB_LOCK_EXCLUSIVE`.

If the lock fails, your program should wait a few seconds and try again.
Another process might be currently accessing the database.

**Example:**

```euphoria
tries = 0
while 1 do
    err = db_open("mydata", DB_LOCK_SHARED)
    if err = DB_OK then
        exit
    elsif err = DB_LOCK_FAIL then
        tries += 1
        if tries > 10 then
            puts(2, "too many tries, giving up\n")
            abort(1)
        else
            sleep(5)
        end if
    else
        puts(2, "Couldn't open the database!\n")
        abort(1)
    end if
end while
```

**See also:** [`db_create`], [`db_select`]

### db_select

```euphoria
function db_select(sequence path, integer lock_method = -1)
```

Chooses a new, already open, database to be the current database.

**Parameters:**

- `path`: a sequence, the path to the database to be the new current database.
- `lock_method`: an integer. Optional locking method.

**Returns:** An integer, `DB_OK` on success or an error code.

- Subsequent database operations will apply to this database. `path` is the
  path of the database file as it was originally opened with `db_open`
  or `db_create`.
- When you create (`db_create`) or open (`db_open`) a database, it automatically
  becomes the current database. Use `db_select` when you want to switch back
  and forth between open databases, perhaps to copy records from one to the
  other. After selecting a new database, you should select a table within
  that database using `db_select_table`.
- If the `lock_method` is omitted and the database has not already been opened,
  this function will fail. However, if `lock_method` is a valid lock type for
  [`db_open`]  and the database is not open yet, this function will attempt to
  open it. It may still fail if the database cannot be opened.

**Example 1:**

```euphoria
if db_select("employees") != DB_OK then
    puts(2, "Could not select employees database\n")
end if
```

**Example 2:**

```euphoria
if db_select("customer", DB_LOCK_SHARED) != DB_OK then
    puts(2, "Could not open or select Customer database\n")
end if
```

**See also:** [`db_open`], [`db_select`]

### db_close

```euphoria
procedure db_close()
```

Unlocks and closes the current database.

Call this procedure when you are finished with the current database.
Any lock will be removed, allowing other processes to access the
database file. The current database becomes undefined.

**Errors:** If some of the database could not be written, because the disk is full for example, that
is an error. The database is closed all the same.

## Managing Tables

### db_select_table

```euphoria
function db_select_table(sequence name)
```

**Parameters:**

- `name`: a sequence which defines the name of the new current table.

On success, the table with name given by name becomes the current table.

**Returns:** An integer, either `DB_OK` on success or `DB_OPEN_FAIL` otherwise.

**Errors:** An error occurs if the current database is not defined.

All record-level database operations apply automatically to the current table.

**Example:**

```euphoria
if db_select_table("salary") != DB_OK then
    puts(2, "Couldn't find salary table!\n")
    abort(1)
end if
```

**See also:** [`db_table_list`]

### db_current_table

```euphoria
function db_current_table()
```

Gets the name of currently selected table.

**Parameters:**

- None.

**Returns:** A sequence, the name of the current table. An empty string means
that no table is currently selected.

**Example:**

```euphoria
s = db_current_table()
```

**See also:** [`db_select_table`], [`db_table_list`]

### db_create_table

```euphoria
function db_create_table(sequence name, integer init_records = DEF_INIT_RECORDS)
```

Creates a new table within the current database.

**Parameters:**

- `name`: a sequence, the name of the new table.
- `init_records`: The number of records to initially reserve space for.
  (Default is 50)

**Returns:** An integer, either `DB_OK` on success or `DB_EXISTS_ALREADY` on failure.

**Errors:** An error occurs if the current database is not defined.

- The supplied name must not exist already on the current database.
- The table that you create will initially have zero records. However
  it will reserve some space for a number of records, which will
  improve the initial data load for the table.
- It becomes the current table.

**Example:**

```euphoria
if db_create_table("my_new_table") != DB_OK then
    puts(2, "Could not create my_new_table!\n")
end if
```

**See also:** [`db_select_table`], [`db_table_list`]

### db_delete_table

```euphoria
procedure db_delete_table(sequence name)
```

Deletes a table in the current database.

**Parameters:**

- `name`: a sequence, the name of the table to delete.

**Errors:** An error occurs if the current database is not defined.

If there is no table with the name given by name, then nothing happens.
On success, all records are deleted and all space used by the table
is freed up. If the table was the current table, the current table
becomes undefined.

**See also:** [`db_table_list`], [`db_select_table`], [`db_clear_table`]

### db_clear_table

```euphoria
procedure db_clear_table(sequence name, integer init_records = DEF_INIT_RECORDS)
```

Clears a table of all its records, in the current database.

**Parameters:**

- `name`: a sequence, the name of the table to clear.

**Errors:** An error occurs if the current database is not defined.

If there is no table with the name given by name, then nothing happens.
On success, all records are deleted and all space used by the table
is freed up. If this is the current table, after this operation
it will still be the current table.

**See also:** [`db_table_list`], [`db_select_table`], [`db_delete_table`]

### db_rename_table

```euphoria
procedure db_rename_table(sequence name, sequence new_name)
```

Renames a table in the current database.

**Parameters:**

- `name`: a sequence, the name of the table to rename
- `new_name`: a sequence, the new name for the table

**Errors:**

- An error occurs if the current database is not defined.
- If `name` does not exist on the current database,
  or if `new_name` does exist on the current database,
  an error will occur.

The table to be renamed can be the current table, or some other table
in the current database.

**See also:** [`db_table_list`]

### db_table_list

```euphoria
function db_table_list()
```

Lists all tables in the current database.

**Returns:** A sequence, of all the table names in the current database. Each element of this
sequence is a sequence, the name of a table.

**Errors:** An error occurs if the current database is undefined.

**Example:**

```euphoria
sequence names = db_table_list()
for i = 1 to length(names) do
    puts(1, names[i] & '\n')
end for
```

**See also:** [`db_select_table`], [`db_create_table`]

## Managing Records

### db_find_key

```euphoria
function db_find_key(object key, object table_name=current_table_name)
```

Finds the record in the current table with supplied key.

**Parameters:**

- `key`: the identifier of the record to be looked up.
- `table_name`: optional name of table to find key in

**Returns:** An integer, either greater or less than zero:

- If above zero, the record identified by `key` was found on the
  current table, and the returned integer is its record number.
- If less than zero, the record was not found. The returned integer
  is the opposite of what the record number would have been, had
  the record been found.
- If equal to zero, an error occured.

**Errors:** If the current table is not defined, it returns `0` .

A fast binary search is used to find the key in the current table.
The number of comparisons is proportional to the log of the number of
records in the table. The key is unique--a table is more like a dictionary than like a spreadsheet.

You can select a range of records by searching
for the first and last key values in the range. If those key values don't
exist, you'll at least get a negative value showing `io:where` they would be,
if they existed.

For example, suppose you want to know which records have keys
greater than `"GGG"` and less than `"MMM"`. If `-5` is returned for key `"GGG"`,
it means a record with `"GGG"` as a key would be inserted as record number `5` .
`-27` for `"MMM"` means a record with `"MMM"` as its key would be inserted as record
number `27`. This quickly tells you that all records, `>= 5` and `< 27` qualify.

**Example:**

```euphoria
rec_num = db_find_key("Millennium")
if rec_num > 0 then
    ? db_record_key(rec_num)
    ? db_record_data(rec_num)
else
    puts(2, "Not found, but if you insert it,\n")

    printf(2, "it will be #%d\n", -rec_num)
end if
```

**See also:** [`db_insert`], [`db_replace_data`], [`db_delete_record`], [`db_get_recid`]

### db_insert

```euphoria
function db_insert(object key, object data, object table_name=current_table_name)
```

Inserts a new record into the current table.

**Parameters:**

- `key`: an object, the record key, which uniquely identifies it inside the current table
- `data`: an object, associated to `key`.
- `table_name`: optional table name to insert record into

**Returns:** An integer, either `DB_OK` on success or an error code on failure.

Within a table, all keys must be unique. `db_insert` will fail with
`DB_EXISTS_ALREADY` if a record already exists on current table with the same key value.

Both key and data can be any Neuphoria data objects, atoms or sequences.

**Example:**

```euphoria
if db_insert("Smith", {"Peter", 100, 34.5}) != DB_OK then
    puts(2, "insert failed!\n")
end if
```

**See also:** [`db_replace_data`], [`db_delete_record`]

### db_delete_record

```euphoria
procedure db_delete_record(integer key_location, object table_name=current_table_name)
```

Deletes record number `key_location` from the current table.

**Parameters:**

- `key_location`: a positive integer, designating the record to delete.
- `table_name`: optional table name to delete record from.

**Errors:** If the current table is not defined, or `key_location` is not a
valid record index, an error will occur. Valid record indexes are
between 1 and the number of records in the table.

**Example:**

```euphoria
db_delete_record(55)
```

**See also:** [`db_find_key`]

### db_replace_data

```euphoria
procedure db_replace_data(integer key_location, object data, object table_name=current_table_name)
```

Replaces, the current table, the data portion of a record  with new data.

**Parameters:**

- `key_location`: an integer, the index of the record the data is to be altered.
- `data`: an object , the new value associated to the key of the record.
- `table_name`: optional table name of record to replace data in.

`key_location` must be from `1` to the number of records in the
current table.
`data` is a Neuphoria object of any kind, atom or sequence.

**Example:**

```euphoria
db_replace_data(67, {"Peter", 150, 34.5})
```

**See also:** [`db_find_key`]

### db_table_size

```euphoria
function db_table_size(object table_name=current_table_name)
```

Gets the size (number of records) of the default table.

**Parameters:**

- `table_name`: optional table name to get the size of.

Returns
An integer, the current number of records in the current table.
If a value less than zero is returned, it means that an error occured.

**Errors:** If the current table is undefined, an error will occur.

**Example:**

```euphoria
-- look at all records in the current table
for i = 1 to db_table_size() do
    if db_record_key(i) = 0 then
        puts(1, "0 key found\n")
        exit
    end if
end for
```

**See also:** [`db_replace_data`]

### db_record_data

```euphoria
function db_record_data(integer key_location, object table_name=current_table_name)
```

Returns the data in a record queried by position.

**Parameters:**

- `key_location`: the index of the record the data of which is being fetched.
- `table_name`: optional table name to get record data from.

**Returns:** An object, the data portion of requested record.

**Note:** This function calls `fatal` and returns a value of `-1` if an error prevented
the correct data being returned.

Each record in a Euphoria database consists of a key portion and a data
portion. Each of these can be any Neuphoria atom or sequence.

**Errors:** If the current table is not defined, or if the record index is invalid, an error will occur.

**Example:**

```euphoria
puts(1, "The 6th record has data value: ")
? db_record_data(6)
```

**See also:** [`db_find_key`], [`db_replace_data`]

### db_fetch_record

```euphoria
function db_fetch_record(object key, object table_name=current_table_name)
```

Returns the data for the record with supplied key.

**Parameters:**

- `key`: the identifier of the record to be looked up.
- `table_name`: optional name of table to find key in

**Returns:** An integer,

- If less than zero, the record was not found. The returned integer
  is the opposite of what the record number would have been, had
  the record been found.
- If equal to zero, an error occured.
  A sequence, the data for the record.

**Errors:** If the current table is not defined, it returns 0.

Each record in a Euphoria database consists of a key portion and a data
portion. Each of these can be any Neuphoria atom or sequence.

**Note:** This
function does not support records that data consists of a single non-sequence value.
In those cases you will need to use [`db_find_key`] and [`db_record_data`].

**Example:**

```euphoria
printf(1, "The record['%s'] has data value:\n", {"foo"})
? db_fetch_record("foo")
```

**See also:** [`db_find_key`], [`db_record_data`]

### db_record_key

```euphoria
function db_record_key(integer key_location, object table_name=current_table_name)
```

Returns the key of a record given an index.

**Parameters:**

- `key_location`: an integer, the index of the record the key is being requested.
- `table_name`: optional table name to get record key from.

Returns
An object, the key of the record being queried by index.

**Note:** This function calls `fatal` and returns a value of `-1` if an error prevented
the correct data being returned.

**Errors:** If the current table is not defined, or if the record index is invalid, an error will occur.

Each record in a Euphoria database consists of a key portion and a
data portion. Each of these can be any Neuphoria atom or sequence.

**Example:**

```euphoria
puts(1, "The 6th record has key value: ")
? db_record_key(6)
```

**See also:** [`db_record_data`]

### db_compress

```euphoria
function db_compress()
```

Compresses the current database.

**Returns:** An integer, either DB_OK on success or an error code on failure.

The current database is copied to a new
file such that any blocks of unused space are eliminated. If successful,
the return value will be set to `DB_OK`, and the new compressed database
file will retain the same name. The current table will be undefined. As
a backup, the original, uncompressed file will be renamed with an extension
of `.t0 (or .t1, .t2, ..., .t99)`. In the highly unusual case that the
compression is unsuccessful, because the disk is full for example, the database
will be left unchanged, and no backup will be made.

When you delete items from a database, you create blocks of free space within
the database file. The system keeps track of these blocks and tries to use them
for storing new data that you insert. `db_compress` will copy the current
database without copying these free areas. The size of the database file may
therefore be reduced. If the backup filenames reach `.t99` you will have to
delete some of them.

**Example:**

```euphoria
if db_compress() != DB_OK then
    puts(2, "compress failed!\n")
end if
```

### db_current

```euphoria
function db_current()
```

Gets name of currently selected database.

**Parameters:**

- None.

**Returns:** A sequence, the name of the current database. An empty string means
that no database is currently selected.

The actual name returned is the *path* as supplied to the `db_open` routine.

**Example:**

```euphoria
s = db_current_database()
```

**See also:** [`db_select`]

### db_cache_clear

```euphoria
procedure db_cache_clear()
```

Forces the database index cache to be cleared.

**Parameters:**

- None

- This is not normally required to the run. You might run it to set up a
  predetermined state for performance timing, or to release some memory back to the
  application.

**Example:**

```euphoria
db_cache_clear() -- Clear the cache.
```

### db_set_caching

```euphoria
function db_set_caching(atom new_setting)
```

Sets the key cache behavior.

**Parameters:**

- `integer`: `0` will turn of caching, `1` will turn it back on.

**Returns:** An integer, the previous setting of the option.

Initially, the cache option is turned on. This means that when possible, the
keys of a table are kept in RAM rather than read from disk each time
`db_select_table` is called. For most databases, this will improve performance
when you have more than one table in it.

When caching is turned off, the current cache contents is totally cleared.

**Example:**

```euphoria
x = db_set_caching(0) -- Turn off key caching.
```

### db_replace_recid

```euphoria
procedure db_replace_recid(integer recid, object data)
```

Replaces, in the current database, the data portion of a record with new data.

**Parameters:**

- `recid`: an atom, the `recid` of the record to be updated.
- `data`: an object, the new value of the record.

This can be used to quickly update records that have already been located
by calling [`db_get_recid`]. This operation is faster than using
[`db_replace_data`]

- `recid` must be fetched using [`db_get_recid`] first.
- `data` is a Neuphoria object of any kind, atom or sequence.
- The `recid` does not have to be from the current table.
- This does no error checking. It assumes the database is open and valid.

**Example:**

```euphoria
rid = db_get_recid("Peter")
rec = db_record_recid(rid)
rec[2][3] *= 1.10
db_replace_recid(rid, rec[2])
```

**See also:** [`db_replace_data`], [`db_find_key`], [`db_get_recid`]

### db_record_recid

```euphoria
function db_record_recid(integer recid)
```

Returns the key and data in a record queried by `recid`.

**Parameters:**

- `recid`: the `recid` of the required record, which has been
  previously fetched using [`db_get_recid`].

**Returns:** An sequence, the first element is the key and the second element
is the data portion of requested record.

- This is much faster than calling [`db_record_key`] and [`db_record_data`].
- This does no error checking. It assumes the database is open and valid.
- This function does not need the requested record to be from the current
  table. The `recid` can refer to a record in any table.

**Example:**

```euphoria
rid = db_get_recid("SomeKey")
? db_record_recid(rid)
```

**See also:** [`db_get_recid`], [`db_replace_recid`]

### db_get_recid

```euphoria
function db_get_recid(object key, object table_name=current_table_name)
```

Returns the unique record identifier (`recid`) value for the record.

**Parameters:**

- `key`: the identifier of the record to be looked up.
- `table_name`: optional name of table to find key in

**Returns:** An atom, either greater or equal to zero:

- If above zero, it is a `recid`.
- If less than zero, the record wasn't found.
- If equal to zero, an error occured.

**Errors:** If the table is not defined, an error is raised.

A **`recid`** is a number that uniquely identifies a record in the database.
No two records in a database has the same `recid` value. They can be used
instead of keys to *quickly* refetch a record, as they avoid the overhead of
looking for a matching record key. They can also be used without selecting
a table first, as the `recid` is unique to the database and not just a table.
However, they only remain valid while a database is open and so long as it
does not get compressed. Compressing the database will give each record a
new `recid` value.

Because it is faster to fetch a record with a `recid` rather than with its key,
these are used when you know you have to *refetch* a record.

**Example:**

```euphoria
rec_num = db_get_recid("Millennium")
if rec_num > 0 then
    ? db_record_recid(rec_num) -- fetch key and data.
else
    puts(2, "Not found\n")
end if
```

**See also:** [`db_insert`], [`db_replace_data`], [`db_delete_record`], [`db_find_key`]

[SQLite databases]: sqlite.md#sqlite-databases
[`db_clear_table`]: #db_clear_table
[`db_create_table`]: #db_create_table
[`db_create`]: #db_create
[`db_delete_record`]: #db_delete_record
[`db_delete_table`]: #db_delete_table
[`db_find_key`]: #db_find_key
[`db_get_errors`]: #db_get_errors
[`db_get_recid`]: #db_get_recid
[`db_insert`]: #db_insert
[`db_open`]: #db_open
[`db_record_data`]: #db_record_data
[`db_record_key`]: #db_record_key
[`db_replace_data`]: #db_replace_data
[`db_replace_recid`]: #db_replace_recid
[`db_select_table`]: #db_select_table
[`db_select`]: #db_select
[`db_table_list`]: #db_table_list

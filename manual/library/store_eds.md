<!-- Made from include/std/store_eds.e by source/make_library.neu: change the comments there -->
# From EDS to a store

```euphoria
include std/store_eds.e
```

Its namespace is `store_eds`.

Copies the records of a [Euphoria Database (EDS)] to a store of
`std/store.e`: see [Keeping values by name].

## store_from_eds

```euphoria
function store_from_eds(atom s, sequence file, sequence table, integer strings = 1)
```

Copies all records of one table of an EDS database to a store.

**Parameters:**

- `s`: a store from [`store_open`]
- `file`: a sequence, the name of the EDS database
- `table`: a sequence, the name of a table in it
- `strings`: an integer. With 1, the default, a list that can be a text becomes
  a string: see below. With 0 every sequence stays a list.

**Returns:** An integer, the number of records.

**Errors:** Stops the program if there is no such database or table.

- The EDS database is only read, and stays as it is.
- A record takes the place of what the store has under the same key.
  If two tables have the same keys, use a store for each.
- The records are copied all together or not at all, unless the program called
  [`store_begin`] itself.
- EDS keeps a string as a list of numbers. With `strings`, a list becomes a string
  if it is not empty and has only characters, but no control characters except tabs
  and the ends of lines. So a list such as `{72, 105}` becomes `"Hi"`, which is
  equal to it. If your data has lists of numbers like that, use 0.
- Text that Euphoria 4 stored with accents is in UTF-8 bytes. It is copied as it is:
  use [`utf8_decode`] on it.

**Example:**

```euphoria
atom s = store_open("friends.store")
printf(1, "%d copied\n", store_from_eds(s, "friends.edb", "people"))
```

**See also:** [`store_open`], [`db_table_list`]

[Euphoria Database (EDS)]: eds.md#euphoria-database-eds
[Keeping values by name]: store.md#keeping-values-by-name
[`db_table_list`]: eds.md#db_table_list
[`store_begin`]: store.md#store_begin
[`store_open`]: store.md#store_open
[`utf8_decode`]: unicode.md#utf8_decode

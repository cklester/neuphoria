<!-- Made from include/std/store.e by source/make_library.neu: change the comments there -->
# Keeping values by name

```euphoria
include std/store.e
```

Its namespace is `store`.

A **store** is a file that keeps values, each under a key. It is like a
[`map`] that is still there the next time the program runs:

```euphoria
include std/store.e

atom s = store_open("settings.db")
store_put(s, "name", "Ann")
store_put(s, "window", {800, 600})

puts(1, store_get(s, "name") & '\n')            -- Ann
? store_get(s, "window")                        -- {800,600}
? store_get(s, "volume", 50)                    -- 50
-- there is no volume yet
store_close(s)
```

- **A value** can be anything: a number, a string, a sequence with sequences in
  it, a map. It comes back as it was: a string as a string, and a list as a list.
- **A key** is a number, a string or a sequence, such as `{"user", 7}`. Keys are
  the same if they are `equal()`, as in a map.
- **Every change is saved at once.** If the program stops in the middle of
  something, the file is not damaged. If the power fails, the last few changes can
  be lost, but not the file.
- **Two programs** can use the same store. If one is changing it, the other
  waits, up to 5 seconds.

To search by something other than the key, use a database: see
[SQLite databases]. A store is an SQLite database too, with one table, `store`,
so other programs that read SQLite can open it. Numbers and strings are stored as
they are, and any other value as the bytes of [`serialize`].

- [Errors](#errors)
- [Good to know](#good-to-know)
- [Routines](#routines): [`store_open`](#store_open), [`store_close`](#store_close)
- [Values](#values): [`store_put`](#store_put), [`store_get`](#store_get), [`store_has`](#store_has), [`store_delete`](#store_delete), [`store_clear`](#store_clear), [`store_size`](#store_size), [`store_keys`](#store_keys)
- [Several changes together](#several-changes-together): [`store_begin`](#store_begin), [`store_commit`](#store_commit), [`store_rollback`](#store_rollback), [`store_in_group`](#store_in_group)

## Errors

If something goes wrong, such as a full disk or a file that is not a store, the
program stops with a message that says what and where. A program that has to go
on uses `try`:

```euphoria
atom s = 0
try
    s = store_open("settings.db")
catch e
    puts(1, "Cannot open it: " & e["message"] & '\n')
end try
```

## Good to know

- **Many changes** are several times as fast between [`store_begin`] and
  [`store_commit`], and then they are made all together or not at all.
- While a store is open, there are two more files beside it, with `-wal` and
  `-shm` at the end of their names. They belong to it, and are gone after
  [`store_close`]. To copy a store, close it first.
- Keep a store on a disk of the computer itself. It is not safe to have several
  computers use one on a shared network drive.
- A program made with `neuc` that uses this file has SQLite in it, which makes it
  about 2.5 MB.

## Routines

### store_open

```euphoria
function store_open(sequence file)
```

Opens a store, and makes the file if there is none.

**Parameters:**

- `file`: the name of the file, or `":memory:"` for a store
  that is in memory only and is gone when it is closed

**Returns:** An **atom**, a number that stands for the store.

**Errors:** It is an error if the file cannot be opened, or is something else than a store.

**See also:** [`store_close`], [`store_get`], [`store_put`]

### store_close

```euphoria
procedure store_close(atom s)
```

Closes a store.

**Parameters:**

- `s`: a store from [`store_open`]

Changes after a [`store_begin`] without a [`store_commit`] are undone.

**See also:** [`store_open`]

## Values

### store_put

```euphoria
procedure store_put(atom s, object key, object value)
```

Keeps a value under a key, in place of the one that was there.

**Parameters:**

- `s`: a store from [`store_open`]
- `key`: an object: a number, a string or a sequence, without maps in it
- `value`: any object

**Example:**

```euphoria
store_put(s, "colours", {"red", "blue"})
store_put(s, {"user", 7}, {"name" => "Ann", "age" => 31})
```

**See also:** [`store_get`], [`store_delete`]

### store_get

```euphoria
function store_get(atom s, object key, object otherwise = 0)
```

Returns the value under a key.

**Parameters:**

- `s`: a store from [`store_open`]
- `key`: an object
- `otherwise`: an object to return if there is no such key. The default is 0.

**Returns:** An **object**, the value, or `otherwise`.

**Example:**

```euphoria
integer visits = store_get(s, "visits") + 1
store_put(s, "visits", visits)
printf(1, "You were here %d times\n", visits)
```

**See also:** [`store_put`], [`store_has`]

### store_has

```euphoria
function store_has(atom s, object key)
```

Tells whether there is a value under a key.

**Parameters:**

- `s`: a store from [`store_open`]
- `key`: an object

**Returns:** An **integer**, 1 or 0.

**See also:** [`store_get`], [`store_keys`]

### store_delete

```euphoria
function store_delete(atom s, object key)
```

Takes a key and its value out.

**Parameters:**

- `s`: a store from [`store_open`]
- `key`: an object

**Returns:** An **integer**, 1, or 0 if there was no such key.

**See also:** [`store_put`], [`store_clear`]

### store_clear

```euphoria
procedure store_clear(atom s)
```

Takes everything out.

**Parameters:**

- `s`: a store from [`store_open`]

**See also:** [`store_delete`]

### store_size

```euphoria
function store_size(atom s)
```

Returns the number of keys.

**Parameters:**

- `s`: a store from [`store_open`]

**Returns:** An **integer**.

### store_keys

```euphoria
function store_keys(atom s, sequence starts_with = "")
```

Returns the keys.

**Parameters:**

- `s`: a store from [`store_open`]
- `starts_with`: a sequence. If it is not empty, only the keys that are text
  and start with it are returned.

**Returns:** A **sequence**: first the numbers, in order, then the text, in the order of
`compare()`, and then other sequences, in no order that means something.

**Example:**

```euphoria
store_put(s, "user:bo", 27)
store_put(s, "user:ann", 31)
store_put(s, "visits", 5)
? store_keys(s)           -- {"user:ann","user:bo","visits"}
? store_keys(s, "user:")  -- {"user:ann","user:bo"}
```

**See also:** [`store_has`], [`store_size`]

## Several changes together

The changes between [`store_begin`] and [`store_commit`] are made all together or
not at all, even if the program stops in the middle:

```euphoria
store_begin(s)
store_put(s, "ann", store_get(s, "ann") - 50)
store_put(s, "bo", store_get(s, "bo") + 50)
store_commit(s)
```

Other programs cannot change the store in between, so finish soon.

### store_begin

```euphoria
procedure store_begin(atom s)
```

Starts a group of changes.

**Parameters:**

- `s`: a store from [`store_open`]

**Errors:** It is an error if a group was started already.

**See also:** [`store_commit`], [`store_rollback`]

### store_commit

```euphoria
procedure store_commit(atom s)
```

Ends a group of changes and keeps them.

**Parameters:**

- `s`: a store from [`store_open`]

**See also:** [`store_begin`], [`store_rollback`]

### store_rollback

```euphoria
procedure store_rollback(atom s)
```

Ends a group of changes and undoes them.

**Parameters:**

- `s`: a store from [`store_open`]

**See also:** [`store_begin`], [`store_commit`]

### store_in_group

```euphoria
function store_in_group(atom s)
```

Tells whether a group of changes was started and is not ended.

**Parameters:**

- `s`: a store from [`store_open`]

**Returns:** An **integer**, 1 or 0.

**See also:** [`store_begin`]

[SQLite databases]: sqlite.md#sqlite-databases
[`map`]: map.md#map
[`serialize`]: serialize.md#serialize
[`store_begin`]: #store_begin
[`store_clear`]: #store_clear
[`store_close`]: #store_close
[`store_commit`]: #store_commit
[`store_delete`]: #store_delete
[`store_get`]: #store_get
[`store_has`]: #store_has
[`store_keys`]: #store_keys
[`store_open`]: #store_open
[`store_put`]: #store_put
[`store_rollback`]: #store_rollback
[`store_size`]: #store_size

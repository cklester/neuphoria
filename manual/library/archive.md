<!-- Made from include/std/archive.e by source/make_library.neu: change the comments there -->
# Archives: zip and tar.gz

```euphoria
include std/archive.e
```

Its namespace is `archive`.

Reads and unpacks the archives that files are downloaded in: `.zip`, `.tar.gz`
(or `.tgz`) and `.tar`. The kind is seen from what is in the file, not from its
name. Nothing else has to be installed. This file does not make archives.

```euphoria
include std/archive.e
object done = unpack_archive("letters.zip", "letters")
if archive_is_error(done) then
    printf(1, "It could not be unpacked: %s\n", {done[2]})
end if
```

- [Errors](#errors)
- [Security](#security)
- [Constants](#constants)
- [Routines](#routines): [`archive_is_error`](#archive_is_error), [`crc32`](#crc32), [`gunzip`](#gunzip), [`read_archive`](#read_archive), [`is_safe_name`](#is_safe_name), [`unpack_archive`](#unpack_archive)

## Errors

A function here that can fail returns an **error value** when it does:
`{code, message}`, where `code` is one of `ARCHIVE_ERR_##, which are negative, and` message## says in English what is wrong. [`archive_is_error`] tells an error
value from a result.

## Security

An archive from somebody else can be made to do harm. So [`unpack_archive`] looks
at all of it first, and writes nothing if there is

- a name that leads out of the folder, such as `"../../x"` or `"C:/x"`
- a name that some system does not allow or gives another meaning, such as `"nul"`
  or `"a:b"`
- a link, or anything else that is neither a file nor a folder
- more data than you allow, 1 GB if you do not say. A small archive can hold a great
  deal.

[`read_archive`] writes no files, and returns names and links as they are: use
[`is_safe_name`] before you make a file with such a name.

## Constants

What an entry has, as [`read_archive`] returns it:

| Name | Meaning |
| --- | --- |
| `ENTRY_NAME` | with ##/## between folders, on every system |
| `ENTRY_KIND` | one of the four below |
| `ENTRY_DATA` | the bytes of a file, or what a link leads to |
| `ENTRY_MODE` | its permissions on //Unix//, or 0 if the archive has none |

Kinds of entries:

`ENTRY_FILE`, `ENTRY_FOLDER`, `ENTRY_LINK`, `ENTRY_OTHER`

Codes of errors:

| Name | Meaning |
| --- | --- |
| `ARCHIVE_ERR_FILE` | a file cannot be read or written |
| `ARCHIVE_ERR_FORMAT` | it is not an archive of these kinds |
| `ARCHIVE_ERR_DAMAGED` | it is damaged, or not complete |
| `ARCHIVE_ERR_SIZE` | there is more data in it than is allowed |
| `ARCHIVE_ERR_UNSAFE` | unpacking it could do harm |

## Routines

### archive_is_error

```euphoria
function archive_is_error(object x)
```

Tells whether a value that a function of this file returned is an error value.

**Parameters:**

- `x`: an object, what the function returned

**Returns:** An integer, 1 if it is an error value, else 0.

**See also:** [`unpack_archive`], [`read_archive`]

### crc32

```euphoria
function crc32(sequence bytes)
```

Calculates the CRC-32 of some bytes, the check that zip and gzip files have.

**Parameters:**

- `bytes`: a sequence of bytes, 0 to 255

**Returns:** An atom, from 0 to #FFFFFFFF.

It finds damage that happens by chance. Somebody can easily make other data with
the same CRC, so use [`sha256`] where that matters.

**Example:**

```euphoria
printf(1, "%x\n", crc32("123456789"))  -- CBF43926
```

**See also:** [`sha256`]

### gunzip

```euphoria
function gunzip(sequence bytes, atom most = ONE_GB)
```

Decompresses the contents of a `.gz` file.

**Parameters:**

- `bytes`: a sequence, all bytes of the file
- `most`: an atom, how many bytes the result may have, 1 GB if you do not say

**Returns:** A sequence, the bytes that were compressed, or an error value.

**Example:**

```euphoria
object text = gunzip(read_file("notes.txt.gz", BINARY_MODE))
if not archive_is_error(text) then
    puts(1, utf8_decode(text))
end if
```

**See also:** [`read_archive`]

### read_archive

```euphoria
function read_archive(sequence bytes, atom most = ONE_GB)
```

Reads all that is in an archive.

**Parameters:**

- `bytes`: a sequence, all bytes of a `.zip`, `.tar.gz` or `.tar` file
- `most`: an atom, how many bytes the unpacked data may have, 1 GB if you do not
  say

**Returns:** A sequence, the entries in their order in the archive, or an error value. Each
has the elements `ENTRY_NAME`, `ENTRY_KIND`, `ENTRY_DATA` and `ENTRY_MODE`.

- The data of a file is bytes. Use [`utf8_decode`] if it is text.
- An archive need not have entries for its folders.

**Example:**

```euphoria
object entries = read_archive(read_file("letters.zip", BINARY_MODE))
if not archive_is_error(entries) then
    for e in entries do
        printf(1, "%s: %d bytes\n", {e[ENTRY_NAME], length(e[ENTRY_DATA])})
    end for
end if
```

**See also:** [`unpack_archive`], [`is_safe_name`]

### is_safe_name

```euphoria
function is_safe_name(sequence name)
```

Tells whether a name from an archive can be used for a file inside a folder, on every
system.

**Parameters:**

- `name`: a sequence, the name, with `/` between folders

**Returns:** An integer, 1 if the name is safe, or 0 if it leads out of the folder, or some
system does not allow it or gives it another meaning.

**Example:**

```euphoria
? is_safe_name("letters/ann.txt")   -- 1
? is_safe_name("../ann.txt")        -- 0
? is_safe_name("/etc/passwd")       -- 0
? is_safe_name("C:/ann.txt")        -- 0
? is_safe_name("nul.txt")           -- 0
```

**See also:** [`read_archive`]

### unpack_archive

```euphoria
function unpack_archive(sequence archive, sequence folder, integer skip = 0, atom most = ONE_GB)
```

Writes the files of an archive to a folder.

**Parameters:**

- `archive`: a sequence, the name of a `.zip`, `.tar.gz` or `.tar` file
- `folder`: a sequence, the folder for its files. It is made if it is not there.
  Files that are there already are replaced if the archive has the same names.
- `skip`: an integer, how many folders to leave out of the start of each name.
  Source code often comes with all of it in one folder: 1 unpacks what is in that.
- `most`: an atom, how many bytes the unpacked data may have, 1 GB if you do not
  say

**Returns:** An object, the number of files written, or an error value.

Nothing is written if the archive is damaged, or if unpacking it could do harm: see
Security above. If the disk is full, some files may be there already.

**Example:**

```euphoria
object n = unpack_archive("raygui-5.0.tar.gz", "raygui", 1)
if archive_is_error(n) then
    puts(1, n[2] & "\n")
else
    printf(1, "%d files\n", n)
end if
```

**See also:** [`read_archive`]

[`archive_is_error`]: #archive_is_error
[`is_safe_name`]: #is_safe_name
[`read_archive`]: #read_archive
[`sha256`]: hash.md#sha256
[`unpack_archive`]: #unpack_archive
[`utf8_decode`]: unicode.md#utf8_decode

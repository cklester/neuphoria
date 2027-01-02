<!-- Made by source/make_library.neu -->
# The library

Each file of the library has a page. To use one, include it at the top of your program:

```euphoria
include std/sort.e

? sort({3, 1, 2})      -- {1,2,3}
```

Some routines need no `include`: see [Built-in routines](../language/builtins.md). They are explained on these pages too. To look up a name, go to [All names](names.md).

## The program and the system

| File | What it is for |
| --- | --- |
| [`std/cmdline.e`](cmdline.md) | The command line |
| [`std/console.e`](console.md) | The console |
| [`std/terminal.e`](terminal.md) | Full-screen programs in the terminal |
| [`std/datetime.e`](datetime.md) | Dates and times |
| [`std/error.e`](error.md) | Errors and warnings |
| [`std/filesys.e`](filesys.md) | Files and folders |
| [`std/io.e`](io.md) | Reading and writing |
| [`std/os.e`](os.md) | The operating system |
| [`std/pipeio.e`](pipeio.md) | Running another program and talking to it |
| [`std/pretty.e`](pretty.md) | Printing values over several lines |

## Doing several things at once

| File | What it is for |
| --- | --- |
| [`std/async.e`](async.md) | Jobs in the background |
| [`std/task.e`](task.md) | Tasks |

## Sequences

| File | What it is for |
| --- | --- |
| [`std/sequence.e`](sequence.md) | Working with sequences |
| [`std/search.e`](search.md) | Searching |
| [`std/sort.e`](sort.md) | Sorting |
| [`std/convert.e`](convert.md) | From one kind of value to another |
| [`std/get.e`](get.md) | Reading values from text and files |
| [`std/serialize.e`](serialize.md) | Values as bytes |
| [`std/savedata.e`](savedata.md) | Saved data |
| [`std/types.e`](types.md) | More types |
| [`std/utils.e`](utils.md) | Choosing one of two values |

## Text

| File | What it is for |
| --- | --- |
| [`std/text.e`](text.md) | Working with text |
| [`std/regex.e`](regex.md) | Regular expressions |
| [`std/wildcard.e`](wildcard.md) | Names with * and ? |
| [`std/unicode.e`](unicode.md) | Unicode |
| [`std/base64.e`](base64.md) | Base64: bytes as letters |
| [`std/locale.e`](locale.md) | Languages and countries |
| [`std/localeconv.e`](localeconv.md) | Names of languages and countries |

## Numbers

| File | What it is for |
| --- | --- |
| [`std/math.e`](math.md) | Math |
| [`std/mathcons.e`](mathcons.md) | Mathematical constants |
| [`std/rand.e`](rand.md) | Random numbers |
| [`std/stats.e`](stats.md) | Statistics |
| [`std/primes.e`](primes.md) | Prime numbers |
| [`std/flags.e`](flags.md) | Flags |
| [`std/hash.e`](hash.md) | Hashes |
| [`std/fenv.e`](fenv.md) | What went wrong in calculations |
| [`std/scinot.e`](scinot.md) | Numbers in scientific notation |
| [`std/password.e`](password.md) | Passwords |

## Keeping data

| File | What it is for |
| --- | --- |
| [`std/data.e`](data.md) | Maps and lists of them as data |
| [`std/map.e`](map.md) | Maps that are changed in place |
| [`std/stack.e`](stack.md) | Stacks |
| [`std/json.e`](json.md) | JSON |
| [`std/store.e`](store.md) | Keeping values by name |
| [`std/store_eds.e`](store_eds.md) | From EDS to a store |
| [`std/eds.e`](eds.md) | The Euphoria database, EDS |
| [`std/sql.e`](sql.md) | SQLite or PostgreSQL |
| [`std/sqlcommon.e`](sqlcommon.md) | Values of SQL databases |
| [`std/sqlite.e`](sqlite.md) | SQLite databases |
| [`std/postgres.e`](postgres.md) | PostgreSQL databases |
| [`std/archive.e`](archive.md) | Archives: zip and tar.gz |

## The internet

| File | What it is for |
| --- | --- |
| [`std/net/webclient.e`](net-webclient.md) | Web client: HTTPS and WebSockets |
| [`std/net/server.e`](net-server.md) | Web server |
| [`std/net/url.e`](net-url.md) | URLs |
| [`std/net/dns.e`](net-dns.md) | Names of computers |
| [`std/net/common.e`](net-common.md) | Internet addresses |
| [`std/socket.e`](socket.md) | Sockets |

## Windows, pictures and sound

| File | What it is for |
| --- | --- |
| [`iup/gui.e`](iup-gui.md) | Windows and buttons (experimental) |
| [`std/graphics.e`](graphics.md) | Colors and the cursor |
| [`std/graphcst.e`](graphcst.md) | Names of colors and screen settings |
| [`std/image.e`](image.md) | Bitmap pictures |
| [`std/win32/msgbox.e`](win32-msgbox.md) | Message boxes of Windows |
| [`std/win32/sounds.e`](win32-sounds.md) | Sounds of Windows |

## C libraries and memory

| File | What it is for |
| --- | --- |
| [`std/dll.e`](dll.md) | C libraries |
| [`std/machine.e`](machine.md) | Memory and machine code |
| [`std/memconst.e`](memconst.md) | Names for the protection of memory |
| [`std/eumem.e`](eumem.md) | Values shared by reference |

## Tests, and programs about programs

| File | What it is for |
| --- | --- |
| [`std/unittest.e`](unittest.md) | Unit tests |
| [`euphoria/info.e`](euphoria-info.md) | Version and build of Neuphoria |
| [`euphoria/keywords.e`](euphoria-keywords.md) | Keywords and built-in names |
| [`euphoria/syncolor.e`](euphoria-syncolor.md) | Coloring source code |
| [`euphoria/tokenize.e`](euphoria-tokenize.md) | Taking source code apart |
| [`euphoria/debug/debug.e`](euphoria-debug-debug.md) | Debugging tools |

## How these pages are made

They are made from the comments in `include`, so do not change them here. Change the comments, and then run `neu source/make_library.neu`. A test fails if you forget it.

```
--****
-- # Sorting
--
-- Text that stands by itself, for the top of the page or under a heading.

--**
-- Sorts the elements of a sequence.
--
-- Parameters:
-- - `x`: the sequence to sort
--
-- Returns:
-- A sequence, with the same elements in order.
--
-- Example 1:
-- ```
-- ? sort({3, 1, 2})      -- {1,2,3}
-- ```
--
-- See Also:
-- [`custom_sort`]

public function sort(sequence x)
```

- A comment that starts with `--****` stands by itself. One that starts with `--**` is about what comes after it. Both end at the first line that is no comment.
- They are written in Markdown. Code between two lines with ` ``` ` is Neuphoria, unless another word follows the first one.
- A test runs the examples of the pages that are written for it. `? 2 + 3      -- 5` is checked: the value can also be on the next line. `-- such as 5` and `-- on Windows: 5` are not.
- ``[`name`]`` is a link to that name, on whatever page it is. `[Heading]` is a link to a heading.
- For a built-in routine, which has no source here, the comment starts with `Built-in: function length(object x)`.
- For one that is in another file, it starts with `Elsewhere: procedure free_code(atom addr)`.
- `@nodoc@` in a comment keeps what it describes off the page.
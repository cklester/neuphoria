# SQLite in Neuphoria

`include/std/sqlite.e` and `source/be_sqlite.c` use [SQLite](https://sqlite.org/).
This folder vendors **SQLite 3.55.0** (released 2026-12-07, public domain: see
`../LICENSE`). It is built with `zig cc` into the interpreter and `eu.a`, on
every target.

## What is here

- `../src/sqlite3.c`, `../src/sqlite3.h`: unchanged from
  `https://sqlite.org/2026/sqlite-amalgamation-3550000.zip` (3,076,745 bytes, SHA3-256
  `d1ae05ff834bde94ce8d795034d3727ea12fae09711b96703539ba580b824214`, as
  published on the download page). The zip's `shell.c` and `sqlite3ext.h` are
  not needed.

## Who carries it

SQLite is in `neu`, but not in `neuc`. It is in the runtime library `eu.a` as an
object file of its own, which the linker takes out only for a program that calls
`neu_sqlite()`. `machine()` does not call it in the library: `neuc` writes that call where
a program has `machine_func(M_SQLITE, ...)`, that is, where it uses `std/sqlite.e`.
A program that does not is as small as before.

## Build settings

`source/Makefile.gnu` (`SQLITE_FLAGS`) sets these. The makefile does not notice when they
change: delete `source/build/*/sqlite` to build SQLite again.

| Setting | Why |
| --- | --- |
| `SQLITE_THREADSAFE=0` | the runtime has one thread |
| `SQLITE_OMIT_LOAD_EXTENSION` | no code is loaded into the program from elsewhere |
| `SQLITE_OMIT_DEPRECATED`, `SQLITE_OMIT_SHARED_CACHE` | not used |
| `SQLITE_DQS=0` | text in double quotes is an error, not a string: it hides mistyped names |
| `SQLITE_DEFAULT_FOREIGN_KEYS=1` | foreign keys are enforced; SQLite's own default is off, for old programs |
| `SQLITE_DEFAULT_MEMSTATUS=0`, `SQLITE_LIKE_DOESNT_MATCH_BLOBS`, `SQLITE_DEFAULT_WAL_SYNCHRONOUS=1` | faster; SQLite's documentation recommends them |
| `SQLITE_ENABLE_FTS5`, `SQLITE_ENABLE_MATH_FUNCTIONS` | full-text search; `sqrt()` and the like |

It is compiled without `-ffast-math`, which SQLite does not allow, and without debugging
data (`-g0`), which would make `eu.a` 4.6 MB larger.

## Updating SQLite

1. Download the amalgamation from https://sqlite.org/download.html and compare its
   SHA3-256 with the one there (`openssl dgst -sha3-256`).
2. Copy `sqlite3.c` and `sqlite3.h` over the ones here.
3. Update the version, date, address, size and hash above.
4. Build on all five CI targets and run `tests/t_sqlite.e`.

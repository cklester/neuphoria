# yyjson in Neuphoria

Neuphoria's JSON support (`source/be_json.c`, used by `include/std/json.e`)
parses text and formats numbers with [yyjson](https://github.com/ibireme/yyjson).
This folder vendors **yyjson 0.13.0** (released 2026-09-08, MIT licence: see
`../LICENSE`). It is built with `zig cc` into the interpreter, the backend and
`eu.a`, on every target.

## What is here

- `../src/yyjson.c`, `../src/yyjson.h`: unchanged from the 0.13.0 release.
- `../LICENSE`: yyjson's licence.

## Build settings

`source/Makefile.gnu` (`YYJSON_FLAGS`) leaves out what Neuphoria does not use:

| Setting | Why |
| --- | --- |
| `YYJSON_READER_DEPTH_LIMIT` | `JSON_MAX_DEPTH` (1024 levels): yyjson does not count the outermost array or object, and refuses a depth equal to its limit |
| `YYJSON_DISABLE_INCR_READER`, `YYJSON_DISABLE_FILE`, `YYJSON_DISABLE_UTILS` | no incremental reading, file access, JSON Pointer or JSON Patch |
| `YYJSON_DISABLE_NON_STANDARD` | standard JSON only: no comments, trailing commas, `NaN` or `Infinity` |

yyjson's own writer is compiled, but only `yyjson_write_number()` is called:
`be_json.c` writes the rest straight from the Neuphoria object.

## Updating yyjson

1. Download the release's source archive from the yyjson GitHub releases page.
2. Copy `src/yyjson.c`, `src/yyjson.h` and `LICENSE` over the ones here.
3. Read the changelog for new compile-time options, and check that
   `YYJSON_READER_DEPTH_LIMIT` still works as described above and that
   `be_json.c`'s `unsafe_yyjson_*` calls still exist.
4. Update the version and date above.
5. Build on all five CI targets and run `tests/t_json.e`.

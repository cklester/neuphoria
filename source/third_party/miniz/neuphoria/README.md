# miniz in Neuphoria

`source/be_bytes.c`, used by `include/std/archive.e`, decompresses with
[miniz](https://github.com/richgel999/miniz). This folder vendors **miniz 3.1.2**
(released 2026-07-01, MIT licence: see `../LICENSE`). It is built with `zig cc` into
`neu`, `neuc` and `eu.a`, on every target.

## What is here

- `../src/miniz.c`, `../src/miniz.h`: unchanged from `miniz-3.1.2.zip` of the release
  (SHA-256 `f0446d863f9c19926ad9483c523fdc42e42b8d4a6a431d27e09d49c79a140d9a`).
- `../LICENSE`: miniz's licence.

## Build settings

`source/Makefile.gnu` (`MINIZ_FLAGS`) leaves out all but `tinfl_decompress()`:
compression, zip files, zlib's interface, `malloc`, files and the time. `std/archive.e`
reads zip and tar files itself, so that it decides what is safe to unpack.

## Updating miniz

1. Download `miniz-VERSION.zip` from the releases page of miniz.
2. Copy `miniz.c`, `miniz.h` and `LICENSE` over the ones here.
3. Update the version, the date and the SHA-256 above.
4. Build, and run `tests/t_archive.e` on all five CI targets.

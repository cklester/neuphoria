Neuphoria is a modern version of the [Euphoria](https://openeuphoria.org/) programming language, based on OpenEuphoria 4.2.

**This is an alpha: a first version to try.** Details may still change before 1.0, so keep a copy of anything important. Please report what goes wrong in [Issues](https://github.com/cklester/neuphoria/issues).

## Download

| Your computer | File ends in |
| --- | --- |
| Windows (64-bit) | `windows-x64.zip` |
| Mac with Apple silicon (M1 and later) | `macos-arm64.tar.gz` |
| Mac with an Intel processor | `macos-x64.tar.gz` |
| Linux on a PC | `linux-x64.tar.gz` |
| Linux on 64-bit ARM, such as a Raspberry Pi | `linux-arm64.tar.gz` |

With [Scoop](https://scoop.sh) on Windows:

```powershell
scoop bucket add neuphoria https://github.com/cklester/homebrew-neuphoria
scoop install neuphoria
```

With [Homebrew](https://brew.sh) on macOS and Linux:

```sh
brew install cklester/neuphoria/neuphoria
```

They may take a day to offer a new version. Or install nothing: unpack the file anywhere and run a program with `neu`, from the `bin` folder:

```
bin/neu demo/sanity.ex
```

`README.txt` in the folder has the rest. Windows 10 version 1903 or later is needed, macOS 13 or later, or a Linux with glibc 2.28 or later (Debian 10, Ubuntu 20.04, RHEL 8).

**`neuc` makes programs with nothing else installed**, because Zig is in every download. On Linux, `neuc` needs glibc 2.31 or later (Debian 11, Ubuntu 20.04, RHEL 9).

### Your computer may warn you

These programs are not signed yet.

- **Windows** may say "Windows protected your PC". Choose *More info*, then *Run anyway*.
- **macOS** may refuse to open them. Run this once, with the folder you unpacked:
  `xattr -dr com.apple.quarantine neuphoria-1.0.0-alpha.7-macos-arm64`

`SHA256SUMS` lets you check that a download is complete and unchanged.

## What is new since alpha 6

This version is about finding and removing errors. If you made programs with `neuc`, make them again: several of these fixes are in the programs themselves.

### Errors say where they are

A program made with `neuc` used to stop with a message only. Now it also tells the file, the line and the routine, and the calls that led there, as `neu` does:

```
shop.neu:2 in function price()
key "price" is not in the map
... called from shop.neu:7 in procedure show()
... called from shop.neu:11
```

This costs no speed. `neu` now names the right line for an error in a very small routine, and `crash()` shows where it was called.

### Faster with a lot of data

- **`m["x"] &= y` and `m["x"] = append(m["x"], y)`** copied the whole sequence each time with `neu` if `m` was a `map`, a record or had a type of your own. With `neuc`, `append` to a field of a record did.
- **Taking elements off the front**, with `s = remove(s, 1)` or `s = tail(s, n)`, no longer moves all the others.
- **These no longer slow down so much as the data grows:** `data:changes`, `apply_changes`, `group_by`, `filter`, `retain_all`, `mapping`, `match_replace`, `find_replace_callback`, `wrap`, `movavg`, and `base64:decode` of text with lines.
- **`next_prime` of a large number** gives the answer at once, where it gave up before.

### A better web server

- **No visitor can hold up the others**, by asking without a pause or by sending thousands of empty lines or tiny pieces.
- **Files are sent about five times faster.**
- **On Windows**, a server made with `neuc` lost about 11 KB of memory with each connection. That is gone.

## Errors that are gone

**If you use the database EDS, please update.** After `db_delete_table`, `db_clear_table` or many `db_create_table`, a table could be read and written with the keys of another. This error is in Euphoria 4 too. Also, `db_compress` now keeps the old file until the new one is complete.

- **Wrong results with `neuc`:** sums and products of constants beyond 32 bits, such as `2147483647 + 2147483647`; `poke` of numbers that are too large; and dividing a fraction by 0, which was no error.
- **Crashes with `neuc`:** `g[f(i)].name &= x` could stop the program.
- **Default values:** in `f("one", g("right"))`, a default value of `g` could take an argument of `f`. One with `or` in it could make `neu` refuse the program.
- **Records:** `r.name &= x` could leave a sequence that is not a string in a `string` field.
- **Memory that was never given back:** default values with `neuc`, and on Windows `setenv` and `free_code`. `pipeio:kill` left something behind on all systems.
- **Damaged files** could make a program hang, crash or go on with wrong values. This is so for saved data, maps, pictures and EDS databases.

## What can change in your programs

- **A write to a file that fails is an error**, for example when the disk is full. Before, the data was lost without a word. `puts`, `print`, `printf`, `flush`, `seek` and `close` stop the program, unless it catches the error with `try`. `write_file`, `write_lines`, `append_lines`, `dump`, `save_map` and `save_bitmap` return the value that they have for a failure.
- **`deserialize` of damaged data is an error.** Before, it gave a wrong value.
- **`serialize`, `deserialize` and `value`** take sequences that are up to 1024 deep in each other.
- **EDS:** `db_insert` without a table returns `DB_FATAL_FAIL`, and a damaged database is an error.
- **`movavg`** can differ in the last digits for fractions.

## Coming from Euphoria 4?

[The notes of alpha 2](https://github.com/cklester/neuphoria/releases/tag/v1.0.0-alpha.2) list what is different, above all what changes without a warning.

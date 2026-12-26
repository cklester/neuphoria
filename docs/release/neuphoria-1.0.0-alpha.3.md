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

There is nothing to install. Unpack the file anywhere and run a program with `neu`, from the `bin` folder:

```
bin/neu demo/sanity.ex
```

`README.txt` in the folder has the rest. Windows 10 version 1903 or later is needed, macOS 13 or later, or a Linux with glibc 2.28 or later (Debian 10, Ubuntu 20.04, RHEL 8).

**`neuc` makes programs with nothing else installed**, because Zig is now in every download. They are about 100 MB for it. On Linux, `neuc` needs glibc 2.31 or later (Debian 11, Ubuntu 20.04, RHEL 9).

### Your computer may warn you

These programs are not signed yet.

- **Windows** may say "Windows protected your PC". Choose *More info*, then *Run anyway*.
- **macOS** may refuse to open them. Run this once, with the folder you unpacked:
  `xattr -dr com.apple.quarantine neuphoria-1.0.0-alpha.3-macos-arm64`

`SHA256SUMS` lets you check that a download is complete and unchanged.

## What is new since alpha 2

### The language

- **Loops through a list:** `for name in names do`, and `for i, name in names do` with its place. In the interpreter they are faster than counting.
- **Values inside text:** `$"{name} owes {amount %.2f}"`. Any expression can be between the braces, and a code of `printf()` can follow it. `printf()` and `sprintf()` have a new code, `%v`, for a value of any kind.
- **5000 source files** in one program, instead of 256.

### Packages

`neupkg` is a new program that gets packages for your project:

```
neupkg new my-game
cd my-game
neupkg add cklester/csv
```

A package is a public Git repository, and there is nobody to ask: anyone can make one. `neupkg` writes the exact versions and a checksum of each to `neu.lock`, and never runs anything from a package. A package can bring a C library, which `neuc` copies next to your program. [The manual](https://github.com/cklester/neuphoria/blob/v1.0.0-alpha.3/docs/packages.txt) has the rest.

### The libraries

- **PostgreSQL** in `std/postgres.e`. Other tasks run while the server works. It needs PostgreSQL's own library, libpq, which is not in the download.
- **One way to use both databases** in `std/sql.e`: `sql_open("shop.db")` is SQLite, `sql_open("postgres://ann@localhost/shop")` is PostgreSQL, and the rest of the program is the same.
- **Archives** in `std/archive.e`: unpack `.zip`, `.tar.gz` and `.tar` files.
- **SHA-256** with `sha256()` and `sha256_file()` in `std/hash.e`.
- **Windows, menus and buttons**, as an experiment, in `iup/gui.e`. It may change or be replaced, so do not build on it yet. It needs IUP, which is not in the download: see `demo/iup`.

### The programs

- **Zig is included**, in the folder `zig`. `neuc` uses that one, even if another is on your `PATH`. The first program takes longer to make, while Zig prepares its libraries.
- **Faster:** maps in the interpreter, switching between many tasks, and sums with decimals in programs made by `neuc`.
- **Windows programs look right:** sharp on a scaled screen, and with modern buttons in programs made by `neuc`.
- **New demos:** a spelling corrector, a small Lisp, the One Billion Row Challenge, and an emulator of the CHIP-8 with two games.
- **The licences** of what is built into `neu` are in the folder `licenses`. Alpha 2 lacked them. If you give someone a program made by `neuc`, include those of the parts it uses.

## What may need a change in your program

- **`MD5` is gone** from `std/hash.e`. It never worked, and always gave 0.
- **`open_dll("libx.so")` on Linux and macOS** takes a library next to the program before one of the system.
- **Programs that call Windows directly with sizes in pixels** get a smaller, sharp window on a scaled screen. The manual says how to scale it, or how to have it stretched as before. raylib programs do not change.
- **`neuc -rc-file` reads the file as UTF-8.** If yours is in another code page, save it as UTF-8, or begin it with, for example, `#pragma code_page(1252)`. It no longer needs `windres`.

## Errors that are gone

Some of these gave a wrong answer without an error. If you made programs with `neuc`, make them again.

- **`neuc`:** a program could go on with the old value of a variable after a call to a routine that changes it, if that routine comes later in the program.
- **`neuc`:** `x[1][2] = f()` could store the value in another list, or lose it.
- **`neu`:** a small function with a `switch` over names of an `enum` could give a wrong answer.
- **`neu`:** the first assignment after an `include` could change a value of the included file instead.
- **`x[1][f()] = 9`** lost the 9 when a later `f()` changed `x`, in both.
- **Windows:** an argument such as `say "hi"` or `C:\a folder\` arrived broken in pieces.
- **Linux and macOS:** `move_file()` and `http_download()` could stop a program now and then.
- **`hash(x, SHA256)`** always gave 0.
- **`neubind`** left out constants made with a macro that has arguments.

## Coming from Euphoria 4?

[The notes of alpha 2](https://github.com/cklester/neuphoria/releases/tag/v1.0.0-alpha.2) list what is different, above all what changes without a warning.

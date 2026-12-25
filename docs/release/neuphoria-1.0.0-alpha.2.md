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

**To make programs with `neuc`**, install [Zig](https://ziglang.org/download/) 0.17 or later and put it on your `PATH`. On Linux, `neuc` needs glibc 2.31 or later (Debian 11, Ubuntu 20.04, RHEL 9).

### Your computer may warn you

These programs are not signed yet.

- **Windows** may say "Windows protected your PC". Choose *More info*, then *Run anyway*.
- **macOS** may refuse to open them. Run this once, with the folder you unpacked:
  `xattr -dr com.apple.quarantine neuphoria-1.0.0-alpha.2-macos-arm64`

`SHA256SUMS` lets you check that a download is complete and unchanged.

## What is new since Euphoria 4.1

### The language

- **A string type.** `string name = "Ann"` holds only text, and `string(x)` tells text from a list of numbers. `"Hi"` still equals `{72,105}`. Text takes far less memory, a byte for a character instead of eight, and searching, comparing and joining it is much faster.
- **Text in any language.** `length("中文")` is 2, and `s[i]` is a whole character. Files, the console, web pages and C functions are converted from and to UTF-8 for you. `std/unicode.e` has the finer rules.
- **`try`, `catch`, `finally` and `throw`:** a program can go on after an error.
- **A map type built in**, with `=>`, and `for key => value in m` to go through one. `std/data.e` helps with nested data.

### The libraries

- **SQLite databases** in `std/sqlite.e`, and a file that works like a map in `std/store.e`. Nothing has to be installed.
- **A web server** in `std/net/server.e`, and HTTPS and WebSockets in `std/net/webclient.e`.
- **Several things at once** with `std/async.e`: a download can go on while the rest of the program runs.
- **JSON** in `std/json.e`.
- **Graphics and games** with [raylib](https://www.raylib.com/), and buttons and lists with raygui. The Windows download includes both. See `demo/raylib`.
- **C libraries are easier to use.** Structs can be passed by value, whole lists of numbers can be handed over at once, and `bin/neubind.neu` makes a binding from a C header.

### The programs

- **Faster.** Arithmetic, sequences, maps, text and memory have all been sped up, above all in programs made by `neuc`.
- **Programs made by `neuc` find errors** such as a wrong subscript, and stop with a message, as in the interpreter. `-no-check` turns that off.
- **One compiler everywhere.** `neuc` uses Zig on Windows, Linux and macOS.
- **ARM64** Linux and Macs are supported, alongside x64.
- **Many fixes**, some for bugs that Euphoria 4.1 has too.

## What is different from Euphoria 4

Keep a copy of your program and its data before you change to Neuphoria. Many programs run unchanged. These are the exceptions.

### Nothing warns you about these

- **Pictures and other data that are not text:** add `BINARY_MODE` to `read_file` and `write_file`, and use `"rb"` and `"wb"` with `open`. Without it, the data is damaged without an error.
- **`?`, `print` and `sprint` show text as text:** `"Hi"` instead of `{72,105}`. Euphoria 4 cannot read all of what they write.
- **Text that starts as `{}`**, or comes from `repeat(' ', 10)` or an EDS database, is a list of numbers. It works as before, but is shown as numbers. Start with `""`, or put it in a `string` variable.
- **`length(text)` counts characters**, not bytes.
- **Keys have the same numbers on every system.** On Linux and macOS, Enter is 13 now, not 10, and Backspace 8, not 127. `std/console.e` has names for them.
- **A pointer or handle from C can be negative.** Test it with `= 0` or `!= 0`, not `> 0`, and write `-1` for one that is all ones.
- **`and_bits`, `or_bits`, `xor_bits` and `not_bits` give signed results:** `not_bits(0)` is -1.
- **Numbers with a fraction are 64-bit**, as in most languages. 64-bit Euphoria 4 kept a few more digits.
- **`split` in `std/regex.e`** keeps a last piece that is empty or has one character.
- **`string(x)` of `std/types.e`** accepted every list of characters. That test is now `all_characters(x)`.

The manual has the details: [text and strings](https://github.com/cklester/neuphoria/blob/v1.0.0-alpha.2/docs/text.txt), [pointers and handles](https://github.com/cklester/neuphoria/blob/v1.0.0-alpha.2/docs/platform.txt).

### Gone, or renamed

- **The programs have new names:** `neu`, `neuw` and `neuc` instead of `eui`, `euiw` and `euc`. You can have both languages on one computer.
- **Libraries that take Euphoria's own objects do not work.** That means wxEuphoria, and DLLs written in Euphoria 4 that exchange sequences. Libraries with a plain C interface work.
- **64-bit only.**
- **Binding and shrouding.** To make one executable file from a program, use `neuc`.
- **`std/net/http.e`.** Use `std/net/webclient.e`.
- **Watcom and Microsoft C** can no longer be used to make programs.

The version of the *language* is still 4.2, so programs that check it go on working.

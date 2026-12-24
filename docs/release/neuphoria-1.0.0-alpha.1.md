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

`README.txt` in the folder has the rest. macOS 13 or later is needed, or a Linux with glibc 2.28 or later (Debian 10, Ubuntu 20.04, RHEL 8).

**To make programs with `neuc`**, install [Zig](https://ziglang.org/download/) 0.17 or later and put it on your `PATH`. On Linux, `neuc` needs glibc 2.31 or later (Debian 11, Ubuntu 20.04, RHEL 9).

### Your computer may warn you

These programs are not signed yet.

- **Windows** may say "Windows protected your PC". Choose *More info*, then *Run anyway*.
- **macOS** may refuse to open them. Run this once, with the folder you unpacked:
  `xattr -dr com.apple.quarantine neuphoria-1.0.0-alpha.1-macos-arm64`

`SHA256SUMS` lets you check that a download is complete and unchanged.

## What is new since Euphoria 4.1

- **Faster programs.** Arithmetic, sequences, maps, text and memory have all been sped up, above all in programs made by `neuc`.
- **A map type built in**, with `=>`, and `for key => value in m` to go through one. `std/data.e` helps with nested data.
- **A string type.** `string name = "Ann"` holds only text, and anything else put in it is an error. `string(x)` tells text from a list of numbers. Text takes far less memory than before, and `?` shows it as text: `"Ann"` instead of `{65,110,110}`.
- **HTTPS and WebSockets** in `std/net/webclient.e`.
- **Several things at once** with `std/async.e`: a download can go on while the rest of the program runs.
- **JSON** in `std/json.e`.
- **Graphics and games** with [raylib](https://www.raylib.com/), and buttons and lists with raygui. The Windows download includes both. See `demo/raylib`.
- **C libraries are easier to use.** Structs can be passed by value, whole lists of numbers can be handed over at once, and `bin/eubind.ex` makes a binding from a C header.
- **One compiler everywhere.** `neuc` uses Zig on Windows, Linux and macOS.
- **ARM64** Linux and Macs are supported, alongside x64.
- **Many fixes**, some for bugs that Euphoria 4.1 has too.

## What is different from Euphoria 4

Most Euphoria 4 programs run unchanged. These are the exceptions:

- **The programs have new names:** `neu`, `neuw` and `neuc` instead of `eui`, `euiw` and `euc`. You can have both languages on one computer.
- **Libraries that take Euphoria's own objects do not work.** That means wxEuphoria, and DLLs written in Euphoria 4 that exchange sequences. Libraries with a plain C interface work.
- **`?`, `print` and `sprint` show text in quotes.** `? "Hi"` shows `"Hi"` instead of `{72,105}`. `value()` and `get()` read both.
- **`string` is a built-in type.** `string(x)` from `std/types.e` was true for any list of character codes. Now it is true only for real text, so `string({72,105})` is 0; use `all_characters(x)` for the old meaning. A program can still define its own type named `string`.
- **Text that starts as `{}` or comes from `repeat(' ', 10)` is a list of numbers.** It equals the same text and works as before, but `?` shows numbers and `string(x)` is 0. Start with `""`, or put it in a `string` variable.
- **64-bit only.**
- **`std/net/http.e` is gone.** Use `std/net/webclient.e`.
- **Numbers with a fraction are 64-bit**, as in most languages. 64-bit Euphoria 4 kept a few more digits.
- **`and_bits`, `or_bits`, `xor_bits` and `not_bits` give signed results:** `not_bits(0)` is -1.
- **Watcom and Microsoft C** can no longer be used to make programs.

The version of the *language* is still 4.2, so programs that check it go on working.

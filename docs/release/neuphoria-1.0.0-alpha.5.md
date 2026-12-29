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
  `xattr -dr com.apple.quarantine neuphoria-1.0.0-alpha.5-macos-arm64`

`SHA256SUMS` lets you check that a download is complete and unchanged.

## What is new since alpha 4

### Easier if you know another language

- **[A page for newcomers](https://github.com/cklester/neuphoria/blob/v1.0.0-alpha.5/docs/newcomers.txt)** from Python, Lua, C or Rust: how things are written, and what works differently.
- **`==` asks whether two values are the same**, with 1 or 0 as the answer: `if name == "Ann" then`. It takes texts and lists of any length. `=` still compares element by element.
- **Subscripts go after any value:** `date()[1]`, `split(line, ',')[2]`.
- **`s[2..]` and `s[..3]`** are slices as far as the end, and from the start.
- **Arguments can have names:** `draw("Hello", bold => 1)`. It is `=>`, as in a map, because `bold = 1` is already a comparison.
- **`$"""`** starts a text with values that goes over lines.
- **`and` and `or` skip the right side** wherever the left side settles the answer, not only in conditions. `ok = length(s) and s[1] = 'a'` no longer fails for an empty `s`.
- **Error messages that help:** for `elif`, `nil`, `x++`, `%`, `//`, `break` in a loop and the like, the message says what to write in Neuphoria.

### Passwords and logins

- **`std/password.e`**: `hash_password()` and `check_password()`, with Argon2id.
- **`random_bytes()` and `random_token()`** in `std/rand.e`: random numbers that nobody can guess.
- **`demo/net/login.neu`**: a small web site where people sign up, log in and log out.

### The libraries

- **`std/savedata.e`** keeps a program's own data, such as settings and best scores, in the right folder on every system, and in a browser.
- **Numbers in decimal notation are read exactly**, in programs and by `value()` and `to_number()`. `2.5e-3 = 0.0025` was false. `to_number()` reads exponents too.
- **`custom_sort()` and `sort_columns()`** take a quarter of the time, and elements that compare equal stay in their order.
- **Adding to a list within a list**, `g[n] = append(g[n], x)`, no longer copies that list: 125,000 of them took 0.38 seconds, and now 0.004.
- **Much faster with many elements:** `std/stack.e`, `remove_all()`, `retain_all()`, `transmute()`, `sample()`, `mode()` and url `decode()`.

## What may need a change in your program

- **A function on the right side of `and` or `or` may not be called**, also outside of conditions. In `ok = ok and save(x)`, nothing is saved once `ok` is 0. If it must be called, call it first: `integer saved = save(x)`. The warning `short_circuit` shows such places. `1 or {0, 5}` is now `1`, where it was `{1,1}`.
- **`find_first_wildcard()`, `peek_end()` of a stack, `powof2(0)` and `median()` of two numbers** gave wrong results. A program that made up for that must stop doing so.
- **`pop(sk, 0)`** of a stack is an error.

## Errors that are gone

If you made programs with `neuc`, make them again.

- **`m[1] = x` could crash** when the type of `m` came later in the program and `m` was a number.
- **`g[1][1] = {g}`** could put a list inside itself, and printing it never ended.
- **`neuc`:** `$` on the left side, as in `g[1][$] = 5`, could be the wrong place after a loop over a list. `g[1] & f()` could use freed memory if `f()` changed `g[1]`.
- **A small routine that changes its own parameter**, called with a variable, could change that variable too.
- **Dates:** adding months crashed if the new month did not have that day. `%p` was AM just after noon.
- **`url:parse()`** went wrong for `"http:"`, for `@` and `:` in the path, and for IPv6 addresses. `parse_querystring()` read `%2f` as 2.
- **`geomean()`, `harmean()`, `approx()`, `rand_range()` and `fib()`** gave wrong results in some cases.
- **`mem_copy()` and `mem_set()`** crashed with a negative number of bytes. It is an error with a message now.
- **`rand()` in a browser:** pages opened in the same second got the same numbers.
- **The interactive prompt** no longer gets stuck after a mistake within a `$"..."` text.

## Coming from Euphoria 4?

[The notes of alpha 2](https://github.com/cklester/neuphoria/releases/tag/v1.0.0-alpha.2) list what is different, above all what changes without a warning.

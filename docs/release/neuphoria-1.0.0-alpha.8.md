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
  `xattr -dr com.apple.quarantine neuphoria-1.0.0-alpha.8-macos-arm64`

`SHA256SUMS` lets you check that a download is complete and unchanged.

## What is new since alpha 7

### Functions are values

Give a function to another one by its name, without parentheses:

```
include std/sort.e

function by_age(map a, map b)
    return compare(a.age, b.age)
end function

people = custom_sort(by_age, people)
```

- **Keep them in variables**, of the type `routine`, and call them from there: `routine f = by_age`, then `f(x, y)`. This is about as fast as a call by name.
- **Put them in sequences, maps and records**, for example a button with the function that it calls.
- **A misspelled name is found before the program starts.** `routine_id("by_agee")` just gave -1.
- **The whole library takes them:** `custom_sort`, `filter`, `apply`, `call_back`, tasks, the web server and the window library.
- **`filter` and `apply`** no longer need a second parameter in your function if it has no use for it.

`routine_id()` is still there, for a name that comes from a file or a user, and programs that use it still work. [The manual](https://github.com/cklester/neuphoria/blob/v1.0.0-alpha.8/docs/dynamic.txt) has a section "Functions as values".

### Windows and buttons

For lists with buttons in every row, `iup/gui.e` has:

- **A value for the function of a button:** `gui:button("Delete", on_delete, p.id)` calls `on_delete(p.id)`, so one function does for all rows.
- **`gui:set_elements()`** changes the rows while the window is open, and **`gui:scroll_box()`** scrolls them.
- **Keys:** `gui:on(win, gui:KEY_PRESSED, on_key)`.
- **A function with the wrong number of parameters** is found when the window is made, not at the first click.

There are two new samples in `demo/iup`: `people.neu`, a list with Edit and Delete in every row, and `calculator.neu`.

### Programs that you give to others

**A program made with `neuc` no longer contains your user name and folders.** They were in it, though not visible when it ran. If you gave such programs to others and mind this, make them again.

## Errors that are gone

- **Default values** that name a constant or function further down in the file could stop `neu` and `neuc` with an internal error, mostly if one default value called a function that has another.
- **`call_func` and `call_proc` with `neuc`** crashed if the number from `routine_id()` had been computed as a decimal number, such as 2.0.
- **`try` in a small function:** `neu` and `neuc` could refuse a correct program, with "Type Check Error when inlining literal".
- **`sprintf` with `%v`** of long values used a little more memory each time.
- **`neuc`:** `object(x) = 3` and the like in a condition was always false.

## What can change in your programs

- **`option_switches()` and `include_paths()`** give an empty sequence in a program made with `neuc`. That is where the user name and the folders were.

## Coming from Euphoria 4?

[The notes of alpha 2](https://github.com/cklester/neuphoria/releases/tag/v1.0.0-alpha.2) list what is different, above all what changes without a warning.

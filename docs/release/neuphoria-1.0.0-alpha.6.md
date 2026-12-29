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
  `xattr -dr com.apple.quarantine neuphoria-1.0.0-alpha.6-macos-arm64`

`SHA256SUMS` lets you check that a download is complete and unchanged.

## What is new since alpha 5

### Records

A record is a map with fields that you declare once, each with its type:

```
record person
    string name
    integer age = 0
end record

person ann = person(name => "Ann")
ann.age += 1
```

- **A misspelled field is found before the program runs:** for `ann.agee` the message lists the fields that there are. A value of the wrong type stops at the line that puts it there.
- **It is still a map.** All that works with maps works with records: printing, comparing, JSON, `for name => value in ann do`.
- **`x.name` works on every map**, as another way to write `x["name"]`.
- **They are fast.** Reading a field takes about 3 billionths of a second with `neu`, and half of one with `neuc`.

### Sequences that say what they hold

```
sequence of person people = {}
people = append(people, person(name => "Bob"))
people[1].age = 31
```

- **The fields are checked here too:** `people[1].agee` and `people.name` are found before the program runs.
- **In a loop**, `for p in people do`, each `p` is known to be a person.
- **For variables, parameters and fields.** A person can have a `sequence of address homes`, or a `sequence of person children`.
- **Long sequences stay fast.** What is known to be right is not checked again.

With `neuc`, each field that you change is checked, but not whole records or sequences. So try a program with `neu` first.

[The manual](https://github.com/cklester/neuphoria/blob/v1.0.0-alpha.6/docs/refman_2.txt) has a section on records. The demos Snake and Meteors use them.

### Smaller things

- **Maps with fixed keys**, such as `m["name"]`, are read faster.
- **Reserved words can name an argument**, as in `f(type => 3)`.
- **A default value can have `and`, `or` and `not` in it.**

## Errors that are gone

- **`delete_routine()` with a value that is written in the program**, such as `delete_routine("abc", id)`, could crash with `neu` after a few times.
- **`neuc`:** `delete_routine()` of a text or a constant crashed, and a clean-up routine could run late or never. If your program uses it, make it again.

## Coming from Euphoria 4?

[The notes of alpha 2](https://github.com/cklester/neuphoria/releases/tag/v1.0.0-alpha.2) list what is different, above all what changes without a warning.

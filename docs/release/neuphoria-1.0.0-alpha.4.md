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
  `xattr -dr com.apple.quarantine neuphoria-1.0.0-alpha.4-macos-arm64`

`SHA256SUMS` lets you check that a download is complete and unchanged.

## What is new since alpha 3

### Games and graphics

- **Physics with [Box2D](https://box2d.org) 3.2**, in `box2d/helpers.e`: things fall, stack, roll and hang from joints. The Windows download has the library, and `demo/raylib/README.md` says how to get it elsewhere.
- **Physics in three dimensions with [Box3D](https://github.com/erincatto/box3d)**, in `box3d/helpers.e`, as an experiment. It is new and still changes, so a later version of Neuphoria may break a program that uses it. The Windows download has this one too.
- **Programs in a browser**, as an experiment. `neuc -web game.neu` makes a folder with a web page that runs a raylib program on computers and phones, ready to upload. It needs Emscripten and a library that you build from Neuphoria's source: [the manual](https://github.com/cklester/neuphoria/blob/v1.0.0-alpha.4/docs/web.txt) says how.
- **raylib takes lists:** `DrawLineStrip({{0, 0}, {50, 80}, {100, 20}}, 3, RED)` draws a line through three points, where you had to put them in memory first. `image[Image_width]` is an image's width. Programs that pass an address still work.
- **New demos:**
  - `wordfall.neu`: spell words, and the letters above fall down. Every grid can be cleared.
  - `patchword.neu`: a puzzle between a crossword and a Sudoku.
  - `topple.neu` and `tumble.neu`: a wrecking ball and a castle, in two and in three dimensions.
  - `squares.neu`: finds squares in which every row and every column is a word.

### Packages

- **`neupkg search`** shows the packages that people offer on GitHub, and `neupkg search csv` those with that word in the name, topics or description, with their stars and when they last changed. If you made a package, give its repository the topic `neuphoria-package` and it is in the list.
- **Harmful packages:** nobody has to approve a package, but if one turns out to be harmful, `neupkg` refuses to add, install or update it, and says why. Junk is hidden from the search. [The manual](https://github.com/cklester/neuphoria/blob/v1.0.0-alpha.4/docs/packages.txt) has the rules.

### The libraries

- **Multicast** in `std/socket.e`, with which programs on a local network can find one another: `join_multicast()`, `leave_multicast()`, `set_multicast_ttl()`, `set_multicast_loop()` and `set_multicast_interface()`.
- **`local_address(sock)`** gives the address and port of a socket. Bind it to port 0, and this tells which free port the system picked.

### The programs

- **No empty console window on Windows** behind a program with a window of its own. The next part says what this changes.
- **`neubind`** binds more: structs and lists of them where C takes a `const` pointer, constant structs, and with `-members` the place of each member of a struct. A binding that you made before works as it did. Run neubind again to get these.
- **Faster:** `clear_screen()` in a classic Windows console window, about 0.02 seconds instead of 0.25; `floor(a / b)` of integers; and many `for` loops in programs made by `neuc`.
- **A new icon** for `neu.exe`, `neuw.exe` and `neuc.exe`.

## What may need a change in your program

- **`neuc` on Windows makes window programs unless you say `-con`.** The `eu.cfg` of the download had `-con` until now. For a program that prints in the terminal, write `neuc -con hello.ex`.
- **`neuw`, and programs made without `-con`, are now real window programs.** Until now they were console programs by mistake.
  - A console window still opens when such a program first prints something or reads the keyboard, and closes when the program ends. After an error it stays open until you press Enter.
  - Started from a terminal, such a program prints in a window of its own, and the terminal does not wait for it. Use `neu`, or `neuc -con`, for a program that belongs in a terminal. Output sent to a file or a pipe still goes there.
  - `ifdef GUI` is now true in `neuw`, and `ifdef CONSOLE` is not. In a program made by `neuc` without `-con`, both were true; now only `GUI` is.
- **`receive_from()` gives the right port of the sender.** Its two bytes were the wrong way round, so an answer sent there did not arrive. A program that turned them round itself must stop doing so.
- **2 to the power 62**, one more than the highest integer, is refused by an `integer` variable in programs made by `neuc`, as `neu` did already.

## Errors that are gone

If you made programs with `neuc`, make them again.

- **`neuc`:** `integer a = sqrt(x)`, or another integer that came from a calculation with decimals, could crash the program when `a` was put in another variable or in a sequence.
- **A `switch` with a negative case**, such as `case -1`, could miss it and damage the program's memory, when another case was a constant that is only known when the program runs. `neuc` could stop with an error.
- **`floor(a / b)` of two integers** with more than 53 bits could have wrong last digits when one was negative.
- **`s &= s`** could crash when `s` had been made shorter just before.
- **Linux and macOS:** a program started with `system()` or `system_exec()` did not show what the user typed, if `get_key()` or `wait_key()` had been used before.
- **A C `uint64_t` with all its bits set** lost all but one of them when it was given back to C.
- **`connect()`** to something that is no address kept a little memory each time.

## Coming from Euphoria 4?

[The notes of alpha 2](https://github.com/cklester/neuphoria/releases/tag/v1.0.0-alpha.2) list what is different, above all what changes without a warning.

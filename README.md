# Neuphoria

[![Neuphoria CI](https://github.com/cklester/neuphoria/actions/workflows/neuphoria.yml/badge.svg)](https://github.com/cklester/neuphoria/actions/workflows/neuphoria.yml)

**Neuphoria** is a modernized fork of the [Euphoria](https://openeuphoria.org/)
programming language. It keeps what makes Euphoria good, and updates the parts
that have aged:

- **The same language.** Simple, readable syntax; atoms, sequences and objects;
  fast interpretation; the Euphoria-to-C translator; and direct calls into C and
  C++ libraries.
- **Euphoria 4 programs are easy to bring over.** Many run unchanged. Some need
  changes, because a cleaner language comes before full compatibility: see
  [Differences from Euphoria 4.2](#differences-from-euphoria-42).
- **One compiler for every platform.** Neuphoria builds with
  [zig cc](https://ziglang.org/) on Windows, Linux and macOS. Watcom and MSVC
  are no longer supported.
- **Faster internals.** Text and lists of decimals are stored compactly, C code
  does more of the work, and speed is tracked with the benchmark suite in [`bench/`](bench/).

Neuphoria is based on OpenEuphoria 4.2 (the `all-fixes` line). It is in alpha:
you can [download a release](https://github.com/cklester/neuphoria/releases) for
Windows, Linux and macOS, but details may still change before 1.0.

Do you already know how to program? [This page](manual/newcomers.md) shows how
things are written in Neuphoria, and what may work differently from what you expect.

## Installing

On Windows, with [Scoop](https://scoop.sh):

```powershell
scoop bucket add neuphoria https://github.com/cklester/homebrew-neuphoria
scoop install neuphoria
```

On macOS and Linux, with [Homebrew](https://brew.sh):

```sh
brew install cklester/neuphoria/neuphoria
```

[homebrew-neuphoria](https://github.com/cklester/homebrew-neuphoria) tells how to get
Scoop or Homebrew. You need neither: a
[download](https://github.com/cklester/neuphoria/releases) runs from any folder.

## A taste of the language

```euphoria
include std/io.e

sequence primes = {}
for n = 2 to 50 do
    integer is_prime = 1
    for i = 1 to length(primes) do
        if remainder(n, primes[i]) = 0 then
            is_prime = 0
            exit
        end if
    end for
    if is_prime then
        primes &= n
    end if
end for

printf(STDOUT, "%d primes:\n", length(primes))
? primes
```

[The manual](https://cklester.github.io/neuphoria/) has the language, the tools and
[the library](manual/library/README.md), with [every name of it](manual/library/names.md).

## Packages

`neupkg` comes with Neuphoria. It makes projects, and gets the packages they use, from
GitHub, GitLab and Codeberg:

```sh
neupkg search               # the packages that others made
neupkg new my-game          # a folder with neu.json and a program that runs
cd my-game
neupkg add ann/csv          # github.com/ann/csv, and what it needs
neu my-game.neu
```

After that, `include csv/csv.e` works in the project. `neu.lock` keeps the exact versions,
with a SHA-256 of each, so that `neupkg install` gives everyone the same files. A package
is a public git repository with a `neu.json`, and its versions are its tags:
[Packages](manual/using/packages.md) tells how to make one.

## Building

You need:

- [Zig](https://ziglang.org/download/) 0.17 or later, on your `PATH`.
- GNU make. On Windows, `choco install make` or the one from MSYS2/Git for
  Windows works.
- A Neuphoria to start with, because the front end is written in Neuphoria.
  [Download a release](https://github.com/cklester/neuphoria/releases), 1.0.0-alpha.2
  or later, unpack it, and note its `bin` folder. CI builds with the release named in
  `packaging/bootstrap.sh`. Euphoria 4.1.0 still works for now, but is no longer
  tested.

Then, from a bash shell (Git Bash on Windows):

```sh
cd source
export PATH="$PWD/zig:$PATH"        # the zig-cc, zig-ar and zig-rc wrappers
./configure --eubin /path/to/its/bin \
            --cc zig-cc --rc zig-rc --arch x86_64 \
            --build "$PWD/build"
make -j4 HOSTCC=zig-cc interpreter translator library
```

This produces `neu` (the interpreter), `neuc` (the translator) and the runtime
library in `source/build`. Without `--eubin`, the build uses the `neu` or `eui` on
your `PATH`.

Builds run on any CPU of their architecture. For a build tuned to your own machine,
set `ZIG_MCPU=native` when running `make`. The translator does the same for the
programs it compiles; `neuc -extra-cflags -mcpu=native` tunes one for your machine.

Add `ELTO=1` to the `make` command for a link-time-optimized `neu` and `neuc`. It is off by default because the results are mixed. In the benchmark suite,
string, map and call-heavy code runs 3–6% faster, but floating-point and
sequence arithmetic run 6–12% slower.

On Linux, `make pgo` builds profile-guided copies of `neu` and `neuc` in
`source/build/pgo`, using clang, because zig cc lacks LLVM's profiling runtime. It
builds instrumented copies, runs them on the translator and some library tests, and
rebuilds with what they recorded. In the benchmark suite they run about 5–8% faster
than the normal build. Name the tools if they carry a version:

```sh
CLANG=clang-18 make pgo HOSTCC=zig-cc PGO_PROFDATA=llvm-profdata-18
```

### Windows release

CI makes a Windows zip of `main` every night and tries it out, once the tests
pass. To download the latest, sign in to GitHub, open the newest
[successful run](https://github.com/cklester/neuphoria/actions/workflows/neuphoria.yml?query=branch%3Amain+event%3Aschedule+is%3Asuccess),
and pick `neuphoria-dev-...-windows-x64.zip` under *Artifacts*. GitHub keeps each
one for 90 days. These are development builds, not releases.

To make one yourself, build Neuphoria first. This then packages the
result as a zip that runs from any folder, with libcurl (HTTPS and WebSockets),
raylib (graphics), raygui (buttons and lists), Box2D and Box3D (physics) next to `neu.exe`:

```sh
packaging/win32/release.sh --version 1.0.0
```

It needs Zig on `PATH`, unpacked from Zig's own download. It downloads the libraries listed in
[`packaging/win32/libraries.txt`](packaging/win32/libraries.txt), checks their
SHA-256, and tries the zip out before it reports success. The zip lands in
`source/build/release`. That Zig goes into it whole, so
`neuc` works with nothing else installed.

In the zip, `file-types.cmd` lets Windows open `.neu`, `.ex` and `.exw` programs
with that folder's Neuphoria when they are double-clicked. It leaves `.ex` and
`.exw` to Euphoria, or any other program that already has them, unless given
`/force`, and `/remove` undoes it.

On Linux and macOS, build the `shared-library` target too, and
`packaging/unix/release.sh` makes a `.tar.gz` in the same way. It uses the
system's libcurl, and does not include raylib.

[`release.yml`](.github/workflows/release.yml) makes the files of a release for
all five platforms, built so that they run on older systems too, and drafts the
release when a version tag is pushed. If a trial run of that commit has passed, the
draft gets its files.

### Tests and benchmarks

```sh
cd tests
../source/build/neu -i ../include ../source/eutest.ex -i ../include \
    -exe ../source/build/neu -log
```

The benchmark suite is described in [`bench/README.md`](bench/README.md).

For each push, CI builds Neuphoria on Linux and Windows and runs the interpreted
tests, in about 10 minutes. Every night it tests `main` in full: also on macOS, with the
translated tests, a coverage report and the benchmarks. A release needs that full test.
No test is expected to fail, on any platform.

## Differences from Euphoria 4.2

- **Atoms are 64-bit doubles** on 64-bit builds, instead of 80-bit long
  doubles. Floating-point code is much faster (the n-body benchmark runs 40–50%
  faster), and results match other languages. Building with `-DEUDOUBLE_LONG`
  brings back long doubles.
- **Bitwise results are signed on 64-bit.** `and_bits`, `or_bits`, `xor_bits` and
  `not_bits` return signed 64-bit values, so `not_bits(0)` is `-1`. Their old
  unsigned results could not be held exactly in a double.
- **`std/net/http.e` is gone.** `std/net/webclient.e` takes its place. It has
  HTTPS and WebSockets (through the system's libcurl) but returns other values;
  its documentation lists the differences. A program that includes the old name
  stops with a message.
- **`try` and `catch` are new.** An error in a `try` block goes to its `catch`, and
  the program goes on. `throw(value)` makes an error of your own. The caught error is
  a map with the message, the line and the call stack. What follows `finally` runs
  in any case, to close files and the like.
- **Programs made with `neuc` check for errors**, such as a wrong subscript, and stop
  with a message as the interpreter does, instead of crashing or going on with wrong
  values. That takes about 5% of the speed. `neuc -no-check` turns it off, except in a
  program with a `try`.
- **There is an interactive prompt**: `neu source/repl.ex` runs what you type, line by
  line, and shows the value of an expression such as `x + 1`. A routine or a block can
  take several lines. A mistake shows its message, and the prompt goes on. It is the
  interpreter that is written in Euphoria, so it is much slower than `neu`.
- **`ned` is a new editor**, for the terminal: `ned game.neu`. It has undo, colours, the mouse
  and the clipboard, and F5 runs the program and goes to the place of an error. It takes the
  place of `edx`, which is gone. [Its page](manual/tools/ned.md) has the keys.
- **`eudist` is gone.** To give a program to others, make one file of it with `neuc`, or send
  them its folder.
- **`std/terminal.e` is new**, for programs that use the whole terminal, such as a menu or
  an editor: colours, keys, the mouse, pasting and the clipboard, the same on every system.
- **`std/async.e` is new.** `async()` starts a routine as a job, and `wait_for()`
  waits for a job, a timer or an event while the rest of the program goes on.
  `http_get()` holds up only the task that calls it. An error in a job goes to whoever
  waits for it.
- **`std/net/server.e` is new**, a web server: `route("GET /hello/:name", routine_id("hello"))`
  says which function answers an address, and `serve(8080)` starts it. It has forms,
  file uploads, cookies, JSON and folders of files, and serves many visitors at
  once. An error in one of your functions gives that visitor an error page, and is
  written down; the server goes on. `neu bin/neuserve.neu folder` shows a folder in the browser with nothing to
  write. `demo/net/web_app.neu` is a small example.
- **`std/password.e` is new**: `hash_password()` makes a text to keep in place of a
  password, and `check_password()` tells whether a password is right. It uses Argon2id,
  as is advised today. `random_token()` and `random_bytes()` in `std/rand.e` give random
  numbers that nobody can guess, for logins and keys. `demo/net/login.neu` is a small web
  site with accounts.
- **`std/sqlite.e` is new**: [SQLite](https://sqlite.org/) databases, with nothing to
  install. `sqlite_query(db, "select name from friend where age > ?", {30})` returns
  the rows as sequences or maps. SQLite is part of `neu`, and of a program made with
  `neuc` only if it uses this file. `demo/notes.neu` is a small example.
- **`std/postgres.e` and `std/sql.e` are new**: [PostgreSQL](https://www.postgresql.org/)
  databases, and one way to use both kinds. `sql_open("notes.db")` opens a file with
  SQLite, `sql_open("postgres://ann@localhost/shop")` a database on a server, and the
  rest of the program stays the same. Other tasks run while a server works. PostgreSQL
  needs its own library, libpq, on the computer.
- **`std/store.e` is new**: a file that works like a map. `store_put(s, "window", {800, 600})`
  keeps any value under a key, and `store_get(s, "window")` gives it back, also the next
  time the program runs.
- **Text is characters, in any language.** `length("中文")` is 2. Files in text mode, the
  console, C strings, pipes, JSON, SQLite and web pages are converted from and to UTF-8;
  a file in binary mode has bytes. `upper()`, `t_alpha()` and regular expressions know
  every alphabet, and file names can have any character on Windows too, from Windows 10
  version 1903. English text works as before. A program that writes data to a file
  opened with `"w"`, or converts text itself, needs a change: see
  [Coming from Euphoria 4](manual/guides/from-euphoria.md).
- **`string` is a new type**, for text only. `string name = "Ann"` refuses anything
  else, and `string(x)` tells text from a list of numbers. `"Hi"` still equals
  `{72,105}`, but `?` and `print` show text in quotes. Text takes far less memory.
- **Maps are built in**: `map ages = {"Ann" => 31, "Bo" => 27}`, and
  `for name => age in ages do` goes through one. `std/data.e` helps with nested data.
- **Loops go through lists**: `for name in names do`, or `for i, name in names do`.
- **Values go inside text**: `$"{name} owes {amount %.2f}"`, or `$"""` for more than one
  line.
- **`==` asks whether two values are the same**: `if name == "Ann" then`. It takes texts
  and lists of any length, and gives 1 or 0. `=` still compares element by element.
- **`and` and `or` skip the right side** everywhere once the left side settles the answer,
  as they did in an `if`. So `ok = length(s) and s[1] = 'a'` is safe. A program that
  needs what a function on the right side does must call it first; `with warning` shows
  such places.
- **`a % b` is what is left after a division**, the same as `remainder(a, b)`, and `n %= b`
  goes with it.
- **Subscripts go after any value**: `date()[1]`, `split(line, ',')[2]`. `s[2..]` and
  `s[..3]` go as far as the end and from the start.
- **Arguments can have names**: `draw("Hello", bold => 1)`.
- **`std/json.e` is new**: it reads and writes JSON.
- **`std/archive.e` is new**: it unpacks `.zip` and `.tar.gz` files. `std/hash.e` has
  `sha256()`; its `MD5`, which never worked, is gone.
- **`open_dll()` looks next to the program first**, on every system, for a library
  whose name has no folder.
- **C libraries are easier to use.** Calls and call-backs go through
  [libffi](https://sourceware.org/libffi/), so structs can be passed by value.
  `bin/neubind.neu` makes a binding from a C header. Bindings for
  [raylib](https://www.raylib.com/) (graphics and games), raygui,
  [Box2D](https://box2d.org/) (physics) and Box3D (experimental) are included, with
  examples in [`demo/raylib`](demo/raylib/).
- **Windows, menus and buttons are an experiment.** `iup/gui.e` makes programs with the
  system's own on Windows, Linux and macOS, with a small Notepad in
  [`demo/iup`](demo/iup/). It may still change, or be replaced.
- **Pointers and handles from C are signed on 64-bit**, so a good one can be negative.
  Test it with `= 0`, not `> 0`.
- **Libraries that take Euphoria's own objects do not work**, such as wxEuphoria and
  DLLs written in Euphoria 4 that exchange sequences. Those with a plain C interface do.
- **Keys have the same numbers on every system**, with names such as `KC_LEFT` in
  `std/console.e`. `key_codes` and `set_keycodes` are gone.
- **`std/unicode.e` is new**: full upper and lower case, normal forms, the characters a
  reader sees, UTF-8 and UTF-16.
- **A program can have as many files open as the system allows**, not 37.
- **The programs are called `neu`, `neuw` and `neuc`**, instead of `eui`,
  `euiw` and `euc`, so both languages can be on `PATH` together. Programs
  still test for `EUI` and `EUC` with `ifdef`, and `eu.cfg` and `EUDIR` keep their
  names. Building Neuphoria from source still works with Euphoria 4's `eui`.
- **Binding and shrouding are gone**, with `eub`, `eubind` and `eushroud`. To make one
  executable file from a program, translate it with `neuc`. (`bin/neubind.neu` is
  another program, which makes bindings for C libraries.)
- **`g[i][j] = f()` calls `f()` before it looks at `g`, `i` and `j`**, as `g[i] = f()`
  always did. In Euphoria 4, what `f()` changed in `g` was lost.
- **`.neu` is a new file extension**, for programs and include files that need
  Neuphoria. `neu prog` looks for `prog.neu` first, then `prog.ex` and `prog.exw`.
  The old extensions stay valid, and the standard library keeps `.e`.
- **zig cc is the translator's default C compiler.** Watcom and MSVC support has
  been removed. So have the switches `-com`, `-stack`, `-force-build` and
  `-no-cygwin` of `neuc`, which did nothing any more.

## Roadmap

**Done**

- zig cc builds, CI and releases for Windows, Linux and macOS, with benchmarks and
  coverage. Neuphoria builds itself, without Euphoria.
- C calls and call-backs through libffi, instead of hand-written assembly.
- A package manager, `neupkg`.
- Compact text and lists of decimals, built-in maps, and faster memory allocation.
- Errors that a program can catch, a string type, and text in any language.
- SQLite, PostgreSQL, JSON, HTTPS and WebSockets, a web server, background jobs, and raylib.
- Zig in every download, so that `neuc` works with nothing else installed.
- Installing with Scoop on Windows, and Homebrew on macOS and Linux.

**Later**

- Structs with named fields, and anonymous functions and closures.
- A translator that writes cleaner, modern C.
- More compact layouts inside the interpreter, such as for its symbol table.
- Programs that use several processor cores.
- Android and iOS.

## Credits and licence

Neuphoria is built on the work of Robert Craig and Rapid Deployment Software,
who created Euphoria in 1993, and of the OpenEuphoria Group, who have developed it
since 2007. Like Euphoria, it has a short licence, much like MIT's: see
[LICENSE](LICENSE). The databases of `std/sqlite.e` are the work of the
[SQLite](https://sqlite.org/copyright.html) project, which is in the public domain.

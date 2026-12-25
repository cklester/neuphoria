# Neuphoria

[![Neuphoria CI](https://github.com/cklester/neuphoria/actions/workflows/neuphoria.yml/badge.svg)](https://github.com/cklester/neuphoria/actions/workflows/neuphoria.yml)

**Neuphoria** is a modernized fork of the [Euphoria](https://openeuphoria.org/)
programming language. It keeps what makes Euphoria good, and updates the parts
that have aged:

- **The same language.** Simple, readable syntax; atoms, sequences and objects;
  fast interpretation; the Euphoria-to-C translator; and direct calls into C and
  C++ libraries.
- **Existing code keeps working.** For now, programs written for Euphoria 4.x
  should run unchanged. Where Neuphoria deliberately differs, it is listed under
  [Differences from Euphoria 4.2](#differences-from-euphoria-42).
- **One compiler for every platform.** Neuphoria builds with
  [zig cc](https://ziglang.org/) on Windows, Linux and macOS. Watcom and MSVC
  are no longer supported.
- **Faster internals.** The runtime is moving towards a data-oriented design,
  and every change is measured with the benchmark suite in [`bench/`](bench/).

Neuphoria is based on OpenEuphoria 4.2 (the `all-fixes` line) and is in early
development. Expect breaking changes before a first release.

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

The Euphoria language reference applies to Neuphoria:
<https://openeuphoria.org/docs/>.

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

Every change to `main` gets a Windows zip, made and tried out by CI once the tests
pass. To download the latest, sign in to GitHub, open the newest
[successful run](https://github.com/cklester/neuphoria/actions/workflows/neuphoria.yml?query=branch%3Amain+is%3Asuccess),
and pick `neuphoria-dev-...-windows-x64.zip` under *Artifacts*. GitHub keeps each
one for 90 days. These are development builds, not releases.

To make one yourself, build Neuphoria first. This then packages the
result as a zip that runs from any folder, with libcurl (HTTPS and WebSockets),
raylib (graphics) and raygui (buttons and lists) next to `neu.exe`:

```sh
packaging/win32/release.sh --version 1.0.0
```

It needs Zig on `PATH`. It downloads the libraries listed in
[`packaging/win32/libraries.txt`](packaging/win32/libraries.txt), checks their
SHA-256, and tries the zip out before it reports success. The zip lands in
`source/build/release`. Zig itself is not in it, so `neuc` needs Zig installed.

In the zip, `file-types.cmd` lets Windows open `.neu`, `.ex` and `.exw` programs
with that folder's Neuphoria when they are double-clicked. It leaves `.ex` and
`.exw` to Euphoria, or any other program that already has them, unless given
`/force`, and `/remove` undoes it.

On Linux and macOS, build the `shared-library` target too, and
`packaging/unix/release.sh` makes a `.tar.gz` in the same way. It uses the
system's libcurl, and does not include raylib.

[`release.yml`](.github/workflows/release.yml) makes the files of a release for
all five platforms, built so that they run on older systems too, and drafts the
release when a version tag is pushed.

### Tests and benchmarks

```sh
cd tests
../source/build/neu -i ../include ../source/eutest.ex -i ../include \
    -exe ../source/build/neu -log
```

The benchmark suite is described in [`bench/README.md`](bench/README.md).

CI builds Neuphoria natively on Linux, Windows and macOS, runs the tests, makes a
coverage report and runs the benchmarks. It fails only on test failures outside
the known list carried over from Euphoria 4.2.

## Differences from Euphoria 4.2

- **Atoms are 64-bit doubles** on 64-bit builds, instead of 80-bit long
  doubles. Floating-point code is much faster (the n-body benchmark runs 40–50%
  faster), and results match other languages. Building with `-DEUDOUBLE_LONG`
  brings back long doubles.
- **Bitwise results are signed on 64-bit.** `and_bits`, `or_bits`, `xor_bits` and
  `not_bits` return signed 64-bit values, so `not_bits(0)` is `-1`. Their old
  unsigned results could not be held exactly in a double. 32-bit builds are
  unchanged.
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
- **`std/sqlite.e` is new**: [SQLite](https://sqlite.org/) databases, with nothing to
  install. `sqlite_query(db, "select name from friend where age > ?", {30})` returns
  the rows as sequences or maps. SQLite is part of `neu`, and of a program made with
  `neuc` only if it uses this file. `demo/notes.neu` is a small example.
- **`std/store.e` is new**: a file that works like a map. `store_put(s, "window", {800, 600})`
  keeps any value under a key, and `store_get(s, "window")` gives it back, also the next
  time the program runs.
- **Text is characters, in any language.** `length("中文")` is 2. Files in text mode, the
  console, C strings, pipes, JSON, SQLite and web pages are converted from and to UTF-8;
  a file in binary mode has bytes. `upper()`, `t_alpha()` and regular expressions know
  every alphabet, and file names can have any character on Windows too, from Windows 10
  version 1903. English text works as before. A program that writes data to a file
  opened with `"w"`, or converts text itself, needs a change: see
  [docs/text.txt](docs/text.txt).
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
- **`.neu` is a new file extension**, for programs and include files that need
  Neuphoria. `neu prog` looks for `prog.neu` first, then `prog.ex` and `prog.exw`.
  The old extensions stay valid, and the standard library keeps `.e`.
- **zig cc is the translator's default C compiler.** Watcom and MSVC support has
  been removed.

## Roadmap

1. **Foundations:** zig cc builds, native CI, benchmarks, coverage, and
   optional link-time and profile-guided optimization.
2. **Runtime internals:** data-oriented layouts for sequences, symbols and the
   interpreter's hot paths.
3. **A modern C interface:** libffi for calling C, replacing the hand-written
   assembly.
4. **A new translator:** C99 output and a cleaner code generator.
5. **Libraries:** database interfaces and other modern essentials.

## Credits and licence

Neuphoria is built on the work of Robert Craig and Rapid Deployment Software,
who created Euphoria in 1993, and of the OpenEuphoria Group, who have developed it
since 2007. Like Euphoria, it is released under the MIT licence: see
[LICENSE](LICENSE). The databases of `std/sqlite.e` are the work of the
[SQLite](https://sqlite.org/copyright.html) project, which is in the public domain.

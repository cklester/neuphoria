# Introduction

Neuphoria is a small, readable programming language. It comes from
[Euphoria](https://openeuphoria.org/), and keeps what makes that language pleasant: a few
kinds of values, words instead of symbols, and messages that tell you what went wrong.

```euphoria
include std/sort.e

map ages = {"Ann" => 31, "Bo" => 27, "Cy" => 45}

function by_age(string a, string b)
    return compare(ages[a], ages[b])
end function

sequence names = {"Cy", "Ann", "Bo"}

for name in custom_sort(by_age, names) do
    puts(1, $"{name} is {ages[name]}\n")
end for
```

This prints:

```
Bo is 27
Ann is 31
Cy is 45
```

Neuphoria is in alpha: details may still change before version 1.0.

## Where to go from here

- [Installation](installing.md) puts it on your computer, and runs a first program.
- [Coming from Python, Lua, C or Rust](newcomers.md) is for those who know another language.
- [Example programs](using/examples.md) explains a program line by line.
- [What differs from Euphoria 4.2](../README.md#differences-from-euphoria-42) is for those who
  know Euphoria.

## A few kinds of values

Everything in a program is one of two things:

- An **atom** is a number, whole or with decimals: `7`, `3.5`.
- A **sequence** is a list of values of any kind, also of other lists: `{1, 2.5, {"a", "b"}}`.
  It grows and shrinks as you change it, and you never reserve or free memory for it.

Arrays, tables, trees and queues are all sequences, so a routine that sorts, searches or prints
works on each of them.

The rest of the types say more exactly what a variable may hold:

| Type | What it holds |
| --- | --- |
| `integer` | a whole number |
| `string` | text, in any language |
| `map` | keys with values: `{"Ann" => 31}` |
| `routine` | a function or a procedure, to call later |
| `object` | anything |

You can add your own: a [record][records] has fields with names, and a [type][user-defined types]
can refuse any value that you do not want.

## What it gives you

- **Mistakes are found, and explained.** A wrong subscript, a variable without a value or a value
  of the wrong type stops the program with a message that says where and why. The file `ex.err`
  then has the value of each variable. A program can also [catch][try statement] an error and go on.
- **It is quick to run and to try.** `neu` starts a program at once, with nothing to compile.
- **It is fast.** In the [seven programs we compare](../bench/COMPARISON.md), `neu` takes less time
  than Python in all of them.
- **It makes programs that run on their own.** `neuc` turns a program into one executable file,
  which is faster still. See [the translator](guides/translator.md).
- **Much is included:** text in any language, JSON, SQLite and PostgreSQL databases, HTTPS and
  WebSockets, a web server, background jobs, and unit tests. See [the library](README.md#the-library).
- **It can use C libraries** directly. Those for 2D and 3D graphics, sound and physics have been
  made ready, for [games](../demo/raylib/README.md).
- **Others share their work.** `neupkg` gets [packages](using/packages.md) from GitHub, GitLab and
  Codeberg.

## The programs

| Program | What it does |
| --- | --- |
| `neu` | runs a program |
| `neuw` | runs a program without a console window. Windows only |
| `neuc` | makes an executable file of a program |
| `neupkg` | makes projects, and gets packages |

This manual writes `neu` everywhere. For a program with windows of its own, use `neuw`.

## How this manual writes things

- Names from a program are in `this type`, and so is what you type in a terminal.
- **Windows** is Microsoft's. **Unix** stands for the others, such as Linux and macOS. A program can
  ask which one it runs on, with the words `WINDOWS`, `UNIX`, `LINUX` and `OSX`: see the
  [ifdef statement].
- Folders are written as `demo/net`. In a program, `/` works on every system, Windows too.

## Where it comes from

Robert Craig made Euphoria, and released it in 1993 with his company, Rapid Deployment
Software. The OpenEuphoria Group has developed it since 2007. Neuphoria began in 2026, from
their version 4.2, to renew the language and its library. Some names remind you of that: the
settings are in `eu.cfg`, and older programs end in `.ex`.

You may use Neuphoria for anything, also for programs that you sell. [Licensing](licensing.md) has
the details.

[ifdef statement]: language/branching.md#ifdef-statement
[records]: language/declarations.md#records
[try statement]: language/flow-control.md#try-statement
[user-defined types]: language/declarations.md#user-defined-types

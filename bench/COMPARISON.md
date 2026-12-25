# Neuphoria and other languages

Seven programs that many programmers know, written in Neuphoria, Python and Lua, and four
of them in C too. In each language they do the same work and must end with the same result.

## Time

Seconds, so less is faster. `neu` runs a program straight away; `neuc` makes an `.exe` of it.

| Program | `neu` | `neuc` | Python 3.13 | LuaJIT 2.1 | LuaJIT, JIT off | C |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Spelling corrector, 40 mistakes | 0.104 | 0.065 | 0.144 | 0.145 | 0.230 | |
| Small Lisp, running a few programs | 0.090 | 0.012 | 0.120 | 0.029 | 0.034 | |
| CHIP-8 emulator, 6 million instructions | 0.249 | 0.067 | 1.179 | 0.036 | 0.268 | |
| Billion Row Challenge, with half a million | 0.080 | 0.042 | 0.102 | 0.144 | 0.127 | 0.018 |
| n-body, 400,000 steps | 0.786 | 0.110 | 1.303 | 0.030 | 0.307 | 0.015 |
| Spectral norm, 300 by 300 | 0.099 | 0.025 | 0.357 | 0.003 | 0.067 | 0.003 |
| Binary trees, 14 deep | 0.126 | 0.017 | 0.162 | 0.086 | 0.120 | 0.073 |

- **Python:** `neu` is faster in all seven, by 1.3 to 4.7 times, and `neuc` by 2 to 18 times.
- **LuaJIT** turns a program into machine code while it runs. Where
  the work is a loop of numbers it is far ahead: 2 to 8 times as fast as `neuc` in the emulator, n-body
  and spectral norm. `neuc` is 2 to 5 times as fast in the other four. With the JIT switched off, LuaJIT is
  a plain interpreter, and a very good one: it is ahead of `neu` in the small Lisp, n-body, spectral
  norm and, by a little, the trees.
- **C** is 2 to 8 times as fast as `neuc`, apart from the trees. There `neuc` wins because one
  empty sequence serves for all the leaves, and because it has its own store of memory for
  small sequences. This C program asks for each part of a tree with `malloc`; one with a
  store of its own would be faster.

## Memory

The most that each program used, in MB, with the language itself:

| Program | `neu` | `neuc` | Python 3.13 | LuaJIT 2.1 | C |
| --- | ---: | ---: | ---: | ---: | ---: |
| Spelling corrector | 21 | 13 | 15 | 7 | |
| Small Lisp | 17 | 7 | 13 | 5 | |
| CHIP-8 emulator | 17 | 7 | 12 | 5 | |
| Rows | 17 | 7 | 13 | 5 | 5 |
| n-body | 16 | 7 | 12 | 5 | 4 |
| Spectral norm | 16 | 7 | 11 | 5 | 4 |
| Binary trees | 18 | 9 | 14 | 23 | 6 |

`neu` uses the most in all but the trees.

## Length

Lines of code, without empty lines and comments. The other programs are left out: the
Neuphoria versions there can do more than what is timed.

| Program | Neuphoria | Python | Lua | C |
| --- | ---: | ---: | ---: | ---: |
| Spelling corrector | 108 | 43 | 71 | |
| n-body | 72 | 63 | 61 | 72 |
| Spectral norm | 44 | 19 | 48 | 49 |
| Binary trees | 28 | 21 | 29 | 52 |

Python is the shortest of the four in three of them, and Lua in n-body.

## What you give to a friend

| Language | What they need to run it on Windows |
| --- | --- |
| `neuc` | one `.exe` of 1.2 to 1.4 MB for the spelling corrector (and its book), the Lisp or the rows |
| `neu` | your program, `neu.exe` (6 MB) and its `include` folder (3 MB) |
| Python | your program, and Python itself: about 150 MB where it was measured, without added packages |
| LuaJIT | your program and LuaJIT, 0.6 MB |
| C | one `.exe` of 0.2 MB |

## How it was measured

On one Windows 11 PC with an AMD Ryzen 9 9900X, on Dec 25, 2026. The times are medians of 7
runs, with the languages taking turns. Each program times its own work, so starting up and,
for the rows, making the file are not counted. C was compiled with `zig cc -O2`. Other
computers give other numbers; to get your own, in this folder:

```
python python/compare.py --neu neu --neuc neuc --luajit luajit --cc "zig cc"
```

Each language has the program as one would normally write it there, without tricks for speed
or libraries for numbers such as NumPy, which can be much faster than plain Python.

The Neuphoria programs are `b_*.ex` in this folder, and the spelling corrector, the Lisp, the emulator and the
rows use the code of `demo/spell.neu`, `demo/lisp.neu`, `demo/raylib/chip8.neu` and
`demo/billion.neu`. The others are in `python`, `lua` and `c`.

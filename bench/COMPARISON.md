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

## Where Python does well

The seven programs above are ones in which Neuphoria is faster than Python. That is not so
everywhere. These are the rest of the programs in this folder, in the same units, on the
same computer (medians of 5 runs):

| Benchmark | `neu` | `neuc` | Python 3.13 |
| --- | ---: | ---: | ---: |
| `tasks`: 1,000 tasks that take turns | 0.023 | 0.048 | 0.023 |
| `map_ops`: putting, getting and removing in maps of 100,000 | 0.146 | 0.101 | 0.142 |
| `file_io`: writing and reading lines of a file | 0.316 | 0.301 | 0.398 |
| `str_build`: building, splitting and joining text | 0.273 | 0.340 | 0.376 |
| `raytrace`: a picture of balls | 0.186 | 0.043 | 0.288 |
| `calls_fib`: a function that calls itself | 0.802 | 0.174 | 1.464 |
| `squares`: double word squares of five letters | 0.187 | 0.072 | 0.340 |
| `galaxy`: 2,000 stars | 0.138 | 0.024 | 0.253 |
| `mandelbrot` | 0.159 | 0.010 | 0.302 |
| `birds`: a flock of 2,000 | 0.330 | 0.066 | 0.671 |
| `json`: reading and writing JSON | 0.227 | 0.185 | 0.455 |
| `seq_slice`: slices and subscripts | 0.880 | 0.465 | 3.657 |
| `int_sieve`: loops of integers | 0.888 | 0.594 | 5.549 |
| `int_math`: sums with integers | 1.022 | 0.377 | 8.096 |
| `c_calls`: calls into a C library | 1.154 | 0.603 | 10.981 |
| `seq_math`: sums with whole sequences | 0.831 | 0.747 | 13.449 |

Python does best where most of the work is in the parts of Python that are written in C: its
dictionaries, its text and its files. The program's own loops and sums then matter less.

- **Tasks:** Python's generators are as fast as `neu`, and twice as fast as `neuc`. This is the
  one benchmark where `neuc` is much slower than `neu`: a task of a compiled program has a real
  stack of its own, and the system switches between those. The interpreter only has to change
  which of its own lists it works on.
- **Maps:** `neu` is about as fast as Python.
- **Files:** on Windows Neuphoria is ahead, but in the tests that GitHub runs for us Python was up to
  1.5 times as fast on macOS and on Linux with ARM processors, and about equal on
  other Linux.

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

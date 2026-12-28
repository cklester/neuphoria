# Neuphoria benchmark suite

Small programs that time the paths Neuphoria plans to change, plus a driver
that records median times per commit.

| Benchmark | Measures |
| --- | --- |
| `b_int_sieve` | Integer loops and subscripts (scaled-up `demo/bench/sieve8k.ex`) |
| `b_int_math` | Integer arithmetic, including values that overflow into atoms |
| `b_fp_nbody` | Floating-point arithmetic (n-body simulation) |
| `b_seq_slice` | Appending, concatenation, slicing, nested subscripts |
| `b_seq_math` | Element-wise sequence arithmetic and comparisons |
| `b_str_build` | `sprintf`, repeated `&=`, `split`, `join`, `upper` |
| `b_map_ops` | `std/map` put, get, remove with integer and string keys |
| `b_calls_fib` | Recursive calls and `call_func` dispatch |
| `b_tasks` | 1,000 cooperative tasks yielding to one another |
| `b_file_io` | Writing and reading a text file |
| `b_c_calls` | `c_func` calls into the C library; `allocate`/`poke`/`peek`/`free` |
| `b_json` | `std/json.e`: parsing, reading and writing an array of 2,000 records |
| `b_raytrace` | The ray tracer of `demo/raylib/raytrace.neu`, without its window: floating point, small sequences, recursion |
| `b_galaxy` | The stars of `demo/raylib/galaxy.neu`, without their window: a tree built from sequences, then walked |
| `b_birds` | The flock of `demo/raylib/birds.neu`, without its window: subscripts into a grid, floating point |
| `b_mandelbrot` | The sums of `demo/raylib/mandelbrot.neu`: a tight loop of floating point |
| `b_spell` | The spelling corrector of `demo/spell.neu`: maps, slices and many short strings |
| `b_chip8` | The machine of `demo/raylib/chip8.neu`, without its window: integers, subscripts, a call for each instruction |
| `b_lisp` | The interpreter of `demo/lisp.neu`, which runs a few small programs: sequences inside sequences, routines that call themselves |
| `b_squares` | The search of `demo/squares.neu`: a tree of words, routines that call themselves, integers |
| `b_rows` | The adding up of `demo/billion.neu`: half a million lines of a file, a map, integers |
| `b_spectral` | Spectral norm, from the [Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/): floating point, a call for each sum. `b_fp_nbody` is another of its problems. |
| `b_trees` | Binary trees, also from there: making and freeing small sequences |

Each benchmark warms up, times its own work with `time()` (so startup is not
counted), and appends `name,mode,iterations,seconds,check` to the file named on
its command line. The `check` column is a result value: it must stay the same
across runs and builds, so a change that alters results shows up as `MISMATCH`.

## Running

```
eui run.ex -eui path/to/eui -runs 5 -label "what changed"
eui run.ex -eui path/to/eui -euc path/to/euc     (also times translated code)
eui run.ex -only fp_nbody                        (one benchmark)
```

The driver appends one row per benchmark and mode to `results.csv`:
`date,commit,platform,label,name,mode,iterations,runs,median_seconds,check`.
Compare rows with the same platform; shared CI machines are noisy, so treat
differences under about 10% as noise.

## History from CI

CI's nightly test of `main` runs the suite on each platform (3 runs each,
interpreted and translated). Its `bench history` job collects the five platforms' results,
appends them to `history.csv` on the `bench-data` branch, and compares each
with the median of the last five `main` runs on the same platform
(`history.sh`). CI machines differ in speed by more than a factor of two, so
the comparison allows for how fast that run's Python versions were. The run's
summary page shows it, and a result more than 30% slower than expected, or one
whose `check` value changed, gets a warning annotation. Nothing fails over it: runners are shared, so a warning means
"look closer", not "regression".

```
git fetch neuphoria bench-data
git show neuphoria/bench-data:history.csv
```

## Compared with Python

`python/b_*.py` do the same work as the `b_*.ex` of the same name, timed the
same way, and report the same check value, so a mismatch means the two did
not do the same work. `-python` times them too:

```
eui run.ex -eui path/to/eui -euc path/to/euc -python python3 -md compare.md
```

Their rows have the mode `python`. After the usual table, run.ex prints each
benchmark's interpreted, translated and Python times with how many times as
long Python took, and `-md FILE` writes that as a Markdown table. CI runs
them on Python 3.13 on every platform and puts the table in each job's
summary; `history.sh` uses the Python rows to tell how fast the machine was and
never warns about them, since Python is not what changes here.

The Python versions are written the way a Python programmer would write the
same loops, with lists, dicts, generators (for `b_tasks`) and `ctypes` (for
`b_c_calls`), not with NumPy or other C extensions: this compares the two
languages, not their libraries.

For `b_raytrace`, `b_galaxy`, `b_birds` and `b_mandelbrot`, where many would reach for NumPy, `python/np_*.py` do the same with it.
`run.ex` and CI do not run them; run them by hand with a Python that has NumPy. `demo/raylib/README.md` has the times.

[COMPARISON.md](COMPARISON.md) sets seven of them beside Python, LuaJIT and C, and shows where Python wins. `python/compare.py`
makes its tables; the Lua and C programs are in `lua` and `c`, and CI does not run them.

### Calls into a C library

`ffi/raylib_ffi.ex` times single calls into raylib that need no window
(structs passed and returned by value, floats, bools) from Neuphoria, and,
given a Python with the `raylib` package (`pip install raylib`), the same
calls through its Python-style `pyray` layer and its raw cffi layer:

```
cd ffi
eui -i ../../include raylib_ffi.ex python3
```

It prints nanoseconds per call as a Markdown table. The raylib demos
workflow runs it on every platform and shows it in the job summary.

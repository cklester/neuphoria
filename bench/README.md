# Neuphoria benchmark suite

Twelve small programs that time the paths Neuphoria plans to change, plus a driver
that records median times per commit.

| Benchmark | Measures |
| --- | --- |
| `b_int_sieve` | Integer loops and subscripts (scaled-up `demo/bench/sieve8k.ex`) |
| `b_int_math` | Integer arithmetic, including values that overflow into atoms |
| `b_fp_nbody` | Floating-point arithmetic (n-body simulation) |
| `b_seq_slice` | Appending, concatenation, slicing, nested subscripts |
| `b_str_build` | `sprintf`, repeated `&=`, `split`, `join`, `upper` |
| `b_map_ops` | `std/map` put, get, remove with integer and string keys |
| `b_calls_fib` | Recursive calls and `call_func` dispatch |
| `b_tasks` | 1,000 cooperative tasks yielding to one another |
| `b_file_io` | Writing and reading a text file |
| `b_c_calls` | `c_func` calls into the C library; `allocate`/`poke`/`peek`/`free` |
| `b_json` | `std/json.e`: parsing, reading and writing an array of 2,000 records |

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

Every CI job runs the suite (3 runs each, interpreted and translated). On a
push to `main`, the `bench history` job collects the five platforms' results,
appends them to `history.csv` on the `bench-data` branch, and compares each
with the median of the last five `main` runs on the same platform
(`history.sh`). The run's summary page shows the comparison, and a result more
than 15% slower, or one whose `check` value changed, gets a warning
annotation. Nothing fails over it: runners are shared, so a warning means
"look closer", not "regression".

```
git fetch neuphoria bench-data
git show neuphoria/bench-data:history.csv
```

"""Shared helpers for the Python versions of the Neuphoria benchmarks.

Each b_*.py does the same work as the b_*.ex of the same name, times it the
same way (after a warm-up, so start-up is not counted) and reports the same
check value, so run.ex -python can set the two side by side. report() appends
one CSV line, name,mode,iterations,seconds,check, to the file named by the
first command-line argument (bench_results.csv when none is given).
"""
import sys
import time

now = time.perf_counter


def report(name, iterations, seconds, check=""):
    if isinstance(check, float):
        check = "%.9f" % check
    line = "%s,python,%d,%.4f,%s\n" % (name, iterations, seconds, check)
    out = sys.argv[1] if len(sys.argv) > 1 else "bench_results.csv"
    with open(out, "a") as f:
        f.write(line)
    sys.stdout.write(line)

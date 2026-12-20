# File I/O, as b_file_io.ex: writing a text file, then reading it line by
# line and whole.
import os
from common import now, report

TMP = "bench_io.tmp"


def work(lines):
    with open(TMP, "w") as f:
        for i in range(1, lines + 1):
            f.write("line %d of the benchmark file, padded to a typical length\n" % i)
    count = 0
    with open(TMP) as f:
        line = f.readline()
        while line:
            count += len(line)
            line = f.readline()
    with open(TMP) as f:
        everything = f.read().splitlines()
    count += len(everything)
    os.remove(TMP)
    return count


ITERATIONS = 5
chk = work(100)  # warm-up

t0 = now()
for r in range(ITERATIONS):
    chk = work(100000)
report("file_io", ITERATIONS, now() - t0, "%d" % chk)

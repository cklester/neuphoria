# Text building, as b_str_build.ex: formatting, repeated += into a long
# string, split, join, case change.
from common import now, report


def work():
    s = ""
    for i in range(1, 3001):
        s += "item%d," % i
    parts = s.split(",")
    joined = ";".join(parts)
    joined = joined.upper()
    return len(joined) + len(parts)


ITERATIONS = 1000
chk = work()  # warm-up

t0 = now()
for r in range(ITERATIONS):
    chk = work()
report("str_build", ITERATIONS, now() - t0, "%d" % chk)

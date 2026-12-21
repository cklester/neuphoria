# Dictionaries: put, get and remove with integer and string keys, as
# b_map_ops.ex does with std/map.
from common import now, report


def work(n):
    m = {}
    for i in range(1, n + 1):
        m[i] = i * 2
    total = 0
    for i in range(1, n + 1):
        total += m.get(i, 0)
    for i in range(1, n + 1, 2):
        m.pop(i, None)
    s = {}
    for i in range(1, n + 1, 4):
        s["key%d" % i] = i
    for i in range(1, n + 1, 4):
        total += s.get("key%d" % i, 0)
    return total + len(m) + len(s)


ITERATIONS = 10
chk = work(1000)  # warm-up

t0 = now()
for r in range(ITERATIONS):
    chk = work(100000)
report("map_ops", ITERATIONS, now() - t0, "%d" % chk)

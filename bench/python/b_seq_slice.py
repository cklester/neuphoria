# List work: appending, concatenation, slicing, nested subscripts, as
# b_seq_slice.ex (indexes shifted to start at 0).
from common import now, report


def work():
    a = []
    for i in range(1, 2001):
        a.append(i)
    b = []
    for i in range(0, 2000, 10):
        b.append(a[i:i + 10])
    total = 0
    for i in range(len(b)):
        total += b[i][4]
    grid = [[0] * 60 for _ in range(60)]
    for i in range(60):
        for j in range(60):
            grid[i][j] = (i + 1) * (j + 1)
    for i in range(60):
        total += grid[i][59 - i]
    c = a[0:1000] + a[1000:2000]
    c.insert(0, total)
    return c[0] + len(c)


ITERATIONS = 28000
chk = work()  # warm-up

t0 = now()
for r in range(ITERATIONS):
    chk = work()
report("seq_slice", ITERATIONS, now() - t0, "%d" % chk)

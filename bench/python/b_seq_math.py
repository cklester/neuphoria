# Element-wise arithmetic on lists, as b_seq_math.ex does with whole
# sequences (a + b, c * 3, a < b and so on): Python has no such operators on
# lists, so each is a comprehension, the plain-Python way to write it.
from common import now, report

N = 10000


def work(a, b):
    c = [x + y for x, y in zip(a, b)]
    c = [x - y for x, y in zip(c, a)]
    c = [x * 3 for x in c]
    c = [x + 7 for x in c]
    lt = [int(x < y) for x, y in zip(a, b)]
    eq = [int(x == y) for x, y in zip(c, b)]
    c = [x & 1023 for x in c]
    c = [x % 97 for x in c]
    return c[N - 1] + lt[N - 1] + eq[0] + len(c)


a = list(range(1, N + 1))
b = [N - i + 1 for i in range(1, N + 1)]

ITERATIONS = 10000
chk = work(a, b)  # warm-up

t0 = now()
for r in range(ITERATIONS):
    chk = work(a, b)
report("seq_math", ITERATIONS, now() - t0, "%d" % chk)

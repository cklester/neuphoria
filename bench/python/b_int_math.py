# Integer arithmetic, as b_int_math.ex. Python integers never overflow, so
# boundary() copies what Neuphoria does past its integer range: k * k still
# fits in 62 bits (Neuphoria's integers), but an inexact division makes a
# float, as there, and floor() brings it back to an integer.
import math
from common import now, report


def churn(n):
    acc = 7
    for i in range(1, n + 1):
        acc = (acc * 31 + i) % 1000003
        acc = acc ^ (i & 255)
    return acc


def boundary(n):
    big = 0
    k = 1073741823
    for i in range(1, n + 1):
        big = k * k
        big = big // 3 if big % 3 == 0 else math.floor(float(big) / 3)
        k = (k + i) % 1073741824
    # floor() gave back an integer, so an integer remainder, as Neuphoria's
    return big % 1000


ITERATIONS = 120
chk = churn(1000) + boundary(1000)  # warm-up

t0 = now()
for r in range(ITERATIONS):
    chk = churn(1000000) + boundary(200000)
report("int_math", ITERATIONS, now() - t0, "%d" % chk)

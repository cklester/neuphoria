# Integer loops and subscripts, as b_int_sieve.ex.
from common import now, report


def sieve(n):
    flags = [1] * (n + 1)          # index 0 unused, so indexes match the .ex
    count = 0
    for i in range(2, n + 1):
        if flags[i]:
            for k in range(i + i, n + 1, i):
                flags[k] = 0
            count += 1
    return count


ITERATIONS = 1400
primes = sieve(1000)  # warm-up

t0 = now()
for r in range(ITERATIONS):
    primes = sieve(81920)
report("int_sieve", ITERATIONS, now() - t0, "%d" % primes)

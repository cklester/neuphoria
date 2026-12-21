# Routine calls, as b_calls_fib.ex: deep recursion, and calls through a
# function held in a variable with its arguments in a tuple (call_func).
from common import now, report


def fib(n):
    if n < 2:
        return n
    return fib(n - 1) + fib(n - 2)


def add3(a, b, c):
    return a + b + c


ADD3 = add3


def dispatch(n):
    acc = 0
    for i in range(1, n + 1):
        acc = ADD3(*(acc, i, 1)) % 1000003
    return acc


ITERATIONS = 50
chk = fib(15) + dispatch(1000)  # warm-up

t0 = now()
for r in range(ITERATIONS):
    chk = fib(27) + dispatch(300000)
report("calls_fib", ITERATIONS, now() - t0, "%d" % chk)

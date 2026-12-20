# Cooperative tasks, as b_tasks.ex: many generators, each yielding to the
# next in turn from a round-robin scheduler (task_yield).
from collections import deque
from common import now, report

switches = 0


def worker(n):
    global switches
    for i in range(n):
        switches += 1
        yield


def run(tasks, yields):
    ready = deque(worker(yields) for t in range(tasks))
    while ready:
        task = ready.popleft()
        try:
            next(task)
            ready.append(task)
        except StopIteration:
            pass


ITERATIONS = 4
run(10, 10)  # warm-up

t0 = now()
for r in range(ITERATIONS):
    run(1000, 100)
report("tasks", ITERATIONS, now() - t0, "%d" % switches)

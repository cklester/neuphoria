# Binary trees, as b_trees.ex.
from common import now, report

DEEPEST = 14


def make(depth):
    if depth == 0:
        return ()
    return make(depth - 1), make(depth - 1)


def count(tree):
    if not tree:
        return 1
    return 1 + count(tree[0]) + count(tree[1])


def work(deepest):
    total = count(make(deepest + 1))
    stays = make(deepest)
    for depth in range(4, deepest + 1, 2):
        for _ in range(2 ** (deepest - depth + 4)):
            total += count(make(depth))
    return total + count(stays)


work(8)  # warm-up
t0 = now()
total = work(DEEPEST)
report("trees", DEEPEST, now() - t0, float(total))

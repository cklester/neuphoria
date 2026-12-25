# Spectral norm, as b_spectral.ex.
from math import sqrt

from common import now, report

SIZE = 300


def cell(row, column):
    return 1 / ((row + column) * (row + column + 1) / 2 + row + 1)


def times(v):
    return [sum(cell(row, column) * x for column, x in enumerate(v)) for row in range(SIZE)]


def times_swapped(v):
    return [sum(cell(column, row) * x for column, x in enumerate(v)) for row in range(SIZE)]


def spectral_norm(rounds):
    u = [1] * SIZE
    for _ in range(rounds):
        v = times_swapped(times(u))
        u = times_swapped(times(v))
    return sqrt(sum(a * b for a, b in zip(u, v)) / sum(b * b for b in v))


spectral_norm(1)  # warm-up
t0 = now()
norm = spectral_norm(10)
report("spectral", SIZE, now() - t0, norm)

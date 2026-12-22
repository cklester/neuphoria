# The sums of b_mandelbrot.py with NumPy, all points at once. Those that have
# run away are left out as it goes. Run it by hand (it needs NumPy).
import numpy as np
from common import now, report

W, H, MOST = 640, 360, 1000
SIZE = 2.6 / H


def picture():
    y, x = np.mgrid[0:H, 0:W].astype(float)
    x = (-0.7 + (x - W / 2) * SIZE).ravel()
    y = ((y - H / 2) * SIZE).ravel()
    xq = x - 0.25
    q = xq * xq + y * y
    inside = (q * (q + xq) <= 0.25 * y * y) | ((x + 1) ** 2 + y * y <= 0.0625)
    total = int(inside.sum()) * MOST
    x, y = x[~inside], y[~inside]
    a, b, a2, b2 = (np.zeros_like(x) for _ in range(4))
    for n in range(1, MOST + 1):
        b = 2 * a * b + y
        a = a2 - b2 + x
        a2 = a * a
        b2 = b * b
        stay = a2 + b2 <= 64
        gone = len(x) - int(stay.sum())
        if gone:
            total += gone * n
            x, y, a, b, a2, b2 = (v[stay] for v in (x, y, a, b, a2, b2))
    return total + len(x) * MOST


picture()  # warm-up
t0 = now()
total = picture()
report("mandelbrot-numpy", W * H, now() - t0, float(total))

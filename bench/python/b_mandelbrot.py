# The sums of demo/raylib/mandelbrot.neu, as b_mandelbrot.ex.
from common import now, report


def turns(x, y, most):
    y2 = y * y
    xq = x - 0.25
    q = xq * xq + y2
    if q * (q + xq) <= 0.25 * y2 or (x + 1) * (x + 1) + y2 <= 0.0625:
        return most
    a = b = a2 = b2 = 0
    for n in range(1, most + 1):
        b = 2 * a * b + y
        a = a2 - b2 + x
        a2 = a * a
        b2 = b * b
        if a2 + b2 > 64:
            return n
    return most


if __name__ == "__main__":
    W, H, MOST = 640, 360, 1000
    SIZE = 2.6 / H
    turns(-0.75, 0.01, MOST)  # warm-up

    t0 = now()
    total = 0
    for j in range(H):
        y = (j - H / 2) * SIZE
        for i in range(W):
            total += turns(-0.7 + (i - W / 2) * SIZE, y, MOST)
    report("mandelbrot", W * H, now() - t0, float(total))

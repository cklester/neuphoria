# The stars of b_galaxy.py with NumPy, which adds up every pair at once instead
# of walking squares: the usual way there. The stars end up very near those of
# b_galaxy.py, not on the same spots. Run it by hand (it needs NumPy).
import numpy as np
from common import now, report
import b_galaxy as plain

STARS, STEPS = 2000, 10
plain.two_galaxies(STARS)
x, y, vx, vy, mass = (np.array(a) for a in (plain.x, plain.y, plain.vx, plain.vy, plain.mass))


def step(dt):
    global x, y, vx, vy
    x = x + vx * dt
    y = y + vy * dt
    dx = x[None, :] - x[:, None]
    dy = y[None, :] - y[:, None]
    d2 = dx * dx + dy * dy + plain.SOFT
    f = mass / (d2 * np.sqrt(d2))
    vx = vx + (dx * f).sum(axis=1) * dt
    vy = vy + (dy * f).sum(axis=1) * dt


step(1 / 60)  # warm-up
t0 = now()
for _ in range(STEPS):
    step(1 / 60)
seconds = now() - t0
report("galaxy-numpy", STEPS, seconds, float(np.floor((x * mass + y * vx).sum())))

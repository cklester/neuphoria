# The flock of b_birds.py with NumPy, which looks at every pair of birds at
# once. All birds turn together here, not one after another, so the flock is
# alike but not the same. Run it by hand (it needs NumPy).
import numpy as np
from common import now, report
import b_birds as plain
from b_birds import SEES, CLOSE, APART, ALONG, TOGETHER, SLOWEST, FASTEST, EDGE, TURN

BIRDS, STEPS = 2000, 60
W, H = 1280, 720
plain.new_birds(BIRDS, W, H)
p = np.array([plain.x, plain.y])
v = np.array([plain.vx, plain.vy])


def step():
    global p, v
    d = p[:, None, :] - p[:, :, None]
    d2 = d[0] ** 2 + d[1] ** 2
    near = d2 < SEES * SEES
    np.fill_diagonal(near, False)
    seen = near.sum(axis=1)
    some = np.maximum(seen, 1)
    apart = -(d * ((d2 < CLOSE * CLOSE) & near)).sum(axis=2)
    middle = (d * near).sum(axis=2) / some
    along = (near @ v.T).T / some - v
    v = v + (apart * APART + along * ALONG + middle * TOGETHER) * (seen > 0)
    size = np.array([[W], [H]])
    low, high = p < EDGE, p > size - EDGE
    v = v + TURN * low - TURN * high
    slowest = np.where((low | high).any(axis=0), 0, SLOWEST)
    speed = np.sqrt((v * v).sum(axis=0))
    v = v / speed * np.clip(speed, slowest, FASTEST)
    p = p + v


step()  # warm-up
t0 = now()
for _ in range(STEPS):
    step()
seconds = now() - t0
report("birds-numpy", STEPS, seconds, float(np.floor((p * v).sum())))

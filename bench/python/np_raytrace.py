# The picture of b_raytrace.py made with NumPy: every operation works on all
# the rays at once. Not one of the timed pairs; run it by hand (it needs NumPy).
import numpy as np
from common import now, report
from b_raytrace import (SCENE, SUN_X, SUN_Y, SUN_Z, TINY, BOUNCES, FLOOR_MIRROR)
import b_raytrace as plain

SKY_HIGH, SKY_LOW, LIGHT, SHADE, FLOOR_A, FLOOR_B = (np.array(c) for c in (
    plain.SKY_HIGH, plain.SKY_LOW, plain.LIGHT, plain.SHADE, plain.FLOOR_A, plain.FLOOR_B))
SUN = np.array([SUN_X, SUN_Y, SUN_Z])
CENTRES = np.array([b[:3] for b in SCENE])
RADII = np.array([b[3] for b in SCENE])
COLOURS = np.array([b[4] for b in SCENE])
MIRRORS = np.array([b[5] for b in SCENE])


def dot(a, b):
    return np.einsum("ij,ij->i", a, b)


def first_hit(o, d):
    found = np.full(len(o), -1)
    best = np.full(len(o), 1e30)
    down = d[:, 1] < 0
    best[down] = -o[down, 1] / d[down, 1]
    found[down] = 0
    for i, (centre, r) in enumerate(zip(CENTRES, RADII), 1):
        l = centre - o
        along = dot(l, d)
        inside = r * r - (dot(l, l) - along * along)
        t = along - np.sqrt(np.maximum(inside, 0))
        hit = (along > 0) & (inside > 0) & (t > TINY) & (t < best)
        best[hit] = t[hit]
        found[hit] = i
    return found, best


def in_shadow(o):
    dark = np.zeros(len(o), bool)
    for centre, r in zip(CENTRES, RADII):
        l = centre - o
        along = l @ SUN
        dark |= (along > 0) & (dot(l, l) - along * along < r * r)
    return dark


def trace(o, d, bounces):
    found, far = first_hit(o, d)
    out = SKY_LOW + (SKY_HIGH - SKY_LOW) * np.sqrt(np.maximum(d[:, 1], 0))[:, None]
    met = found >= 0
    if not met.any():
        return out
    o, d, found, far = o[met], d[met], found[met], far[met, None]
    p = o + d * far
    ball = found > 0
    floor = ~ball
    b = found[ball] - 1
    n = np.zeros_like(p)
    n[floor, 1] = 1
    n[ball] = (p[ball] - CENTRES[b]) / RADII[b, None]
    p[floor, 1] = 0
    mirror = np.full((len(p), 1), FLOOR_MIRROR)
    mirror[ball, 0] = MIRRORS[b]
    colour = np.empty_like(p)
    colour[ball] = COLOURS[b]
    odd = (np.floor(p[floor, 0]) + np.floor(p[floor, 2])) % 2 != 0
    colour[floor] = np.where(odd[:, None], FLOOR_A, FLOOR_B)
    r = d - 2 * dot(d, n)[:, None] * n
    facing = n @ SUN
    sunny = (facing > 0) & ~in_shadow(p)
    colour *= SHADE + LIGHT * (facing * sunny)[:, None]
    if bounces:
        colour = colour * (1 - mirror) + trace(p + n * TINY, r, bounces - 1) * mirror
    gleam = np.maximum(r @ SUN, 0) ** 32 * (sunny & ball)
    colour += gleam[:, None] * 0.8
    haze = far * far / (far * far + 900) * floor[:, None]
    out[met] = colour + (SKY_LOW - colour) * haze
    return out


def picture(w, h):
    y, x = np.mgrid[0:h, 0:w] + 0.5
    x = x.ravel()[:, None] - w / 2
    y = h / 2 - y.ravel()[:, None]
    d = np.array(plain.ahead) + np.array(plain.right) * x + np.array(plain.up) * y
    d /= np.sqrt(dot(d, d))[:, None]
    o = np.broadcast_to(np.array([plain.eye_x, plain.eye_y, plain.eye_z]), d.shape)
    return np.minimum(255, np.floor(np.sqrt(trace(o, d, BOUNCES)) * 255.99)).astype(int)


W, H = 320, 180
plain.look((3.2, 2.4, -6.5), (0, 0.8, 0.4), W, H)
picture(W, H)  # warm-up
t0 = now()
c = picture(W, H)
seconds = now() - t0
report("raytrace-numpy", W * H, seconds, float(c[:, 0].sum() + c[:, 1].sum()))

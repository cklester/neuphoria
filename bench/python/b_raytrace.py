# The ray tracer of demo/raylib/raytrace.neu, as b_raytrace.ex: the same rays
# and the same order of operations, so the picture matches.
import math
from common import now, report

BOUNCES = 4
TINY = 0.0001
SKY_HIGH = (0.10, 0.25, 0.60)
SKY_LOW = (0.75, 0.85, 0.95)
LIGHT = (0.75, 0.70, 0.55)
SHADE = (0.16, 0.18, 0.24)
FLOOR_A = (0.75, 0.72, 0.66)
FLOOR_B = (0.10, 0.11, 0.14)
FLOOR_MIRROR = 0.15
SUN = math.sqrt(0.25 + 0.64 + 0.16)
SUN_X, SUN_Y, SUN_Z = -0.5 / SUN, 0.8 / SUN, -0.4 / SUN

# x, y, z, radius, colour, mirror
SCENE = [
    (0.0, 1.00, 0.0, 1.00, (0.90, 0.90, 0.95), 0.80),
    (-2.1, 0.70, 0.6, 0.70, (0.85, 0.15, 0.12), 0.25),
    (2.0, 0.80, 0.5, 0.80, (0.10, 0.35, 0.80), 0.35),
    (0.9, 0.35, -1.7, 0.35, (0.95, 0.70, 0.10), 0.30),
    (-0.9, 0.40, -1.6, 0.40, (0.10, 0.60, 0.30), 0.20),
    (2.4, 0.30, -1.2, 0.30, (0.80, 0.30, 0.70), 0.20),
    (-2.7, 0.25, -1.0, 0.25, (0.95, 0.95, 0.95), 0.60),
    (-1.3, 1.10, 2.8, 1.10, (0.95, 0.55, 0.20), 0.30),
    (1.8, 1.30, 3.2, 1.30, (0.35, 0.75, 0.75), 0.45),
]
# what each ray is tested against: a tuple a ball, which Python goes through fastest
BALLS = [(b[0], b[1], b[2], b[3] * b[3]) for b in SCENE]


def first_hit(ox, oy, oz, dx, dy, dz):
    found = -1
    best = 1e30
    if dy < 0:
        best = -oy / dy
        found = 0
    i = 0
    for bx, by, bz, rr in BALLS:
        i += 1
        lx = bx - ox
        ly = by - oy
        lz = bz - oz
        along = lx * dx + ly * dy + lz * dz
        if along > 0:
            inside = rr - (lx * lx + ly * ly + lz * lz - along * along)
            if inside > 0:
                t = along - math.sqrt(inside)
                if TINY < t < best:
                    best = t
                    found = i
    return found, best


def in_shadow(ox, oy, oz):
    for bx, by, bz, rr in BALLS:
        lx = bx - ox
        ly = by - oy
        lz = bz - oz
        along = lx * SUN_X + ly * SUN_Y + lz * SUN_Z
        if along > 0:
            if lx * lx + ly * ly + lz * lz - along * along < rr:
                return True
    return False


def sky(dy):
    k = math.sqrt(dy) if dy > 0 else 0
    return [lo + (hi - lo) * k for lo, hi in zip(SKY_LOW, SKY_HIGH)]


def trace(ox, oy, oz, dx, dy, dz, bounces):
    i, far = first_hit(ox, oy, oz, dx, dy, dz)
    if i < 0:
        return sky(dy)
    px = ox + dx * far
    py = oy + dy * far
    pz = oz + dz * far
    if i:
        bx, by, bz, radius, colour, mirror = SCENE[i - 1]
        nx = (px - bx) / radius
        ny = (py - by) / radius
        nz = (pz - bz) / radius
    else:
        nx, ny, nz, mirror = 0, 1, 0, FLOOR_MIRROR
        py = 0
        colour = FLOOR_A if (math.floor(px) + math.floor(pz)) % 2 else FLOOR_B
    back = 2 * (dx * nx + dy * ny + dz * nz)
    rx = dx - back * nx
    ry = dy - back * ny
    rz = dz - back * nz
    facing = nx * SUN_X + ny * SUN_Y + nz * SUN_Z
    gleam = 0
    light = SHADE
    if facing > 0 and not in_shadow(px, py, pz):
        light = [s + li * facing for s, li in zip(SHADE, LIGHT)]
        if i:
            gleam = rx * SUN_X + ry * SUN_Y + rz * SUN_Z
            if gleam > 0:
                for _ in range(5):
                    gleam *= gleam
            else:
                gleam = 0
    colour = [c * li for c, li in zip(colour, light)]
    if bounces:
        seen = trace(px + nx * TINY, py + ny * TINY, pz + nz * TINY, rx, ry, rz, bounces - 1)
        colour = [c * (1 - mirror) + s * mirror for c, s in zip(colour, seen)]
    if gleam:
        colour = [c + gleam * 0.8 for c in colour]
    if i == 0:
        haze = far * far / (far * far + 900)
        colour = [c + (s - c) * haze for c, s in zip(colour, SKY_LOW)]
    return colour


def unit(x, y, z):
    n = math.sqrt(x * x + y * y + z * z)
    return x / n, y / n, z / n


def look(eye, point, w, h, wide=0.75):
    global eye_x, eye_y, eye_z, width, height, ahead, right, up
    eye_x, eye_y, eye_z = eye
    width, height = w, h
    ahead = unit(point[0] - eye[0], point[1] - eye[1], point[2] - eye[2])
    r = unit(ahead[2], 0, -ahead[0])
    k = wide / h
    up = ((ahead[1] * r[2] - ahead[2] * r[1]) * k,
          (ahead[2] * r[0] - ahead[0] * r[2]) * k,
          (ahead[0] * r[1] - ahead[1] * r[0]) * k)
    right = (r[0] * wide / h, r[1] * wide / h, r[2] * wide / h)


def look_at(x, y):
    x -= width / 2
    y = height / 2 - y
    dx = ahead[0] + right[0] * x + up[0] * y
    dy = ahead[1] + right[1] * x + up[1] * y
    dz = ahead[2] + right[2] * x + up[2] * y
    n = math.sqrt(dx * dx + dy * dy + dz * dz)
    return trace(eye_x, eye_y, eye_z, dx / n, dy / n, dz / n, BOUNCES)


def pixel(colour):
    r, g, b = [min(255, math.floor(math.sqrt(c) * 255.99)) for c in colour]
    return 0xFF000000 + b * 0x10000 + g * 0x100 + r


def row(y):
    return [pixel(look_at(x + 0.5, y + 0.5)) for x in range(width)]


if __name__ == "__main__":
    W, H = 320, 180
    look((3.2, 2.4, -6.5), (0, 0.8, 0.4), W, H)
    row(90)  # warm-up

    t0 = now()
    total = 0
    for y in range(H):
        for p in row(y):
            total += (p & 0xFF) + (p >> 8 & 0xFF)
    report("raytrace", W * H, now() - t0, float(total))

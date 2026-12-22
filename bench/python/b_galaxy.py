# The stars of demo/raylib/galaxy.neu, as b_galaxy.ex: the same random stars,
# the same squares and the same order of operations, so they end up in the same places.
import math
from common import now, report

NEAR = 0.8
SOFT = 150

x, y, vx, vy, mass = [], [], [], [], []
sq_x, sq_y, sq_mass, sq_far, after = [], [], [], [], []
seed = 1


def random():
    global seed
    seed = seed * 16807 % 2147483647
    return seed / 2147483647


def add_star(px, py, pvx, pvy, m):
    x.append(px)
    y.append(py)
    vx.append(pvx)
    vy.append(pvy)
    mass.append(m)


def add_galaxy(n, cx, cy, cvx, cvy, radius, centre, turn):
    add_star(cx, cy, cvx, cvy, centre)
    each = centre / 5 / n
    for _ in range(n - 1):
        while True:
            px = random() * 2 - 1
            py = random() * 2 - 1
            r = math.sqrt(px * px + py * py)
            if 0.3 < r < 1:
                break
        px *= r * radius
        py *= r * radius
        r = r * r * radius
        soft = r * r + SOFT
        speed = math.sqrt((centre + each * n * r / radius) * r * r / (soft * math.sqrt(soft)))
        add_star(cx + px, cy + py, cvx - py / r * speed * turn, cvy + px / r * speed * turn, each)


def two_galaxies(n):
    big = math.floor(n * 0.6)
    add_galaxy(big, -170, -50, 16, 6, 210, 800000, 1)
    add_galaxy(n - big, 260, 75, -25, -9, 150, 480000, -1)


def build(stars, cx, cy, size):
    me = len(sq_x)
    if len(stars) == 1:
        s = stars[0]
        sq_x.append(x[s])
        sq_y.append(y[s])
        sq_mass.append(mass[s])
        sq_far.append(0)
        after.append(me + 1)
        return
    nw, ne, sw, se = [], [], [], []
    m = mx = my = 0
    for s in stars:
        px = x[s]
        py = y[s]
        w = mass[s]
        m += w
        mx += px * w
        my += py * w
        if py < cy:
            if px < cx:
                nw.append(s)
            else:
                ne.append(s)
        else:
            if px < cx:
                sw.append(s)
            else:
                se.append(s)
    sq_x.append(mx / m)
    sq_y.append(my / m)
    sq_mass.append(m)
    sq_far.append(0)
    after.append(0)
    if size > 0.01:
        sq_far[me] = size * size / (NEAR * NEAR)
        q = size / 4
        if nw:
            build(nw, cx - q, cy - q, size / 2)
        if ne:
            build(ne, cx + q, cy - q, size / 2)
        if sw:
            build(sw, cx - q, cy + q, size / 2)
        if se:
            build(se, cx + q, cy + q, size / 2)
    after[me] = len(sq_x)


def cut_sky():
    low_x, high_x, low_y, high_y = min(x), max(x), min(y), max(y)
    size = max(high_x - low_x, high_y - low_y)
    for a in (sq_x, sq_y, sq_mass, sq_far, after):
        a.clear()
    build(list(range(len(x))), (low_x + high_x) / 2, (low_y + high_y) / 2, size + 1)


def pull(dt):
    squares = len(sq_x)
    for s in range(len(x)):
        px = x[s]
        py = y[s]
        ax = ay = 0
        i = 0
        while i < squares:
            dx = sq_x[i] - px
            dy = sq_y[i] - py
            d2 = dx * dx + dy * dy
            if sq_far[i] <= d2:
                d2 += SOFT
                f = sq_mass[i] / (d2 * math.sqrt(d2))
                ax += dx * f
                ay += dy * f
                i = after[i]
            else:
                i += 1
        vx[s] += ax * dt
        vy[s] += ay * dt


def step(dt):
    for s in range(len(x)):
        x[s] += vx[s] * dt
        y[s] += vy[s] * dt
    cut_sky()
    pull(dt)


if __name__ == "__main__":
    STARS, STEPS = 2000, 10
    two_galaxies(STARS)
    step(1 / 60)  # warm-up

    t0 = now()
    for _ in range(STEPS):
        step(1 / 60)
    seconds = now() - t0
    total = 0
    for s in range(len(x)):
        total += x[s] * mass[s] + y[s] * vx[s]
    report("galaxy", STEPS, seconds, float(math.floor(total)))

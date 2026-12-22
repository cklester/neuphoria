# The flock of demo/raylib/birds.neu, as b_birds.ex: the same birds, the same
# rules and the same order of operations, so they end up in the same places.
import math
from common import now, report

SEES = 40
CLOSE = 11
APART, ALONG, TOGETHER = 0.05, 0.10, 0.008
SLOWEST, FASTEST = 1.8, 3.6
EDGE, TURN = 60, 0.10

x, y, vx, vy = [], [], [], []
seed = 1


def random():
    global seed
    seed = seed * 16807 % 2147483647
    return seed / 2147483647


def new_birds(n, w, h):
    global width, height, columns, rows
    width, height = w, h
    columns = w // SEES + 1
    rows = h // SEES + 1
    for _ in range(n):
        x.append(random() * w)
        y.append(random() * h)
        vx.append(random() * 4 - 2)
        vy.append(random() * 4 - 2)


def square(place, most):
    return min(max(math.floor(place / SEES), 0), most - 1)


def sort_birds():
    squares = [[] for _ in range(columns * rows)]
    # the last bird first, as in birds_world.neu, whose lists grow at the front
    for i in range(len(x) - 1, -1, -1):
        squares[square(y[i], rows) * columns + square(x[i], columns)].append(i)
    return squares


def steer(i, squares):
    px = x[i]
    py = y[i]
    ax = ay = sum_x = sum_y = sum_vx = sum_vy = 0
    seen = 0
    column = square(px, columns)
    line = square(py, rows)
    for r in range(max(line - 1, 0), min(line + 2, rows)):
        for c in range(max(column - 1, 0), min(column + 2, columns)):
            for j in squares[r * columns + c]:
                dx = x[j] - px
                dy = y[j] - py
                d2 = dx * dx + dy * dy
                if d2 < SEES * SEES and j != i:
                    seen += 1
                    sum_x += dx
                    sum_y += dy
                    sum_vx += vx[j]
                    sum_vy += vy[j]
                    if d2 < CLOSE * CLOSE:
                        ax -= dx
                        ay -= dy
    sx = vx[i]
    sy = vy[i]
    if seen:
        gx = ax * APART + (sum_vx / seen - sx) * ALONG + sum_x / seen * TOGETHER
        gy = ay * APART + (sum_vy / seen - sy) * ALONG + sum_y / seen * TOGETHER
        sx += gx
        sy += gy
    if px < EDGE:
        sx += TURN
    elif px > width - EDGE:
        sx -= TURN
    if py < EDGE:
        sy += TURN
    elif py > height - EDGE:
        sy -= TURN
    turning = px < EDGE or px > width - EDGE or py < EDGE or py > height - EDGE
    speed = math.sqrt(sx * sx + sy * sy)
    if speed > FASTEST:
        sx = sx / speed * FASTEST
        sy = sy / speed * FASTEST
    elif 0 < speed < SLOWEST and not turning:
        sx = sx / speed * SLOWEST
        sy = sy / speed * SLOWEST
    vx[i] = sx
    vy[i] = sy


def step():
    squares = sort_birds()
    for i in range(len(x)):
        steer(i, squares)
    for i in range(len(x)):
        x[i] += vx[i]
        y[i] += vy[i]


if __name__ == "__main__":
    BIRDS, STEPS = 2000, 60
    new_birds(BIRDS, 1280, 720)
    step()  # warm-up

    t0 = now()
    for _ in range(STEPS):
        step()
    seconds = now() - t0
    total = 0
    for i in range(len(x)):
        total += x[i] * vx[i] + y[i] * vy[i]
    report("birds", STEPS, seconds, float(math.floor(total)))

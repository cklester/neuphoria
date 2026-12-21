"""The Python side of raylib_ffi.ex: the same calls into raylib, through the
raylib package's pyray layer and through its raw cffi layer.

    python raylib_ffi.py N OUT.csv

Appends name,layer,ns,check lines to OUT.csv. pyray takes tuples for structs;
the cffi layer is given tuples too, which cffi turns into structs. A struct
that comes back is a cffi object whose fields are read on demand, where
Neuphoria makes a sequence of it: the loops read one field, as the .ex does.
"""
import sys
import time

import pyray   # prints "RAYLIB STATIC ... LOADED" from C on import
import raylib

rl = raylib.rl
N = int(sys.argv[1])
OUT = sys.argv[2]


def cases(layer):
    if layer == "pyray":
        recs, hsv, spline = pyray.check_collision_recs, pyray.color_from_hsv, pyray.get_spline_point_linear
        colorint, rnd = pyray.color_to_int, pyray.get_random_value
    else:
        recs, hsv, spline = rl.CheckCollisionRecs, rl.ColorFromHSV, rl.GetSplinePointLinear
        colorint, rnd = rl.ColorToInt, rl.GetRandomValue

    def c_recs(n):
        acc = 0
        for i in range(n):
            acc += recs((0, 0, 10, 10), (5, 5, 10, 10))
        return acc

    def c_hsv(n):
        acc = 0
        for i in range(n):
            acc += hsv(120, 1, 1).g
        return acc

    def c_spline(n):
        acc = 0
        for i in range(n):
            acc += spline((0, 0), (4, 8), 0.5).y
        return acc

    def c_colorint(n):
        acc = 0
        for i in range(n):
            acc += colorint((1, 2, 3, 4))
        return acc

    def c_random(n):
        acc = 0
        for i in range(n):
            acc += rnd(1, 1)
        return acc

    return [("recs", c_recs), ("hsv", c_hsv), ("spline", c_spline),
            ("colorint", c_colorint), ("random", c_random)]


with open(OUT, "a") as out:
    for layer in ("pyray", "cffi"):
        for name, fn in cases(layer):
            fn(1000)  # warm-up
            t0 = time.perf_counter()
            chk = fn(N)
            ns = (time.perf_counter() - t0) * 1e9 / N
            out.write("%s,%s,%.1f,%d\n" % (name, layer, ns, chk))

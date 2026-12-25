# The rows of demo/billion.neu, as b_rows.ex.
import os
import re

from common import now, report

HERE = os.path.dirname(os.path.abspath(__file__))
TMP, ROWS = "bench_rows_py.tmp", 500000


def places():
    # the same list, from the program itself
    with open(os.path.join(HERE, "..", "..", "demo", "rows.neu")) as f:
        return [(name, int(tenths)) for name, tenths in re.findall(r'\{"([^"]+)", (-?\d+)\}', f.read())]


def make_rows(name, rows):
    known = places()
    number = 2026
    with open(name, "w", newline="\n") as f:
        for _ in range(rows):
            number = number * 16807 % 2147483647
            place, tenths = known[number % len(known)]
            number = number * 16807 % 2147483647
            f.write("%s;%.1f\n" % (place, (tenths + number % 301 - 150) / 10))


def add_up(name):
    found = {}
    with open(name, "rb") as f:
        for line in f:
            place, _, degrees = line.partition(b";")
            degrees = float(degrees)
            row = found.get(place)
            if row is None:
                found[place] = [degrees, degrees, degrees, 1]
            else:
                if degrees < row[0]:
                    row[0] = degrees
                if degrees > row[2]:
                    row[2] = degrees
                row[1] += degrees
                row[3] += 1
    return sorted(found.items())


if __name__ == "__main__":
    make_rows(TMP, ROWS)
    found = add_up(TMP)
    t0 = now()
    found = add_up(TMP)
    seconds = now() - t0
    os.remove(TMP)
    check = 0
    for i, (place, (low, total, high, count)) in enumerate(found, 1):
        average = (2 * round(total * 10) + count) // (2 * count)
        check += i * (round(low * 10) + average + round(high * 10)) + count
    report("rows", ROWS, seconds, float(check))

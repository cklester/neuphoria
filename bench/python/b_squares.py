# The double word squares of demo/squares.neu, as b_squares.ex.
import os

from common import now, report


def use_words(words):
    """A tree: from each beginning, the letters that can come next lead to a longer one."""
    tree = {}
    for word in words:
        at = tree
        for letter in word:
            at = at.setdefault(letter, {})
    return tree


def squares(tree, top):
    size = len(top)
    rows, found = [top] + [""] * (size - 1), []

    def fill(row, across, down):
        column = len(rows[row])
        if column == size:
            if row == size - 1:
                if len({*rows, *map("".join, zip(*rows))}) == 2 * size:
                    found.append(rows[:])
                return
            row, column, across = row + 1, 0, tree
        there, start = down[column], rows[row]
        for letter, onward in across.items():
            if letter in there:
                rows[row] = start + letter
                down[column] = there[letter]
                fill(row, onward, down)
        rows[row], down[column] = start, there

    down = [tree.get(letter) for letter in top]
    if None not in down:
        fill(0, None, down)
    return found


if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "..", "..", "demo", "words_enable.txt"), encoding="utf-8") as f:
        lines = f.read().split("\n")
    t0 = now()
    words = [line[1:] for line in lines if len(line) == 6 and line[0] == "*"]
    tree = use_words(words)
    tried = found = letters = 0
    for top in words[::60]:
        some = squares(tree, top)
        tried += 1
        found += len(some)
        letters += sum(ord(square[4][4]) for square in some)
    report("squares", tried, now() - t0, found + letters / 1_000_000)

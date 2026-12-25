# The spelling corrector of demo/spell.neu, as b_spell.ex.
import os
import re
from collections import Counter

from common import now, report

LETTERS = "abcdefghijklmnopqrstuvwxyz'"
counts = Counter()


def learn(text):
    counts.update(re.findall(r"[a-z]+(?:'[a-z]+)*", text.lower()))
    return len(counts)


def slips(word):
    cuts = [(word[:i], word[i:]) for i in range(len(word) + 1)]
    return ([a + c + b for a, b in cuts for c in LETTERS]
            + [a + c + b[1:] for a, b in cuts if b for c in LETTERS]
            + [a + b[1:] for a, b in cuts if b]
            + [a + b[1] + b[0] + b[2:] for a, b in cuts if len(b) > 1])


def best_of(tries):
    known = {t for t in tries if t in counts}
    return min(known, key=lambda w: (-counts[w], w), default=None)


def correct(word):
    if word in counts:
        return word
    near = slips(word)
    return best_of(near) or best_of(t for n in near for t in slips(n)) or word


MISTAKES = [
    ("acident", "accident"), ("agian", "again"), ("anxoius", "anxious"), ("begining", "beginning"),
    ("beleive", "believe"), ("buisness", "business"), ("cheif", "chief"), ("childern", "children"),
    ("confuseing", "confusing"), ("conversatoin", "conversation"), ("curiuos", "curious"),
    ("diffrent", "different"), ("dissapeared", "disappeared"), ("enuogh", "enough"),
    ("feild", "field"), ("freind", "friend"), ("hapened", "happened"), ("immediatly", "immediately"),
    ("intresting", "interesting"), ("knowlege", "knowledge"), ("lauging", "laughing"),
    ("mispell", "mispell"), ("neccessary", "necessary"), ("ocurred", "occurred"),
    ("peice", "piece"), ("politly", "politely"), ("posible", "possible"), ("quetsion", "question"),
    ("realy", "really"), ("recieved", "received"), ("remeber", "remember"), ("shuold", "should"),
    ("suprised", "surprised"), ("teh", "the"), ("thier", "their"), ("tommorow", "tomorrow"),
    ("truely", "truly"), ("untill", "until"), ("wierd", "weird"), ("wich", "which")]

if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "..", "..", "demo", "alice.txt"), encoding="utf-8") as f:
        book = f.read()
    t0 = now()
    known = learn(book)
    right = sum(correct(wrong) == meant for wrong, meant in MISTAKES)
    report("spell", len(MISTAKES), now() - t0, known + right / 1000)

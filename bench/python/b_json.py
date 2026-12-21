# JSON, as b_json.ex: parse an array of market records with Python's json
# module (its C scanner), read every record, write the array back as text.
import json

from common import now, report

RECORDS = 2000


def make_text():
    rows = []
    for i in range(1, RECORDS + 1):
        rows.append(
            '{"symbol":"COIN%d","price":%d.25,"change":-0.%d5,"volume":%d,"active":%s,'
            '"note":null,"tags":["spot","caf\\u00e9 \\"%d\\""],"book":{"bid":%d.125,"ask":%d.375}}'
            % (i, i * 37, i % 90 + 10, i * 1000003, "true" if i % 3 else "false", i, i * 37, i * 37))
    # bytes, like Neuphoria's text
    return ("[" + ",".join(rows) + "]").encode()


TEXT = make_text()


def work():
    rows = json.loads(TEXT)
    total = 0
    for row in rows:
        if row["active"] is True:
            total += row["price"] + row["book"]["ask"]
    text = json.dumps(rows, separators=(",", ":"), ensure_ascii=False).encode()
    return total + len(text)


ITERATIONS = 100
chk = work()  # warm-up

t0 = now()
for r in range(ITERATIONS):
    chk = work()
report("json", ITERATIONS, now() - t0, "%.3f" % chk)

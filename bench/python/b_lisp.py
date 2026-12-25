# The small Lisp of demo/lisp.neu, as b_lisp.ex: the parts that its program needs, the
# way a Python programmer would write them.
import math
import operator
import re

from common import now, report


class Symbol(str):
    pass


class Frame(dict):
    def __init__(self, names=(), values=(), outer=None):
        super().__init__(zip(names, values))
        self.outer = outer

    def find(self, name):
        frame = self
        while name not in frame:
            frame = frame.outer
            if frame is None:
                raise NameError(name + " has no value")
        return frame


class Procedure:
    def __init__(self, names, body, frame):
        self.names, self.body, self.frame = names, body, frame

    def __call__(self, *values):
        if len(values) != len(self.names):
            raise TypeError("the wrong number of values")
        frame = Frame(self.names, values, self.frame)
        for x in self.body:
            result = evaluate(x, frame)
        return result


def read(tokens):
    token = tokens.pop()
    if token == "(":
        items = []
        while tokens[-1] != ")":
            items.append(read(tokens))
        tokens.pop()
        return items
    if token == "'":
        return [Symbol("quote"), read(tokens)]
    try:
        return int(token)
    except ValueError:
        return Symbol(token)


def evaluate(x, frame):
    while True:
        if isinstance(x, Symbol):
            return frame.find(x)[x]
        if not isinstance(x, list):
            return x
        form = x[0]
        if form == "quote":
            return x[1]
        if form == "if":
            x = x[2] if evaluate(x[1], frame) is not False else x[3]
        elif form == "define":
            if isinstance(x[1], list):
                frame[x[1][0]] = Procedure(x[1][1:], x[2:], frame)
            else:
                frame[x[1]] = evaluate(x[2], frame)
            return None
        elif form == "lambda":
            return Procedure(x[1], x[2:], frame)
        elif form == "and" or form == "or":
            for part in x[1:-1]:
                result = evaluate(part, frame)
                if (result is not False) == (form == "or"):
                    return result
            x = x[-1]
        else:
            called = evaluate(form, frame)
            values = [evaluate(part, frame) for part in x[1:]]
            if not isinstance(called, Procedure):
                return called(*values)
            if len(values) != len(called.names):
                raise TypeError("the wrong number of values")
            frame = Frame(called.names, values, called.frame)
            for part in called.body[:-1]:
                evaluate(part, frame)
            x = called.body[-1]


GLOBALS = Frame()
GLOBALS.update({
    "+": lambda *v: sum(v), "*": lambda *v: math.prod(v), "-": operator.sub, "abs": abs,
    "=": operator.eq, "<": operator.lt, ">": operator.gt, "not": lambda x: x is False,
    "null?": lambda x: x == [], "car": lambda x: x[0], "cdr": lambda x: x[1:],
    "cons": lambda x, y: [x] + y, "map": lambda f, x: [f(y) for y in x],
    "apply": lambda f, x: f(*x)})


def run(text):
    tokens = re.findall(r"[()']|[^\s()']+", text)[::-1]
    result = None
    while tokens:
        result = evaluate(read(tokens), GLOBALS)
    return result


PROGRAM = """
(define (fib n) (if (< n 2) n (+ (fib (- n 1)) (fib (- n 2)))))
(define (safe? column board away)
  (or (null? board)
      (and (not (= (car board) column))
           (not (= (abs (- (car board) column)) away))
           (safe? column (cdr board) (+ away 1)))))
(define (numbers from to) (if (> from to) '() (cons from (numbers (+ from 1) to))))
(define (count size row board)
  (if (> row size)
      1
      (apply + (map (lambda (column) (if (safe? column board 1) (count size (+ row 1) (cons column board)) 0))
                    (numbers 1 size)))))
(define (loop n sum) (if (= n 0) sum (loop (- n 1) (+ sum (* n n)))))
"""
if __name__ == "__main__":
    run(PROGRAM)
    run("(fib 10)")
    t0 = now()
    check = run("(+ (fib 20) (count 6 1 '()) (loop 20000 0))")
    report("lisp", 1, now() - t0, float(check))

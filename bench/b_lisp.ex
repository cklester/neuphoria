-- The small Lisp of demo/lisp.neu runs programs: calls, variables, lists. Sequences
-- inside sequences, and routines that call themselves.
include common.e
include ../demo/lisping.neu

constant PROGRAM = """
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
run(PROGRAM)
run("(fib 10)")
atom t0 = bench:now()
atom check = run("(+ (fib 20) (count 6 1 '()) (loop 20000 0))")
bench:report("lisp", 1, bench:now() - t0, check)

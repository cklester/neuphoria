; lisp.scm: examples for lisp.neu. Run them with: neu lisp.neu lisp.scm

(define (say what value)
  (display what)
  (display value)
  (newline))

; A procedure that calls itself.
(define (factorial n)
  (if (< n 2)
      1
      (* n (factorial (- n 1)))))
(say "10 factorial is " (factorial 10))

; Procedures are values: this one makes a new one out of two others.
(define (compose f g)
  (lambda (x) (f (g x))))
(define (square x) (* x x))
(say "Square, then add 1 to 1 up to 5: "
     (map (compose (lambda (x) (+ x 1)) square) '(1 2 3 4 5)))

; Each account remembers its own balance.
(define (account balance)
  (lambda (amount)
    (set! balance (+ balance amount))
    balance))
(define ann (account 100))
(define ben (account 20))
(ann -30)
(ben 5)
(say "Ann has " (ann 0))
(say "Ben has " (ben 0))

; The square root by guessing better and better.
(define (root x)
  (define (better guess)
    (/ (+ guess (/ x guess)) 2))
  (define (try guess)
    (if (< (abs (- (* guess guess) x)) 0.0000000001)
        guess
        (try (better guess))))
  (try 1))
(say "The square root of 2 is " (root 2))

; In how many ways can you pay an amount with these coins?
(define (ways amount coins)
  (cond ((= amount 0) 1)
        ((or (< amount 0) (null? coins)) 0)
        (else (+ (ways amount (cdr coins))
                 (ways (- amount (car coins)) coins)))))
(say "Ways to pay 1 dollar in coins: " (ways 100 '(50 25 10 5 1)))

; Eight queens on a chess board, none of which can take another. A board is a list of
; the columns of the queens, with the last row first.
(define (safe? column board away)
  (or (null? board)
      (and (not (= (car board) column))
           (not (= (abs (- (car board) column)) away))
           (safe? column (cdr board) (+ away 1)))))
(define (queens size)
  (define (place board row column)
    (cond ((> row size) board)
          ((> column size) #f)
          ((safe? column board 1)
           (or (place (cons column board) (+ row 1) 1)
               (place board row (+ column 1))))
          (else (place board row (+ column 1)))))
  (place '() 1 1))
(define (draw-row column size)
  (cond ((> size 0)
         (display (if (= column size) " Q" " ."))
         (draw-row column (- size 1)))
        (else (newline))))
(say "Eight queens: " (queens 8))
(map (lambda (column) (draw-row column 8)) (queens 8))

; A program is a list like any other, so a program can work on programs. This one finds
; the derivative of a sum or product with respect to x, as calculus does.
(define (derive e)
  (cond ((number? e) 0)
        ((symbol? e) (if (eq? e 'x) 1 0))
        ((eq? (car e) '+) (add (derive (left e)) (derive (right e))))
        (else (add (times (left e) (derive (right e)))
                   (times (derive (left e)) (right e))))))
(define (left e) (car (cdr e)))
(define (right e) (car (cdr (cdr e))))
(define (add a b)
  (cond ((equal? a 0) b)
        ((equal? b 0) a)
        (else (list '+ a b))))
(define (times a b)
  (cond ((or (equal? a 0) (equal? b 0)) 0)
        ((equal? a 1) b)
        ((equal? b 1) a)
        (else (list '* a b))))
(say "The derivative of (+ (* x x) (* 3 x)) is " (derive '(+ (* x x) (* 3 x))))

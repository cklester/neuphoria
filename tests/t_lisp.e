-- demo/lisp.neu, and the interpreter in demo/lisping.neu
include std/cmdline.e
include std/filesys.e
include std/io.e
include std/sequence.e
include std/unittest.e
include ../demo/lisping.neu

-- What a program gives, as text, or the error.
function gives(sequence program)
	try
		return show(run(program))
	catch problem
		return "Error: " & problem["message"]
	end try
end function

procedure test_lisp(sequence program, sequence expected)
	test_equal(program, expected, gives(program))
end procedure

-- reading and showing
test_equal("read", {5, {2, 6}, {3, "a"}}, read_program("5 (6) ; (7)\n\"a\""))
test_lisp("", "")
test_lisp("'(a (b \"x\\n\\\"\\\\\") #t #f -5 - 1+ -x 1.25 ())", "(a (b \"x\\n\\\"\\\\\") #t #f -5 - 1+ -x 1.25 ())")
test_lisp("''a", "(quote a)")
test_lisp("9007199254740991", "9007199254740991")
test_lisp("(", "Error: a ) is missing")
test_lisp(")", "Error: a ) too many")
test_lisp("\"abc", "Error: a \" is missing")
test_lisp("'", "Error: something is missing at the end")

-- arithmetic
test_lisp("(list (+) (+ 1 2 3) (*) (* 2 3 4) (- 5) (- 9 2 3) (/ 7 2) (/ 12 2 3))", "(0 6 1 24 -5 4 3.5 2)")
test_lisp("(list (quotient -7 2) (remainder -7 2) (modulo -7 2))", "(-3 -1 1)")
test_lisp("(list (abs -3) (max 1 5 2) (min 4 1 2) (sqrt 49) (floor 2.5))", "(3 5 1 7 2)")
test_lisp("(list (= 1 1) (< 1 1) (> 2 1) (<= 1 1) (>= 1 2))", "(#t #f #t #t #f)")
test_lisp("(+ 'a 1)", "Error: a is not a number")
test_lisp("(/ 1 0)", "Error: cannot divide by 0")
test_lisp("(modulo 1 0)", "Error: cannot divide by 0")
test_lisp("(quotient 1 'x)", "Error: x is not a number")
test_lisp("(sqrt -1)", "Error: a number below 0 has no square root")

-- lists
test_lisp("(list (car '(1 2 3)) (cdr '(1 2 3)) (cdr '(1)) (cons 1 '()) (cons '(1) '(2)))", "(1 (2 3) () (1) ((1) 2))")
test_lisp("(list (append '(1) '() '(2 3)) (length '(a b c)) (null? '()) (null? '(1)))", "((1 2 3) 3 #t #f)")
test_lisp("(car '())", "Error: the list is empty")
test_lisp("(cdr 5)", "Error: 5 is not a list")
test_lisp("(list (equal? '(1 (2)) '(1 (2))) (eq? 'a 'b) (not #f) (not 0))", "(#t #f #t #f)")
test_lisp("(map list? (list 1 'a \"a\" '()))", "(#f #f #f #t)")
test_lisp("(map number? (list 1 'a \"a\" '()))", "(#t #f #f #f)")
test_lisp("(map symbol? (list 1 'a \"a\" '()))", "(#f #t #f #f)")
test_lisp("(map string? (list 1 'a \"a\" '()))", "(#f #f #t #f)")
test_lisp("(map procedure? (list car (lambda (x) x) 1))", "(#t #t #f)")
test_lisp("(filter (lambda (x) (> x 1)) '(1 2 3))", "(2 3)")
test_lisp("(apply + '(1 2 3))", "6")

-- special forms
test_lisp("(list (if #t 1 2) (if #f 1 2) (if 0 1 2))", "(1 2 1)")
test_lisp("(if #f 1)", "")
test_lisp("(cond (#f 1) ((< 1 2) 5 6) (else 9))", "6")
test_lisp("(cond (#f 1) (else 9))", "9")
test_lisp("(cond (#f 1))", "")
test_lisp("(list (and) (and 1 #f 3) (and 1 2) (or) (or #f 2 3) (or #f #f))", "(#t #f 2 #f 2 #f)")
test_lisp("(or #t (car '()))", "#t")
test_lisp("(begin 1 2 3)", "3")
test_lisp("(let ((x 2) (y 3)) (define z 4) (* x y z))", "24")
test_lisp("(let ((x 2)) (let ((x 3) (y x)) (list x y)))", "(3 2)")
test_lisp("(define a 5) (set! a (+ a 1)) a", "6")
test_lisp("(set! nothing-here 1)", "Error: nothing-here has no value")
test_lisp("nothing-here", "Error: nothing-here has no value")
test_lisp("(if)", "Error: (if) has the wrong number of parts")
test_lisp("(define x)", "Error: (define x) has the wrong number of parts")
test_lisp("(define () 1)", "Error: define needs a name")
test_lisp("(lambda (1) 2)", "Error: 1 is not a name")
test_lisp("(let (x) 1)", "Error: x is not a list")

-- procedures
test_lisp("(define (square x) (* x x)) (map square '(1 2 3))", "(1 4 9)")
test_lisp("(square 1 2)", "Error: #<procedure> cannot take 2 values")
test_lisp("(car)", "Error: #<procedure car> cannot take 0 values")
test_lisp("(1 2)", "Error: 1 is not a procedure")
test_lisp("()", "Error: () has nothing to call")
test_lisp("(define (counter n) (lambda (x) (set! n (+ n x)) n))" &
	"(define a (counter 10)) (define b (counter 1)) (list (a 1) (a 1) (b 1) (a 1))", "(11 12 2 13)")
test_lisp("(define (adders n) (if (= n 0) '() (cons (lambda (x) (+ x n)) (adders (- n 1)))))" &
	"(map (lambda (f) (f 10)) (adders 4))", "(14 13 12 11)")
test_lisp("(define (even n) (if (= n 0) #t (odd (- n 1)))) (define (odd n) (if (= n 0) #f (even (- n 1)))) (even 101)", "#f")

-- a procedure can repeat itself without end, but not call itself inside itself without end
ifdef FEW_ROUNDS then
constant ROUNDS = "2000"
elsedef
constant ROUNDS = "20000"
end ifdef
test_lisp("(define (loop n) (cond ((= n 0) 'done) (else (let ((m (- n 1))) (and #t (loop m)))))) (loop " & ROUNDS & ")", "done")
test_lisp("(define (deep n) (+ 1 (deep n))) (deep 1)", "Error: too many calls inside each other")
test_lisp("(define (deep n) (map deep (list n))) (deep 1)", "Error: too many calls inside each other")
test_lisp("(square 5)", "25")
test_lisp("(define (sum n) (if (= n 0) 0 (+ n (sum (- n 1))))) (sum 1000)", "500500")

ifdef EUI then
constant cmd = command_line(), INPUT = "lisp_demo.txt", OUTPUT = "lisp_demo.out"
integer ignored = write_file(INPUT, "(+ 1\n 2) ; one more: (\n(car 5)\n\"a(\"\n\n(* 6 7)\n")
-- What the program wrote, with the same line ends everywhere.
function output()
	object written = read_file(OUTPUT)
	if atom(written) then
		return ""
	end if
	return remove_all('\r', written)
end function
sequence line = build_commandline({cmd[1]} & option_switches() & {"../demo/lisp.neu"})
system(line & " < " & INPUT & " > " & OUTPUT, 2)
sequence text = output()
test_true("the example", match("(1 4 9 16 25)", text))
test_true("on two lines", match(">   3\n", text))
test_true("an error, and on", match("Error: 5 is not a list\n> \"a(\"\n", text))
test_equal("an empty line stops it", 0, match("42", text))
system(line & " ../demo/lisp.scm > " & OUTPUT, 2)
text = output()
test_true("lisp.scm", match("Ways to pay 1 dollar in coins: 292\nEight queens: (4 2 7 3 6 8 5 1)", text))
test_true("its last line", match("is (+ (+ x x) 3)\n", text))
ignored = delete_file(INPUT)
ignored = delete_file(OUTPUT)
end ifdef

test_report()

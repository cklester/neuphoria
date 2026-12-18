-- Routine calls: deep recursion and dynamic dispatch through call_func.
include common.e

function fib(integer n)
	if n < 2 then
		return n
	end if
	return fib(n - 1) + fib(n - 2)
end function

function add3(integer a, integer b, integer c)
	return a + b + c
end function

constant ADD3 = routine_id("add3")

function dispatch(integer n)
	integer acc = 0
	for i = 1 to n do
		acc = remainder(call_func(ADD3, {acc, i, 1}), 1000003)
	end for
	return acc
end function

constant ITERATIONS = 50
integer chk = fib(15) + dispatch(1000) -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	chk = fib(27) + dispatch(300000)
end for
bench:report("calls_fib", ITERATIONS, bench:now() - t0, sprintf("%d", chk))

-- The C interface: c_func calls into the C library, plus allocate/poke/peek/free.
include common.e
include std/dll.e
include std/machine.e

constant LIBC = open_dll({"msvcrt.dll", "libc.so.6", "libc.so", "libc.dylib"})
if LIBC = 0 then
	puts(2, "b_c_calls: could not open the C library\n")
	abort(1)
end if
constant C_ABS = define_c_func(LIBC, "abs", {C_INT}, C_INT)
constant C_LABS = define_c_func(LIBC, "labs", {C_LONG}, C_LONG)

function calls(integer n)
	integer acc = 0
	for i = 1 to n do
		acc += c_func(C_ABS, {-i})
		acc -= c_func(C_LABS, {-i})
	end for
	return acc
end function

function memory(integer n)
	integer acc = 0
	for i = 1 to n do
		atom p = allocate(16)
		poke4(p, i)
		acc += peek4u(p)
		free(p)
	end for
	return acc
end function

constant ITERATIONS = 35
integer chk = calls(1000) + memory(1000) -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	chk = calls(300000) + memory(300000)
end for
bench:report("c_calls", ITERATIONS, bench:now() - t0, sprintf("%d", chk))

# The C interface through ctypes, as b_c_calls.ex: calls into the C library,
# then malloc, a 4-byte write and read, and free.
import ctypes
import ctypes.util
import sys
from common import now, report

if sys.platform == "win32":
    libc = ctypes.CDLL("msvcrt")
else:
    libc = ctypes.CDLL(ctypes.util.find_library("c") or "libc.so.6")
c_abs = libc.abs
c_abs.argtypes, c_abs.restype = [ctypes.c_int], ctypes.c_int
c_labs = libc.labs
c_labs.argtypes, c_labs.restype = [ctypes.c_long], ctypes.c_long
malloc = libc.malloc
malloc.argtypes, malloc.restype = [ctypes.c_size_t], ctypes.c_void_p
free = libc.free
free.argtypes, free.restype = [ctypes.c_void_p], None
u32 = ctypes.c_uint32


def calls(n):
    acc = 0
    for i in range(1, n + 1):
        acc += c_abs(-i)
        acc -= c_labs(-i)
    return acc


def memory(n):
    acc = 0
    for i in range(1, n + 1):
        p = malloc(16)
        u32.from_address(p).value = i
        acc += u32.from_address(p).value
        free(p)
    return acc


ITERATIONS = 35
chk = calls(1000) + memory(1000)  # warm-up

t0 = now()
for r in range(ITERATIONS):
    chk = calls(300000) + memory(300000)
report("c_calls", ITERATIONS, now() - t0, "%d" % chk)

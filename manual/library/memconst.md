<!-- Made from include/std/memconst.e by source/make_library.neu: change the comments there -->
# Names for the protection of memory

```euphoria
include std/memconst.e
```

Its namespace is `memconst`.

These say what may be done with memory from [`allocate_protect`]. `std/machine.e` includes this
file, so your program does not need to.

## The names of Windows

These are the names that Microsoft uses. They exist on all systems, and do the same there, but
their numbers are different. The names in [the next part](#names-for-every-system) say more
clearly what they are for.

| Name | Meaning |
| --- | --- |
| `PAGE_NOACCESS` | Nothing may be done with it |
| `PAGE_READONLY` | Read |
| `PAGE_READWRITE` | Read and write |
| `PAGE_WRITECOPY` | Read, and write to a copy |
| `PAGE_EXECUTE` | Execute |
| `PAGE_EXECUTE_READ` | Read and execute |
| `PAGE_EXECUTE_READWRITE` | Read, write and execute |
| `PAGE_EXECUTE_WRITECOPY` | Read, execute, and write to a copy |

## Names for every system

"Write to a copy" is for memory that more than one program uses: when your program writes to it,
it gets its own copy. On Windows, [`allocate_protect`] cannot do this, and returns 0. On other
systems it is the same as to write.

| Name | Meaning |
| --- | --- |
| `PAGE_NONE` | Nothing may be done with it |
| `PAGE_READ` | Read |
| `PAGE_READ_WRITE` | Read and write |
| `PAGE_WRITE_COPY` | Read, and write to a copy |
| `PAGE_READ_EXECUTE` | Read and execute |
| `PAGE_READ_WRITE_EXECUTE` | Read, write and execute |
| `PAGE_WRITE_EXECUTE_COPY` | Read, execute, and write to a copy |

[`allocate_protect`]: machine.md#allocate_protect

<!-- Made from include/std/eumem.e by source/make_library.neu: change the comments there -->
# Values shared by reference

```euphoria
include std/eumem.e
```

Its namespace is `eumem`.

One use is to emulate PBR, such as Neuphoria's map and stack types.

## ram_space

```euphoria
sequence ram_space
```

The (pseudo) RAM heap space. Use [`malloc`] to gain ownership to a heap location
and [`free`] to release it back to the system.

## malloc

```euphoria
function malloc(object mem_struct_p = 1, integer cleanup_p = 1)
```

Allocates a block of (pseudo) memory.

**Parameters:**

- `mem_struct_p`: The initial structure (sequence) to occupy the allocated
  block. If this is an integer, a sequence of zero this long is used. The default
  is the number one, meaning that the default initial structure is `{0}`
- `cleanup_p`: Identifies whether the memory should be released automatically
  when the reference count for the handle for the allocated block drops to
  zero, or when passed to `delete`.  If zero, then the block must be freed
  using the [`free`] procedure.

**Returns:** A **handle**, to the acquired block. Once you acquire the handle you can use it as needed.
Note that if `cleanup_p` is one, then the variable holding the
handle must be capable of storing an atom (do not use an integer) as a double floating point value.

**Example:**

```euphoria
my_spot = malloc()
ram_space[my_spot] = my_data
```

## free

```euphoria
procedure free(atom mem_p)
```

Deallocates a block of (pseudo) memory.

**Parameters:**

- `mem_p`: The handle to a previously acquired [`ram_space`] location.

This allows the location to be used by other parts of your application. You
should no longer access this location again because it could be acquired by
some other process in your application.  This routine should only be called
if you passed zero as `cleanup_p` to [`malloc`].

**Example:**

```euphoria
my_spot = malloc(1,0)
ram_space[my_spot] = my_data
    -- . . . do some processing  . . .
free(my_spot)
```

## valid

```euphoria
function valid(object mem_p, object mem_struct_p = 1)
```

Validates a block of (pseudo) memory.

**Parameters:**

- `mem_p`: The handle to a previously acquired [`ram_space`] location.
- `mem_struct_p`: If an integer, this is the length of the sequence that
  should be occupying the `ram_space` location pointed to by `mem_p`.

**Returns:** An integer:
- 0 if either the `mem_p` is invalid or if the sequence at that location is
  the wrong length.
- 1 if the handle and contents are okay.

This can only check the length of the contents at the location. Nothing else
is checked at that location.

**Example:**

```euphoria
my_spot = malloc()
ram_space[my_spot] = my_data
. . . do some processing  . .
if valid(my_spot, length(my_data)) then
    free(my_spot)
end if
```

[`free`]: #free
[`malloc`]: #malloc
[`ram_space`]: #ram_space

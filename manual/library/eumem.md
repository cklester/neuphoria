<!-- Made from include/std/eumem.e by source/make_library.neu: change the comments there -->
# Values shared by reference

```euphoria
include std/eumem.e
```

Its namespace is `eumem`.

If you give a sequence to a routine, the routine can change only its own copy. With this file,
you keep the sequence in one place, and pass around its number. Everybody who has the number sees
the same sequence, and can change it. The maps and stacks of the library work this way.

```euphoria
include std/eumem.e

procedure add_point(atom player)
    ram_space[player][2] += 1
end procedure

atom ann = malloc({"Ann", 0})
add_point(ann)
add_point(ann)
? ram_space[ann]     -- {"Ann",2}
```

This is not the memory of `std/machine.e`, and C cannot use it. Both files have a `free`: write
`eumem:free` if your program includes both.

## ram_space

```euphoria
sequence ram_space
```

All the values that are shared. `ram_space[n]` is the one with the number `n`, to read and to
change.

## malloc

```euphoria
function malloc(object mem_struct_p = 1, integer cleanup_p = 1)
```

Gets a place for a value.

**Parameters:**

- `mem_struct_p`: the value to put there, a sequence. With a number, it is a sequence of that
  many zeros. The default is `{0}`.
- `cleanup_p`: 1, the default, to free the place when nothing uses its number any more. With 0,
  call [`free`](#free).

**Returns:** An **atom**, the number of the place in [`ram_space`].

Keep the number in an `atom` or an `object`, not in an `integer`: that would never free the
place.

## free

```euphoria
procedure free(atom mem_p)
```

Frees a place from [`malloc`], so that it can be used for another value.

**Parameters:**

- `mem_p`: the number of the place

Use this only if `cleanup_p` was 0. Otherwise use [`delete`], or let it happen by itself.

## valid

```euphoria
function valid(object mem_p, object mem_struct_p = 1)
```

Tells whether a number is that of a place with a sequence of the right length.

**Parameters:**

- `mem_p`: the number
- `mem_struct_p`: the length. With a sequence, only the number is checked, not what is there.

**Returns:** An **integer**, 1 or 0.

**Example:**

```euphoria
atom a = malloc({10, 20, 30})
? valid(a, 3)       -- 1
? valid(a, 4)       -- 0
? valid(999, 3)     -- 0
```

[`delete`]: machine.md#delete
[`malloc`]: #malloc
[`ram_space`]: #ram_space

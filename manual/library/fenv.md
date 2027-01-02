<!-- Made from include/std/fenv.e by source/make_library.neu: change the comments there -->
# What went wrong in calculations

```euphoria
include std/fenv.e
```

Its namespace is `fenv`.

A calculation with atoms never stops the program because a number gets too large: you get infinity, or
something that is not a number. The processor notes such things in flags, which you can look at after
a long calculation.

```euphoria
include std/fenv.e as fenv

fenv:clear(FE_ALL_EXCEPT)
atom x = 1e200
x *= 1e200
? fenv:test({FE_OVERFLOW, FE_INVALID})      -- {111}
if fenv:test(FE_OVERFLOW) then
    puts(1, "a number was too large\n")
end if
```

A flag stays until you clear it. Other routines set flags too, so clear them just before the
calculation.

- [Flags](#flags): [`fexcept_t`](#fexcept_t)
- [Routines](#routines): [`clear`](#clear), [`raise`](#raise), [`test`](#test)

## Flags

Each is a letter.

| Name | Meaning |
| --- | --- |
| `FE_INEXACT` | a result is not exact. Nearly any calculation with fractions sets this |
| `FE_DIVBYZERO` | a C library divided by 0. In Neuphoria itself that is an error |
| `FE_UNDERFLOW` | a number was too close to 0, and lost digits or became 0 |
| `FE_OVERFLOW` | a number was too large, and became infinity |
| `FE_INVALID` | there is no result, as for infinity minus infinity |
| `FE_ALL_EXCEPT` | all of them |

### fexcept_t

```euphoria
type fexcept_t(object s)
```

A sequence of these letters, which can be empty.

## Routines

### clear

```euphoria
function clear(object e_p)
```

Clears flags.

**Parameters:**

- `e_p`: one flag, or a sequence of several

**Returns:** 0, or something else if the system could not do it.

**See also:** [`test`], [`raise`]

### raise

```euphoria
function raise(object e_p)
```

Sets flags, as a calculation does. This is for a library with calculations of its own.

**Parameters:**

- `e_p`: one flag, or a sequence of several

**Returns:** 0, or something else if the system could not do it.

**See also:** [`clear`], [`test`]

### test

```euphoria
function test(object e_p)
```

Tells which flags are set.

**Parameters:**

- `e_p`: one flag, or a sequence of several

**Returns:** For one flag, 0 if it is not set, or another number. For a sequence, those of them that are set.

**See also:** [`clear`]

[`clear`]: #clear
[`raise`]: #raise
[`test`]: #test

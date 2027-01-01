<!-- Made from include/std/utils.e by source/make_library.neu: change the comments there -->
# Choosing one of two values

```euphoria
include std/utils.e
```

Its namespace is `utils`.

## Routines

### iif

```euphoria
function iif(atom test, object ifTrue, object ifFalse)
```

Gives one of two values, depending on a condition.

**Parameters:**

- `test`: the condition
- `ifTrue`: what to return if the condition is not 0
- `ifFalse`: what to return if it is 0

**Returns:** `ifTrue` or `ifFalse`.

**Example:**

```euphoria
integer n = 1
printf(1, "%d %s\n", {n, iif(n = 1, "file", "files")})     -- 1 file
```

Both values are worked out before one is chosen. So this stops with an error if `x` is a number,
although `x[1]` is not wanted then:

```text
first = iif(sequence(x), x[1], x)
```

Use an [if statement](../language/branching.md) there.

**See also:** [`max`], [`min`]

### assign

```euphoria
function assign(integer i1, object val1, integer i2  = 0, object val2  = 0, integer i3  = 0, object val3  = 0, integer i4  = 0, object val4  = 0, integer i5  = 0, object val5  = 0, integer i6  = 0, object val6  = 0, integer i7  = 0, object val7  = 0, integer i8  = 0, object val8  = 0, integer i9  = 0, object val9  = 0, integer i10 = 0, object val10 = 0)
```

Makes a sequence from values and the places where they go.

**Parameters:**

- `i1`, `val1`: a place, and the value for it
- `i2`, `val2` and so on: up to nine more. The first place that is 0 ends the list

**Returns:** A sequence that is long enough for the last place. Places without a value get 0.

**Example:**

```euphoria
? assign(3, "c", 1, "a")      -- {"a", 0, "c"}
```

**See also:** [`repeat`]

[`max`]: math.md#max
[`min`]: math.md#min
[`repeat`]: sequence.md#repeat

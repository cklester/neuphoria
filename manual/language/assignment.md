# Assignment

`=` gives a variable a new value:

```euphoria
total = price * amount
```

The old value is gone, and its memory is used again. The new one can be of another kind, if the type of the variable allows it: an `object` can hold 7 now and a list later,
and an `integer` only whole numbers.

An assignment is a statement, not a value. So `if x = 1 then` can only compare, and `x = y = 1` is not possible.

## Parts of a sequence

```euphoria
sequence s = {1, 2, 3, 4}
s[2] = 9              -- {1, 9, 3, 4}
s[$] = "end"          -- {1, 9, 3, "end"}
s[1..2] = {7, 8}      -- {7, 8, 3, "end"}
s[1..2] = 0           -- {0, 0, 3, "end"}
```

An atom goes to every place of a slice. A sequence must have the length of the slice.

An assignment cannot make a sequence longer: `s[5] = 1` is an error here. Use `s &= 1`, `append` or `insert` for that. A map does get a new key in this way:

```euphoria
map ages = {=>}
ages["Ann"] = 31
```

## Every variable has its own value

```euphoria
sequence a = {1, 2}
sequence b = a
b[1] = 9
? a          -- {1, 2}
? b          -- {9, 2}
```

Changing `b` never changes `a`. The same is true for a value that you pass to a routine: the routine cannot change the variable it came from. This does not
make it slow, because a sequence is only copied when one of two variables changes it.

## With an operator

| Short | Means |
| --- | --- |
| `n += 1` | `n = n + 1` |
| `n -= 1` | `n = n - 1` |
| `n *= 2` | `n = n * 2` |
| `n /= 2` | `n = n / 2` |
| `n %= 2` | `n = n % 2` |
| `s &= 'x'` | `s = s & 'x'` |

They work on parts too, as in `grid[y][x] += 1` and `prices[2..4] *= 1.1`, and are then mostly faster than the long form.

There is no `n++`.

## Several variables

A list of variables takes the elements of a sequence, one each:

```euphoria
integer a = 1, b = 2
{a, b} = {b, a}                      -- exchanges them

atom success, number
{success, number} = value("100")     -- a function that returns two values
{?, number} = value("100")           -- ? leaves one out
```

The sequence can have more elements, which are left out. With fewer, it is an error.

## Changing a variable twice

If a function changes a variable while an assignment to a part of that variable is going on, it is not settled which change you get:

```euphoria
s[1] = change_s()     -- do not do this, if change_s() assigns to s
```

Call the function first, on a line of its own.

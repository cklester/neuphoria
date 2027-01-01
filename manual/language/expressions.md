# Expressions

An expression works out a value: `price * 1.2`, `length(name) > 3` or `names[1]`.

What is special in Neuphoria is that an operator works on a whole sequence, as it does on one number:

```euphoria
{1, 2, 3} + 5              -- {6, 7, 8}
{1, 2, 3} * {10, 20, 30}   -- {10, 40, 90}
```

## Arithmetic

| Operator | Example | Result |
| --- | --- | --- |
| `+` | `3.5 + 3` | `6.5` |
| `-` | `3 - 5` | `-2` |
| `*` | `6 * 2` | `12` |
| `/` | `7 / 2` | `3.5` |
| `%` | `7 % 3` | `1`: what is left after a division |

Everything else is a routine:

| To get | Write | Result |
| --- | --- | --- |
| a whole number, rounded down | `floor(7 / 2)` | `3` |
| a power | `power(2, 10)` | `1024` |
| a square root | `sqrt(9)` | `3` |

`a % b` is the same as `remainder(a, b)`. With a negative number, `-7 % 3` is `-1`. `mod(-7, 3)` of [std/math.e][mod] gives `2`, which is what you want for things that go round, such as days of the week.

## Comparing

`==` tells whether two values are the same. It takes values of any kind:

```euphoria
"cat" == "cat"           -- 1
"cat" == "doggo"         -- 0
{1, {2}} == {1, {2}}     -- 1
not (name == "Ann")      -- for the opposite
```

The answer is a number: 1 for true and 0 for false. Wherever a program asks for true or false, each number but 0 is true.

For numbers there are also `<`, `>`, `<=`, `>=`, `!=` and `=`. For two numbers, `=` and `==` do the same.

**Use these six for numbers only.** On sequences, they work on each element, as the operators of arithmetic do:

```euphoria
{1, 5, 9} > 4            -- {0, 1, 1}
"cat" = "car"            -- {1, 1, 0}
"cat" = "doggo"          -- error: the lengths are not the same
if "cat" = "car" then    -- error: a condition must be a number
```

To find out which of two texts or lists comes first, use [compare]. It gives -1, 0 or 1:

```euphoria
compare("apple", "pear")          -- -1: the first one comes first
if compare(a, b) < 0 then ...
```

An atom comes before every sequence, and text goes by the numbers of its characters. So all capitals come before the small letters.

## And, or, not

| Operator | True if |
| --- | --- |
| `a and b` | both are true |
| `a or b` | at least one is true |
| `a xor b` | just one is true |
| `not a` | `a` is false |

### The right side may not be needed

If the left side settles the answer, the right side of `and` and `or` is not worked out. So the left side can protect the right
side from an error:

```euphoria
if length(s) >= 2 and s[2] == 'x' then ...
if n != 0 and total / n > 10 then ...
```

When `s` has one element, `s[2]` is never looked at.

If the right side calls a function that does something, such as printing, that does not happen either. When it has to happen, call the
function first, on a line of its own. The warning `short_circuit` finds such places: see [with / without warning].

A sequence on the left side settles nothing:

```euphoria
{0, 1} and 5     -- {0, 1}
1 and {0, 5}     -- {0, 1}
1 or {0, 5}      -- 1: the 1 has settled it
```

## Operators on sequences

All operators in the sections above work on sequences, apart from `==`. So do many routines for numbers, such as `floor` and `sqrt`.

- **With one value**, the operator goes to each element: `-{1, {2, 3}}` is `{-1, {-2, -3}}`.
- **With a sequence and an atom**, the atom goes to each element: `{1, 2, 3} * 10` is `{10, 20, 30}`.
- **With two sequences**, the first goes with the first, the second with the second, and so on. They must have the same length, or the program stops with an
  error.

```euphoria
sequence prices = {2.5, 4, 1.2}, amounts = {2, 1, 10}
? prices * amounts                -- {5, 4, 12}
? {{1, 2}, {3, 4}} * {10, 100}    -- {{10, 20}, {300, 400}}
```

A [map][maps] cannot be used in this way.

## One element

`s[i]` is the element at place `i`. The first is 1, not 0:

```euphoria
sequence s = {5, 7.2, 9}
s[1]           -- 5
s[$]           -- 9: $ is the length, so this is the last one
s[$ - 1]       -- 7.2
s[4]           -- error: there are only 3
```

In a sequence of sequences, use one after the other:

```euphoria
sequence grid = {
    {5, 6, 7},
    {1, 2, 3}
}
grid[2]        -- {1, 2, 3}, a whole row
grid[2][3]     -- 3
```

[vslice] of `std/sequence.e` takes a column: `vslice(grid, 2)` is `{6, 2}`.

A subscript can follow any value, not only a variable: `split("a,b,c", ',')[2]` is `"b"`.

A number with a fraction is rounded down: `s[2.9]` is `s[2]`.

For a person, a product or anything else with parts that have names, use a [record][records], not a sequence in which you have to know the places.

## A part of a sequence

`s[i..j]` is the sequence of the elements from `i` to `j`, a **slice**:

```euphoria
string s = "Neuphoria"
s[1..3]        -- "Neu"
s[4..$]        -- "phoria"
s[4..]         -- the same
s[..3]         -- "Neu"
s[2..2]        -- "e": still a sequence
```

`s[i..i-1]` is empty. That helps in loops: if `s` has 9 elements, `s[1..0]` and `s[10..9]` are both allowed, and empty. Going further
back, as in `s[4..2]`, or past the end, as in `s[2..50]`, is an error.

## Joining

`&` joins two values to a sequence:

```euphoria
"Neu" & "phoria"        -- "Neuphoria"
{1, 2} & {3, 4}         -- {1, 2, 3, 4}
{1, 2} & 3              -- {1, 2, 3}
4 & 5                   -- {4, 5}
```

To put a sequence into another as *one* element, use [append]:

```euphoria
{1, 2} & {3, 4}         -- {1, 2, 3, 4}
append({1, 2}, {3, 4})  -- {1, 2, {3, 4}}
```

So for a list of texts, write `names = append(names, "Ann")`. With `&` you would add three characters.

## Routines for sequences

These are always there, without an `include`:

| Call | Result |
| --- | --- |
| `length({5, {6, 7}})` | `2` |
| `append({1, 2}, 3)` | `{1, 2, 3}` |
| `prepend({1, 2}, 0)` | `{0, 1, 2}` |
| `insert({1, 2, 3}, 9, 2)` | `{1, 9, 2, 3}` |
| `splice({1, 2, 3}, {8, 9}, 2)` | `{1, 8, 9, 2, 3}` |
| `remove({1, 2, 3, 4}, 2)` | `{1, 3, 4}` |
| `remove({1, 2, 3, 4}, 2, 3)` | `{1, 4}` |
| `replace("abcde", "XY", 2, 3)` | `"aXYde"` |
| `head({1, 2, 3, 4}, 2)` | `{1, 2}` |
| `tail({1, 2, 3, 4}, 2)` | `{3, 4}` |
| `repeat(0, 3)` | `{0, 0, 0}` |
| `find(7, {5, 7, 9})` | `2`, the place. `0` if it is not there |
| `match("or", "Neuphoria")` | `6`, where that part starts. `0` if it is not there |

None of them changes the sequence that you give it. They return a new one, so write `s = append(s, 3)`.

`std/sequence.e` and `std/search.e` have many more, and `std/sort.e` sorts.

## Which comes first

Without parentheses, the operators at the top of this list go first:

1. calls of routines, subscripts
2. `-` and `+` in front of a value, `not`
3. `*` `/` `%`
4. `+` `-`
5. `&`
6. `<` `>` `<=` `>=` `=` `!=` `==`
7. `and` `or` `xor`

Those on one line go from left to right: `6 / 3 * 5` is `10`.

Two of these are different in many other languages, so use parentheses there:

- **`and` and `or` are equal.** `a or b and c` is `(a or b) and c`.
- **`not` goes first.** `not a == b` is `(not a) == b`. Write `not (a == b)`.

[append]: ../library/sequence.md#append
[compare]: ../library/search.md#compare
[maps]: values.md#maps
[mod]: ../library/math.md#mod
[records]: records.md
[vslice]: ../library/sequence.md#vslice
[with / without warning]: with.md#warnings

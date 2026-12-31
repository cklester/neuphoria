# Coming from Python, Lua, C or Rust

This page is for those who know another language. It shows how things are written in
Neuphoria, and the few that work differently from what you expect.

```euphoria
include std/sequence.e
include std/text.e

function greeting(string name, integer age = 0)
    if name == "" then
        return "Hello, whoever you are"
    end if
    return $"Hello {name}, you are {age}"
end function

puts(1, greeting("Ann", 31) & "\n")

for word in split("one two three") do
    puts(1, upper(word) & "\n")
end for
```

## The things that surprise people

1. **`==` asks whether two values are the same. `=` gives an answer for each element.**
   For two numbers they do the same. For texts and lists use `==`, or `not (a == b)`.
   `"cat" = "car"` is `{1,1,0}`, and `"doggo" = "cat"` is an error, because the lengths
   differ. `!=`, `<` and `>` go element by element as well. To put texts in order, use
   [compare] or [sort].
2. **The first element is number 1**, and the last is `s[$]`. A slice `s[2..4]` has the
   elements 2, 3 and 4, and `for i = 1 to 3` does 1, 2 and 3.
3. **`/` always gives the exact quotient**: `7 / 2` is `3.5`. For a whole number, use
   `floor(7 / 2)`, and for what is left `remainder(7, 2)`.
4. **`+` does not join texts or lists, `&` does.** `+` adds element by element:
   `{1, 2} + 10` is `{11, 12}`. `s & x` puts the elements of `x` after those of `s`, and
   `append(s, x)` adds `x` as one element.
5. **A list is a value, not a reference.** After `b = a`, a change to `b` leaves `a` as it
   was. The same goes for an argument: a function that changes its argument changes its own
   copy, and has to return it. Nothing is really copied until something changes, so this
   is fast.
6. **`and` and `or` go from left to right, neither before the other.** Write
   `a or (b and c)` with the parentheses.
7. **A text in `"`...`"` is a list of characters, and `'a'` is one character**, which is a
   number: `"abc"[1]` is `'a'`, or 97.
8. **Only 0 is false.** A text or a list cannot be a condition: write `if length(s) then`.
9. **`break` leaves an `if` or a `switch`. To leave a loop, write `exit`.**

## How it is written

| You know | Neuphoria |
| --- | --- |
| `-- a comment`, `//`, `#` | `-- a comment`, or `/* ... */` |
| `x = 5`, `let x = 5`, `int x = 5` | `integer x = 5` the first time, then `x = 6` |
| `x++` | `x += 1` |
| `True`, `true` | `1`, or `TRUE` from `std/types.e` |
| `None`, `nil`, `NULL` | there is none: use a value that cannot be meant otherwise, such as `0` or `{}` |
| `elif`, `elseif`, `else if` | `elsif` |
| `&&`, `\|\|`, `!` | `and`, `or`, `not` |
| `a % b` | `remainder(a, b)`, or `mod(a, b)` from `std/math.e` |
| `a // b` | `floor(a / b)` |
| `a ** b`, `a ^ b` | `power(a, b)` |
| `len(s)`, `#s` | `length(s)` |
| `s[-1]` | `s[$]` |
| `s[1:]`, `s[:3]` | `s[2..]`, `s[..3]` |
| `for x in list:` | `for x in list do ... end for` |
| `for i, x in enumerate(list)` | `for i, x in list do ... end for` |
| `for k, v in d.items()` | `for k => v in m do ... end for` |
| `break`, `continue` | `exit`, `continue` |
| `{"a": 1}`, `{a = 1}` | `{"a" => 1}`, and `{=>}` for an empty one |
| `k in d` | `has(m, k)` from `std/data.e` |
| `f"{name} is {age}"` | `$"{name} is {age}"` |
| `f(size=5)` | `f(size => 5)` |
| `print(x)` | `? x` for any value, `puts(1, text & "\n")` for a text |
| `def f(x):`, `fn f(x)` | `function f(object x) ... end function`, or `procedure` if it returns nothing |
| `a, b = f()` | `{a, b} = f()` |
| `raise`, `except` | `throw(x)`, `try ... catch e ... end try` |
| `import json` | `include std/json.e` |
| a function as a value | its name: `custom_sort(by_age, people)`. `f(x)` calls what is in the variable `f` |
| a struct or a class | `record person ... end record`, see below |

## Types

There are few, and a variable says which one it takes:

| Type | Takes |
| --- | --- |
| `integer` | a whole number |
| `atom` | any number |
| `sequence` | a list, also a text |
| `string` | a text only |
| `map` | keys with values |
| `routine` | a function or a procedure |
| `object` | anything |

A list can hold values of any kind, also other lists. You can make a type of your own from
any test, and the program stops with a message if a value fails it:

```euphoria
type percent(integer x)
    return x >= 0 and x <= 100
end type

percent done = 50
```

## Something with fields

```euphoria
record person
    string name
    integer age = 0
end record

person ann = person(name => "Ann", age => 31)
ann.age += 1
puts(1, $"{ann.name} is {ann.age}\n")
```

For many of them, write `sequence of person staff = {}`: see [sequence of].

A record has no routines of its own: give it to one that returns the changed record, as in
`ann = birthday(ann)`. It is a map with a fixed set of keys, and the dot works for every map:

```euphoria
map size = {"width" => 10, "height" => 20}
size.width += 5          -- the same as size["width"] += 5
```

Fields are about as fast as the elements of a list. Where every nanosecond counts, a list with
names for the places is still quicker to make and to copy:

```euphoria
enum NAME, AGE
sequence bob = {"Bob", 27}
bob[AGE] += 1
puts(1, $"{bob[NAME]} is {bob[AGE]}\n")
```

## For those from C and Rust

- Memory is managed for you. There is nothing to free, and no borrowing or pointers, except to
  talk to a C library.
- `neu program.ex` runs a program at once. `neuc program.ex` makes a program of it that
  others can run without Neuphoria.
- A wrong subscript, or a value of the wrong type for an `integer`, `sequence` or
  `string`, stops the program with a message, in both. A type of your own is only tested by
  `neu`: `neuc` leaves that out, as its programs should be free of such mistakes.
- A C library is used with [open_dll], [define_c_func] and [c_func]. `neubind`
  makes these lines from a C header.

[c_func]: ../include/std/dll.e
[compare]: ../include/std/search.e
[define_c_func]: ../include/std/dll.e
[open_dll]: ../include/std/dll.e
[sequence of]: language/declarations.md#sequences-of-records
[sort]: ../include/std/sort.e

# Types

The type of a variable says which values it can have. It is checked each time the variable gets a value, and a wrong value stops the program with a message that tells
the place, the variable and the value:

```
game.neu:12
type_check failure, lives is 2.5
```

| Type | Values |
| --- | --- |
| `integer` | whole numbers, as far as about 4.6 million million million |
| `atom` | all numbers |
| `string` | text |
| `sequence` | lists of any kind, and text |
| `map` | [maps] |
| `routine` | procedures and functions: see [Functions as values] |
| `object` | everything |

To these you can add [your own types](#types-of-your-own) and [records].

Each type is also a function, which tells whether a value is of that type:

```euphoria
integer(5)        -- 1
integer(5.5)      -- 0
string("Ann")     -- 1
sequence("Ann")   -- 1
```

A type only checks. It never changes how a value is calculated or shown, and it never makes another value of it, with one exception: [`string`](#string).

For an address in memory, or a handle from Windows or a C library, use `atom`.

## string

A string is a sequence that is known to be text. Everything that works on sequences works on it:

```euphoria
string name = "Ann"
name[1] = 'E'        -- "Enn"
name &= "a"          -- "Enna"
name[1] = 3.5        -- error: a string holds only characters
```

What you make from strings is a string too, as long as it can only be text:

| What you do | What you get |
| --- | --- |
| take a part, with a slice, `head`, `tail` or `remove` | a string |
| `"ab" & "cd"`, `"ab" & 'c'` | a string |
| `"ab" & {1, 2}` | a list |
| `"ab" + 1` | a list |
| store a character in it | a string |
| store anything else in it | a list, or an error if the variable is a `string` |

**A list of characters** is not a string, although the two can be equal: `string({72, 105})` is 0. It becomes one when you
give it to a `string` variable or parameter:

```euphoria
string s = {72, 105}                -- "Hi"
string line = repeat('-', 20)       -- a string
sequence list = repeat('-', 20)     -- a list of 20 numbers
```

So start with `""`, not with `{}`, when you build up a text in a `sequence`.

Strings are small: one byte for each character if all are below 256, two if all are below 65,536, and otherwise four. In a list, each element takes eight.

## Types of your own

A type of your own is a routine with one parameter. It returns true for the values that are allowed:

```euphoria
type hour(integer x)
    return x >= 0 and x <= 23
end type

hour start = 9
start = 25            -- type_check failure, start is 25
```

First the value must be an `integer`, because the parameter is one. Then your condition is worked out.

You can use the type for parameters and for the fields of records too, and call it as a function: `if hour(x) then`.

Use types to find mistakes in the program, close to where they are made. They are not for checking what a person types in: a wrong value stops the program. For that, ask first,
with `if hour(x)`.

A type should only look at the value, and not change anything elsewhere.

A program that is made by `neuc` mostly does not check your own types: see [What is different from neu]. So try it with `neu` first.

### Turning the checks off

Each assignment to a variable with a type of your own calls that type. Where this takes too long, switch it off for a part of a file:

```euphoria
without type_check
-- the routines here do not call your own types
with type_check
```

The built-in types are still checked, and so are subscripts and variables without a value.

[Profiling] shows whether it makes a difference in your program.

[Functions as values]: ../guides/functions-as-values.md
[maps]: values.md#maps
[Profiling]: ../guides/debugging.md#profiling
[records]: records.md
[What is different from neu]: ../guides/translator.md#what-is-different-from-neu

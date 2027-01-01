# Procedures and functions

A **procedure** does something. A **function** returns a value. Both are called **routines**.

```euphoria
procedure greet(string name)
    puts(1, $"Hello, {name}!\n")
end procedure

function larger(atom a, atom b)
    if a > b then
        return a
    end if
    return b
end function

greet("Ann")
? larger(3, 7)            -- 7
```

Each parameter has its own type: write `integer x, integer y`, not `integer x, y`.

- A routine can be called above the place where it is declared, and can call itself.
- The parentheses are always needed in a call, also when there is nothing in them: `start()`.
- A routine cannot be declared inside another one.

## Returning a value

`return` ends the routine. In a function, a value comes after it, and each way through a function must end with one.
In a procedure, `return` stands alone, and is only needed to leave early.

To return several values, return a sequence:

```euphoria
function divide(integer a, integer b)
    return {floor(a / b), remainder(a, b)}
end function

integer whole, rest
{whole, rest} = divide(17, 5)        -- 3 and 2
```

You can call a function without using what it returns: `divide(17, 5)` on a line of its own.

## Arguments are copies

A routine can change its parameters, and the variables that were passed to it stay as they are:

```euphoria
procedure clear_first(sequence s)
    s[1] = 0
end procedure

sequence numbers = {1, 2}
clear_first(numbers)
? numbers                 -- {1, 2}
```

To change `numbers`, return the new value, and write `numbers = clear_first(numbers)`.

Passing a long sequence is fast all the same, because it is only copied if the routine changes it.

## Values that can be left out

A parameter can have a default value, which is used when the call has none:

```euphoria
procedure draw(string text, integer size = 12, integer bold = 0)
    ? {text, size, bold}
end procedure

draw("Hello")             -- {"Hello", 12, 0}
draw("Hello", 20)         -- {"Hello", 20, 0}
draw("Hello", ?, 1)       -- {"Hello", 12, 1}: ? leaves one out
```

It can be any expression, also one with the parameters before it, as in `integer size = length(text)`. It is worked out at each call.

## Arguments with names

An argument can be given by the name of its parameter, with `=>`:

```euphoria
draw("Hello", bold => 1)
draw(size => 20, text => "Hello")
```

The order does not matter then, and a reader sees what the 1 is for. After an argument with a name, the others need one too.

It is `=>` and not `=`, because `draw("Hello", bold = 1)` would compare `bold` with 1. Built-in routines, such as `length`, have no names for
their arguments.

## Routines as values

Without parentheses, the name of a routine is a value. You can pass it to another routine or keep it in a variable:

```euphoria
routine r = larger
? r(3, 7)                 -- 7
```

See [Functions as values], also for calling a routine with its arguments in a sequence.

## Routines that should not be used any more

With `deprecate` in front, a routine still works, and a program that uses it can get a warning. So the people who use your library
have time to change their programs:

```euphoria
deprecate public procedure say_hello(string name)
    greet(name)
end procedure
```

The warning is only given where it is asked for, with `with warning += {deprecated}`: see [with / without warning].

[Functions as values]: ../guides/functions-as-values.md
[with / without warning]: top-level.md#with--without-warning

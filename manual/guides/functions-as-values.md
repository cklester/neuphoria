# Functions as values

A function or a procedure can be given to another one, and kept in a variable. Write its
name without parentheses:

```euphoria
include std/sort.e

function by_age(map a, map b)
    return compare(a.age, b.age)
end function

people = custom_sort(by_age, people)
```

`by_age(a, b)` calls the function. `by_age` alone is the function itself.

## The type routine

A variable for a function or a procedure has the type **routine**. Call what is in it as if
the variable were the name of a function:

```euphoria
function twice(routine f, object x)
    return f(f(x))
end function

function add_tax(atom price)
    return price * 1.2
end function

? twice(add_tax, 100)      -- 144
```

- A procedure is called in the same way, as a statement: `on_quit()`.
- Give all arguments, in order. It is not known before the program runs which function it
  will be, so the names of the arguments and their default values cannot be used. A wrong
  number of them stops the program: `add_tax() takes 1 argument, not 2`.
- Such a call is about as fast as a call by name.
- The function may come later in the file. A misspelled name is found before the program starts.
- An `object` variable can hold a function too, and be called.

These functions are ordinary values. They can be in sequences, maps and records:

```euphoria
record button
    string text
    routine on_click
end record

button b = button(text => "Quit", on_click => leave)

routine f = b.on_click     -- take it out of the field first
f()
```

`==` and `equal()` tell whether two are the same function. `? f` and `printf()` with
`%v` show its name. Anything else, such as `f + 1`, is an error. `std/json.e` and
`std/serialize.e` cannot write a function, because another program would not know it: keep
its name in the file, and look up the function in a map.

A built-in routine such as [length] is not a value. Write a small function around it:

```euphoria
function size(object x)
    return length(x)
end function
```

## Arguments in a sequence

If the number of arguments is not known when you write the program, put them in a sequence
and use [call_func], or [call_proc] for a procedure:

```euphoria
? call_func(add_tax, {100})     -- the same as add_tax(100)
```

## A name that is data

[routine_id] finds a routine by a text, for a name that comes from a file, from a
user, or is put together in the program:

```euphoria
integer id = routine_id("do_" & command)
if id = -1 then
    puts(1, "There is no such command\n")
else
    call_proc(id, {})
end if
```

It returns a small number, or `-1` if no routine with that name is in scope at this place.
The number works wherever a function is wanted, and the type `routine` takes it too, but
it is a number: it is not `==` to the function, and nothing keeps you from using a wrong one.
Programs for Euphoria 4 use such numbers everywhere, and still work.

[c_func] and [c_proc] call the routines of C libraries. Those have ids of their own,
which cannot be used here.

## Calling Euphoria Internals

A number of Euphoria routines are defined in different ways depending on the
platform they will run on. It would be cumbersome, and at times downright
impossible, to put such code in include files or to make the routine fully
builtin.

A solution to this is provided by `machine_func` and `machine_proc`.
User code normally never needs to use these. Various examples are to be
found in the standard library.

These primitives are called like this:

```euphoria
machine_proc(id, argument)
result = machine_func(id, argument)
```

`argument` is either an atom, or a sequence standing for one or more
parameters. Since the first parameter does not need to be a constant, you may
use some sort of dynamic calling. The circumstances where it is useful are rare.

The complete list of known values for `id` is to be found in the file
`source/execute.h`.

Defining new identifiers and overriding `machine_func` or `machine_proc`
to handle them is an easy way to extend the capabilities of the interpreter.

[c_func]: ../../include/std/dll.e
[c_proc]: ../../include/std/dll.e
[call_func]: ../../include/std/machine.e
[call_proc]: ../../include/std/machine.e
[length]: ../../include/std/sequence.e
[routine_id]: ../../include/std/machine.e

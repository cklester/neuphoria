# Scope

The scope of a name is the part of the program where you can use it. Keep it small: a name that is only known where it is needed cannot be in the way
somewhere else.

| Declared | Known |
| --- | --- |
| in a loop, or in a branch of `if` or `switch` | from there to the end of that loop or branch |
| in a routine | from there to the end of the routine |
| at the top of a file, outside of routines: variables and constants | from there to the end of the file, and in every routine of the file |
| routines, types and records | in the whole file, also above their declaration |

To make a name known in other files, see [Names from another file](#names-from-another-file).

## Inside a file

```euphoria
if ready then
    integer n = 1
    ? n
end if
? n              -- error: n has not been declared
```

The variable of a `for` loop belongs to the loop, and is gone after it. A variable that is declared in a loop is a new one each time around, without a value.

Two rules for the same name twice:

- **Not in one that is inside the other.** A loop or branch cannot declare a name that the routine around it has already, and neither can it use the name of a parameter.
  At the top of a file, the same goes for the names of that file.
- **A routine can have a variable with the name of one at the top of the file.** In the routine, the name then means its own:

```euphoria
integer a = 1
procedure show()
    integer a = 2
    ? a
end procedure
show()           -- 2
? a              -- 1
```

## Names from another file

`include` brings in the names of another file, but only those that the file gives away. One word in front of the declaration decides:

| Word | Who can use the name |
| --- | --- |
| none | only the file itself |
| `export` | each file that includes this one |
| `public` | the same, and those that get it passed on with `public include` |
| `global` | every file of the program |

```euphoria
-- shapes.e
public function area(atom width, atom height)
    return check(width) * check(height)
end function

function check(atom x)          -- only for this file
    if x < 0 then
        return 0
    end if
    return x
end function
```

```euphoria
-- main.neu
include shapes.e
? area(3, 4)                    -- 12
? check(5)                      -- error: check has not been declared
```

Use `public` for what others should use. `global` is from the early days of Euphoria: a name like that is easily in the way, and using one from a file that you
did not include gives a warning.

These words can stand before routines, types, records, variables, constants and `enum`. Another file can also change a `public` variable. To prevent that, give it a function that returns the value.

### Passing names on

Names go one file up, and no further: if `main.neu` includes `b.e`, and `b.e` includes `c.e`, then `main.neu` does not know the names of `c.e`. With `public include`, `b.e` passes on
the `public` ones:

```euphoria
-- b.e
public include c.e
```

So a library can have many files, and its users include only one.

When two files need names from each other, each includes the other.

See [include][include statement] for where files are looked for.

## The same name in two files

If two files that you include have the same name, Neuphoria does not choose: `'foo' has been declared more than once`. Give the files a name with `as`, and write it in front:

```euphoria
include johns_file.e as john
include bills_file.e as bill

john:foo()
bill:foo()
```

Such a name is called a **namespace**. It is known only in the file with that `include`.

If your own file has the name too, your own one is used, and you need nothing in front.

### A file that names itself

A file can propose a namespace, in its first statement. Most files of the library do:

```euphoria
-- shapes.e
namespace shapes
```

Who includes it can write `shapes:area(3, 4)` without an `as`, or just `area(3, 4)`. If two files propose the same one, use `as` for at least one of them.

A namespace also has the names that the file passes on with `public include`.

### Built-in names

The built-in routines and types are in the namespace `neu`, or `eu`, as in Euphoria 4. You can use one of their names for a routine of your own, and still reach the built-in one:

```euphoria
procedure puts(integer fn, object text)
    neu:puts(fn, "> " & text)
end procedure

puts(1, "Hello\n")              -- > Hello
```

This holds for your file only. With `override procedure`, the files that are included after it get your `puts` too. That gives a warning, because they do not expect it.

If a file that you include has a `public` routine with a built-in name, the built-in one is used, with a warning. Write the namespace to get the other.

`std/map.e` has an older type called `map`. In a file that includes it, write `neu:map` for the built-in one.

[include statement]: top-level.md#include-statement

# Variables and constants

## Variables

Every variable is declared: you name its type, and then the variable.

```euphoria
integer count = 0
string name = "Ann"
atom width, height
integer a = 1, b, c = 3
```

The type says which values it can have. See [Types].

A variable without a value cannot be used: reading `width` before something is assigned to it stops the program with
`variable width has not been assigned a value`.

Declare a variable where you need it: at the top of a program or file, in a routine, or in a part of it, such as a loop. [Scope] tells where it can be used.

## Constants

A constant gets its value once, and cannot be changed:

```euphoria
constant MAX_PLAYERS = 4
constant FOLDER = getenv("HOME"), LOG_NAME = FOLDER & "/log.txt"
constant COLOURS = {
    "red",
    "green",
    $
}
```

The value can be of any kind, also one that is calculated when the program runs. A constant has no type in front of it, and is declared
outside of routines. Names in capitals are a habit, not a rule.

## Numbered names: enum

`enum` makes constants that are numbered from 1:

```euphoria
enum NORTH, EAST, SOUTH, WEST        -- 1, 2, 3, 4
```

You can give a value yourself. Those after it go on from there:

```euphoria
enum LOW, HIGH = 10, HIGHER          -- 1, 10, 11
```

With `by`, the steps are different. A `*` or `/` multiplies or divides:

```euphoria
enum by 10 TEN = 10, TWENTY, THIRTY  -- 10, 20, 30
enum by * 2 BOLD, ITALIC, WIDE       -- 1, 2, 4
```

The values are always numbers. An `enum` is declared outside of routines.

### A type for them

`enum type` also makes a type, which accepts only these values:

```euphoria
enum type direction NORTH, EAST, SOUTH, WEST end type

direction d = NORTH
d = 7                      -- stops the program
```

[Scope]: scope.md
[Types]: types.md

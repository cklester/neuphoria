# Troubleshooting

Look for the message that you get, or for what goes wrong. To find a mistake in your own program step by step, see [Debugging].

## The program does not start

### neu is not found

The terminal says that `neu` is not recognized, or `command not found`. Its folder is not in your `PATH`: see [Running it from any folder]. Open a new terminal after you change it.

### can't find 'name.e' in any of ...

An `include` names a file that is not in the folders listed. Check the spelling, and that the ending is there: `include std/math.e`. On Linux, capitals count too. See [Where a file is looked for].

### 'upper' has not been declared

Neuphoria does not know the name at that place. Mostly it is one of these:

- It is spelled differently. Capitals count: `Name` is not `name`.
- It is from the library, and the `include` is missing. `upper` needs `include std/text.e`.
- It is in a file of yours, but not marked `public`: see [Names from another file].
- It is a variable of another routine, or of a loop that has ended: see [Scope].

### attempt to redefine i

The name is there already. This often happens with a loop, because `for i = 1 to 3 do` declares `i` itself:

```euphoria
integer i = 5
for i = 1 to 3 do        -- error: use another name, or leave out the line above
```

### Syntax error - expected to see possibly 'then', not ...

Something is missing, or is in the wrong place. The word after *possibly* is only one of those that would fit there. Look at the line before as well: a missing `then` is noticed at the next word.

If the message is about `end`, or the end of the file, an `if`, a loop or a routine has no `end`, or the wrong one.

### unknown escape character

In a text, `\` starts a special character, such as `\n`. This matters for the names of files on Windows:

```euphoria
"C:\music\new"           -- error, because there is no \m
"C:\new\table"           -- no error, but \n and \t are a new line and a tab
"C:/new/table"           -- right, and works on every system
`C:\new\table`           -- right: between backquotes, \ is a normal character
```

### a type is expected here

Each parameter needs its own type:

```euphoria
procedure move(integer x, y)             -- error
procedure move(integer x, integer y)     -- right
```

## It stops with an error

### = compares element by element

`=` compares two texts or lists character by character. To ask whether they are the same, use `==`:

```euphoria
if answer == "yes" then
if not (answer == "yes") then            -- for the opposite, not !=
```

The messages `sequence lengths are not the same` and `a condition must be a number` often have the same cause.

### variable x has not been assigned a value

It was declared, but got no value yet. Give it one at once: `integer x = 0`.

### type_check failure, x is ...

A variable got a value that its type does not allow, such as 2.5 for an `integer`. Either the value is wrong, or the variable should be an `atom` or an `object`. Common cases are:

- a division: `7 / 2` is 3.5. Use `floor(7 / 2)`.
- `gets`, which returns -1 at the end of a file. Use an `object` for what it returns.

### subscript value 3 is out of bounds

The list is shorter than you think. The first element is number 1, not 0, and the last is `s[$]`. An empty list has none.

### bad file number (-1)

`open` could not open the file, and returned -1. Check for that:

```euphoria
integer fn = open("notes.txt", "r")
if fn = -1 then
    puts(1, "Cannot open notes.txt\n")
    abort(1)
end if
```

Mostly the program runs in another folder than you think. `current_dir()` of `std/filesys.e` tells which.

### cannot open the library for raylib.h

The C library is not installed, or not where the program looks for it: next to the program, and where the system keeps its libraries. On Windows it is in the `bin` folder of the release. For other systems, see
[the page on raylib][raylib].

## It does something else

### Nothing happens

Perhaps nothing calls your routine. The statements outside of routines are where a program starts:

```euphoria
procedure main()
    puts(1, "Hello\n")
end procedure

main()                   -- without this line, nothing happens
```

### The window closes at once

On Windows, a program from `neuc -con` that you start with a double-click gets a window that closes when it ends. Run it in a terminal instead, or let it wait at the end:

```euphoria
include std/console.e
any_key()
```

A `.neu` file waits by itself, if you have set up [opening programs with a double-click].

### printf shows only the first letter

The values for `printf` go in a list, also if there is only one. Or put them into the text:

```euphoria
printf(1, "Hello, %s\n", name)           -- Hello, A
printf(1, "Hello, %s\n", {name})         -- Hello, Ann
puts(1, $"Hello, {name}\n")              -- Hello, Ann
```

### A number turns into a strange character

`puts` and `&` take a number as a character. Put it into a text first:

```euphoria
puts(1, "age " & 65)                     -- age A
puts(1, $"age {65}")                     -- age 65
```

### Text is shown as numbers

A text that was built from `{}` is a list of numbers. Start with `""`:

```euphoria
sequence s = {}
s &= 'a'
? s                                      -- {97}
```

### A list of names becomes a list of letters

`&` joins two lists, and a name is a list of letters. To add it as one element, use `append`:

```euphoria
names &= "Ann"                           -- adds 'A', 'n' and 'n'
names = append(names, "Ann")             -- adds "Ann"
```

### A line from the keyboard or a file never matches

`gets` keeps the end of the line, so it returns `"yes\n"`. Take it off with `trim` of `std/text.e`, or use `read_lines` of `std/io.e`, which does that.

### Numbers are not exact

`0.1 + 0.2 == 0.3` is false. Fractions such as 0.1 cannot be stored exactly, in Neuphoria as in most languages. Compare with a margin, and keep money in whole cents:

```euphoria
if abs(a - b) < 0.000001 then            -- abs is in std/math.e
```

### A number has too few digits

`?` and `print` show 10 digits. There are about 15 in it:

```euphoria
? 1/3                                    -- 0.3333333333
printf(1, "%.15f\n", 1/3)                -- 0.333333333333333
```

### A program for Euphoria 4 works differently

See [Coming from Euphoria 4].

## Making a program with neuc

### The first time takes long

Zig, the C compiler, prepares its own libraries then. Later programs take a few seconds.

### No output

On Windows, `neuc` makes a program without a terminal, unless you say `neuc -con`.

### neu finds an error, and the program from neuc does not

It does not check types of your own, and some other things: see [What is different from neu].

## Scripts, scheduled jobs and web servers

If nobody can press a key, use `neu -batch`. Otherwise the program may wait for one after an error. `-wf file` puts the warnings into a file.

Look for `ex.err` in the folder in which the job runs. If there is none, the job may not be allowed to write there.

For a web site, you need no other server: see `std/net/server.e`.

## Still stuck?

- Make the program shorter, until only the problem is left. Often that shows the cause.
- If you think that Neuphoria is wrong, or a message made no sense to you, [tell us][issues]. Add the short program, what you expected, and what `neu --version` says.

[Coming from Euphoria 4]: from-euphoria.md
[Debugging]: debugging.md
[issues]: https://github.com/cklester/neuphoria/issues
[Names from another file]: ../language/scope.md#names-from-another-file
[opening programs with a double-click]: ../installing.md#opening-programs-with-a-double-click
[raylib]: ../../demo/raylib/README.md
[Running it from any folder]: ../installing.md#running-it-from-any-folder
[Scope]: ../language/scope.md
[What is different from neu]: translator.md#what-is-different-from-neu
[Where a file is looked for]: ../language/include.md#where-a-file-is-looked-for

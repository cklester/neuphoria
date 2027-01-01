# Branching

## if

```euphoria
if age < 13 then
    puts(1, "child\n")
elsif age < 20 then
    puts(1, "teenager\n")
else
    puts(1, "adult\n")
end if
```

The conditions are tried from the top, and only the part after the first true one runs. `elsif` and `else` can be left out. Write
`elsif` as one word: `else if` starts a second `if`, which needs an `end if` of its own.

A condition must be a number. 0 is false, and every other number is true. To compare texts or lists, use `==`: see [Comparing].

## switch

`switch` compares one value with many:

```euphoria
switch answer do
    case "y", "yes" then
        save()
    case "n", "no" then
        forget()
    case else
        ask_again()
end switch
```

Only one `case` runs, and then the program goes on after `end switch`. If no `case` fits and there is no `case else`, nothing happens.

- After `case` come numbers, characters, texts in quotes, and constants or `enum` names. Calculations and variables are not possible, and a list only if it is a constant.
- Values are compared as with `==`, so their type does not matter.
- The same value cannot come twice.

With many cases, a `switch` is faster than `if` and `elsif`.

### Going on into the next case

`fallthru` at the end of a case goes on with the next one:

```euphoria
switch level do
    case 3 then
        show_details()
        fallthru
    case 2 then
        show_summary()
end switch
```

With `switch level with fallthru do`, every case does that, except where a `break` stops it.

## break

`break` leaves an `if` or a `switch` early:

```euphoria
if open_file() then
    if empty() then
        break 2             -- leaves both
    end if
    read_file()
end if
```

**It leaves the innermost `if` or `switch`.** So in an `if` that is inside a `case`, `break` only leaves that `if`. To leave the `switch` from there, use a number or a
[label](#labels).

`break` is not for loops: see [Leaving a loop].

## Labels

An `if`, a `switch` or a loop can have a name, for use with `break`, `exit`, `continue` and `retry`:

```euphoria
switch key label "keys" do
    case 'q' then
        if saved then
            break "keys"
        end if
        ask_to_save()
end switch
```

The label comes before `then` or `do`, and is always a text in quotes.

Without a label you can give a number: 1 is the innermost, 2 the one around it, and 0 the outermost. `break` only counts `if` and `switch`, and the others only count loops. A label is safer: it stays right when
you put another `if` or loop around.

## goto

`goto` goes on at a `label` statement in the same routine, or in the same file if it is outside of routines:

```euphoria
label "again"
puts(1, "Your name: ")
object name = gets(0)
if atom(name) or length(name) < 2 then
    goto "again"
end if
```

You will rarely need it: a loop, `exit` or `return` is almost always clearer, as in this example. The labels of loops, `if` and `switch` are not for `goto`.

[Comparing]: expressions.md#comparing
[Leaving a loop]: loops.md#leaving-a-loop

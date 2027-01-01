# Loops

| To repeat | Use |
| --- | --- |
| for each element of a list, or a number of times | [`for`](#for) |
| as long as something is true, perhaps never | [`while`](#while) |
| until something is true, but at least once | [`loop until`](#loop-until) |

## for

### Through a list, a text or a map

```euphoria
for name in {"Ann", "Bob"} do
    puts(1, name & "\n")
end for

for i, name in {"Ann", "Bob"} do
    puts(1, $"{i}. {name}\n")        -- 1. Ann, 2. Bob
end for

map ages = {"Ann" => 31, "Bob" => 27}
for name => age in ages do
    puts(1, $"{name} is {age}\n")
end for
```

A text gives its characters, which are numbers. A map gives its entries in the order in which their keys were added.

The loop goes through the list or map as it was at the start, also if you change it on the way. To change each element, count:

```euphoria
for i = 1 to length(prices) do
    prices[i] *= 1.1
end for
```

### Counting

```euphoria
for i = 1 to 3 do                    -- 1, 2, 3
    ? i
end for

for i = 10 to 1 by -3 do             -- 10, 7, 4, 1
    ? i
end for
```

If the start is beyond the end already, as in `for i = 5 to 1 do`, the loop does not run. The end and the step are worked out once, at the start.

With a step that is a fraction, small errors add up, and the last step may be missing or not. It is safer to count whole numbers, and divide in the loop.

### The variable

The variable of a `for` loop is declared by the loop, and is gone after it. You cannot assign to it. If you need its last value, keep it in
another variable. Its name must be a new one: see [Scope].

## while

```euphoria
while lives > 0 do
    play()
end while
```

The condition is tested before each round. `while 1 do` goes on until something in the loop leaves it:

```euphoria
while 1 do
    object line = gets(fn)
    if atom(line) then               -- the end of the file
        exit
    end if
    puts(1, line)
end while
```

## loop until

```euphoria
integer dice
loop do
    dice = rand(6)
    ? dice
    until dice = 6
end loop
```

The test comes at the end, so the loop runs at least once. Nothing can stand between the condition and `end loop`.

## Leaving a loop

| Statement | What it does |
| --- | --- |
| `exit` | leaves the loop |
| `continue` | goes on with the next round |
| `retry` | starts this round again, with the same value in a `for` loop, and without testing the condition |

```euphoria
for name in names do
    if length(name) = 0 then
        continue                     -- skips this one
    end if
    if name == "stop" then
        exit                         -- skips all that are left
    end if
    greet(name)
end for
```

`return` leaves a loop too, along with the routine.

With `retry`, make sure that there is a way out:

```euphoria
integer tries = 0
for i = 1 to length(addresses) do
    tries += 1
    if not fetch(addresses[i]) and tries < 3 then
        retry
    end if
    tries = 0
end for
```

### Loops in loops

These three work on the innermost loop. To mean another one, give it a [label][labels]:

```euphoria
for y = 1 to length(grid) label "rows" do
    for x = 1 to length(grid[y]) do
        if grid[y][x] = 'X' then
            puts(1, $"found at {x}, {y}\n")
            exit "rows"
        end if
    end for
end for
```

A number works as well: `exit 2` leaves two loops, and `exit 0` all of them.

## Starting in the middle

Sometimes one thing has to be done before each test, also before the first one. With `entry`, the loop starts at that place:

```euphoria
integer at = 0
while at > 0 with entry do
    ? at                             -- each place of "an" in the text
entry
    at = match("an", text, at + 1)
end while
```

It works for `while` and `loop`, not for `for`. If there is a label as well, it comes after `with entry`.

[labels]: branching.md#labels
[Scope]: scope.md

# Making programs faster

Most programs are fast enough as they are. Then keep them simple, and read no further. If yours is not, do these in this order:

1. Measure where the time goes.
2. Use `neuc`.
3. Find a way that takes fewer steps.
4. Make the slow lines cheaper.

The times on this page were measured on one PC, in billionths of a second (ns). On yours they differ, but what is faster should be the same.

## Measure first

It is often not where you think. A [profile] shows which lines take the time. Usually it is a few lines, inside a loop, and only those are worth your work.

To compare two ways of doing something, time them:

```euphoria
atom start = time()
for i = 1 to 1000000 do
    -- what you want to measure
end for
? time() - start           -- seconds
```

Let it run for at least half a second, because `time()` counts in thousandths of a second.

## Use neuc

[neuc] makes a program through C, without any change to what you wrote. A test that mostly calculates with whole numbers took 0.23 seconds with `neu`, and 0.06 with `neuc`. How much you gain depends on what the program does: with large lists and texts it is less, as the work is then done by the same code in both.

While you use `neu`, take out what you no longer need:

- `with trace` made the same test take twice as long, even without a call to `trace`. `with profile` added a third.
- Each value that goes into a variable with [a type of your own][types] is tested: 10 ns instead of 2. `without type_check` at the top of the program turns that off. `neuc` leaves these tests out anyway.

## Fewer steps

This gains far more than anything else. Look at what happens inside loops, and how often.

### Look things up in a map

`find` goes through a list from the start, and a [map][maps] goes straight to the key:

| Number of texts | `find` in a list | In a map |
| --- | --- | --- |
| 5 | 15 ns | 7 ns |
| 100 | 100 ns | 15 ns |
| 10,000 | 15,000 ns | about 20 ns |

So for more than a few, or if you look often, use a map:

```euphoria
map price = {"apple" => 2, "pear" => 3}
? price["pear"]
```

### Do it once

What gives the same result each time belongs before the loop:

```euphoria
string wanted = lower(name)          -- once, and not for each person
for person in people do
    if lower(person) == wanted then
```

### Add at the end

Adding to the end of a list or a text is quick, however long it is, because it is not copied:

```euphoria
names = append(names, name)          -- 7 ns
text &= "ab"                         -- 10 ns
```

Joining at the front copies all of it each time, so it gets slower as the text grows. With 40,000 pieces it took 500 ns for each:

```euphoria
text = "ab" & text                   -- slow for a long text
```

To add one element at the front of a list, `prepend` is quick.

If you know the length, make the list at once and fill it. That is about three times as fast as `append`:

```euphoria
sequence squares = repeat(0, 1000000)
for i = 1 to length(squares) do
    squares[i] = i * i
end for
```

### When a list is copied

`b = a` copies nothing, however long the list is. Only if you change one of them while the other is still in use is the list copied, once. So you can pass long lists to routines freely. But avoid changing a list in a loop while something else keeps the old one each time.

## Cheaper lines

### Calculate with whole lists

Instead of a loop, you can calculate with the whole list:

```euphoria
total = price * 1.08 + shipping
```

| For each element, with fractions | `neu` | `neuc` |
| --- | --- | --- |
| whole lists | 2 ns | 2 ns |
| a loop | 15 ns | 10 ns |

With whole numbers, this is three times as fast in `neu`, and about the same in `neuc`.

Neuphoria stores the fractions of such a result one after the other, which makes further calculations fast. You need not do anything for that, and it changes no result.

### Go through a list with in

```euphoria
for x in list do                     -- 1.8 ns
    total += x
end for

for i = 1 to length(list) do         -- 2.9 ns
    total += list[i]
end for
```

### Use += and the like

`g[a][i] += 1` finds the place only once. `g[a][i] = g[a][i] + 1` finds it twice: 4.5 ns against 6.7.

### Integers

Whole numbers are quicker than fractions: in `neu`, adding takes 1 ns against 4. Declare variables that hold whole numbers as `integer`.

## What makes no difference

Write these the way that reads best:

- a constant, or the number itself
- `x * 5` or `x * 5.0`
- `x * 2` or `x + x`
- comments, empty lines and long names
- small routines: Neuphoria puts them in the place of the call, where it can

## If that is not enough

- **Use a C library** for the part that takes the time. Each call has a small cost, so let it do much at once. See [Platforms and C libraries][platforms].
- **Let it seem faster.** Show the first results while the rest is still being worked on. See [Multitasking].

[maps]: ../language/values.md#maps
[Multitasking]: multitasking.md
[neuc]: translator.md
[platforms]: platforms.md
[profile]: debugging.md#profiling
[types]: ../language/types.md#types-of-your-own

<!-- Made from include/std/pretty.e by source/make_library.neu: change the comments there -->
# Printing values over several lines

```euphoria
include std/pretty.e
```

Its namespace is `pretty`.

Shows a value so that a person can see how it is built.

```euphoria
pretty_print(1, {{"Ann", 31}, {"Bo", 28}})
-- {
--   {
--     "Ann",
--     31
--   },
--   {
--     "Bo",
--     28
--   }
-- }
```

`?` shows values over several lines too, and needs no include. These routines are for when you
want another layout, or the text itself.

## Options

Both routines take a sequence of options. What is missing at its end keeps its usual value, so
`{}` is all as usual, and `{2, 4}` only changes the first two. To change a later one, start from
`PRETTY_DEFAULT`:

```euphoria
sequence options = PRETTY_DEFAULT
options[LINE_BREAKS] = 0
options[FP_FORMAT] = "%.2f"
puts(1, pretty_sprint({{1, 2.5}, {3, 1 / 3}}, options))
-- {{1,2.50},{3,0.33}}
```

### PRETTY_DEFAULT

```euphoria
constant PRETTY_DEFAULT
```

The usual options: `{1, 2, 1, 78, "%d", "%.10g", 32, 126, 1000000000, 1}`

The places of the options in the sequence

| Name | Meaning |
| --- | --- |
| `DISPLAY_ASCII` | When to show numbers as characters. 0: never, not even in texts. 1: texts between quotes, and the character after each other number that has one, as in `65'A'`. 2: also a sequence of numbers that all have a character as a text. 3: as 2, and other numbers with a character as `'A'` |
| `INDENT` | How many spaces each level goes to the right: 2 |
| `START_COLUMN` | The column where the value starts: 1 |
| `WRAP` | The column after which a line is broken: 78. A line can be a little longer |
| `INT_FORMAT` | How to write whole numbers, as for [`printf`]: `"%d"` |
| `FP_FORMAT` | How to write other numbers: `"%.10g"` |
| `MIN_ASCII` | The first number that is shown as a character: 32 |
| `MAX_ASCII` | The last number that is shown as a character: 126 |
| `MAX_LINES` | How many lines to write at most: 1_000_000_000. Then comes `...` |
| `LINE_BREAKS` | 1: a new line for each element with others in it. 0: all on one line. -1: a new line only where the last one is full |

## Routines

### pretty_print

```euphoria
procedure pretty_print(integer fn, object x, sequence options = PRETTY_DEFAULT)
```

Writes a value to the screen or a file, over several lines.

**Parameters:**

- `fn`: where to write: 1 for the screen, or an open file
- `x`: the value
- `options`: see [Options](#options)

A sequence with other sequences in it gets a line for each element. A sequence of numbers only
stays on one line, as long as it fits.

It does not go to a new line at the end.

**Example:**

```euphoria
pretty_print(1, {{1, 2, 3}, {4, 5, 6}})
-- {
--   {1,2,3},
--   {4,5,6}
-- }
```

If there is something on the line already, give the column where the value starts, so that the
braces stand below each other:

```euphoria
puts(1, "sizes = ")
pretty_print(1, {{1, 2}, {3, 4}}, {1, 4, 9})
-- sizes = {
--             {1,2},
--             {3,4}
--         }
```

**See also:** [`pretty_sprint`], [`print`], [`display`]

### pretty_sprint

```euphoria
function pretty_sprint(object x, sequence options = PRETTY_DEFAULT)
```

Gives the text that [`pretty_print`] would write.

**Parameters:**

- `x`: the value
- `options`: see [Options](#options)

**Returns:** The text. There is no new line at its end.

**Example:**

```euphoria
puts(1, pretty_sprint({1, 2.5, 1 / 3}))       -- {1,2.5,0.3333333333}
puts(1, pretty_sprint({65, 200}))             -- {65'A',200}
puts(1, pretty_sprint({65, 200}, {3}))        -- {'A',200}
puts(1, pretty_sprint({65, 200}, {0}))        -- {65,200}
```

**See also:** [`pretty_print`], [`sprint`]

[`display`]: console.md#display
[`pretty_print`]: #pretty_print
[`pretty_sprint`]: #pretty_sprint
[`print`]: io.md#print
[`printf`]: io.md#printf
[`sprint`]: text.md#sprint

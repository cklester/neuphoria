<!-- Made from include/std/pretty.e by source/make_library.neu: change the comments there -->
# Printing values over several lines

```euphoria
include std/pretty.e
```

Its namespace is `pretty`.

`PRETTY_DEFAULT`

`DISPLAY_ASCII`, `INDENT`, `START_COLUMN`, `WRAP`, `INT_FORMAT`, `FP_FORMAT`, `MIN_ASCII`, `MAX_ASCII`, `MAX_LINES`, `LINE_BREAKS`

## Routines

### pretty_print

```euphoria
procedure pretty_print(integer fn, object x, sequence options = PRETTY_DEFAULT)
```

Prints an object to a file or device using braces `{ , , , }`, indentation, and multiple lines
to show the structure.

**Parameters:**

- `fn`: an integer, the file or device number to write to
- `x`: the object to display or convert to printable form
- `options`: is an (up to) 10-element options sequence.

Pass `{}` in `options` to select the defaults, or set options as below:

1. display ASCII characters:
   - 0 -- never
   - 1 -- alongside any integers in printable ASCII range (default)
   - 2 --  display as "string" when all integers of a sequence
     are in ASCII range
   - 3 -- show strings, and quoted characters (only) for any integers
     in ASCII range as well as the characters: `\t` `\r` `\n`
2. amount to indent for each level of sequence nesting -- default: 2
3. column we are starting at -- default: 1
4. approximate column to wrap at -- default: 78
5. format to use for integers -- default: "%d"
6. format to use for floating-point numbers -- default: "%.10g"
7. minimum value for printable ASCII -- default 32
8. maximum value for printable ASCII -- default 127
9. maximum number of lines to output
10. line breaks between elements   -- default 1 (0 = no line breaks, -1 = line breaks to wrap only)

If the length is less than ten, unspecified options at
the end of the sequence will keep the default values.
For example: `{0, 5}` will choose `"never display ASCII"`,
plus 5-character indentation, with defaults for everything else.

The default options can be applied using the public constant `PRETTY_DEFAULT`, and the
elements may be accessed using the following public enum:

1. `DISPLAY_ASCII`
2. `INDENT`
3. `START_COLUMN`
4. `WRAP`
5. `INT_FORMAT`
6. `FP_FORMAT`
7. `MIN_ASCII`
8. `MAX_ASCII`
9. `MAX_LINES`
10. `LINE_BREAKS`

The display will start at the current cursor position. Normally you will want to call
`pretty_print` when the cursor is in column 1 (after printing a `\n` character).
If you want to start in a different column, you should call `position` and specify a value
for option `[3]`. This will ensure that the first and last braces in a sequence line up
vertically.

When specifying the format to use for integers and floating-point numbers, you can add
some decoration. For example: `"(%d)"` or `"$ %.2f"` .

**Example 1:**

```euphoria
pretty_print(1, "ABC", {})

{65'A',66'B',67'C'}
```

**Example 2:**

```euphoria
pretty_print(1, {{1,2,3}, {4,5,6}}, {})

{
  {1,2,3},
  {4,5,6}
}
```

**Example 3:**

```euphoria
pretty_print(1, {"Euphoria", "Programming", "Language"}, {2})

{
  "Euphoria",
  "Programming",
  "Language"
}
```

**Example 4:**

```euphoria
puts(1, "word_list = ") -- moves cursor to column 13
pretty_print(1,
    {{"Euphoria", 8, 5.3},
     {"Programming", 11, -2.9},
     {"Language", 8, 9.8}},
     {2, 4, 13, 78, "%03d", "%.3f"}) -- first 6 of 8 options

word_list = {
    {
        "Euphoria",
        008,
        5.300
    },
    {
        "Programming",
        011,
        -2.900
    },
    {
        "Language",
        008,
        9.800
    }
}
```

**See also:** [`print`], [`sprint`], [`printf`], [`sprintf`], [`pretty_sprint`]

### pretty_sprint

```euphoria
function pretty_sprint(object x, sequence options = PRETTY_DEFAULT)
```

Formats an object using braces { , , , }, indentation, and multiple lines to show the structure.

**Parameters:**

- `x`: the object to display
- `options`: is an (up to) 10-element options sequence: Pass {} to select the defaults, or
  set options

**Returns:** A sequence, of printable characters, representing `x` in an human-readable form.

This function formats objects the same as [`pretty_print`] but returns the sequence obtained instead of sending it to some file..

**See also:** [`pretty_print`], [`sprint`]

[`pretty_print`]: #pretty_print
[`pretty_sprint`]: #pretty_sprint
[`print`]: io.md#print
[`printf`]: io.md#printf
[`sprint`]: text.md#sprint
[`sprintf`]: text.md#sprintf

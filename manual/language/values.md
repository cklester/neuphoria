# Values

Everything that a program works with is one of two things:

- an **atom**: a single number, such as `7` or `3.5`
- a **sequence**: a list of values, such as `{7, 3.5, {1, 2}}`. They can be atoms, or sequences again, as deep as you like

Text, tables, trees and records are all sequences. So what you learn about sequences works for each of them.

The names come from this: an atom cannot be taken apart, and a sequence is made of atoms and other sequences. A value of any kind is called an
**object**.

## Numbers

```euphoria
42
-8.1
.5
1e6            -- 1000000
23_100_000     -- the underscores are only for the reader
```

Whole numbers can also be written in other bases:

| Start | Base | Example | Value |
| --- | --- | --- | --- |
| `0b` | 2, binary | `0b101` | 5 |
| `0t` | 8, octal | `0t101` | 65 |
| `0x` or `#` | 16, hexadecimal | `0xFF`, `#FF` | 255 |

`0d` is for base 10, which is what you get without it.

### How large, and how exact

- **Whole numbers** are exact up to 4,611,686,018,427,387,903 (about 4.6 million million million), and as far below zero.
- **Numbers with a fraction** have about 15 digits, and go up to about 1.8e308. Many fractions cannot be stored exactly, as in most languages. So
  `0.1 + 0.2 == 0.3` is false, though both are shown as `0.3`. Compare such numbers with a margin.
- A whole number that gets too large becomes one of the second kind by itself.

`7 / 2` is `3.5`. A result without a fraction is a whole number again: `6 / 2` is `3`.

A calculation that goes beyond the largest number gives `inf`, infinity. `inf - inf` gives `nan`, which means *not a number*.
Seeing one of them is mostly a sign of a mistake. Dividing by zero, or asking for the square root of a negative number, stops the
program with an error.

## Sequences

Write the values between braces, with commas:

```euphoria
{2, 3, 5, 7, 11}
{"Ann", 31, {1995, 4, 12}}
{x + 6, y * 2, sqrt(z)}
{}                            -- the empty sequence
```

`$` can stand at the end, and is not a value. It lets every line of a long list end with a comma, so that lines are easy to
add and move:

```euphoria
sequence colours = {
    "red",
    "green",
    "blue",
    $
}
```

An atom is not the same as a sequence with one atom: `5` and `{5}` are different.

[Expressions] tells how to take parts of a sequence, join sequences and calculate with them.

## Text

Text is a sequence of characters, and a character is a number: its place in Unicode.

```euphoria
"ABC"      -- equals {65, 66, 67}
'A'        -- 65
"é中"      -- equals {233, 20013}
""         -- equals {}
```

Double quotes make a sequence, and single quotes one character, which is an atom. So `'A'` and `"A"` are different, as `65` and `{65}` are.

Text knows that it is text. That is why `? "ABC"` shows `"ABC"` and `? {65, 66, 67}` shows the numbers, although the two are equal. The type
[string] tells them apart. Begin with `""`, not with `{}`, when you build up a text piece by piece.

There is more on other alphabets and on files in [Text in any language].

### Special characters

In quotes, a backslash starts a special character:

| Code | Character |
| --- | --- |
| `\n` | new line |
| `\t` | tab |
| `\r` | carriage return |
| `\\` | backslash |
| `\"` and `\'` | quotes |
| `\0` | the character 0 |
| `\e` | escape, which starts the codes for colours in a terminal |
| `\x41` | the character with this hexadecimal number, in 2 digits |
| `\u00E9` | the same, in 4 digits |
| `\U0001F600` | the same, in 8 digits |
| `\b1000001` | the same in binary, as far as the digits go |

```euphoria
puts(1, "Bill said:\n\t\"This is a backslash: \\\"\n")
```

This prints:

```
Bill said:
	"This is a backslash: \"
```

### Text as it stands

Between backquotes, or between three double quotes, a backslash is a character like any other, and the text can have
several lines:

```euphoria
string folder = `C:\new\tools`

puts(1, """
Dear Ann,
    thank you.
""")
```

The line end after the opening quotes does not count, and neither does the last one. So this prints two lines, and no new line after them.

To line the text up with your program, start the first line with underscores. That many blanks are taken from the start of each line:

```euphoria
    puts(1, `
____Dear Ann,
        thank you.
    `)
```

Here the last line end does count, because there are blanks before the closing quote.

### Values inside a text

A text that starts with `$"` can have values in it, each between braces:

```euphoria
string name = "Ann"
integer age = 31
puts(1, $"{name} is {age}, and next year {age + 1}.\n")
-- Ann is 31, and next year 32.
```

Any expression can be between the braces, also one with quotes, such as `{ages["Ann"]}`.

A code of [printf] can follow the value, for the number of decimals or the room it takes:

```euphoria
atom price = 2.5
puts(1, $"{name %-10s} {price %8.2f}\n")
-- Ann            2.50
```

- So in such a value, `%` always starts a code. For what is left after a division, write `{remainder(a, b)}`.
- To have a brace in the text, write it twice: `$"{{}}"` is `"{}"`.
- A list needs a blank before its own brace: `$"{ {1, 2} }"` is `"{1,2}"`.
- `repeat('-', 5)` is a list of numbers, and appears as one. With `%s` it is shown as text: `$"{repeat('-', 5) %s}"` is `"-----"`.
- `$"""` starts a text with values that can have several lines.

`$"..."` is a short way to write [sprintf].

### Bytes

Between `x"` and `"`, each pair of hexadecimal digits is a number. Between `b"` and `"`, each group of binary digits is one. Blanks separate the numbers,
and both can have several lines:

```euphoria
x"FF 00 7F"        -- {255, 0, 127}
x"FF007F"          -- the same
b"1 10 11_0100"    -- {1, 2, 52}
```

For larger numbers there are `u"`, with up to four digits for each, and `U"`, with up to eight. Underscores are only for the reader:

```euphoria
u"6566 67AE 1"     -- {#6566, #67AE, 1}
U"6566_67AE 1"     -- {#656667AE, 1}
```

## Maps

A **map** has values under keys:

```euphoria
map ages = {"Ann" => 31, "Bo" => 27}
? ages["Ann"]          -- 31
map empty = {=>}
```

See [map].

## Names

The names of variables, routines and types have letters, digits and underscores, and do not start with a digit. Letters are those from A to Z: an `é` can be in text
and in comments, but not in a name.

Capitals count: `name`, `Name` and `NAME` are three names.

[Keywords], such as `if` and `end`, cannot be names.

## Comments

```euphoria
-- This is a comment, as far as the end of the line.

/* This one goes on
   over several lines. */
```

One `/* */` can be inside another, so you can switch off a piece of program that has such a comment.

The first line of a program can start with `#!`, for macOS and Linux: see [A command of your own].

[A command of your own]: ../using/creating-programs.md#a-command-of-your-own
[Expressions]: expressions.md
[Keywords]: keywords.md
[map]: ../library/map.md#map
[printf]: ../library/io.md#printf
[sprintf]: ../library/text.md#sprintf
[string]: types.md#string
[Text in any language]: text.md

<!-- Made from include/std/unicode.e by source/make_library.neu: change the comments there -->
# Unicode

```euphoria
include std/unicode.e
```

Its namespace is `unicode`.

Text in any language: UTF-8 and UTF-16, upper and lower case, normal forms,
and the characters a reader sees. The tables are those of Unicode 18.0.

```euphoria
include std/unicode.e

puts(1, upper_case("Straße"))              -- STRASSE
-- a letter and its accent are one character
? length(characters("e\u0301"))            -- 1
sequence bytes = utf8_encode("é€")         -- {#C3, #A9, #E2, #82, #AC}
puts(1, utf8_decode(bytes))                -- é€
```

- [Bytes and code points](#bytes-and-code-points)
- [Bad input](#bad-input)
- [Constants](#constants): [`REPLACEMENT_CHARACTER`](#replacement_character)
- [UTF-8](#utf-8): [`utf8_decode`](#utf8_decode), [`utf8_encode`](#utf8_encode), [`utf8_valid`](#utf8_valid), [`utf8_error`](#utf8_error), [`is_code_point`](#is_code_point)
- [UTF-16](#utf-16): [`utf16_decode`](#utf16_decode), [`utf16_encode`](#utf16_encode)
- [Upper and lower case](#upper-and-lower-case): [`upper_case`](#upper_case), [`lower_case`](#lower_case), [`fold_case`](#fold_case)
- [Normal forms](#normal-forms): [`normalize`](#normalize)
- [Characters](#characters): [`characters`](#characters-1)
- [Version](#version): [`unicode_version`](#unicode_version)

## Bytes and code points

Unicode gives every character a number, its **code point**, from 0 to
#10FFFF. A text in Neuphoria is a sequence of them. A file, a web page or a
network message holds text as bytes, and **UTF-8** is the usual way to write
code points as bytes: one byte for ASCII, and two to four for anything else.

Files in text mode, the console, JSON, SQLite and the web libraries convert
by themselves: see [Text in Any Language](../language/text.md). You need [`utf8_encode`] and
[`utf8_decode`] where a program handles bytes itself:

- text for a socket, a file in binary mode or `std/base64.e`, and text
  that comes from there
- the size of a text in bytes: `length(utf8_encode(text))`

## Bad input

There are two kinds, with one rule for each:

- **Bad data**, such as a file that is not UTF-8 or was cut short, never
  stops a program. Each bad part becomes one [`REPLACEMENT_CHARACTER`]
  (U+FFFD), which is shown as a question mark in a diamond. [`utf8_decode`]
  can also keep the bytes. To refuse such data, ask [`utf8_valid`] or
  [`utf8_error`] first.
- **Something that is not text**, such as 300 where a byte is expected, or
  -1, 1.5 or a sequence where a code point is, is a mistake in the program,
  and stops it with a message. Decoding text twice is found this way too, if
  it has a code point above 255 in it.

## Constants

### REPLACEMENT_CHARACTER

```euphoria
constant REPLACEMENT_CHARACTER
```

What bad data is replaced by, U+FFFD

What [`utf8_decode`] does with bytes that are not valid:

| Name | Meaning |
| --- | --- |
| `REPLACE_BAD` | one [`REPLACEMENT_CHARACTER`] for each bad part |
| `KEEP_BAD` | each byte becomes the code point with its number |

Normal forms, for [`normalize`]:

| Name | Meaning |
| --- | --- |
| `NFD` | decomposed: `é` is `e` and an accent |
| `NFC` | composed: `é` is one code point |
| `NFKD` | decomposed, and look-alikes replaced |
| `NFKC` | composed, and look-alikes replaced |

## UTF-8

### utf8_decode

```euphoria
function utf8_decode(sequence bytes, integer bad = REPLACE_BAD)
```

Turns UTF-8 into code points.

**Parameters:**

- `bytes`: a sequence of bytes
- `bad`: what becomes of bytes that are not valid UTF-8. One of:
  - `REPLACE_BAD`, the default: one [`REPLACEMENT_CHARACTER`] for each
    byte that cannot be there, and one for a character that stops too
    soon. This is what web browsers do, and what the Unicode Standard
    recommends.
  - `KEEP_BAD`: each byte becomes the code point with its number. Text in
    Latin-1, an old encoding of Western Europe, comes out right in most
    cases, but there is no telling afterwards that it was not UTF-8.

**Returns:** A sequence of code points.

**Errors:** Stops the program if an element of `bytes` is not a whole number from 0
to 255, or `bad` is neither of the two.

- Forms that are longer than necessary, surrogates (#D800 to #DFFF) and
  numbers above #10FFFF are not valid UTF-8.
- A byte order mark at the start is kept, as #FEFF.

**Example 1:**

```euphoria
? utf8_decode({'h', #C3, #A9, #E2, #82, #AC})      -- "hé€"
? utf8_decode({'h', #E9, '!'})                     -- {'h', REPLACEMENT_CHARACTER, '!'}
? utf8_decode({'h', #E9, '!'}, KEEP_BAD)           -- "hé!"
```

**Example 2:**

```euphoria
include std/io.e
sequence text = utf8_decode(read_file("letter.txt", BINARY_MODE))
printf(1, "%d code points\n", length(text))
```

**See also:** [`utf8_encode`], [`utf8_valid`], [`characters`]

### utf8_encode

```euphoria
function utf8_encode(sequence text)
```

Turns code points into UTF-8.

**Parameters:**

- `text`: a sequence of code points

**Returns:** A sequence of bytes.

**Errors:** Stops the program if an element of `text` is not a whole number from 0
to #10FFFF.

A surrogate (#D800 to #DFFF) is half of a character in UTF-16 and has no
UTF-8. It becomes [`REPLACEMENT_CHARACTER`], so the result is always
valid.

**Example:**

```euphoria
? utf8_encode("€5")      -- {#E2, #82, #AC, '5'}
```

**See also:** [`utf8_decode`]

### utf8_valid

```euphoria
function utf8_valid(sequence bytes)
```

Tells whether a sequence is valid UTF-8.

**Parameters:**

- `bytes`: a sequence of anything

**Returns:** An integer, 1 if `bytes` has only bytes in it and they are valid
UTF-8, else 0.

**Example:**

```euphoria
include std/io.e
sequence bytes = read_file("letter.txt", BINARY_MODE)
if not utf8_valid(bytes) then
    puts(2, "This file is not UTF-8.\n")
end if
```

**See also:** [`utf8_error`], [`utf8_decode`]

### utf8_error

```euphoria
function utf8_error(sequence bytes)
```

Finds the first place where a sequence is not valid UTF-8.

**Parameters:**

- `bytes`: a sequence of anything

**Returns:** An integer, the index where the first bad character starts, or 0 if
there is none.

**Example:**

```euphoria
-- the last character stops too soon
? utf8_error({'a', #C3, #A9, #C3})      -- 4
```

**See also:** [`utf8_valid`]

### is_code_point

```euphoria
function is_code_point(object x)
```

Tells whether something is a code point that text can have.

**Parameters:**

- `x`: any object

**Returns:** An integer, 1 if `x` is a whole number from 0 to #10FFFF and not a
surrogate (#D800 to #DFFF), else 0.

The number may still be one that Unicode has given to no character yet.

**Example:**

```euphoria
? is_code_point('é')        -- 1
? is_code_point(#110000)    -- 0
```

## UTF-16

Windows, Java and JavaScript hold text as **UTF-16**: one number of 16 bits
for most code points, and two, a surrogate pair, for those above #FFFF, such
as emoji.

### utf16_decode

```euphoria
function utf16_decode(sequence units)
```

Turns UTF-16 into code points.

**Parameters:**

- `units`: a sequence of 16-bit numbers, such as [`peek_wstring`] gives

**Returns:** A sequence of code points.

**Errors:** Stops the program if an element of `units` is not a whole number from 0
to #FFFF.

A surrogate without its other half becomes [`REPLACEMENT_CHARACTER`].

**Example:**

```euphoria
? utf16_decode({'a', #D83D, #DE00})      -- {'a', #1F600}
```

**See also:** [`utf16_encode`]

### utf16_encode

```euphoria
function utf16_encode(sequence text)
```

Turns code points into UTF-16.

**Parameters:**

- `text`: a sequence of code points

**Returns:** A sequence of 16-bit numbers.

**Errors:** Stops the program if an element of `text` is not a whole number from 0
to #10FFFF.

A surrogate in `text` becomes [`REPLACEMENT_CHARACTER`].

**Example:**

```euphoria
include std/dll.e
include std/machine.e
-- the W version of a Windows routine takes any text
atom user32 = open_dll("user32.dll")
integer MessageBoxW = define_c_func(user32, "MessageBoxW",
    {C_POINTER, C_POINTER, C_POINTER, C_UINT}, C_INT)
atom message = allocate_wstring("Zażółć 😀", 1)
c_func(MessageBoxW, {0, message, 0, 0})
```

**See also:** [`utf16_decode`], [`allocate_wstring`]

## Upper and lower case

These know every alphabet that has two cases. So do [`upper`] and [`lower`] in
`std/text.e`, but those keep the length, and take a single character too.

The result can be longer than the text, for the upper case of `ß` is
`SS`. What is right for one language only is left out: the `i` without a
dot in Turkish, and the dots that Lithuanian keeps.

### upper_case

```euphoria
function upper_case(sequence text)
```

Changes text to upper case.

**Parameters:**

- `text`: a sequence of code points

**Returns:** A sequence of code points.

**Errors:** Stops the program if an element of `text` is not a whole number from 0
to #10FFFF.

**Example:**

```euphoria
? upper_case("Straße, Łódź, Ωμέγα")      -- "STRASSE, ŁÓDŹ, ΩΜΈΓΑ"
```

**See also:** [`lower_case`], [`fold_case`]

### lower_case

```euphoria
function lower_case(sequence text)
```

Changes text to lower case.

**Parameters:**

- `text`: a sequence of code points

**Returns:** A sequence of code points.

**Errors:** Stops the program if an element of `text` is not a whole number from 0
to #10FFFF.

The Greek `Σ` becomes `ς` at the end of a word and `σ` elsewhere.

**Example:**

```euphoria
? lower_case("ŁÓDŹ, ΟΔΟΣ")      -- "łódź, οδος"
```

**See also:** [`upper_case`], [`fold_case`]

### fold_case

```euphoria
function fold_case(sequence text)
```

Changes text so that two texts which differ only in case become equal.

**Parameters:**

- `text`: a sequence of code points

**Returns:** A sequence of code points, to compare or to sort by, not to show.

**Errors:** Stops the program if an element of `text` is not a whole number from 0
to #10FFFF.

This does more than [`lower_case`]: `ß` becomes `ss`, and both small
forms of the Greek `Σ` become `σ`.

**Example:**

```euphoria
-- the same text to a reader, whatever its case and normal form
function same_text(sequence a, sequence b)
    return equal(normalize(fold_case(normalize(a, NFD)), NFC),
                 normalize(fold_case(normalize(b, NFD)), NFC))
end function

? same_text("STRASSE", "Straße")      -- 1
```

**See also:** [`lower_case`], [`normalize`]

## Normal forms

Some characters can be written in more than one way: `é` is #E9, or
`'e'` and then #301, an accent. They look the same but are not `equal`.
To compare or look up text from different places, first bring it all into the
same **normal form**.

### normalize

```euphoria
function normalize(sequence text, integer form = NFC)
```

Brings text into a normal form.

**Parameters:**

- `text`: a sequence of code points
- `form`: one of:
  - `NFC`, the default: composed, `é` is #E9. The web uses this one.
  - `NFD`: decomposed, `é` is `{'e', #301}`
  - `NFKC` and `NFKD`: the same, and look-alikes are replaced as well:
    `ﬁ` by `fi`, `²` by `2`, and the wide `Ａ` by `A`. This is
    good for searching, but it loses something, so keep the original.

**Returns:** A sequence of code points.

**Errors:** Stops the program if an element of `text` is not a whole number from 0
to #10FFFF, or `form` is not one of the four.

Text is in a normal form if this leaves it as it is.

**Example:**

```euphoria
? normalize({'e', #301})       -- {233}
? normalize({#E9}, NFD)        -- {101,769}
? normalize("ﬁ", NFKC)       -- "fi"
```

**See also:** [`fold_case`], [`characters`]

## Characters

### characters

```euphoria
function characters(sequence text)
```

Splits text into the characters that a reader sees.

**Parameters:**

- `text`: a sequence of code points

**Returns:** A sequence of sequences. Each has the code points of one character, and
all of them joined are `text`.

**Errors:** Stops the program if an element of `text` is not a whole number from 0
to #10FFFF.

- A character can have many code points: a letter and its accents, a flag,
  or an emoji of a family. Use this to count characters, to cut text short
  or to move a cursor, so that none of them is split.
- A carriage return and the line feed after it count as one.
- These are the *extended grapheme clusters* of
  [Unicode Standard Annex 29](https://www.unicode.org/reports/tr29/).

**Example 1:**

```euphoria
sequence text = "🇳🇱 ok"            -- a flag is two code points
? length(text)                      -- 5
? length(characters(text))          -- 4
```

**Example 2:**

```euphoria
-- the first ten characters
include std/sequence.e
sequence text = "Some longer text"
sequence c = characters(text)
if length(c) > 10 then
    text = join(c[1..10], "")
end if
```

**See also:** [`normalize`]

## Version

### unicode_version

```euphoria
function unicode_version()
```

Gives the version of Unicode that these routines know.

**Returns:** A sequence, such as `"18.0.0"`.

[`REPLACEMENT_CHARACTER`]: #replacement_character
[`allocate_wstring`]: machine.md#allocate_wstring
[`characters`]: #characters-1
[`fold_case`]: #fold_case
[`lower_case`]: #lower_case
[`lower`]: text.md#lower
[`normalize`]: #normalize
[`peek_wstring`]: machine.md#peek_wstring
[`upper_case`]: #upper_case
[`upper`]: text.md#upper
[`utf16_decode`]: #utf16_decode
[`utf16_encode`]: #utf16_encode
[`utf8_decode`]: #utf8_decode
[`utf8_encode`]: #utf8_encode
[`utf8_error`]: #utf8_error
[`utf8_valid`]: #utf8_valid

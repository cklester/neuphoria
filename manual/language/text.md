# Text in Any Language

A text is a sequence of characters, and a character is a number: its Unicode **code point**,
from 0 to 1_114_111 (#10FFFF). The first 128 are those of ASCII. Every language, symbol and
emoji has its numbers, so a program works on all text in the same way:

```euphoria
sequence s = "Łódź 中文 😀"
? length(s)          -- 9
? s[1]               -- 321, which is 'Ł'
puts(1, upper(s))    -- ŁÓDŹ 中文 😀
puts(1, s[6..7])     -- 中文
```

Files, web pages and other programs hold text as bytes, usually in **UTF-8**, which has one
byte for a character of ASCII and two to four for any other. Neuphoria converts at the places
where text goes in and out, so a program does not have to.

## Where Text Goes In and Out

| Place | What happens |
| --- | --- |
| The source of a program | UTF-8. Text and comments can have any character. Names have the letters A to Z, digits and `_`. |
| Files that are open in text mode: `"r"`, `"w"`, `"a"`, `"u"` | Read and written as UTF-8. A byte order mark at the start is skipped. |
| Files that are open in binary mode: `"rb"`, `"wb"`, `"ab"`, `"ub"` | Bytes: each element is one, from 0 to 255. |
| [read_file], [write_file], [read_lines], [write_lines] | UTF-8. For bytes, give `BINARY_MODE`. |
| The console | Characters |
| [get_key], [wait_key] | Characters. Special keys, such as the arrows, have names, such as `KC_LEFT`, and numbers that no character has. |
| Names of files, arguments, environment variables | Characters |
| [allocate_string], [peek_string], `C_STRING` | UTF-8 for C |
| [poke], [peek] | Bytes |
| [allocate_wstring], [peek_wstring] | UTF-16 for C |
| Sockets | Bytes |
| The web server and the web client | Text, JSON and forms are characters. Other data is bytes. |
| `std/pipeio.e` | [read] and [write] have characters, [read_bytes] and [write_bytes] have bytes. |
| SQLite | Text has characters, a blob has bytes. |
| `std/base64.e` | Bytes |
| Regular expressions | Characters, and so are the positions they give |

## Text and Bytes

A sequence does not say whether it has characters or bytes. To turn one into the other use
[utf8_encode] and [utf8_decode] of `std/unicode.e`:

```euphoria
include std/unicode.e
sequence bytes = utf8_encode("é中")      -- {#C3, #A9, #E4, #B8, #AD}
sequence s = utf8_decode(bytes)          -- "é中"
? length(utf8_encode("é中"))             -- 5: the size in a file
```

Bytes that are written to a text file, or characters that are written to a binary file, are
a mistake. Neuphoria finds the second one: a value above 255 stops the program.

## Text That Is Not UTF-8

A byte that is not part of valid UTF-8 becomes the character with that number, and reading
never fails. So a file in the old Windows encoding for Western Europe is mostly read as it was
meant. When it is written again it is in UTF-8. To keep such a file as it is, open it in binary
mode. To find out whether data is valid, use [utf8_valid] or [utf8_error].

On *Linux* the name of a file can have any bytes. If they are not UTF-8, the name that
[dir] gives cannot be used to open the file.

## Letters

- [upper] and [lower] know every alphabet, and never change the length. The few letters
  that become two, such as `ß`, stay as they are. [upper_case] and [lower_case] of
  `std/unicode.e` have the full rules.
- [t_alpha], [t_upper] and the like know every alphabet too. [t_digit] and
  [t_identifier] are for programs, and accept only 0 to 9 and A to Z.
- Text is compared and sorted by the numbers of its characters.
- An accent can be a character of its own: `é` is either one character or `e` and an accent.
  They look the same and are not equal. [normalize] makes them so. An emoji can also have
  several characters: [characters] gives those that a reader sees as one.

## Windows

Neuphoria needs Windows 10 version 1903 (May 2019) or later. An older Windows does not
have what is needed for names of files, arguments and environment variables in every language.

A program from `neuc` has a manifest that turns this on. If you add a manifest of your
own with `-rc-file`, put this in it:

```
<application xmlns="urn:schemas-microsoft-com:asm.v3">
  <windowsSettings>
    <activeCodePage xmlns="http://schemas.microsoft.com/SMI/2019/WindowsSettings">UTF-8</activeCodePage>
  </windowsSettings>
</application>
```

# Coming from Euphoria 4: Text

In Euphoria 4 a text was a sequence of bytes. In Neuphoria it is a sequence of characters. A
program that has only English text in text files, and bytes in binary files, runs as before.
This is what to look for in other programs.

## Data Written with write_file, or Read with read_file

```euphoria
write_file("picture.png", bytes)                 -- damages the picture, and gives no error
write_file("picture.png", bytes, BINARY_MODE)    -- right
bytes = read_file("picture.png", BINARY_MODE)
```

Without a mode, [read_file] and [write_file] are for text: they convert it from and to
UTF-8, and leave the ends of the lines as they are. **Look for every call without a mode**, for
nothing tells you if one of them is wrong: each byte above 127 becomes two in the file.

## Data Written with "w"

```euphoria
fn = open("picture.png", "w")    -- change this to "wb"
puts(fn, bytes)
```

A byte above 127 would become two. Open the file with `"wb"`, or use
`write_file(name, bytes, BINARY_MODE)`. Euphoria 4 on *Linux* made no difference between the
two modes, so programs from there have this mistake most often.

## Data Read with "r"

Bytes above 127 that look like UTF-8 would be joined to one character. Open the file with
`"rb"`, or use `read_file(name, BINARY_MODE)`.

## UTF-8 Written by Hand

```euphoria
puts(1, "\xC3\xA9")    -- two characters now. Change this to "é" or "\u00E9".
```

## Programs That Convert Text Themselves

Text from a file, the web, JSON or SQLite is converted already. Remove calls that decode
it, and those that encode it before it is written.

## Text for a Socket

A socket carries bytes. Send `utf8_encode(text)`, and use `utf8_decode` on what has
come, once a whole line or message is there: a character can arrive in two pieces.

## The Length of a Text as Its Size

`length(text)` is the number of characters. For the size in a file, in memory or in a
`Content-Length` header, use `length(utf8_encode(text))`.

## Numbers of Keys

[get_key] and [wait_key] give the same numbers on every system. Use the names in
std/console.e, such as `KC_LEFT`, `KC_F1` and `KC_LEFT + KM_CONTROL`, in place of numbers.

- On *Linux* and *macOS*, Enter is 13 and Backspace 8. They were 10 and 127. **Nothing tells you
  if a program still compares with the old numbers.** [gets] still ends a line with 10.
- An arrow or another special key is one number there too. A program that puts together
  what came after an Esc must stop doing that.
- On *Windows*, the Enter, / and digit keys of the numeric keypad give the same as the others, and
  Shift, Ctrl, Alt or Caps Lock alone give nothing.
- `key_codes` and `set_keycodes`, which changed the numbers, are gone. The names with `KC_`
  were positions in the list of `key_codes`. Now they are the numbers of the keys, and
  `KC_PRIOR`, `KC_NEXT`, `KC_BACK` and `KC_RETURN` are called `KC_PAGE_UP`, `KC_PAGE_DOWN`,
  `KC_BACKSPACE` and `KC_ENTER`.

## Text Split with a Regular Expression

`split` and `split_limit` in std/regex.e give every piece. Before, they dropped a last piece
that was empty or had one character, without an error:

```euphoria
regex:split(comma, "a,b,")    -- {"a", "b", ""}   It was {"a", "b"}.
regex:split(comma, "a,b,c")   -- {"a", "b", "c"}  It was {"a", "b"}.
regex:split(comma, "")        -- {""}             It was {}.
```

## EDS Databases

Records keep their elements as they are. An old database has bytes where accented text was:
use `utf8_decode` on it once, and store the result. Keys of text that is not English
must be converted too, for otherwise they are not found.

# Coming from Euphoria 4: Strings

Text is now a [the string type], a sequence that is known to hold only characters. It equals the
list of the same numbers, so most programs run as before. **Nothing tells you about these
differences**, because none of them is an error.

## Text Is Shown in Quotes

```euphoria
? "Hi"          -- "Hi"        It was {72,105}
? {72, 105}     -- {72,105}
s = sprint("Hi")   -- s has the quotes in it: 4 characters
```

[value] and [get] read both forms.

## string(x) Is True Only for Real Text

`string()` in std/types.e was true for every list of characters. The built-in one is false for
`{72, 105}`. Use `all_characters(x)` for the old test. A type named `string` that a program
defines itself is used in place of the built-in one.

## Text That Starts as a List

```euphoria
sequence line = {}
line &= 'a'                       -- {97}, shown as a number
sequence line = ""                -- start with this
string spaces = repeat(' ', 10)   -- or use a string variable
```

The same goes for text read from an EDS database, and for bytes from memory.

## Lists of Numbers in JSON

[json_from_data] and [json_reply] write a [string] as a JSON string and every other sequence
as an array. Before, a list of small whole numbers was taken for a text:

```euphoria
json_text(json_from_data({72, 105}))   -- [72,105]   It was "Hi"
json_text(json_from_data("Hi"))        -- "Hi"
json_text(json_from_data({}))          -- []         It was ""
```

`json_array(list)` is no longer needed for a list of numbers, but still works. Text that starts as a
list, as in the section before this one, is now written as numbers. So are bytes, such as the `"body"`
of a request or the `"data"` of an uploaded file: use [utf8_decode] first.

[allocate_string]: ../../include/std/machine.e
[allocate_wstring]: ../../include/std/machine.e
[characters]: ../../include/std/unicode.e
[dir]: ../../include/std/filesys.e
[get]: ../../include/std/get.e
[get_key]: ../../include/std/console.e
[gets]: ../../include/std/io.e
[json_from_data]: ../../include/std/json.e
[json_reply]: ../../include/std/net/server.e
[lower]: ../../include/std/text.e
[lower_case]: ../../include/std/unicode.e
[normalize]: ../../include/std/unicode.e
[peek]: ../../include/std/machine.e
[peek_string]: ../../include/std/machine.e
[peek_wstring]: ../../include/std/machine.e
[poke]: ../../include/std/machine.e
[read]: ../../include/std/pipeio.e
[read_bytes]: ../../include/std/pipeio.e
[read_file]: ../../include/std/io.e
[read_lines]: ../../include/std/io.e
[string]: declarations.md#string
[t_alpha]: ../../include/std/types.e
[t_digit]: ../../include/std/types.e
[t_identifier]: ../../include/std/types.e
[t_upper]: ../../include/std/types.e
[the string type]: declarations.md#string
[upper]: ../../include/std/text.e
[upper_case]: ../../include/std/unicode.e
[utf8_decode]: ../../include/std/unicode.e
[utf8_encode]: ../../include/std/unicode.e
[utf8_error]: ../../include/std/unicode.e
[utf8_valid]: ../../include/std/unicode.e
[value]: ../../include/std/get.e
[wait_key]: ../../include/std/console.e
[write]: ../../include/std/pipeio.e
[write_bytes]: ../../include/std/pipeio.e
[write_file]: ../../include/std/io.e
[write_lines]: ../../include/std/io.e

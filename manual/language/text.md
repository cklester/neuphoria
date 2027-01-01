# Text in any language

A text is a sequence of characters, and a character is a number: its Unicode **code point**,
from 0 to 1_114_111 (#10FFFF). The first 128 are those of ASCII. Every language, symbol and
emoji has its numbers, so a program works on all text in the same way:

```euphoria
include std/text.e
string s = "Łódź 中文 😀"
? length(s)          -- 9
? s[1]               -- 321, which is 'Ł'
puts(1, upper(s))    -- ŁÓDŹ 中文 😀
puts(1, s[6..7])     -- 中文
```

Files, web pages and other programs hold text as bytes, usually in **UTF-8**, which has one
byte for a character of ASCII and two to four for any other. Neuphoria converts at the places
where text goes in and out, so a program does not have to.

## Where text goes in and out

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

## Text and bytes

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

## Text that is not UTF-8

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

Programs that were written for Euphoria 4 may need changes: see [Coming from Euphoria 4].

[allocate_string]: ../library/machine.md#allocate_string
[allocate_wstring]: ../library/machine.md#allocate_wstring
[characters]: ../library/unicode.md#characters-1
[dir]: ../library/filesys.md#dir
[get_key]: ../library/console.md#get_key
[lower]: ../library/text.md#lower
[lower_case]: ../library/unicode.md#lower_case
[normalize]: ../library/unicode.md#normalize
[peek]: ../library/machine.md#peek
[peek_string]: ../library/machine.md#peek_string
[peek_wstring]: ../library/machine.md#peek_wstring
[poke]: ../library/machine.md#poke
[read]: ../library/pipeio.md#read
[read_bytes]: ../library/pipeio.md#read_bytes
[read_file]: ../library/io.md#read_file
[read_lines]: ../library/io.md#read_lines
[t_alpha]: ../library/types.md#t_alpha
[t_digit]: ../library/types.md#t_digit
[t_identifier]: ../library/types.md#t_identifier
[t_upper]: ../library/types.md#t_upper
[upper]: ../library/text.md#upper
[upper_case]: ../library/unicode.md#upper_case
[utf8_decode]: ../library/unicode.md#utf8_decode
[utf8_encode]: ../library/unicode.md#utf8_encode
[utf8_error]: ../library/unicode.md#utf8_error
[utf8_valid]: ../library/unicode.md#utf8_valid
[wait_key]: ../library/console.md#wait_key
[write]: ../library/pipeio.md#write
[write_bytes]: ../library/pipeio.md#write_bytes
[write_file]: ../library/io.md#write_file
[write_lines]: ../library/io.md#write_lines
[Coming from Euphoria 4]: ../guides/from-euphoria.md

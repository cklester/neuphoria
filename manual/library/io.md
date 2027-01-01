<!-- Made from include/std/io.e by source/make_library.neu: change the comments there -->
# Reading and writing

```euphoria
include std/io.e
```

Its namespace is `io`.

- [Constants](#constants): [`STDIN`](#stdin), [`STDOUT`](#stdout), [`STDERR`](#stderr), [`SCREEN`](#screen), [`EOF`](#eof)
- [Bit by bit](#bit-by-bit): [`print`](#print), [`printf`](#printf), [`puts`](#puts), [`getc`](#getc), [`gets`](#gets), [`get_bytes`](#get_bytes), [`get_integer32`](#get_integer32), [`get_integer16`](#get_integer16), [`put_integer32`](#put_integer32), [`put_integer16`](#put_integer16), [`get_dstring`](#get_dstring)
- [Files that are open](#files-that-are-open): [`file_number`](#file_number), [`file_position`](#file_position), [`lock_type`](#lock_type), [`byte_range`](#byte_range), [`open`](#open), [`close`](#close), [`seek`](#seek), [`where`](#where), [`flush`](#flush), [`lock_file`](#lock_file), [`unlock_file`](#unlock_file)
- [Whole files](#whole-files): [`read_lines`](#read_lines), [`process_lines`](#process_lines), [`write_lines`](#write_lines), [`append_lines`](#append_lines), [`read_file`](#read_file), [`write_file`](#write_file), [`writef`](#writef), [`writefln`](#writefln)

## Constants

### STDIN

```euphoria
constant STDIN
```

What comes in: the keyboard, or what is sent to the program with `<` or `|`.

### STDOUT

```euphoria
constant STDOUT
```

What goes out: the screen, or where the output is sent with `>` or `|`.

### STDERR

```euphoria
constant STDERR
```

For messages about errors. It is the screen, also if the output is sent elsewhere.

### SCREEN

```euphoria
constant SCREEN
```

The same as [`STDOUT`].

### EOF

```euphoria
constant EOF
```

What [`getc`] and [`gets`] return when there is nothing left to read: -1.

## Bit by bit

### The question mark

```euphoria
? value
```

Writes a value of any kind to the screen, as it is written in a program, and a line end. It is
the quickest way to look at something. It has no parentheses.

A sequence with sequences in it goes over several lines. [`print`] writes it on one.

**Example:**

```euphoria
? {1, 2} + {3, 4}      -- {4, 6}
? "a\tb"               -- "a\tb"
```

**See also:** [`print`], [`pretty_print`]

### print

```euphoria
procedure print(integer fn, object x)
```

Writes a value of any kind, as it is written in a program. To write a text as it is, use
[`puts`].

**Parameters:**

- `fn`: the number of the file. 1 is the screen
- `x`: the value

Numbers have ten digits at most. There is no line end after it.

**Example:**

```euphoria
print(1, {65, "ABC", 2 / 3})      -- writes {65,"ABC",0.6666666667}
puts(1, "\n")
puts(1, "ABC\n")                  -- writes ABC
```

**See also:** [`?`], [`puts`], [`printf`], [`sprint`]

### printf

```euphoria
procedure printf(integer fn, sequence format, object values)
```

Writes a text with values in it.

**Parameters:**

- `fn`: the number of the file. 1 is the screen
- `format`: the text, with a code where each value goes
- `values`: a sequence of the values. If there is only one and it is an atom, the braces can be
  left out

| Code | How the value is written |
| --- | --- |
| `%d` | A whole number. What is after the decimal point is left out |
| `%s` | A text, or one character |
| `%v` | A value of any kind: a text as it is, and the rest as [`print`] does |
| `%f` | A number with six digits after the decimal point |
| `%e` | A number with a power of ten |
| `%g` | A number, in the shortest way |
| `%x`, `%o` | A whole number in hexadecimal or octal |
| `%%` | A `%` |

Between the `%` and the letter you can say how wide it is. This does not go with `%v`.

| Code | What it does |
| --- | --- |
| `%5d` | At least five characters, with spaces before it |
| `%-5d` | The same, with the spaces after it |
| `%05d` | The same, with zeros before it |
| `%+d` | A `+` before a number that is not below 0 |
| `%.2f` | Two digits after the decimal point |
| `%.4s` | Four characters at most |
| `%8.2f`, `%-10.4s` | Two of them together |

**Errors:** The program stops if there are more codes than values, or if a value does not go with its code,
such as a sequence of texts with `%s`.

The braces matter for a text: each code takes one element, so without them `%s` takes the first
character.

**Example:**

```euphoria
printf(1, "%s has %d points\n", {"Ann", 12})         -- Ann has 12 points
printf(1, "The rate is %.2f%%\n", 7.875)             -- The rate is 7.88%
printf(1, "|%-8s|%6.1f|\n", {"abc", 3.14159})        -- |abc     |   3.1|
printf(1, "Hello, %s\n", {"Ann"})                    -- Hello, Ann
printf(1, "Hello, %s\n", "Ann")                      -- Hello, A
printf(1, "It is %v\n", {{1, "two"}})                -- It is {1,"two"}
```

**See also:** [`sprintf`], [`puts`], [`writef`]

### puts

```euphoria
procedure puts(integer fn, object text)
```

Writes a text, or one character, as it is.

**Parameters:**

- `fn`: the number of the file. 1 is the screen
- `text`: the text, or the character. It cannot have sequences in it

There is no line end after it: write `"\n"` for that. In a file that is open in text mode on
Windows, it becomes the two characters that Windows uses.

On the screen and in text mode the text is written as UTF-8. In binary mode each element is one
byte, from 0 to 255.

**Errors:** The program stops if the text cannot be written, because the disk is full for example. What you
write waits in memory first, so the error can also come from a later [`puts`], [`flush`] or
[`close`].

**Example:**

```euphoria
puts(1, "Hello\n")
puts(1, 'A')
```

**See also:** [`printf`], [`print`], [`write_file`]

### getc

```euphoria
function getc(integer fn)
```

Reads one character, or one byte from a file that is open in binary mode.

**Parameters:**

- `fn`: the number of the file. 0 is the keyboard

**Returns:** The character, or -1 at the end of the file.

From the keyboard it gets nothing until the user presses Enter. To read one key, use
[`get_key`] or [`wait_key`].

**Example:**

```euphoria
integer fn = open("data.bin", "rb"), c
if fn != -1 then
	while c != -1 with entry do
		printf(1, "%d ", c)
	entry
		c = getc(fn)
	end while
	close(fn)
end if
```

**See also:** [`gets`], [`get_bytes`]

### gets

```euphoria
function gets(integer fn)
```

Reads one line.

**Parameters:**

- `fn`: the number of the file. 0 is the keyboard

**Returns:** The line, with the `'\n'` at its end, or -1 at the end of the file. The last line has no `'\n'`
if the file does not end with one.

In text mode the file is read as UTF-8. A byte that is not valid there becomes the character
with that number. In binary mode each element is one byte.

To ask the user something, [`prompt_string`] is easier. To read a whole file, [`read_lines`] is.

**Example:**

```euphoria
integer fn = open("names.txt", "r")
if fn != -1 then
	object line = gets(fn)
	while sequence(line) do
		puts(1, line)
		line = gets(fn)
	end while
	close(fn)
end if
```

**See also:** [`read_lines`], [`process_lines`], [`getc`], [`prompt_string`]

### get_bytes

```euphoria
function get_bytes(integer fn, integer n)
```

Reads a number of bytes. Open the file in binary mode for it.

**Parameters:**

- `fn`: the number of the file
- `n`: how many bytes

**Returns:** A sequence of the bytes. It is shorter than `n` if the file ends before, and empty at the end.

**Example:**

```euphoria
write_file("data.bin", {1, 2, 3, 4, 5}, BINARY_MODE)
integer fn = open("data.bin", "rb")
? get_bytes(fn, 3)      -- {1, 2, 3}
? get_bytes(fn, 3)      -- {4, 5}
? get_bytes(fn, 3)      -- {}
close(fn)
```

**See also:** [`getc`], [`read_file`], [`get_integer32`]

### get_integer32

```euphoria
function get_integer32(integer fh)
```

Reads a number of four bytes, the lowest byte first. Open the file in binary mode for it.

**Parameters:**

- `fh`: the number of the file

**Returns:** A number from 0 to 4,294,967,295, or -1 if the file ends before the fourth byte.

**Example:**

```euphoria
integer fn = open("data.bin", "wb")
put_integer32(fn, 100_000)
put_integer16(fn, 500)
close(fn)

fn = open("data.bin", "rb")
? get_integer32(fn)      -- 100000
? get_integer16(fn)      -- 500
? get_integer16(fn)      -- -1
close(fn)
```

**See also:** [`put_integer32`], [`get_integer16`], [`get_bytes`]

### get_integer16

```euphoria
function get_integer16(integer fh)
```

Reads a number of two bytes, the lowest byte first. Open the file in binary mode for it.

**Parameters:**

- `fh`: the number of the file

**Returns:** A number from 0 to 65,535, or -1 if the file ends before the second byte.

**See also:** [`put_integer16`], [`get_integer32`]

### put_integer32

```euphoria
procedure put_integer32(integer fh, atom val)
```

Writes a number as four bytes, the lowest byte first. Open the file in binary mode for it.

**Parameters:**

- `fh`: the number of the file
- `val`: the number

**See also:** [`get_integer32`], [`put_integer16`]

### put_integer16

```euphoria
procedure put_integer16(integer fh, atom val)
```

Writes a number as two bytes, the lowest byte first. Open the file in binary mode for it.

**Parameters:**

- `fh`: the number of the file
- `val`: the number

**See also:** [`get_integer16`], [`put_integer32`]

### get_dstring

```euphoria
function get_dstring(integer fh, integer delim = 0)
```

Reads up to a certain byte, such as the 0 after a text in a binary file.

**Parameters:**

- `fh`: the number of the file
- `delim`: the byte where it stops

**Returns:** What is before that byte. If the file ends first, the last element of the result is -1.

**Example:**

```euphoria
write_file("data.bin", "one" & 0 & "two" & 0, BINARY_MODE)
integer fn = open("data.bin", "rb")
? get_dstring(fn)      -- "one"
? get_dstring(fn)      -- "two"
? get_dstring(fn)      -- {-1}
close(fn)
```

**See also:** [`get_bytes`], [`gets`]

## Files that are open

`LOCK_SHARED`, `LOCK_EXCLUSIVE`

### file_number

```euphoria
type file_number(object f)
```

A type for the number of a file: a whole number, 0 or more.

### file_position

```euphoria
type file_position(object p)
```

A type for a position in a file: a number that is -1 or more.

### lock_type

```euphoria
type lock_type(object t)
```

A type for the second parameter of [`lock_file`]: `LOCK_SHARED` or `LOCK_EXCLUSIVE`.

### byte_range

```euphoria
type byte_range(object r)
```

A type for a part of a file: `{first byte, last byte}`, or `{}` for the whole file.

### open

```euphoria
function open(sequence path, sequence mode, integer cleanup = 0)
```

Opens a file.

**Parameters:**

- `path`: the file
- `mode`: what you want to do with it
- `cleanup`: with 1, the file closes by itself when nothing has its number any more

**Returns:** The number of the file, for the other routines on this page, or -1 if it cannot be opened.

| Mode | What it is for |
| --- | --- |
| `"r"` | Reading. The file must exist |
| `"w"` | Writing. A file that exists is made empty |
| `"a"` | Adding at the end. The file is made if it does not exist |
| `"u"` | Reading and writing. The file must exist |
| `"rb"`, `"wb"`, `"ab"`, `"ub"` | The same in binary mode |

Without a `b` the file is text. It is read and written as UTF-8, and a byte order mark at its
start is skipped: see [Text in any language](../language/text.md). On Windows a line end in
the file is two characters, `"\r\n"`, and the program only sees `'\n'`. A character 26
(Control+Z) is the end of the file there.

In binary mode each element is a byte, and nothing is changed.

**Errors:** The program stops for a mode that is not in the table.

On Windows some names are not files, in any folder and with any extension: `CON`, `PRN`, `AUX`,
`NUL`, and `COM1` or `LPT1` and the like.

**Example:**

```euphoria
integer fn = open("scores.txt", "a")
if fn = -1 then
	puts(2, "Cannot open scores.txt\n")
	abort(1)
end if
puts(fn, "Ann 12\n")
close(fn)
```

**See also:** [`close`], [`read_file`], [`read_lines`], [`write_file`]

### close

```euphoria
procedure close(atom fn)
```

Closes a file, after writing what still waits in memory.

**Parameters:**

- `fn`: the number of the file

**Errors:** The program stops if what waits cannot be written, because the disk is full for example. The
file is closed all the same.

Files that are still open at the end of the program are closed then, but without an error if
something goes wrong.

**See also:** [`open`], [`flush`]

### seek

```euphoria
function seek(file_number fn, file_position pos)
```

Goes to a position in a file. What you read or write next is there.

**Parameters:**

- `fn`: the number of the file
- `pos`: the position: 0 is the first byte, and -1 is the end

**Returns:** 0 if it worked, or 1.

It counts bytes, so open the file in binary mode for it. In text mode a character can be more
than one byte. Between reading and writing in the same file, call it even if the position stays
the same.

You can go past the end. If you write there, the bytes between have no certain value.

**Example:**

```euphoria
write_file("data.bin", "abcdef", BINARY_MODE)
integer fn = open("data.bin", "rb")
? seek(fn, 2)           -- 0
? get_bytes(fn, 2)      -- "cd"
? where(fn)             -- 4
close(fn)
```

**See also:** [`where`]

### where

```euphoria
function where(file_number fn)
```

Gives the position in a file where the next byte is read or written. The first one is 0.

**Parameters:**

- `fn`: the number of the file

**See also:** [`seek`], [`file_length`]

### flush

```euphoria
procedure flush(file_number fn)
```

Writes what still waits in memory to the file.

**Parameters:**

- `fn`: the number of the file

What you write is collected in memory, because that is faster. [`close`] and the end of the
program write it. Use `flush` if another program has to see it before, or to be sure that it is
in the file if yours stops with an error.

**Example:**

```euphoria
integer log = open("log.txt", "a")
puts(log, "started\n")
flush(log)
```

**See also:** [`close`]

### lock_file

```euphoria
function lock_file(file_number fn, lock_type t, byte_range r={})
```

Keeps other programs from using a file, for as long as yours is busy with it.

**Parameters:**

- `fn`: the number of the file
- `t`: `LOCK_SHARED` if you are going to read: others can read too, but not write.
  `LOCK_EXCLUSIVE` if you are going to write: others can do neither
- `r`: `{first byte, last byte}`, for a part of the file. This is for Windows only. Without it, it
  is the whole file

**Returns:** 1 if it worked. It is 0 if another program has a lock that does not go with yours. It does not
wait, so try again after a while.

On Linux and macOS it only works between programs that all use it. A program that does not ask
for a lock can read and write as before.

**Example:**

```euphoria
include std/os.e

integer fn = open("visitors.txt", "a")
integer tries = 0
while not lock_file(fn, LOCK_EXCLUSIVE) do
	tries += 1
	if tries > 20 then
		puts(2, "The file stays busy.\n")
		abort(1)
	end if
	sleep(0.5)
end while
puts(fn, "one more\n")
flush(fn)
unlock_file(fn)
close(fn)
```

**See also:** [`unlock_file`]

### unlock_file

```euphoria
procedure unlock_file(file_number fn, byte_range r={})
```

Ends the lock of [`lock_file`]. Do it as soon as you can. It also ends when the file is closed.

**Parameters:**

- `fn`: the number of the file
- `r`: the same part as you gave to [`lock_file`]

## Whole files

### read_lines

```euphoria
function read_lines(object file)
```

Reads a whole text file, as a sequence of lines.

**Parameters:**

- `file`: the file, or the number of one that is open. With `""` it reads from the keyboard

**Returns:** The lines, without line ends, or -1 if the file cannot be opened.

**Example:**

```euphoria
write_lines("names.txt", {"Ann", "Bob"})
? read_lines("names.txt")        -- {"Ann", "Bob"}
? read_lines("nothing.txt")      -- -1
```

**See also:** [`write_lines`], [`process_lines`], [`read_file`]

### process_lines

```euphoria
function process_lines(object file, object proc, object user_data = 0)
```

Calls a function for each line of a text file. The file is not in memory as a whole, so it can
be a very large one.

**Parameters:**

- `file`: the file, or the number of one that is open. With `""` it reads from the keyboard
- `proc`: the function. It gets the line without its line end, the number of the line, and
  `user_data`. It returns 0 to go on, or something else to stop
- `user_data`: anything that the function needs

**Returns:** 0, or what the function returned to stop. It is also -1 if the file cannot be opened.

**Example:**

```euphoria
function find_word(sequence line, integer nr, sequence word)
	if match(word, line) then
		return nr
	end if
	return 0
end function

write_lines("names.txt", {"Ann", "Bob", "Cas"})
? process_lines("names.txt", find_word, "Bo")      -- 2
```

**See also:** [`read_lines`], [`gets`]

### write_lines

```euphoria
function write_lines(object file, sequence lines)
```

Writes a text file from a sequence of lines. A file that exists is replaced.

**Parameters:**

- `file`: the file, or the number of one that is open
- `lines`: the lines, without line ends

**Returns:** 1 if it worked, or -1.

**Errors:** The program stops if a line is no text. If you gave the number of an open file, it also stops if
the disk is full.

**Example:**

```euphoria
if write_lines("names.txt", {"Ann", "Bob"}) = -1 then
	puts(2, "Cannot write names.txt\n")
end if
```

**See also:** [`read_lines`], [`append_lines`], [`write_file`]

### append_lines

```euphoria
function append_lines(sequence file, sequence lines)
```

Adds lines at the end of a text file. The file is made if it does not exist.

**Parameters:**

- `file`: the file
- `lines`: the lines, without line ends

**Returns:** 1 if it worked, or -1.

**Errors:** The program stops if a line is no text.

**Example:**

```euphoria
write_lines("names.txt", {"Ann"})
append_lines("names.txt", {"Bob", "Cas"})
? read_lines("names.txt")      -- {"Ann", "Bob", "Cas"}
```

**See also:** [`write_lines`]

`BINARY_MODE`, `TEXT_MODE`, `UNIX_TEXT`, `DOS_TEXT`, `PLAIN_TEXT`

### read_file

```euphoria
function read_file(object file, integer as_text = PLAIN_TEXT)
```

Reads a whole file, as one text or as bytes.

**Parameters:**

- `file`: the file, or the number of one that is open
- `as_text`: what it is

| `as_text` | What you get |
| --- | --- |
| `PLAIN_TEXT` | Text, read as UTF-8. Line ends stay as they are in the file. This is the default |
| `TEXT_MODE` | The same, but each line end is one `'\n'`, and there is always one at the end. It stops at a character 26 (Control+Z) |
| `BINARY_MODE` | The bytes, for a picture or anything else that is no text |

`UNIX_TEXT` and `DOS_TEXT` do the same as `TEXT_MODE` here.

**Returns:** The text or the bytes, or -1 if the file cannot be opened.

With the number of an open file, the mode in which it was opened says whether you get text or
bytes.

**Example:**

```euphoria
write_file("note.txt", "one\ntwo")
? read_file("note.txt")                 -- "one\ntwo"
? read_file("note.txt", TEXT_MODE)      -- "one\ntwo\n"
```

**See also:** [`write_file`], [`read_lines`]

### write_file

```euphoria
function write_file(object file, sequence data, integer as_text = PLAIN_TEXT)
```

Writes a whole file, from one text or from bytes. A file that exists is replaced.

**Parameters:**

- `file`: the file, or the number of one that is open
- `data`: the text or the bytes
- `as_text`: what it is

| `as_text` | What is written |
| --- | --- |
| `PLAIN_TEXT` | Text, as UTF-8. Line ends are written as they are. This is the default |
| `TEXT_MODE` | Text with the line ends of this system: `"\r\n"` on Windows, and `"\n"` elsewhere |
| `UNIX_TEXT` | Text with `"\n"` everywhere |
| `DOS_TEXT` | Text with `"\r\n"` everywhere |
| `BINARY_MODE` | Bytes, from 0 to 255 |

The three in the middle also write a line end at the end of the file, and stop at a character 26
(Control+Z).

**Returns:** 1 if it worked, or -1.

**Errors:** The program stops if `data` has something in it that cannot be written. If you gave the number
of an open file, it also stops if the disk is full.

**Example:**

```euphoria
if write_file("note.txt", "one\ntwo\n") = -1 then
	puts(2, "Cannot write note.txt\n")
end if
```

**See also:** [`read_file`], [`write_lines`]

### writef

```euphoria
procedure writef(object fm, object data={}, object fn = 1, object data_not_string = 0)
```

Writes a text with values in it, to the screen or to a file. In the text it has the codes of
[`text:format`].

**Parameters:**

- `fm`: the text
- `data`: a sequence of the values. If there is only one, the braces can be left out
- `fn`: where to write: the number of an open file, or the name of a file. That one is replaced.
  With `{name, "a"}` the text is added at its end
- `data_not_string`: with 1, `data` is always taken as a sequence of values. You need it if they
  are all numbers that could also be characters, such as `{65, 100}`

You can also give the number of the file first, as with [`printf`]: `writef(2, text, values)`.

**Errors:** The program stops if the file cannot be opened.

**Example:**

```euphoria
writef("[] has [] points\n", {"Ann", 12})                    -- Ann has 12 points
writef("Hello, []\n", "Ann")                                 -- Hello, Ann
writef("[] and []\n", {65, 100}, 1, 1)                       -- 65 and 100
writef("[] has [] points\n", {"Ann", 12}, {"log.txt", "a"})
writef(2, "Cannot find []\n", "log.txt")
```

**See also:** [`writefln`], [`printf`]

### writefln

```euphoria
procedure writefln(object fm, object data={}, object fn = 1, object data_not_string = 0)
```

Does the same as [`writef`], and writes a line end after it.

**Example:**

```euphoria
writefln("[] has [] points", {"Ann", 12})      -- Ann has 12 points
```

**See also:** [`writef`], [`printf`]

[`?`]: #the-question-mark
[`STDOUT`]: #stdout
[`append_lines`]: #append_lines
[`close`]: #close
[`file_length`]: filesys.md#file_length
[`flush`]: #flush
[`get_bytes`]: #get_bytes
[`get_integer16`]: #get_integer16
[`get_integer32`]: #get_integer32
[`get_key`]: console.md#get_key
[`getc`]: #getc
[`gets`]: #gets
[`lock_file`]: #lock_file
[`open`]: #open
[`pretty_print`]: pretty.md#pretty_print
[`print`]: #print
[`printf`]: #printf
[`process_lines`]: #process_lines
[`prompt_string`]: console.md#prompt_string
[`put_integer16`]: #put_integer16
[`put_integer32`]: #put_integer32
[`puts`]: #puts
[`read_file`]: #read_file
[`read_lines`]: #read_lines
[`seek`]: #seek
[`sprint`]: text.md#sprint
[`sprintf`]: text.md#sprintf
[`text:format`]: text.md#format
[`unlock_file`]: #unlock_file
[`wait_key`]: console.md#wait_key
[`where`]: #where
[`write_file`]: #write_file
[`write_lines`]: #write_lines
[`writef`]: #writef
[`writefln`]: #writefln

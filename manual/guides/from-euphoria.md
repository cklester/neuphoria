# Coming from Euphoria 4

Most programs for Euphoria 4 run in Neuphoria as they are, or after a small change. This page is about the changes that are easy to miss,
because **nothing tells you about them**: the program runs, and does something else than before. Most of them have to do with text.

What gives an error, and everything that is new, is in the [list of differences].

To write one program for both, use [ifdef] with the word `NEUPHORIA`.

## Text is characters

In Euphoria 4 a text was a sequence of bytes. In Neuphoria it is a sequence of characters. A
program that has only English text in text files, and bytes in binary files, runs as before.
This is what to look for in other programs.

### write_file and read_file

```euphoria
write_file("picture.png", bytes)                 -- damages the picture, and gives no error
write_file("picture.png", bytes, BINARY_MODE)    -- right
bytes = read_file("picture.png", BINARY_MODE)
```

Without a mode, [read_file] and [write_file] are for text: they convert it from and to
UTF-8, and leave the ends of the lines as they are. **Look for every call without a mode**, for
nothing tells you if one of them is wrong: each byte above 127 becomes two in the file.

### Data written with "w"

```euphoria
fn = open("picture.png", "w")    -- change this to "wb"
puts(fn, bytes)
```

A byte above 127 would become two. Open the file with `"wb"`, or use
`write_file(name, bytes, BINARY_MODE)`. Euphoria 4 on *Linux* made no difference between the
two modes, so programs from there have this mistake most often.

### Data read with "r"

Bytes above 127 that look like UTF-8 would be joined to one character. Open the file with
`"rb"`, or use `read_file(name, BINARY_MODE)`.

### UTF-8 written by hand

```euphoria
puts(1, "\xC3\xA9")    -- two characters now. Change this to "é" or "\u00E9".
```

### Programs that convert text themselves

Text from a file, the web, JSON or SQLite is converted already. Remove calls that decode
it, and those that encode it before it is written.

### Text for a socket

A socket carries bytes. Send `utf8_encode(text)`, and use `utf8_decode` on what has
come, once a whole line or message is there: a character can arrive in two pieces.

### The length of a text as its size

`length(text)` is the number of characters. For the size in a file, in memory or in a
`Content-Length` header, use `length(utf8_encode(text))`.

## Text is a type of its own

Text has a type, [string], a sequence that is known to hold only characters. It equals the
list of the same numbers, so most programs run as before. **Nothing tells you about these
differences**, because none of them is an error.

### Text is shown in quotes

```euphoria
? "Hi"          -- "Hi"        It was {72,105}
? {72, 105}     -- {72,105}
s = sprint("Hi")   -- s has the quotes in it: 4 characters
```

[value] and [get] read both forms.

### string(x) is true only for real text

`string()` in std/types.e was true for every list of characters. The built-in one is false for
`{72, 105}`. Use `all_characters(x)` for the old test. A type named `string` that a program
defines itself is used in place of the built-in one.

### Text that starts as a list

```euphoria
sequence line = {}
line &= 'a'                       -- {97}, shown as a number
sequence line = ""                -- start with this
string spaces = repeat(' ', 10)   -- or use a string variable
```

The same goes for text read from an EDS database, and for bytes from memory.

### Lists of numbers in JSON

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

## Numbers of keys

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

## Text split with a regular expression

`split` and `split_limit` in std/regex.e give every piece. Before, they dropped a last piece
that was empty or had one character, without an error:

```euphoria
regex:split(comma, "a,b,")    -- {"a", "b", ""}   It was {"a", "b"}.
regex:split(comma, "a,b,c")   -- {"a", "b", "c"}  It was {"a", "b"}.
regex:split(comma, "")        -- {""}             It was {}.
```

## The median of an even count

`median` in std/stats.e gives the average of the two numbers in the middle. Before, it gave the
lower one: `median({1, 2, 3, 4})` was 2, and is 2.5 now.

## Options on the command line

`cmd_parse` in std/cmdline.e gives the value of an option as a text. Before, some words became a
number if they came after `=` or `:`, but not after a space: `-o=yes` gave 1 and `-o=no` gave 0.
The same happened with `1`, `on`, `y`, `true`, `ok` and `+`, and with `0`, `off`, `n`, `false` and
`-`. A program that looks for 1 or 0 there has to look for the words now.

## Internet

- `receive_from` gets a whole packet, and not only its first 1023 bytes. An empty packet is `{address, port, ""}`, and not 0.
- `send_to` returns an error if the address is not one. It used to send to everyone on the network.
- `parse_querystring` takes `a=b=c` as `a` with the value `b=c`, and keeps names without `=`. `decode` leaves a `%` that no two hexadecimal digits follow.
- `parse_url` takes only a text that is an address as a whole, and finds the query in `http://x.com?a=1` too.
- `std/net/dns.e` has no `DNS_QUERY_...`, `NS_...` and `ADDR_...` any more. No routine used them.

## Memory

- `is_DEP_supported`, `is_using_DEP` and `DEP_on` are gone. Memory from `allocate_code` and
  `allocate_protect` may always be executed, and there was no use in turning that off.
- The word `DATA_EXECUTE` does nothing any more. Put machine code in memory from `allocate_code`:
  memory from `allocate` is never executed.
- `poke_string` writes UTF-8, as `allocate_string` does, so `é` takes two bytes.
- `PAGE_SIZE` is the size of a page on Windows too: 4096. It was 65536.
- In [safe mode](../library/machine.md#safe-mode), freeing memory twice is an error, and so is
  freeing an address that did not come from `allocate` or its relatives.

## Emptying a folder

`clear_directory` on *Linux* and *macOS* deletes files with a dot at the start of their name too, such as `.settings`. It used to leave
them. On all systems, it leaves a link to another folder alone, and does not delete the files there any more.

## EDS databases

Records keep their elements as they are. An old database has bytes where accented text was:
use `utf8_decode` on it once, and store the result. Keys of text that is not English
must be converted too, for otherwise they are not found.

Euphoria 4 cannot read whole numbers of more than 16 digits that Neuphoria has stored. All
others it can.

## And and or

The right side of `and` and `or` is not worked out if the left side settles the answer, in every place and not only in an `if`. So a function on the right side may not be called:

```euphoria
ok = ok and save(file)           -- save() is not called if ok is 0
```

If it has to be called each time, do that first, on a line of its own. `with warning += {short_circuit}` shows such places. There is more in [Expressions].

## Bits and addresses

- `not_bits`, `and_bits`, `or_bits` and `xor_bits` give numbers with a sign on 64-bit systems: `not_bits(0)` is -1.
- Pointers and handles from C can be negative. Test one with `= 0`, and not with `> 0`.

## Library files that are gone

| File | Use instead |
| --- | --- |
| `std/scinot.e` | [to_number], which gives the nearest atom to a number such as `"1.5e-3"` |
| `std/win32/msgbox.e`, `msgbox.e` | The message box in [C libraries](c-libraries.md), or a window made with [IUP](../library/iup-gui.md) |
| `std/win32/sounds.e` | `puts(1, "\x07")` for a beep |

## Assignments with a call on the right side

In `g[i][j] = f()`, the function is called first. If it changes `g`, `i` or `j`, the new values are used. In Euphoria 4, what it changed in `g` was lost.

[get]: ../library/get.md#get
[get_key]: ../library/console.md#get_key
[gets]: ../library/io.md#gets
[json_from_data]: ../library/json.md#json_from_data
[json_reply]: ../library/net-server.md#json_reply
[read_file]: ../library/io.md#read_file
[string]: ../language/types.md#string
[to_number]: ../library/convert.md#to_number
[utf8_decode]: ../library/unicode.md#utf8_decode
[value]: ../library/get.md#value
[wait_key]: ../library/console.md#wait_key
[write_file]: ../library/io.md#write_file
[Expressions]: ../language/expressions.md#the-right-side-may-not-be-needed
[ifdef]: ../language/ifdef.md#neuphoria-or-euphoria
[list of differences]: ../../README.md#differences-from-euphoria-42

<!-- Made from include/std/terminal.e by source/make_library.neu: change the comments there -->
# Full-screen programs in the terminal

```euphoria
include std/terminal.e
```

Its namespace is `terminal`.

With this file a program can use the whole terminal: an editor, a menu, a game with
text, a table that changes while you look. It has colors, the mouse, pasting, and the
clipboard, and it is the same on Windows, Linux and macOS.

```euphoria
include std/terminal.e

if not screen_open() then
    puts(2, "This program needs a terminal.\n")
    abort(1)
end if

integer title = screen_style("bold white on blue")
screen_write(2, 5, " Press a key, or q to leave ", title)
screen_show()

while 1 do
    event e = next_event()
    if e.kind == "text" then
        if e.text == "q" then
            exit
        end if
        screen_write(4, 5, "You typed " & e.text)
        screen_show()
    end if
end while
screen_close()
```

- **Draw, then show.** [`screen_write`] only changes a picture of the screen in memory.
  [`screen_show`] sends what is different from last time to the terminal. So you can
  draw everything again after each key: it is quick and does not flicker.
- **Places** are a row and a column, and `1, 1` is the top left corner. What does not
  fit on the screen is cut off.
- **Leaving.** [`screen_close`] brings back what was on the terminal before. If an error
  stops the program, that happens by itself, and the message is there to read.
- Do not use `puts(1, ...)`, `position()` or `get_key()` while the screen is open.

For a few colors in text that is printed line by line, this file is more than you need:
the package `cklester/ansi` does that.

- [Events](#events): [`event`](#event), [`next_event`](#next_event), [`push_event`](#push_event)
- [Opening and closing](#opening-and-closing): [`screen_open`](#screen_open), [`screen_close`](#screen_close), [`screen_open_test`](#screen_open_test), [`screen_is_test`](#screen_is_test), [`screen_size`](#screen_size)
- [Drawing](#drawing): [`screen_style`](#screen_style), [`character_width`](#character_width), [`text_width`](#text_width), [`screen_write`](#screen_write), [`screen_fill`](#screen_fill), [`screen_cursor`](#screen_cursor), [`screen_show`](#screen_show), [`screen_text`](#screen_text), [`screen_styles`](#screen_styles)
- [The clipboard](#the-clipboard): [`set_clipboard`](#set_clipboard), [`get_clipboard`](#get_clipboard)

## Events

### event

```euphoria
record event
    string kind = "none"
    string text = ""
    integer key = 0
    integer modifiers = 0
    string action = ""
    string button = ""
    integer row = 0
    integer column = 0
    integer clicks = 0
end record
```

Something that the person at the terminal did. [`next_event`] returns it.

**Fields:**

- `kind`: a string, what happened:
  - `"text"`: `text` was typed: one character, or a few if they came quickly
  - `"key"`: any other key; `key` tells which
  - `"paste"`: `text` was pasted. Its lines end with `'\n'`
  - `"mouse"`: see `action`, `button`, `row`, `column` and `clicks`
  - `"resize"`: the terminal has another size: see [`screen_size`]. Draw everything again
  - `"none"`: nothing, in the time that [`next_event`] was given
- `key`: an integer, one of the names in [Names of keys], such as `KC_LEFT`,
  with `KM_CONTROL`, `KM_SHIFT` and `KM_ALT` added if they were held down. Ctrl with
  a letter is 1 for Ctrl+A to 26 for Ctrl+Z, and Tab is 9. With Alt and a character it is
  that character, and `modifiers` is `KM_ALT`.
- `modifiers`: an integer, the sum of the `KM_` of those held down, for a key
  or the mouse
- `action`: a string, `"press"`, `"release"`, `"drag"` (moved with a button
  down) or `"wheel"`
- `row`, `column`: integers, where the mouse is
- `button`: a string, `"left"`, `"middle"`, `"right"`, or for the wheel
  `"up"`, `"down"`
- `clicks`: an integer, 2 for the second press of a double click, 3 for a triple one

### next_event

```euphoria
function next_event(atom seconds = -1)
```

Waits for the person at the terminal to do something.

**Parameters:**

- `seconds`: how long to wait at most. 0 is not at all, and -1, the default, is
  for as long as it takes.

**Returns:** An [`event`]. If nothing happened in that time, its `kind` is `"none"`.

While this waits, other tasks do not run. In a program with tasks, call it with 0.

**Example:**

```euphoria
event e = next_event()
switch e.kind do
    case "text", "paste" then
        insert(e.text)
    case "key" then
        if e.key = KC_LEFT then
            move(-1)
        elsif e.key = KC_LEFT + KM_SHIFT then
            select(-1)
        end if
    case "mouse" then
        if e.action == "press" then
            go_to(e.row, e.column)
        end if
    case "resize" then
        draw()
end switch
```

### push_event

```euphoria
procedure push_event(event e)
```

Adds an event to those that [`next_event`] gives, after the ones that already wait.

It is for tests, together with [`screen_open_test`], and for programs that play
back what somebody did.

## Opening and closing

### screen_open

```euphoria
function screen_open(integer mouse = 1)
```

Takes over the terminal, and shows an empty screen.

**Parameters:**

- `mouse`: 1, the default, to get events for the mouse. The person can then mark text
  with the mouse, as the terminal does it, only with Shift held down. 0 leaves the mouse
  to the terminal.

**Returns:** An integer, 1 if it worked, or 0 if there is no terminal that can do this, for
instance because the output of the program goes to a file. Windows has to be
version 10 or later.

**See also:** [`screen_close`]

### screen_close

```euphoria
procedure screen_close()
```

Gives the terminal back, as it was before [`screen_open`].

To run another program in the terminal, close the screen, run it with `system()`, and
open the screen again. What was drawn is gone then, so draw everything.

### screen_open_test

```euphoria
procedure screen_open_test(integer rows, integer columns)
```

Opens a screen that is only in memory, to test a program without a terminal.

[`next_event`] then returns what [`push_event`] added, and after that events with
the kind `"none"`. [`screen_text`] tells what is on the screen.

**Example:**

```euphoria
screen_open_test(5, 20)
screen_write(2, 3, "Hello")
test_equal("the greeting", "  Hello", screen_text()[2])
```

### screen_is_test

```euphoria
function screen_is_test()
```

Returns 1 if the screen is open and one of [`screen_open_test`], or 0.

### screen_size

```euphoria
function screen_size()
```

Returns the size of the screen: `{rows, columns}`.

## Drawing

### screen_style

```euphoria
function screen_style(sequence words)
```

Makes a style for [`screen_write`] from words.

**Parameters:**

- `words`: a string with spaces between the words, such as `"bold white on blue"`

**Returns:** An integer, the number of the style. The same words always give the same number.
Style 0 is the plain one of the terminal.

The words are:

- `bold`, `dim`, `italic`, `underline`, `inverse`, `strike`
- `black`, `red`, `green`, `yellow`, `blue`, `magenta`, `cyan`, `white`,
  `gray`, and `bright red` and so on. The terminal decides how these look.
- `#ff8800`, any color. Where the terminal has only 256 colors, it is a near one.
- `on` before a color is for the background: `on yellow`, `on #202020`

A wrong word is an error. Call this after [`screen_open`], which finds out how many
colors there are.

### character_width

```euphoria
function character_width(integer character)
```

Returns how many columns a character takes: 1, 2 for most Chinese, Japanese and Korean
characters and emoji, or 0 for a mark that goes on the character before it.

### text_width

```euphoria
function text_width(sequence text)
```

Returns how many columns a text takes, such as to put it in the middle.

**Example:**

```euphoria
? text_width("Hello")      -- 5
? text_width("中文")       -- 4
```

### screen_write

```euphoria
procedure screen_write(integer row, integer column, sequence text, integer style = 0)
```

Draws a text at a place.

**Parameters:**

- `row`, `column`: the place of its first character, from 1. The column can be less
  than 1: then the start of the text is cut off.
- `text`: the text, for one row. A control character, such as `'\n'`, is drawn
  as a small square.
- `style`: a number from [`screen_style`], or 0 for plain text

**See also:** [`screen_show`], [`screen_fill`]

### screen_fill

```euphoria
procedure screen_fill(integer row, integer column, integer rows, integer columns, integer style = 0)
```

Makes a part of the screen empty, in a style.

**Parameters:**

- `row`, `column`: the top left corner
- `rows`, `columns`: how large it is. What is not on the screen does not matter.
- `style`: a number from [`screen_style`]; its background is what one sees

**Example:**

```euphoria
sequence size = screen_size()
screen_fill(1, 1, size[1], size[2])        -- everything
```

### screen_cursor

```euphoria
procedure screen_cursor(integer row, integer column)
```

Puts the cursor at a place, or hides it with `screen_cursor(0, 0)`. It is hidden at first.
[`screen_show`] moves the real one.

### screen_show

```euphoria
procedure screen_show()
```

Shows on the terminal what was drawn since the last time. Without an open screen it is an error.

### screen_text

```euphoria
function screen_text()
```

Returns the text that was drawn, for tests: a sequence with a string for each row,
without the spaces at its end.

### screen_styles

```euphoria
function screen_styles()
```

Returns the styles that were drawn, for tests: for each row, the number of the style of
each column.

## The clipboard

### set_clipboard

```euphoria
procedure set_clipboard(sequence text)
```

Puts a text on the clipboard, for other programs too.

The screen does not have to be open for this.

On Linux this uses `wl-copy`, `xclip` or `xsel`, if one is installed. Without
them it asks the terminal to do it, which many can, also over `ssh`. In any case
[`get_clipboard`] of the same program gives the text back.

### get_clipboard

```euphoria
function get_clipboard()
```

Returns the text on the clipboard, with `'\n'` at the end of its lines, or `""` if there
is none.

Where [`set_clipboard`] has to ask the terminal, this only knows what the program itself
put there. The person can still paste with the keys of the terminal, often Ctrl+Shift+V,
and [`next_event`] gives that.

[Names of keys]: console.md#names-of-keys
[`event`]: #event
[`get_clipboard`]: #get_clipboard
[`next_event`]: #next_event
[`push_event`]: #push_event
[`screen_close`]: #screen_close
[`screen_fill`]: #screen_fill
[`screen_open_test`]: #screen_open_test
[`screen_open`]: #screen_open
[`screen_show`]: #screen_show
[`screen_size`]: #screen_size
[`screen_style`]: #screen_style
[`screen_text`]: #screen_text
[`screen_write`]: #screen_write
[`set_clipboard`]: #set_clipboard

<!-- Made from include/std/console.e by source/make_library.neu: change the comments there -->
# The console

```euphoria
include std/console.e
```

Its namespace is `console`.

With it you also have [`std/graphcst.e`].

- [Information](#information): [`has_console`](#has_console)
- [Names of keys](#names-of-keys)
- [Kinds of cursor](#kinds-of-cursor)
- [The keyboard](#the-keyboard): [`get_key`](#get_key), [`allow_break`](#allow_break), [`check_break`](#check_break), [`wait_key`](#wait_key), [`any_key`](#any_key), [`maybe_any_key`](#maybe_any_key), [`prompt_number`](#prompt_number), [`prompt_string`](#prompt_string)
- [The screen](#the-screen): [`clear_screen`](#clear_screen), [`get_screen_char`](#get_screen_char), [`put_screen_char`](#put_screen_char), [`attr_to_colors`](#attr_to_colors), [`colors_to_attr`](#colors_to_attr), [`display_text_image`](#display_text_image), [`save_text_image`](#save_text_image), [`text_rows`](#text_rows), [`cursor`](#cursor), [`free_console`](#free_console), [`display`](#display)

## Information

### has_console

```euphoria
function has_console()
```

Says whether the program runs in a terminal that was there before it. If you start it with a
double-click on Windows, it gets a window of its own, which closes when it ends.

**Returns:** 1 or 0. On Linux and macOS it is always 1.

**See also:** [`maybe_any_key`], [`free_console`]

## Names of keys

What [`get_key`] and [`wait_key`] give for the keys that are not characters. The
numbers are the same on Windows, Linux and macOS, and no character has them.

When Ctrl, Shift or Alt is held down with one of the keys from `KC_CLEAR` on,
`KM_CONTROL`, `KM_SHIFT` or `KM_ALT` is added to its number.

**Example:**

```euphoria
include std/console.e

constant CONTROL_LEFT = KC_LEFT + KM_CONTROL -- a case cannot have a sum in it
integer place = 20, done = 0

while not done do
    integer key = wait_key()
    switch key do
        case KC_LEFT then
            place -= 1
        case CONTROL_LEFT then
            place -= 10
        case KC_ESCAPE, 'q' then
            done = 1
        case else
            if key < #F8000 or key > #FFFFF then
                puts(1, key) -- a character
            end if
    end switch
end while
```

- The names start with `KC_`, not `KEY_`, because the library for raylib has names
  with `KEY_` for the numbers of raylib. A program can use both.
- Ctrl with a letter gives a character: 1 for Ctrl+A to 26 for Ctrl+Z. So Ctrl+H is the
  same as Backspace, Ctrl+I as Tab, and Ctrl+M as Enter.
- In a terminal of Linux or macOS, a special key arrives as several characters that
  start with the one of Esc. `get_key` puts them together. After an Esc it waits up to a
  twentieth of a second, to see whether it was the Esc key itself.
- A terminal may keep some keys for itself, or not say that Ctrl, Shift or Alt was held
  down. Many terminals send Esc and the letter for Alt with a letter. Windows gives
  only the letter.

**See also:** [`get_key`], [`wait_key`]

| Name | Meaning |
| --- | --- |
| `KC_BACKSPACE` |  |
| `KC_ENTER` | also the one of the numeric keypad |
| `KC_ESCAPE` |  |
| `KC_BACK_TAB` | Shift and Tab; Tab alone is the character 9 |
| `KC_CLEAR` | 5 on the numeric keypad, without Num Lock |
| `KC_INSERT` |  |
| `KC_DELETE` |  |
| `KC_PAGE_UP` |  |
| `KC_PAGE_DOWN` |  |
| `KC_END` |  |
| `KC_HOME` |  |
| `KC_LEFT` |  |
| `KC_UP` |  |
| `KC_RIGHT` |  |
| `KC_DOWN` |  |
| `KC_F1` |  |
| `KC_F2` |  |
| `KC_F3` |  |
| `KC_F4` |  |
| `KC_F5` |  |
| `KC_F6` |  |
| `KC_F7` |  |
| `KC_F8` |  |
| `KC_F9` |  |
| `KC_F10` |  |
| `KC_F11` |  |
| `KC_F12` |  |
| `KC_F13` |  |
| `KC_F14` |  |
| `KC_F15` |  |
| `KC_F16` |  |
| `KC_F17` |  |
| `KC_F18` |  |
| `KC_F19` |  |
| `KC_F20` |  |
| `KC_F21` |  |
| `KC_F22` |  |
| `KC_F23` |  |
| `KC_F24` |  |
| `KM_CONTROL` | added when Ctrl is held down |
| `KM_SHIFT` | added when Shift is held down |
| `KM_ALT` | added when Alt is held down |

## Kinds of cursor

These are for [`cursor`]: none, a line, a thick line, half a block, and a block.

`NO_CURSOR`, `UNDERLINE_CURSOR`, `THICK_UNDERLINE_CURSOR`, `HALF_BLOCK_CURSOR`, `BLOCK_CURSOR`

## The keyboard

### get_key

```euphoria
function get_key()
```

Gives the key that was pressed, without waiting for one.

**Returns:** The number of the key, or -1 if none was pressed. For a character it is the character itself. Other
keys have a name, such as `KC_LEFT`: see [Names of keys](#names-of-keys).

**Example:**

```euphoria
while get_key() != KC_ESCAPE do
    -- draw the next picture of a game
    task_yield()
end while
```

**See also:** [`wait_key`]

### allow_break

```euphoria
procedure allow_break(types:boolean b)
```

Says whether Ctrl+C may end the program.

**Parameters:**

- `b`: 1 if it may, as when the program starts, or 0 if not

**See also:** [`check_break`]

### check_break

```euphoria
function check_break()
```

Says how often Ctrl+C was pressed since the last time that you called this. It is for after
`allow_break(0)`: the program can then end in its own way.

**Returns:** The number of times.

**Example:**

```euphoria
allow_break(0)
while not check_break() do
    task_yield()
end while
puts(1, "Goodbye\n")
```

**See also:** [`allow_break`]

### wait_key

```euphoria
function wait_key()
```

Waits until a key is pressed, and gives its number. If one was pressed already, it does not wait.

**Returns:** The number of the key, as with [`get_key`].

**See also:** [`get_key`], [`any_key`]

### any_key

```euphoria
procedure any_key(sequence prompt="Press Any Key to continue...", integer con = 1)
```

Shows a text and waits until a key is pressed.

**Parameters:**

- `prompt`: the text
- `con`: where to show it: 1 for the screen, or 2 for the place of errors

**Example:**

```euphoria
any_key("Press a key to begin")
```

**See also:** [`maybe_any_key`], [`wait_key`]

### maybe_any_key

```euphoria
procedure maybe_any_key(sequence prompt="Press Any Key to continue...", integer con = 1)
```

Does the same as [`any_key`], but only if the window would close at the end of the program. So
someone who starts it with a double-click can read what it shows, and in a terminal it does not
wait.

**Parameters:**

- `prompt`: the text
- `con`: where to show it: 1 for the screen, or 2 for the place of errors

**See also:** [`has_console`], [`any_key`]

### prompt_number

```euphoria
function prompt_number(sequence prompt, sequence range={})
```

Asks for a number, and asks again until it gets one.

**Parameters:**

- `prompt`: the question
- `range`: `{lowest, highest}`, or `{}` for any number

**Returns:** The number. If the input has ended, it is a sequence: `{-1}`.

**Example:**

```euphoria
object age = prompt_number("How old are you? ", {0, 150})
if atom(age) then
    printf(1, "Next year you will be %d\n", {age + 1})
end if
```

**See also:** [`prompt_string`]

### prompt_string

```euphoria
function prompt_string(sequence prompt)
```

Asks for a text.

**Parameters:**

- `prompt`: the question

**Returns:** What was typed, without the new line at the end. It is empty if the input has ended.

**Example:**

```euphoria
sequence name = prompt_string("What is your name? ")
printf(1, "Hello, %s\n", {name})
```

**See also:** [`prompt_number`], [`gets`]

## The screen

To write in colors or at a place on the screen, see also [Graphics](graphics.md). For a program
that fills the whole terminal, use [`std/terminal.e`].

### clear_screen

```euphoria
procedure clear_screen()
```

Empties the screen, in the color that [`bk_color`] has set.

**See also:** [`bk_color`], [`position`]

### get_screen_char

```euphoria
function get_screen_char(positive_atom line, positive_atom column, integer fgbg = 0)
```

Gives the character at a place on the screen, with its colors.

**Parameters:**

- `line`, `column`: the place. The top left is 1, 1
- `fgbg`: 1 to get the two colors, such as `YELLOW` and `BLUE`

**Returns:** `{character, attribute}`, as [`put_screen_char`] takes it, or `{character, color, background}` if
`fgbg` is 1. An attribute is one number for both colors: see [`attr_to_colors`].

On Linux and macOS it knows only what the program itself has written.

**See also:** [`put_screen_char`], [`save_text_image`], [`attr_to_colors`]

### put_screen_char

```euphoria
procedure put_screen_char(positive_atom line, positive_atom column, sequence char_attr)
```

Writes characters with their colors at a place on the screen. The cursor stays where it was.

**Parameters:**

- `line`, `column`: the place of the first one
- `char_attr`: `{character, attribute, character, attribute, ...}`

**Errors:** The program stops if the length of `char_attr` is odd.

**Example:**

```euphoria
integer colors = colors_to_attr(YELLOW, BLUE)
put_screen_char(1, 1, {'O', colors, 'K', colors})
```

**See also:** [`get_screen_char`], [`colors_to_attr`], [`display_text_image`]

### attr_to_colors

```euphoria
function attr_to_colors(integer attr_code)
```

Splits an attribute into its two colors.

**Parameters:**

- `attr_code`: the attribute, such as from [`get_screen_char`]

**Returns:** `{color, background}`

**Example:**

```euphoria
? attr_to_colors(colors_to_attr(YELLOW, BLUE)) == {YELLOW, BLUE}      -- 1
```

**See also:** [`colors_to_attr`]

### colors_to_attr

```euphoria
function colors_to_attr(object fgbg, integer bg = 0)
```

Makes an attribute from two colors.

**Parameters:**

- `fgbg`: the color of the character, or `{color, background}`
- `bg`: the background, if `fgbg` is one color

**Returns:** The attribute, for [`put_screen_char`].

**See also:** [`attr_to_colors`], [`put_screen_char`]

### display_text_image

```euphoria
procedure display_text_image(text_point xy, sequence text)
```

Puts back a part of the screen that [`save_text_image`] has copied, or one that you made yourself.

**Parameters:**

- `xy`: `{line, column}` of the first corner
- `text`: a sequence with for each line `{character, attribute, character, attribute, ...}`

What does not fit on the screen is left out.

**See also:** [`save_text_image`], [`put_screen_char`]

### save_text_image

```euphoria
function save_text_image(text_point top_left, text_point bottom_right)
```

Copies a part of the screen, so that you can put it back later. With this, a menu or a question can
appear and go away again.

**Parameters:**

- `top_left`: `{line, column}` of the first corner
- `bottom_right`: `{line, column}` of the last one

**Returns:** A sequence with a row of characters and attributes for each line.

**Example:**

```euphoria
sequence under = save_text_image({5, 10}, {8, 40})
-- show a menu there
display_text_image({5, 10}, under)
```

**See also:** [`display_text_image`], [`get_screen_char`]

### text_rows

```euphoria
function text_rows(positive_int rows)
```

Sets the number of lines of the window.

**Parameters:**

- `rows`: how many

Platform:
Windows. On other systems it changes nothing.

**Returns:** The number of lines that it has now.

**See also:** [`video_config`]

### cursor

```euphoria
procedure cursor(integer style)
```

Changes how the cursor looks.

**Parameters:**

- `style`: [`NO_CURSOR`], [`UNDERLINE_CURSOR`], [`THICK_UNDERLINE_CURSOR`], [`HALF_BLOCK_CURSOR`] or
  [`BLOCK_CURSOR`]

Platform:
Windows. On other systems it does nothing.

### free_console

```euphoria
procedure free_console()
```

Lets go of the console window. On Windows, one that belongs only to the program closes. If the
program shows something after that, it gets a new one.

**See also:** [`has_console`]

### display

```euphoria
procedure display(object data_in, object args = 1, integer finalnl = -918_273_645)
```

Shows a value, and begins a new line.

**Parameters:**

- `data_in`: the value
- `args`: for a text, what to put in the places `[1]`, `[2]` and so on, as [`text:format`] does. For
  another sequence, the options of [`pretty_print`]
- `finalnl`: 0 to stay on the line

A text that ends with a `_` also stays on the line, and does not show the `_`.

**Example:**

```euphoria
display("The answer is _")
display(42)                                  -- The answer is 42
display("[1] is [2]", {"Ann", 31})           -- Ann is 31
display(0.5)                                 -- 0.5
```

**See also:** [`puts`], [`printf`], [`text:format`], [`pretty_print`]

[`BLOCK_CURSOR`]: #kinds-of-cursor
[`HALF_BLOCK_CURSOR`]: #kinds-of-cursor
[`NO_CURSOR`]: #kinds-of-cursor
[`THICK_UNDERLINE_CURSOR`]: #kinds-of-cursor
[`UNDERLINE_CURSOR`]: #kinds-of-cursor
[`allow_break`]: #allow_break
[`any_key`]: #any_key
[`attr_to_colors`]: #attr_to_colors
[`bk_color`]: graphics.md#bk_color
[`check_break`]: #check_break
[`colors_to_attr`]: #colors_to_attr
[`cursor`]: #cursor
[`display_text_image`]: #display_text_image
[`free_console`]: #free_console
[`get_key`]: #get_key
[`get_screen_char`]: #get_screen_char
[`gets`]: io.md#gets
[`has_console`]: #has_console
[`maybe_any_key`]: #maybe_any_key
[`position`]: graphics.md#position
[`pretty_print`]: pretty.md#pretty_print
[`printf`]: io.md#printf
[`prompt_number`]: #prompt_number
[`prompt_string`]: #prompt_string
[`put_screen_char`]: #put_screen_char
[`puts`]: io.md#puts
[`save_text_image`]: #save_text_image
[`std/graphcst.e`]: graphcst.md
[`std/terminal.e`]: terminal.md
[`text:format`]: text.md#format
[`video_config`]: graphcst.md#video_config
[`wait_key`]: #wait_key

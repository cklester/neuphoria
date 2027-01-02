<!-- Made from include/std/graphics.e by source/make_library.neu: change the comments there -->
# Colors and the cursor

```euphoria
include std/graphics.e
```

Its namespace is `graphics`.

With it you also have [`std/console.e`], [`std/graphcst.e`].

Colors for the text that you print, and places on the screen to print it. It works with `puts`
and `printf`, in the terminal that the program runs in.

```euphoria
include std/graphics.e

clear_screen()
text_color(YELLOW)
bk_color(BLUE)
position(3, 10)
puts(1, " Hello ")
text_color(WHITE)
bk_color(BLACK)
puts(1, "\n")
```

For a program that uses the whole screen, such as an editor or a menu,
[`std/terminal.e`](terminal.md) is better: it has the mouse and any color, and it does not
flicker. For pictures and games in a window, see [Using C libraries](../guides/c-libraries.md).

- [The cursor](#the-cursor): [`position`](#position), [`get_position`](#get_position)
- [Colors](#colors): [`text_color`](#text_color), [`bk_color`](#bk_color), [`console_colors`](#console_colors)
- [The screen](#the-screen): [`wrap`](#wrap), [`scroll`](#scroll)
- [For older programs](#for-older-programs): [`graphics_mode`](#graphics_mode)

## The cursor

### position

```euphoria
procedure position(integer row, integer column)
```

Puts the cursor at a place. The next text that you print starts there.

**Parameters:**

- `row`: the row, from 1 at the top
- `column`: the column, from 1 at the left

A column that is not on the screen is an error, and so is a row below 1. Use [`video_config`] to
find out how large the screen is.

On Windows, a row can be as large as the number of lines that the window keeps, often 9001. In a
terminal on Linux and macOS, a row below the last one is the last one.

**Example:**

```euphoria
position(2, 1)
puts(1, "This is on the second row")
```

**See also:** [`get_position`], [`clear_screen`]

### get_position

```euphoria
function get_position()
```

Returns the place of the cursor: `{row, column}`.

On Linux and macOS, this is where the program itself has put it. At the start it is `{1, 1}`, also
if the cursor is further down. After [`clear_screen`] or [`position`] it is right.

**Example:**

```euphoria
position(3, 5)
puts(1, "ab")
sequence place = get_position()
-- place is {3, 7}
```

**See also:** [`position`]

## Colors

### text_color

```euphoria
procedure text_color(color c)
```

Sets the color of the text that is printed from now on.

**Parameters:**

- `c`: one of the [names of colors](graphcst.md#colors), such as `YELLOW`

The color stays when the program ends. So go back to `WHITE` before that, and to `BLACK` for the
background.

**Example:**

```euphoria
text_color(BRIGHT_RED)
puts(1, "Stop!\n")
text_color(WHITE)
```

**See also:** [`bk_color`], [`console_colors`]

### bk_color

```euphoria
procedure bk_color(color c)
```

Sets the color behind the text that is printed from now on.

**Parameters:**

- `c`: one of the [names of colors](graphcst.md#colors), such as `BLUE`

To give the whole screen a color, call [`clear_screen`] after this.

**Example:**

```euphoria
bk_color(BLUE)
clear_screen()
```

**See also:** [`text_color`], [`console_colors`]

### console_colors

```euphoria
function console_colors(sequence colorset = {})
```

Changes which colors the names stand for, or only tells it.

**Parameters:**

- `colorset`: 16 numbers from 0 to 15, for both text and background, or `{text, background}` with
  16 numbers each. Without it, nothing changes.

**Returns:** What was set before: `{text, background}`, each with 16 numbers. `FGSET` and `BGSET` are the places
of the two.

In each list, the number for a color is at the place of its name plus 1, such as `[RED + 1]`. The
numbers themselves are those of the system, and they are not the same on Windows as on Linux and
macOS. So do not write them down: take them from the list that this gives.

If `colorset` has another form, nothing changes, and there is no error.

**Example:**

```euphoria
-- from now on, the backgrounds have no bright colors
sequence colors = console_colors()
for c = GRAY to BRIGHT_WHITE do
    colors[BGSET][c + 1] = colors[BGSET][c - 8 + 1]
end for
console_colors(colors)
```

**See also:** [`text_color`], [`bk_color`]

## The screen

### wrap

```euphoria
procedure wrap(object on = 1)
```

Says what happens to text that is longer than the row.

**Parameters:**

- `on`: 1, the default, to go on in the next row, or 0 to leave out what does not fit

At the start of a program, long text goes on in the next row.

**Example:**

```euphoria
wrap(0)
puts(1, repeat('x', 500) & "\n")      -- one row of x
wrap(1)
```

**See also:** [`puts`], [`position`]

### scroll

```euphoria
procedure scroll(integer amount, console:positive_int top_line, console:positive_int bottom_line)
```

Moves some rows of the screen up or down. The rows that come free are empty.

**Parameters:**

- `amount`: how many rows to move: above 0 is up, below 0 is down
- `top_line`, `bottom_line`: the first and the last row of the part that moves. The rest of the
  screen stays.

What moves out of that part is gone. The cursor stays where it is.

**Example:**

```euphoria
scroll(1, 5, 20)
position(20, 1)
puts(1, "a new last row")
```

**See also:** [`clear_screen`], [`position`]

## For older programs

### graphics_mode

```euphoria
function graphics_mode(object m = -1)
```

Does nothing on Linux and macOS. On Windows it opens a console window, if the program has none.

**Parameters:**

- `m`: has no effect

**Returns:** Always 0.

Long ago this switched the screen to pictures. For pictures, see
[Using C libraries](../guides/c-libraries.md).

**See also:** [`video_config`]

[`bk_color`]: #bk_color
[`clear_screen`]: console.md#clear_screen
[`console_colors`]: #console_colors
[`get_position`]: #get_position
[`position`]: #position
[`puts`]: io.md#puts
[`std/console.e`]: console.md
[`std/graphcst.e`]: graphcst.md
[`text_color`]: #text_color
[`video_config`]: graphcst.md#video_config

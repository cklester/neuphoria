<!-- Made from include/std/graphics.e by source/make_library.neu: change the comments there -->
# Colors and the cursor

```euphoria
include std/graphics.e
```

Its namespace is `graphics`.

With it you also have [`std/console.e`], [`std/graphcst.e`], [`std/graphcst.e`].

- [Routines](#routines): [`position`](#position), [`get_position`](#get_position), [`text_color`](#text_color), [`bk_color`](#bk_color), [`console_colors`](#console_colors), [`wrap`](#wrap), [`scroll`](#scroll)
- [Graphics Modes](#graphics-modes): [`graphics_mode`](#graphics_mode)

## Routines

### position

```euphoria
procedure position(integer row, integer column)
```

**Parameters:**

- `row`: an integer, the index of the row to position the cursor on.
- `column`: an integer, the index of the column to position the cursor on.

Sets the cursor to where the next character will be output.

Set the cursor to line `row`, column `column`, where the top left corner of the screen is line 1,
column 1. The next character displayed on the screen will be printed at this location.
`position` will report an error if the location is off the screen.
The Windows console does not check for rows, as the physical height of the
console may be vastly less than its logical height.

**Example:**

```euphoria
position(2,1)
-- the cursor moves to the beginning of the second line from the top
```

**See also:** [`get_position`]

### get_position

```euphoria
function get_position()
```

Returns the current line and column position of the cursor.

**Returns:** A sequence, `{line, column}`, the current position of the text mode cursor.

The coordinate system for displaying text is different from the one for displaying pixels.
Pixels are displayed such that the top-left is `(x=0,y=0)` and the first coordinate controls
the horizontal, left-right location. In pixel-graphics modes you can display both text and
pixels. `get_position` returns the current line and column for the text that you are
displaying, not the pixels that you may be plotting. There is no corresponding routine for
getting the current pixel position, because there is no such thing.

**See also:** [`position`]

### text_color

```euphoria
procedure text_color(color c)
```

Sets the foreground text color.

**Parameters:**

- `c`: the new text color. Add `BLINKING` to get blinking text in some modes.

Text that you print after calling [`text_color`] will have the desired color.

When your program terminates, the last color that you selected and actually printed on the
screen will remain in effect. Thus you may have to print something, maybe just `'\n'`,
in `WHITE` to restore white text, especially if you are at the bottom line of the
screen, ready to scroll up.

**Example:**

```euphoria
text_color(BRIGHT_BLUE)
```

**See also:** [`bk_color`] , [`clear_screen`]

### bk_color

```euphoria
procedure bk_color(color c)
```

Sets the background color to one of the sixteen standard colors.

**Parameters:**

- `c`: the new text color. Add `BLINKING` to get blinking text in some modes.

To restore the original background color when your program finishes,
( often `0 - BLACK`), you must call [`bk_color`]`(0)`. If the cursor is at the bottom
line of the screen, you may have to actually print something before terminating your
program; printing `'\n'` may be enough.

**Example:**

```euphoria
bk_color(BLACK)
```

**See also:** [`text_color`]

### console_colors

```euphoria
function console_colors(sequence colorset = {})
```

Sets the codes for the colors used in `text_color` and `bk_color`.

**Parameters:**

- `colorset`: A sequence in one of two formats.
  - Containing two sets of exactly sixteen color numbers in which the first set
    are foreground (text) colors and the other set are background colors.
  - Containing a set of exactly sixteen color numbers. These are to be
    applied to both foreground and background.

**Returns:** A sequence: This contains two sets of sixteen color values currently in
use for foreground and background respectively.

- If the `colorset` is omitted then this just returns the current values without
  changing anything.
- A color set contains sixteen values. You can access the color value for a specific color
  by using `[X + 1]` where `'X'` is one of the Neuphoria color constants such as `RED` or
  `BLUE`.
- This can be used to change the meaning of the standard color codes for
  some consoles that are not using standard values. For example, the Unix default
  color value for RED is 1 and BLUE is 4, but you might need this to swapped. See
  code Example 1. Another use might be to suppress highlighted (bold) colors. See
  code Example 2.

**Example 1:**

```euphoria
sequence cs
cs = console_colors() -- Get the current FG and BG color values.
cs[FGSET][RED + 1] = 4 -- set RED to 4
cs[FGSET][BLUE + 1] = 1 -- set BLUE to 1
cs[BGSET][RED + 1] = 4 -- set RED to 4
cs[BGSET][BLUE + 1] = 1 -- set BLUE to 1
console_colors(cs)
```

**Example 2:**

```euphoria
-- Prevent highlighted background colors
sequence cs
cs = console_colors()
for i = GRAY + 1 to BRIGHT_WHITE + 1 do
   cs[BGSET][i] = cs[BGSET][i - 8]
end for
console_colors(cs)
```

**See also:** [`text_color`] [`bk_color`]

### wrap

```euphoria
procedure wrap(object on = 1)
```

Determines whether text will wrap when hitting the rightmost column.

**Parameters:**

- `on`: an object, 0 to truncate text, anything else to wrap.

By default text will wrap.

Use `wrap` in text modes or pixel-graphics modes when you are displaying long
lines of text.

**Example:**

```euphoria
puts(1, repeat('x', 100) & "\n\n")
-- now have a line of 80 'x' followed a line of 20 more 'x'
wrap(0)
puts(1, repeat('x', 100) & "\n\n")
-- creates just one line of 80 'x'
```

**See also:** [`puts`], [`position`]

### scroll

```euphoria
procedure scroll(integer amount, console:positive_int top_line, console:positive_int bottom_line)
```

Scrolls a region of text on the screen.

**Parameters:**

- `amount`: an integer, the number of lines by which to scroll.
  This is `>0` to scroll up and `<0` to scroll down.
- `top_line`: the 1-based number of the topmost line to scroll.
- `bottom_line`: the 1-based number of the bottom-most line to scroll.

- New blank lines will appear at the vacated lines.
- You could perform the scrolling operation using a series of calls to [`puts`],
  but `scroll` is much faster.
- The position of the cursor after scrolling is not defined.

**Example:** `.../euphoria/bin/ed.ex`

**See also:** [`clear_screen`], [`text_rows`]

## Graphics Modes

### graphics_mode

```euphoria
function graphics_mode(object m = -1)
```

Attempts to set up a new graphics mode.

**Parameters:**

- `x`: an object, but it will be ignored.

**Returns:** An integer, always returns zero.

Platform:
Windows

- This has no effect on Unix platforms.
- On Windows it causes a console to be shown if one has not already been created.

**See also:** [`video_config`]

[`bk_color`]: #bk_color
[`clear_screen`]: console.md#clear_screen
[`get_position`]: #get_position
[`position`]: #position
[`puts`]: io.md#puts
[`std/console.e`]: console.md
[`std/graphcst.e`]: graphcst.md
[`text_color`]: #text_color
[`text_rows`]: console.md#text_rows
[`video_config`]: graphcst.md#video_config

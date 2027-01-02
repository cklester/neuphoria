<!-- Made from include/std/graphcst.e by source/make_library.neu: change the comments there -->
# Names of colors and screen settings

```euphoria
include std/graphcst.e
```

Its namespace is `graphcst`.

The names that [`std/graphics.e`](graphics.md), [`std/console.e`](console.md) and
[`std/image.e`](image.md) use. Each of them includes this file, so you do not have to.

- [Errors of bitmap files](#errors-of-bitmap-files)
- [Places in the screen settings](#places-in-the-screen-settings)
- [Colors](#colors): [`BLINKING`](#blinking), [`BYTES_PER_CHAR`](#bytes_per_char), [`color`](#color)
- [Routines](#routines): [`mixture`](#mixture), [`video_config`](#video_config)
- [The two lists of console_colors](#the-two-lists-of-console_colors)

## Errors of bitmap files

[`read_bitmap`] and [`save_bitmap`] return these.

| Name | Meaning |
| --- | --- |
| `BMP_SUCCESS` | it worked |
| `BMP_OPEN_FAILED` | the file cannot be opened |
| `BMP_UNEXPECTED_EOF` | the end of the file is missing |
| `BMP_UNSUPPORTED_FORMAT` | it is not a bitmap, or one with more than 256 colors or compressed |
| `BMP_INVALID_MODE` | what should be saved is not a picture |
| `BMP_WRITE_FAILED` | the file cannot be written |

## Places in the screen settings

These are the places in what [`video_config`] returns.

| Name | Meaning |
| --- | --- |
| `VC_COLOR` | always 1: there are colors |
| `VC_MODE` | always 3 |
| `VC_LINES` | rows. On Windows also those that one can scroll back to, often 9001 |
| `VC_COLUMNS` | columns. On Windows also those outside the window, if it can scroll to the side |
| `VC_XPIXELS` | always 0 |
| `VC_YPIXELS` | always 0 |
| `VC_NCOLORS` | 32 on Windows, 16 on Linux and macOS. There are 16 colors on all of them |
| `VC_PAGES` | always 1 |
| `VC_SCRNLINES` | rows that one can see. At most 100 on Linux and macOS |
| `VC_SCRNCOLS` | columns that one can see. At most 200 on Linux and macOS |

## Colors

For [`text_color`], [`bk_color`] and [`colors_to_attr`]. The terminal decides how they look, and
many let the user choose. `WHITE` is a light gray, and the usual color of text. `BROWN` is a dark
yellow.

`BLACK`, `BLUE`, `GREEN`, `CYAN`, `RED`, `MAGENTA`, `BROWN`, `WHITE`, `GRAY`, `BRIGHT_BLUE`, `BRIGHT_GREEN`, `BRIGHT_CYAN`, `BRIGHT_RED`, `BRIGHT_MAGENTA`, `YELLOW`, `BRIGHT_WHITE`

### BLINKING

```euphoria
constant BLINKING
```

Has no effect any more. Once, a color plus this made the text blink.

### BYTES_PER_CHAR

```euphoria
constant BYTES_PER_CHAR
```

How many numbers [`save_text_image`] gives for each character: the character and its attribute.

### color

```euphoria
type color(object x)
```

Tells whether a value is an integer from 0 to 255. [`text_color`] and [`bk_color`] use only 16
of them: the names of colors above.

**Example:**

```euphoria
? color(YELLOW)      -- 1
```

## Routines

### mixture

```euphoria
type mixture(object s)
```

Tells whether a value is a color made of red, green and blue, each from 0 to 63.

Nothing in the library uses it. The pictures of [`std/image.e`](image.md) have colors from 0 to 255.

**Example:**

```euphoria
? mixture({63, 0, 20})       -- 1
? mixture({255, 0, 20})      -- 0
```

### video_config

```euphoria
function video_config()
```

Tells how large the screen is.

**Returns:** A list of 10 integers. The `VC_` names above are their places.

Ask again when it matters: the user can change the size of the window at any time.

**Example:**

```euphoria
sequence screen = video_config()
integer rows = screen[VC_SCRNLINES], columns = screen[VC_SCRNCOLS]
position(floor(rows / 2), floor(columns / 2) - 2)
puts(1, "Hello")
```

**See also:** [`text_rows`], [`position`]

## The two lists of console_colors

These are the places in what [`console_colors`] returns.

| Name | Meaning |
| --- | --- |
| `FGSET` | the colors of the text |
| `BGSET` | the colors behind the text |

[`bk_color`]: graphics.md#bk_color
[`colors_to_attr`]: console.md#colors_to_attr
[`console_colors`]: graphics.md#console_colors
[`position`]: graphics.md#position
[`read_bitmap`]: image.md#read_bitmap
[`save_bitmap`]: image.md#save_bitmap
[`save_text_image`]: console.md#save_text_image
[`text_color`]: graphics.md#text_color
[`text_rows`]: console.md#text_rows
[`video_config`]: #video_config

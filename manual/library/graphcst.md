<!-- Made from include/std/graphcst.e by source/make_library.neu: change the comments there -->
# Names of colors and screen settings

```euphoria
include std/graphcst.e
```

Its namespace is `graphcst`.

## Error Code Constants

`BMP_SUCCESS`, `BMP_OPEN_FAILED`, `BMP_UNEXPECTED_EOF`, `BMP_UNSUPPORTED_FORMAT`, `BMP_INVALID_MODE`, `BMP_WRITE_FAILED`

## video_config Sequence Accessors

`VC_COLOR`, `VC_MODE`, `VC_LINES`, `VC_COLUMNS`, `VC_XPIXELS`, `VC_YPIXELS`, `VC_NCOLORS`, `VC_PAGES`, `VC_SCRNLINES`, `VC_SCRNCOLS`

### Colors

`BLACK`, `BLUE`, `GREEN`, `CYAN`, `RED`, `MAGENTA`, `BROWN`, `WHITE`, `GRAY`, `BRIGHT_BLUE`, `BRIGHT_GREEN`, `BRIGHT_CYAN`, `BRIGHT_RED`, `BRIGHT_MAGENTA`, `YELLOW`, `BRIGHT_WHITE`

#### BLINKING

```euphoria
constant BLINKING
```

Add to color number to get blinking text.

`BYTES_PER_CHAR`

## Routines

### mixture

```euphoria
type mixture(object s)
```

Mixture Type

A mixture is a `{red, green, blue}` triple of intensities, which enables you to define
custom colors. Intensities must be from 0 (weakest) to 63 (strongest). Thus, the brightest
white is `{63, 63, 63}`.

### video_config

```euphoria
function video_config()
```

Returns a description of the current video configuration.

**Returns:** A sequence, of 10 non-negative integers, laid out as follows:

- color monitor? -- 0 if monochrome, 1 otherwise
- current video mode
- number of text rows in console buffer
- number of text columns in console buffer
- screen width in pixels
- screen height in pixels
- number of colors
- number of display pages
- number of text rows for current screen size
- number of text columns for current screen size

A public enum is available for convenient access to the returned configuration data:

- `VC_COLOR`
- `VC_MODE`
- `VC_LINES`
- `VC_COLUMNS`
- `VC_XPIXELS`
- `VC_YPIXELS`
- `VC_NCOLORS`
- `VC_PAGES`
- `VC_SCRNLINES`
- `VC_SCRNCOLS`

This routine makes it easy for you to parameterize a program so it will work in many
different graphics modes.

**Example:**

```euphoria
vc = video_config()
-- vc could be {1, 3, 300, 132, 0, 0, 32, 8, 37, 90}
```

**See also:** [`graphics_mode`]

## Color Set Selection

| Name | Meaning |
| --- | --- |
| `FGSET` | Foreground ( text) set of colors |
| `BGSET` | Background set of colors |

[`graphics_mode`]: graphics.md#graphics_mode

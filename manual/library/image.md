<!-- Made from include/std/image.e by source/make_library.neu: change the comments there -->
# Bitmap pictures

```euphoria
include std/image.e
```

Its namespace is `image`.

With it you also have [`std/graphcst.e`].

## Bitmap Handling

### read_bitmap

```euphoria
function read_bitmap(sequence file_name)
```

Reads a bitmap (`.BMP`) file into a 2-d sequence of sequences (image)

**Parameters:**

- `file_name`: a sequence, the path to a `.bmp` file to read from. The extension is not assumed if missing.

**Returns:** An object, on success, a sequence of the form `{palette,image}`. On failure, an error code is returned.

In the returned value, the first element is a list of three membered sequences, each containing
three color intensity values in the range 0 to 255, and the second, a list of pixel rows. Each
pixel in a row is represented by its color index in the said first element of the return value.

The file should be in the bitmap format. The most common variations of the format are supported.

Bitmaps of 2, 4, 16 or 256 colors are supported. If the file is not in a good format, an error
code (atom) is returned instead

```euphoria
public constant
    BMP_OPEN_FAILED = 1,
    BMP_UNEXPECTED_EOF = 2,
    BMP_UNSUPPORTED_FORMAT = 3
```

You can create your own bitmap picture files using Windows Paintbrush and many other
graphics programs. You can then incorporate these pictures into your Neuphoria programs.

**Example:**

```euphoria
x = read_bitmap("c:\\windows\\arcade.bmp")
```

**See also:** [`save_bitmap`]

### save_bitmap

```euphoria
function save_bitmap(two_seq palette_n_image, sequence file_name)
```

Create a `.BMP` bitmap file, given a palette and a 2-d sequence of sequences of colors.

**Parameters:**

- `palette_n_image`: a `{palette, image}` pair, like [`read_bitmap`] returns
- `file_name`: a sequence, the name of the file to save to.

**Returns:** An integer, 0 on success.

This routine does the opposite of [`read_bitmap`].
The first element of `palette_n_image` is a list of sequences each sequence containing
exactly three color intensity values in the range 0 to 255. The second element is a list of
sequences of colors. The inner sequences must have the same length.  Each element in the
each inner sequence represents the color index in `palette_n_image` of a pixel.  Each inner
sequence is a row in the image.

The result will be one of the following codes:

```euphoria
public constant
    BMP_SUCCESS = 0,
    BMP_OPEN_FAILED = 1,
    BMP_INVALID_MODE = 4 -- invalid graphics mode
                         -- or invalid argument
    BMP_WRITE_FAILED = 5 -- the disk is full, for example
```

`save_bitmap` produces bitmaps of 2, 4, 16, or 256 colors and these can all be read with
`read_bitmap`. Windows Paintbrush and some other tools do not support 4-color bitmaps.

**Example:**

```euphoria
code = save_bitmap({paletteData, imageData},
                   "c:\\example\\a1.bmp")
```

**See also:** [`read_bitmap`]

[`read_bitmap`]: #read_bitmap
[`save_bitmap`]: #save_bitmap
[`std/graphcst.e`]: graphcst.md

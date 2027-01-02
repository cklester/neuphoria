<!-- Made from include/std/image.e by source/make_library.neu: change the comments there -->
# Bitmap pictures

```euphoria
include std/image.e
```

Its namespace is `image`.

With it you also have [`std/graphcst.e`].

Reads and writes `.bmp` files without compression. For
other pictures, such as `.png` and `.jpg`, use [raylib](../guides/c-libraries.md).

In your program, a picture is `{colors, rows}`:

- `colors` is a list of `{red, green, blue}`, each from 0 to 255.
- `rows` has the rows of the picture, from the top. A row has a number for each point, which says
  which color it has. **These numbers start at 0**: 0 is the first color.

```euphoria
include std/image.e

constant COLORS = {{255, 255, 255}, {200, 0, 0}}
constant ROWS = {
    {0, 1, 0},
    {1, 1, 1},
    {0, 1, 0}
}
if save_bitmap({COLORS, ROWS}, "cross.bmp") != BMP_SUCCESS then
    puts(2, "The picture cannot be saved\n")
end if
? read_bitmap("cross.bmp")
-- {{{255,255,255},{200,0,0}},{{0,1,0},{1,1,1},{0,1,0}}}
```

## graphics_point

```euphoria
type graphics_point(object p)
```

Tells whether a value is a place in a picture: `{x, y}`, two integers that are not below 0.

## Files

### read_bitmap

```euphoria
function read_bitmap(sequence file_name)
```

Reads a picture from a `.bmp` file.

**Parameters:**

- `file_name`: the name of the file

**Returns:** A **sequence**, `{colors, rows}`, or an integer that says what is wrong:

| Value | Meaning |
| --- | --- |
| `BMP_OPEN_FAILED` | the file cannot be opened |
| `BMP_UNEXPECTED_EOF` | the end of the file is missing |
| `BMP_UNSUPPORTED_FORMAT` | it is not a bitmap, or one that this routine cannot read, such as a compressed one |

Most programs save a `.bmp` with 24 bits for a point, and no list of colors. Then `colors` has the colors
that are in the picture, each once, and there can be more than 256.

**Example:**

```euphoria
object picture = read_bitmap("cross.bmp")
if atom(picture) then
    printf(2, "The picture cannot be read: error %d\n", picture)
else
    printf(1, "%d by %d points\n", {length(picture[2][1]), length(picture[2])})
end if
```

**See also:** [`save_bitmap`]

### save_bitmap

```euphoria
function save_bitmap(two_seq palette_n_image, sequence file_name)
```

Writes a picture to a `.bmp` file. If there is such a file, it is replaced.

**Parameters:**

- `palette_n_image`: `{colors, rows}`. All rows have the same length. If there are not 2, 4, 16
  or 256 colors, or more, black ones are added in the file.
- `file_name`: the name of the file

**Returns:** An **integer**:

| Value | Meaning |
| --- | --- |
| `BMP_SUCCESS` | the picture is saved |
| `BMP_OPEN_FAILED` | the file cannot be made |
| `BMP_INVALID_MODE` | this is not such a picture. The file is left as it was. |
| `BMP_WRITE_FAILED` | not all could be written: the disk is full, for example |

`BMP_SUCCESS` is 1, and not 0. Some programs cannot read a `.bmp` with 4 colors.

**See also:** [`read_bitmap`]

[`read_bitmap`]: #read_bitmap
[`save_bitmap`]: #save_bitmap
[`std/graphcst.e`]: graphcst.md

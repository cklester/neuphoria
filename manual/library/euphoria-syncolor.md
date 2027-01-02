<!-- Made from include/euphoria/syncolor.e by source/make_library.neu: change the comments there -->
# Coloring source code

```euphoria
include euphoria/syncolor.e
```

Its namespace is `syncolor`.

With it you also have [`euphoria/tokenize.e`].

This splits a line of Neuphoria into pieces that each have one color. Showing them is up to you. The
[trace screen](../guides/debugging.md#step-by-step-trace) uses it.

```euphoria
include euphoria/syncolor.e

set_colors({{"NORMAL", 7}, {"COMMENT", 2}, {"KEYWORD", 11}})
for piece in SyntaxColor("return x -- done") do
    ? piece
end for
-- {11,"return "}
-- {7,"x "}
-- {2,"-- done"}
```

To know only what the words are, use [tokenize.e](euphoria-tokenize.md).

- [Colors](#colors): [`set_colors`](#set_colors), [`init_class`](#init_class), [`new`](#new), [`reset`](#reset), [`keep_newlines`](#keep_newlines)
- [Coloring](#coloring): [`SyntaxColor`](#syntaxcolor)

## Colors

### set_colors

```euphoria
procedure set_colors(sequence pColorList)
```

Chooses the colors.

**Parameters:**

- `pColorList`: a sequence of pairs, `{name, color}`. What is not in it stays as it is.

A color can be any number: you get it back from [`SyntaxColor`]. The names are:

| Name | Is for |
| --- | --- |
| `"NORMAL"` | names, numbers and signs |
| `"COMMENT"` | comments |
| `"KEYWORD"` | words of the language, such as `while` |
| `"BUILTIN"` | built-in routines and types, such as `length` |
| `"STRING"` | texts and characters |
| `"BRACKET"` | brackets: a sequence of colors, the first for the outer ones |

Brackets that are deeper than the sequence is long get the color `"NORMAL"`.

**See also:** [`init_class`]

### init_class

```euphoria
procedure init_class()
```

Sets all colors back to those at the start, which are numbers such as `#FF0055`: red, green and blue.

### new

```euphoria
function new()
```

Makes a state, which remembers how many brackets are open and what [`keep_newlines`] chose. You need one
only to color two files at the same time.

**Returns:** An atom, to give to the other routines.

**See also:** [`reset`]

### reset

```euphoria
procedure reset(atom state = g_state)
```

Makes a state as it was at the start. Do this before you color another file.

**Parameters:**

- `state`: a state made with [`new`]. By default the shared one.

### keep_newlines

```euphoria
procedure keep_newlines(integer val = 1, atom state = g_state)
```

Chooses if [`SyntaxColor`] gives the end of the line too. At the start it does not.

**Parameters:**

- `val`: 1 to have it, 0 to leave it out. The default is 1.
- `state`: a state made with [`new`]. By default the shared one.

## Coloring

### SyntaxColor

```euphoria
function SyntaxColor(sequence pline, atom state=g_state, multiline_token multi = 0, integer multi_depth = 1)
```

Splits a line into pieces of one color.

**Parameters:**

- `pline`: the line.
- `state`: a state made with [`new`]. By default all calls share one.
- `multi`: what the line starts in the middle of: what [`last_multiline_token`] gave after the line before
  it. The default is 0, for nothing.
- `multi_depth`: what [`last_multiline_depth`] gave after the line before it. The default is 1.

**Returns:** A sequence of pairs, `{color, text}`. Blanks belong to the piece before them.

A comment or a text can go on for several lines. So to color a file, go through it from the start, and
give each line what the line before it left open:

```euphoria
include euphoria/syncolor.e
include std/io.e

integer multi = 0, depth = 1
for line in read_lines("hello.neu") do
    sequence pieces = SyntaxColor(line, , multi, depth)
    multi = last_multiline_token()
    depth = last_multiline_depth()
end for
```

**See also:** [`set_colors`], [`tokenize_string`]

[`SyntaxColor`]: #syntaxcolor
[`euphoria/tokenize.e`]: euphoria-tokenize.md
[`init_class`]: #init_class
[`keep_newlines`]: #keep_newlines
[`last_multiline_depth`]: euphoria-tokenize.md#last_multiline_depth
[`last_multiline_token`]: euphoria-tokenize.md#last_multiline_token
[`new`]: #new
[`reset`]: #reset
[`set_colors`]: #set_colors
[`tokenize_string`]: euphoria-tokenize.md#tokenize_string

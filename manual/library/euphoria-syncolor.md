<!-- Made from include/euphoria/syncolor.e by source/make_library.neu: change the comments there -->
# Coloring source code

```euphoria
include euphoria/syncolor.e
```

Its namespace is `syncolor`.

With it you also have [`euphoria/tokenize.e`].

Syntax Color
Break Neuphoria statements into words with multiple colors.
The editor and pretty printer (eprint.ex) both use this file.

## Routines

### new

```euphoria
function new()
```

Create a new colorizer state

**See also:** [`reset`], [`SyntaxColor`]

### SyntaxColor

```euphoria
function SyntaxColor(sequence pline, atom state=g_state, multiline_token multi = 0)
```

Parse Neuphoria code into tokens of like colors.

**Parameters:**

- `pline` the source code to color
- `state` (default g_state) the tokenizer to use
- `multi` the multiline token from the previous line

Break up a new-line terminated line into colored text segments identifying the
various parts of the Neuphoria language. They are broken into separate tokens.

**Returns:** A sequence that looks like:

```euphoria
{{color1, "text1"}, {color2, "text2"}, ... }
```

In order to properly color multiline syntax (strings and comments), you should pass
a value for `multi`. This value can be attained by calling [`last_multiline_token`]
after coloring the previous line.

[`SyntaxColor`]: #syntaxcolor
[`euphoria/tokenize.e`]: euphoria-tokenize.md
[`last_multiline_token`]: euphoria-tokenize.md#last_multiline_token
[`reset`]: euphoria-tokenize.md#reset

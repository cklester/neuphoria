<!-- Made from include/euphoria/keywords.e by source/make_library.neu: change the comments there -->
# Keywords and built-in names

```euphoria
include euphoria/keywords.e
```

Its namespace is `keywords`.

Two lists of words, for programs that read source code, such as an editor.

```euphoria
include euphoria/keywords.e

? find("while", keywords) > 0      -- 1
? find("length", builtins) > 0     -- 1
```

## Lists

### keywords

```euphoria
constant keywords
```

The words that belong to the language, in the order of the alphabet. Some of them, such as `record`,
only mean something in one place and can be names elsewhere: see [Keywords](../language/keywords.md).

### builtins

```euphoria
constant builtins
```

The names of the [built-in routines and types](../language/builtins.md), and `?`.


<!-- Made from include/std/wildcard.e by source/make_library.neu: change the comments there -->
# Names with * and ?

```euphoria
include std/wildcard.e
```

Its namespace is `wildcard`.

Simple patterns, as for file names: `*` stands for any characters, also none, and `?` for exactly one.
[Regular expressions](regex.md) can do much more.

## Routines

## Routines

### is_match

```euphoria
function is_match(sequence pattern, sequence string)
```

Tells whether a text fits a pattern.

**Parameters:**

- `pattern`: the pattern
- `string`: the text

**Returns:** 1 if all of the text fits, or 0.

Capitals and small letters differ. If that should not matter, use [`lower`] for both.

To find the pattern anywhere in the text, put a `*` at both of its ends.

A `*` or `?` in the pattern cannot stand for itself.

**Example:**

```euphoria
? is_match("*.txt", "notes.txt")          -- 1
? is_match("A?B*", "AQBXXYY")             -- 1
? is_match("A?B", "AB")                   -- 0
? is_match("*.txt", "NOTES.TXT")          -- 0
? is_match("*note*", "my notes.txt")      -- 1
```

**See also:** [`lower`], [`match`], [`regex:is_match`]

[`lower`]: text.md#lower
[`match`]: search.md#match
[`regex:is_match`]: regex.md#is_match

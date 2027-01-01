<!-- Made from include/std/wildcard.e by source/make_library.neu: change the comments there -->
# Names with * and ?

```euphoria
include std/wildcard.e
```

Its namespace is `wildcard`.

## Routines

### is_match

```euphoria
function is_match(sequence pattern, sequence string)
```

Determines whether a string matches a pattern. The pattern may contain `*` and `?` wildcards.

**Parameters:**

- `pattern`: a string, the pattern to match
- `string`: the string to be matched against

**Returns:** An integer, TRUE if `string` matches `pattern`, else FALSE.

Character comparisons are case sensitive.
If you want case insensitive comparisons, pass both `pattern` and `string` through [`upper`], or both through [`lower`], before calling `is_match`.

If you want to detect a pattern anywhere within a string, add `*` to each end of the pattern:

```euphoria
i = is_match('*' & pattern & '*', string)
```

There is currently no way to treat `*` or `?` literally in a pattern.

**Example 1:**

```euphoria
 i = is_match("A?B*", "AQBXXYY")
-- i is 1 (TRUE)
```

**Example 2:**

```euphoria
 i = is_match("*xyz*", "AAAbbbxyz")
-- i is 1 (TRUE)
```

**Example 3:**

```euphoria
 i = is_match("A*B*C", "a111b222c")
-- i is 0 (FALSE) because upper/lower case doesn't match
```

**Example 4:** `.../euphoria/demo/search.ex`

**See also:** [`upper`], [`lower`], [Regular expressions]

[Regular expressions]: regex.md#regular-expressions
[`lower`]: text.md#lower
[`upper`]: text.md#upper

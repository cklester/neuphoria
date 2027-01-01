<!-- Made from include/euphoria/tokenize.e by source/make_library.neu: change the comments there -->
# Taking source code apart

```euphoria
include euphoria/tokenize.e
```

Its namespace is `tokenize`.

With it you also have [`std/io.e`].

- [tokenize return sequence key](#tokenize-return-sequence-key)
- [Tokens](#tokens)
- [Token accessors](#token-accessors)
- [ET error codes](#et-error-codes): [`error_string`](#error_string), [`new`](#new), [`reset`](#reset)
- [get/set options](#getset-options): [`keep_builtins`](#keep_builtins), [`keep_keywords`](#keep_keywords), [`keep_whitespace`](#keep_whitespace), [`keep_newlines`](#keep_newlines), [`keep_comments`](#keep_comments), [`return_literal_string`](#return_literal_string), [`string_strip_quotes`](#string_strip_quotes), [`string_numbers`](#string_numbers), [`last_multiline_token`](#last_multiline_token), [`last_multiline_depth`](#last_multiline_depth)
- [Routines](#routines): [`tokenize_string`](#tokenize_string), [`tokenize_file`](#tokenize_file)
- [Debugging](#debugging): [`token_names`](#token_names), [`show_tokens`](#show_tokens)

## tokenize return sequence key

`ET_TOKENS`, `ET_ERROR`, `ET_ERR_LINE`, `ET_ERR_COLUMN`

## Tokens

| Name | Meaning |
| --- | --- |
| `T_EOF` |  |
| `T_NULL` |  |
| `T_SHBANG` |  |
| `T_NEWLINE` |  |
| `T_COMMENT` |  |
| `T_NUMBER` |  |
| `T_CHAR` | Quoted character |
| `T_STRING` | String |
| `T_IDENTIFIER` |  |
| `T_KEYWORD` |  |
| `T_DOUBLE_OPS` |  |
| `T_PLUSEQ` |  |
| `T_MINUSEQ` |  |
| `T_MULTIPLYEQ` |  |
| `T_DIVIDEEQ` |  |
| `T_REMAINDEREQ` |  |
| `T_LTEQ` |  |
| `T_GTEQ` |  |
| `T_NOTEQ` |  |
| `T_CONCATEQ` |  |
| `T_DELIMITER` |  |
| `T_PLUS` |  |
| `T_MINUS` |  |
| `T_MULTIPLY` |  |
| `T_DIVIDE` |  |
| `T_REMAINDER` |  |
| `T_LT` |  |
| `T_GT` |  |
| `T_NOT` |  |
| `T_CONCAT` |  |
| `T_SINGLE_OPS` |  |
| `T_EQ` |  |
| `T_LPAREN` |  |
| `T_RPAREN` |  |
| `T_LBRACE` |  |
| `T_RBRACE` |  |
| `T_LBRACKET` |  |
| `T_RBRACKET` |  |
| `T_QPRINT` |  |
| `T_COMMA` |  |
| `T_PERIOD` |  |
| `T_COLON` |  |
| `T_DOLLAR` |  |
| `T_SLICE` |  |
| `T_WHITE` |  |
| `T_BUILTIN` |  |
| `T_TEXT` |  |
| `TF_HEX` | ## T_NUMBER formats and T_types |
| `TF_INT` |  |
| `TF_ATOM` |  |
| `TF_STRING_SINGLE` |  |
| `TF_STRING_TRIPLE` |  |
| `TF_STRING_BACKTICK` |  |
| `TF_STRING_HEX` |  |
| `TF_COMMENT_SINGLE` |  |
| `TF_COMMENT_MULTIPLE` |  |

## Token accessors

`TTYPE`, `TDATA`, `TLNUM`, `TLPOS`, `TFORM`

## ET error codes

`ERR_NONE`, `ERR_OPEN`, `ERR_ESCAPE`, `ERR_EOL_CHAR`, `ERR_CLOSE_CHAR`, `ERR_EOL_STRING`, `ERR_HEX`, `ERR_DECIMAL`, `ERR_UNKNOWN`, `ERR_EOF`, `ERR_EOF_STRING`, `ERR_HEX_STRING`

### error_string

```euphoria
function error_string(integer err)
```

Get an error message string for a given error code.

### new

```euphoria
function new()
```

Create a new tokenizer state

**See also:** [`reset`], [`tokenize_string`], [`tokenize_file`]

### reset

```euphoria
procedure reset(atom state = g_state)
```

Reset the state to begin parsing a new file

**See also:** [`new`], [`tokenize_string`], [`tokenize_file`]

## get/set options

### keep_builtins

```euphoria
procedure keep_builtins(integer val = 1, atom state = g_state)
```

Specify whether to identify builtins specially or not

default is FALSE

### keep_keywords

```euphoria
procedure keep_keywords(integer val = 1, atom state = g_state)
```

Specify whether to identify keywords specially or not

default is TRUE

### keep_whitespace

```euphoria
procedure keep_whitespace(integer val = 1, atom state = g_state)
```

Return white space (other than newlines) as tokens.

default is FALSE

### keep_newlines

```euphoria
procedure keep_newlines(integer val = 1, atom state = g_state)
```

Return new lines as tokens.

default is FALSE

### keep_comments

```euphoria
procedure keep_comments(integer val = 1, atom state = g_state)
```

Return comments as tokens

default is FALSE

### return_literal_string

```euphoria
procedure return_literal_string(integer val = 1, atom state = g_state)
```

When returning string tokens, we have the option to process them and
return their value, or to return the literal text that made up the
original string.

Right now, this option only affects the processing of hex strings.

default is FALSE - process the string and return its value

### string_strip_quotes

```euphoria
procedure string_strip_quotes(integer val = 1, atom state = g_state)
```

When returning string tokens, we have the option to strip the quotes.

default is TRUE

### string_numbers

```euphoria
procedure string_numbers(integer val = 1, atom state = g_state)
```

Return TDATA for all T_NUMBER tokens in "string" format.

Defaults:

- T_NUMBER tokens return atoms
- T_CHAR tokens return single integer chars
- T_EOF tokens return undefined data
- Other tokens return strings

### last_multiline_token

```euphoria
function last_multiline_token()
```

**Returns:** One of 0, TF_COMMENT_MULTIPLE, TF_STRING_BACKTICK, TF_STRING_TRIPLE.

After calling [`tokenize_string`], this function will return a value of 0
if the line did not end in the middle of a multiline construct, or the value
for the respective token. This is meant to facilitate proper tokenizing of
individual lines of code.

### last_multiline_depth

```euphoria
function last_multiline_depth()
```

**Returns:** An integer, the number of block comments still open at the end of the
last call to [`tokenize_string`], or 0 if it did not end inside one.

Block comments nest, so when [`last_multiline_token`] returns
`TF_COMMENT_MULTIPLE` this tells how many `*/` are still needed to close
it. Pass it as the `multi_depth` parameter of [`tokenize_string`]
when tokenizing the following line.

## Routines

### tokenize_string

```euphoria
function tokenize_string(sequence code, atom state = g_state, integer stop_on_error = TRUE, multiline_token multi = 0, integer multi_depth = 1)
```

Tokenize euphoria source code

**Parameters:**

- `code` The code to be tokenized
- `state` (default g_state) the tokenizer returned by [`new`]
- `stop_on_error` (default TRUE)
- `multi` one of 0, TF_COMMENT_MULTIPLE, TF_STRING_BACKTICK, TF_STRING_TRIPLE
- `multi_depth` (default 1) when `multi` is `TF_COMMENT_MULTIPLE`, the
  number of nested block comments open at the start of `code`, as returned
  by [`last_multiline_depth`]

**Returns:** Sequence of tokens

### tokenize_file

```euphoria
function tokenize_file(sequence fname, atom state = g_state, integer mode = io:PLAIN_TEXT)
```

Tokenize euphoria source code

**Parameters:**

- `fname` the file to be read and tokenized
- `state` (default g_state) the tokenizer returned by [`new`]
- `mode` the mode in which to open the file. One of: [`io:PLAIN_TEXT`] (default) or [`io:TEXT_MODE`].
  Note that for large files with Windows line endings, text mode may be much slower.
  See [`io:read_file`] for more information.

**Returns:** Sequence of tokens

## Debugging

### token_names

```euphoria
constant token_names
```

Sequence containing token names for debugging

`token_forms`

### show_tokens

```euphoria
procedure show_tokens(integer fh, sequence tokens)
```

Print token names and data for each token in `tokens` to the file handle `fh`

**Parameters:**

- `fh`: file handle to print information to
- `tokens`: token sequence to print

This does not take direct output from [`tokenize_string`] or [`tokenize_file`]. Instead
they take the first element of their return value, the token stream only.

**See also:** [`tokenize_string`], [`tokenize_file`]

[`io:PLAIN_TEXT`]: io.md#file-reading-and-writing
[`io:TEXT_MODE`]: io.md#file-reading-and-writing
[`io:read_file`]: io.md#read_file
[`last_multiline_depth`]: #last_multiline_depth
[`last_multiline_token`]: #last_multiline_token
[`new`]: #new
[`reset`]: #reset
[`std/io.e`]: io.md
[`tokenize_file`]: #tokenize_file
[`tokenize_string`]: #tokenize_string

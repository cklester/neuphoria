<!-- Made from include/euphoria/tokenize.e by source/make_library.neu: change the comments there -->
# Taking source code apart

```euphoria
include euphoria/tokenize.e
```

Its namespace is `tokenize`.

With it you also have [`std/io.e`].

This splits Neuphoria source code into tokens: words, numbers, texts and signs.

```euphoria
include euphoria/tokenize.e

sequence result = tokenize_string("count += 10 -- more")
for token in result[ET_TOKENS] do
    ? {token_names[token[TTYPE]], token[TDATA]}
end for
-- {"T_IDENTIFIER","count"}
-- {"T_PLUSEQ","+="}
-- {"T_NUMBER",10}
```

Comments, blanks and line ends are left out unless you ask for them: see [Choices](#choices). The code is not
checked, so you get tokens for a program with mistakes too.

- [What you get](#what-you-get)
- [Kinds of tokens](#kinds-of-tokens)
- [Forms of tokens](#forms-of-tokens)
- [A token](#a-token)
- [Errors](#errors): [`error_string`](#error_string)
- [States](#states): [`new`](#new), [`reset`](#reset)
- [Choices](#choices): [`keep_builtins`](#keep_builtins), [`keep_keywords`](#keep_keywords), [`keep_whitespace`](#keep_whitespace), [`keep_newlines`](#keep_newlines), [`keep_comments`](#keep_comments), [`return_literal_string`](#return_literal_string), [`string_strip_quotes`](#string_strip_quotes), [`string_numbers`](#string_numbers)
- [Line by line](#line-by-line): [`multiline_token`](#multiline_token), [`last_multiline_token`](#last_multiline_token), [`last_multiline_depth`](#last_multiline_depth)
- [Splitting](#splitting): [`tokenize_string`](#tokenize_string), [`tokenize_file`](#tokenize_file)
- [Showing tokens](#showing-tokens): [`token_names`](#token_names), [`token_forms`](#token_forms), [`show_tokens`](#show_tokens)

## What you get

`result[ET_TOKENS]` has the tokens. The others tell about an error:

| Name | Meaning |
| --- | --- |
| `ET_TOKENS` | the tokens, a sequence |
| `ET_ERROR` | 0, or one of the [errors](#errors) |
| `ET_ERR_LINE` | the line of the error |
| `ET_ERR_COLUMN` | the column of the error |

## Kinds of tokens

`token[TTYPE]` is one of these:

| Name | Meaning |
| --- | --- |
| `T_EOF` | the end. It is not in the list of tokens |
| `T_NULL` | not used |
| `T_SHBANG` | a first line that starts with `#!` |
| `T_NEWLINE` | the end of a line |
| `T_COMMENT` | a comment |
| `T_NUMBER` | a number |
| `T_CHAR` | a character between `'` |
| `T_STRING` | a text |
| `T_IDENTIFIER` | a name |
| `T_KEYWORD` | a word of the language |
| `T_DOUBLE_OPS` | the first of the signs of two characters |
| `T_PLUSEQ` | `+=` |
| `T_MINUSEQ` | `-=` |
| `T_MULTIPLYEQ` | `*=` |
| `T_DIVIDEEQ` | `/=` |
| `T_REMAINDEREQ` | `%=` |
| `T_LTEQ` | `<=` |
| `T_GTEQ` | `>=` |
| `T_NOTEQ` | `!=` |
| `T_CONCATEQ` | `&=` |
| `T_DELIMITER` | the first of the signs of one character |
| `T_PLUS` | `+` |
| `T_MINUS` | `-` |
| `T_MULTIPLY` | `*` |
| `T_DIVIDE` | `/` |
| `T_REMAINDER` | `%` |
| `T_LT` | `<` |
| `T_GT` | `>` |
| `T_NOT` | `!` |
| `T_CONCAT` | `&` |
| `T_SINGLE_OPS` | the first of the signs that no `=` can follow |
| `T_EQ` | `=` |
| `T_LPAREN` | `(` |
| `T_RPAREN` | `)` |
| `T_LBRACE` | `{` |
| `T_RBRACE` | `}` |
| `T_LBRACKET` | `[` |
| `T_RBRACKET` | `]` |
| `T_QPRINT` | `?` |
| `T_COMMA` | `,` |
| `T_PERIOD` | `.` |
| `T_COLON` | `:` |
| `T_DOLLAR` | `$` |
| `T_SLICE` | `..` |
| `T_WHITE` | blanks and tabs |
| `T_BUILTIN` | the name of a built-in routine or type |
| `T_TEXT` | a sign or letter that the language does not have |
| `T_ARROW` | `=>` |
| `T_SAME` | `==` |

## Forms of tokens

`token[TFORM]` is one of these for a number, a text or a comment, and otherwise -1:

| Name | Meaning |
| --- | --- |
| `TF_HEX` | a number such as `#FF` or `0xFF` |
| `TF_INT` | a number without a point |
| `TF_ATOM` | a number with a point or an exponent |
| `TF_STRING_SINGLE` | a text between `"` |
| `TF_STRING_TRIPLE` | a text between `"""` |
| `TF_STRING_BACKTICK` | a text between backquotes |
| `TF_STRING_HEX` | a text such as `x"41 42"` or `b"1 10"` |
| `TF_COMMENT_SINGLE` | a comment after `--` |
| `TF_COMMENT_MULTIPLE` | a comment between `/*` and `*/` |
| `TF_STRING_VALUES` | a text with values, such as `$"{name}"`. All of it is one token |

## A token

Each token is a sequence. `token[TTYPE]` tells what it is, and so on:

| Name | Meaning |
| --- | --- |
| `TTYPE` | the [kind](#kinds-of-tokens) |
| `TDATA` | the text or the value |
| `TLNUM` | the line, from 1 |
| `TLPOS` | the column, from 1 |
| `TFORM` | the [form](#forms-of-tokens) |

## Errors

`result[ET_ERROR]` is one of these:

| Name | Meaning |
| --- | --- |
| `ERR_NONE` | no error |
| `ERR_OPEN` | the file could not be read |
| `ERR_ESCAPE` | no such sign can follow a `\` |
| `ERR_EOL_CHAR` | the line ends after a `'` |
| `ERR_CLOSE_CHAR` | the second `'` is missing |
| `ERR_EOL_STRING` | the second `"` is missing |
| `ERR_HEX` | not used |
| `ERR_DECIMAL` | a point has no digit after it |
| `ERR_UNKNOWN` | something unknown |
| `ERR_EOF` | not used |
| `ERR_EOF_STRING` | a text such as `x"41` has no end |
| `ERR_HEX_STRING` | a text such as `x"41"` has something that is not a digit |

### error_string

```euphoria
function error_string(integer err)
```

Gives the words for an error.

**Parameters:**

- `err`: one of the [errors](#errors).

**Returns:** A text. It is empty if there is no such error.

## States

### new

```euphoria
function new()
```

Makes a state, which remembers the choices. You need one only to split code in two ways in the same program.

**Returns:** An atom, to give to the other routines.

### reset

```euphoria
procedure reset(atom state = g_state)
```

Makes all choices as they were at the start.

**Parameters:**

- `state`: a state made with [`new`]. By default the shared one.

## Choices

Each of these changes what you get from then on. `val` is 1 for yes, which is the default, or 0 for no.
`state` is a state made with [`new`], by default the one that all calls share.

### keep_builtins

```euphoria
procedure keep_builtins(integer val = 1, atom state = g_state)
```

Gives the names of built-in routines as `T_BUILTIN`. At the start they are `T_IDENTIFIER`, like other names.

### keep_keywords

```euphoria
procedure keep_keywords(integer val = 1, atom state = g_state)
```

Gives the words of the language as `T_KEYWORD`. That is so from the start: with 0 they are
`T_IDENTIFIER`.

### keep_whitespace

```euphoria
procedure keep_whitespace(integer val = 1, atom state = g_state)
```

Gives the blanks and tabs too, as `T_WHITE`. At the start they are left out.

### keep_newlines

```euphoria
procedure keep_newlines(integer val = 1, atom state = g_state)
```

Gives the line ends too, as `T_NEWLINE`. At the start they are left out.

### keep_comments

```euphoria
procedure keep_comments(integer val = 1, atom state = g_state)
```

Gives the comments too, as `T_COMMENT`. At the start they are left out.

### return_literal_string

```euphoria
procedure return_literal_string(integer val = 1, atom state = g_state)
```

Gives a text such as `x"41 42"` as it is in the code. At the start you get its value, here `"AB"`.

Other texts always come as they are in the code, so with `\n` as two characters.

### string_strip_quotes

```euphoria
procedure string_strip_quotes(integer val = 1, atom state = g_state)
```

Leaves out the quotes around texts and characters. That is so from the start: with 0 you get them too.

### string_numbers

```euphoria
procedure string_numbers(integer val = 1, atom state = g_state)
```

Gives numbers as the text that is in the code. At the start you get their value.

**Example:**

```euphoria
string_numbers()
sequence result = tokenize_string("#FF")
? result[ET_TOKENS][1][TDATA]      -- "#FF"
```

## Line by line

### multiline_token

```euphoria
type multiline_token(object mlt)
```

True for 0 and for what [`last_multiline_token`] can give.

### last_multiline_token

```euphoria
function last_multiline_token()
```

Tells if the last code ended in the middle of something that can have several lines.

**Returns:** 0, or what it was: `TF_COMMENT_MULTIPLE`, `TF_STRING_BACKTICK`, `TF_STRING_TRIPLE` or `TF_STRING_VALUES`.

For texts this only works after [`string_strip_quotes`]`(0)`, because without the quotes you could not see that
the end is missing.

**Example:**

```euphoria
tokenize_string("x = 1 /* start")
? last_multiline_token() = TF_COMMENT_MULTIPLE      -- 1
```

**See also:** [`last_multiline_depth`]

### last_multiline_depth

```euphoria
function last_multiline_depth()
```

Tells how many comments were still open at the end of the last code. Comments between `/*` and `*/` can be in
each other.

**Returns:** An integer: how many `*/` are missing.

## Splitting

### tokenize_string

```euphoria
function tokenize_string(sequence code, atom state = g_state, integer stop_on_error = TRUE, multiline_token multi = 0, integer multi_depth = 1)
```

Splits source code into tokens.

**Parameters:**

- `code`: the source code.
- `state`: a state made with [`new`]. By default all calls share one.
- `stop_on_error`: 1 to stop at an error, 0 to go on. The default is 1.
- `multi`: what the code starts in the middle of: what [`last_multiline_token`] gave after the code before
  it. The default is 0, for nothing.
- `multi_depth`: what [`last_multiline_depth`] gave after the code before it. The default is 1.

**Returns:** `{tokens, error, line, column}`. See [What you get](#what-you-get).

To go through a file line by line, as an editor does, give each call what the one before it left open.

**Example:**

```euphoria
sequence result = tokenize_string("x = 'ab")
? length(result[ET_TOKENS])              -- 2
? error_string(result[ET_ERROR])         -- "Expected a closing ' char"
```

**See also:** [`tokenize_file`]

### tokenize_file

```euphoria
function tokenize_file(sequence fname, atom state = g_state, integer mode = io:PLAIN_TEXT)
```

Splits the source code in a file into tokens.

**Parameters:**

- `fname`: the path of the file.
- `state`: a state made with [`new`]. By default all calls share one.
- `mode`: how to read the file, [`io:PLAIN_TEXT`] or [`io:TEXT_MODE`]. The default is [`io:PLAIN_TEXT`].

**Returns:** What [`tokenize_string`] does. If the file cannot be read, the error is `ERR_OPEN`.

## Showing tokens

### token_names

```euphoria
constant token_names
```

The names of the kinds of tokens: `token_names[T_NUMBER]` is `"T_NUMBER"`.

### token_forms

```euphoria
constant token_forms
```

The names of the forms of tokens: `token_forms[TF_HEX]` is `"TF_HEX"`.

### show_tokens

```euphoria
procedure show_tokens(integer fh, sequence tokens)
```

Writes a list of tokens, one on each line.

**Parameters:**

- `fh`: the file to write to, such as 1 for the screen.
- `tokens`: the tokens: what [`tokenize_string`] gives at `ET_TOKENS`.

[`io:PLAIN_TEXT`]: io.md#whole-files
[`io:TEXT_MODE`]: io.md#whole-files
[`last_multiline_depth`]: #last_multiline_depth
[`last_multiline_token`]: #last_multiline_token
[`new`]: #new
[`std/io.e`]: io.md
[`string_strip_quotes`]: #string_strip_quotes
[`tokenize_file`]: #tokenize_file
[`tokenize_string`]: #tokenize_string

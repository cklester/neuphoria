<!-- Made from include/std/regex.e by source/make_library.neu: change the comments there -->
# Regular expressions

```euphoria
include std/regex.e
```

Its namespace is `regex`.

A regular expression is a pattern for text: "some digits, then a minus, then two letters". With it
you can find, take apart, and change texts.

```euphoria
constant ORDER = regex:new(`([0-9]+)-([A-Z]{2})`)
? regex:has_match(ORDER, "order 1234-AB, please")       -- 1
? regex:matches(ORDER, "order 1234-AB, please")         -- {"1234-AB", "1234", "AB"}
? regex:find_replace(ORDER, "order 1234-AB", `\2/\1`)   -- "order AB/1234"
```

Write a pattern between backquotes, so that a `\` in it stays a `\`.

Many of these routines have names that others have too, such as `find` and `split`. Write `regex:`
before them.

Making a pattern takes time. Do it once, in a constant, and not in a loop.

To find a plain text, use [`match`](search.md#match). For patterns with only `*` and `?`, such as
names of files, see [`std/wildcard.e`].

- [What a pattern can have](#what-a-pattern-can-have)
- [Options](#options)
- [Errors](#errors): [`error_names`](#error_names)
- [Making a pattern](#making-a-pattern): [`regex`](#regex), [`option_spec`](#option_spec), [`option_spec_to_string`](#option_spec_to_string), [`error_to_string`](#error_to_string), [`new`](#new), [`error_message`](#error_message)
- [Help with patterns](#help-with-patterns): [`escape`](#escape), [`get_ovector_size`](#get_ovector_size)
- [Finding](#finding): [`find`](#find), [`find_all`](#find_all), [`has_match`](#has_match), [`is_match`](#is_match), [`matches`](#matches), [`all_matches`](#all_matches)
- [Splitting](#splitting): [`split`](#split), [`split_limit`](#split_limit)
- [Replacing](#replacing): [`find_replace`](#find_replace), [`find_replace_limit`](#find_replace_limit), [`find_replace_callback`](#find_replace_callback)

## What a pattern can have

| In the pattern | What it finds |
| --- | --- |
| `abc` | That text |
| `.` | Any character, except a new line |
| `[abc]`, `[a-z]` | One of these characters |
| `[^abc]` | One character that is not one of these |
| `\d`, `\w`, `\s` | A digit; a letter, digit or `_`; a space, tab or new line |
| `\D`, `\W`, `\S` | One character that is not one of those |
| `x*`, `x+`, `x?` | `x` any number of times; at least once; once or not at all |
| `x{3}`, `x{2,5}` | `x` 3 times; 2 to 5 times |
| `x*?`, `x+?` | The same, but as few as it can |
| `a\|b` | `a` or `b` |
| `(...)` | A group: its text is also in the result |
| `(?:...)` | A group that is not in the result |
| `^`, `$` | The start and the end of the text |
| `\b` | The start or the end of a word |
| `\.`, `\(`, `\\` | The character itself, as it has a meaning without the `\` |

Letters and digits are those of every language: `\d` also finds the digits of other scripts, and
`[0-9]` only ours.

This is the PCRE library. It can do much more: see
[the description of its patterns](https://www.pcre.org/original/doc/html/pcrepattern.html).

## Options

Most routines have a parameter `options`. Give one of these, or a sequence with more of them:
`{CASELESS, DOTALL}`.

Most are for [`new`]. `NOTBOL`, `NOTEOL`, `NOTEMPTY`, `PARTIAL` and `STRING_OFFSETS` are for the
other routines, and `ANCHORED` and the `NEWLINE_` ones are for both.

```euphoria
constant YES = regex:new("^yes$", {CASELESS, MULTILINE})
? regex:has_match(YES, "no\nYes\nno")      -- 1
```

| Name | Meaning |
| --- | --- |
| `DEFAULT` | no options |
| `CASELESS` | capitals and small letters are the same |
| `MULTILINE` | `^` and `$` also fit at the start and end of each line |
| `DOTALL` | `.` also fits a new line |
| `EXTENDED` | skips spaces, and what follows a `#`, so that a pattern can have comments |
| `ANCHORED` | has to fit at the position where it begins |
| `DOLLAR_ENDONLY` | `$` does not fit before a new line at the end of the text |
| `EXTRA` | a `\` before a letter without a meaning is an error |
| `NOTBOL` | `^` does not fit at the start of the text |
| `NOTEOL` | `$` does not fit at the end of the text |
| `UNGREEDY` | `*` and `+` take as few as they can, and `*?` and `+?` as many |
| `NOTEMPTY` | an empty text does not count |
| `UTF8` | has no effect |
| `NO_AUTO_CAPTURE` | only groups with a name, `(?<name>...)`, are in the result |
| `NO_UTF8_CHECK` | has no effect |
| `AUTO_CALLOUT` | has no effect |
| `PARTIAL` | gives `ERROR_PARTIAL` if the text ends before the pattern does |
| `DFA_SHORTEST` | not used |
| `DFA_RESTART` | not used |
| `FIRSTLINE` | has to begin in the first line |
| `DUPNAMES` | two groups can have the same name |
| `NEWLINE_CR` | a line ends with a carriage return |
| `NEWLINE_LF` | a line ends with a new line |
| `NEWLINE_CRLF` | a line ends with both |
| `NEWLINE_ANY` | a line ends with any of these, or one of Unicode |
| `NEWLINE_ANYCRLF` | a line ends with any of the first three |
| `BSR_ANYCRLF` | `\R` fits only those three |
| `BSR_UNICODE` | `\R` fits every end of a line in Unicode |
| `STRING_OFFSETS` | for [`matches`] and [`all_matches`]: gives the positions too |

## Errors

[`find`](#find) gives one of these numbers if it finds nothing. [`error_to_string`] gives the
name. Only those with a meaning in the table matter to a program.

| Name | Meaning |
| --- | --- |
| `ERROR_NOMATCH` | nothing fits |
| `ERROR_NULL` | not a pattern that [`new`] has made |
| `ERROR_BADOPTION` | an option that is not for this routine |
| `ERROR_BADMAGIC` |  |
| `ERROR_UNKNOWN_OPCODE` |  |
| `ERROR_UNKNOWN_NODE` |  |
| `ERROR_NOMEMORY` | there is not enough memory |
| `ERROR_NOSUBSTRING` |  |
| `ERROR_MATCHLIMIT` | gave up, as there are too many ways to try |
| `ERROR_CALLOUT` |  |
| `ERROR_BADUTF8` |  |
| `ERROR_BADUTF8_OFFSET` |  |
| `ERROR_PARTIAL` | see `PARTIAL` |
| `ERROR_BADPARTIAL` |  |
| `ERROR_INTERNAL` |  |
| `ERROR_BADCOUNT` |  |
| `ERROR_DFA_UITEM` |  |
| `ERROR_DFA_UCOND` |  |
| `ERROR_DFA_UMLIMIT` |  |
| `ERROR_DFA_WSSIZE` |  |
| `ERROR_DFA_RECURSE` |  |
| `ERROR_RECURSIONLIMIT` | gave up, as the pattern goes too deep |
| `ERROR_NULLWSLIMIT` |  |
| `ERROR_BADNEWLINE` |  |
| `ERROR_BADOFFSET` | `from` is not a position in the text |
| `ERROR_SHORTUTF8` |  |
| `ERROR_SHORTUTF16` |  |
| `ERROR_RECURSELOOP` |  |
| `ERROR_JIT_STACKLIMIT` |  |
| `ERROR_BADMODE` |  |
| `ERROR_BADENDIANNESS` |  |
| `ERROR_DFA_BADRESTART` |  |
| `ERROR_JIT_BADOPTION` |  |
| `ERROR_BADLENGTH` |  |
| `ERROR_UNSET` |  |

### error_names

```euphoria
constant error_names
```

All errors with their names: `{{number, name}, ...}`

## Making a pattern

### regex

```euphoria
type regex(object o)
```

A variable of this type holds a pattern that [`new`] has made. It takes any sequence, but not the 0
that [`new`] gives for a wrong pattern.

### option_spec

```euphoria
type option_spec(object o)
```

The type of `options`: a number, or a sequence of them. See [Options](#options).

### option_spec_to_string

```euphoria
function option_spec_to_string(option_spec o)
```

Gives the names of options, to show them while you look for an error.

**Parameters:**

- `o`: the options

**Example:**

```euphoria
? regex:option_spec_to_string(CASELESS)      -- {"CASELESS"}
```

### error_to_string

```euphoria
function error_to_string(integer i)
```

Gives the name of an error number.

**Parameters:**

- `i`: the number, such as from [`find`](#find)

**Example:**

```euphoria
? regex:error_to_string(-1)      -- "ERROR_NOMATCH"
```

**See also:** [`error_message`]

### new

```euphoria
function new(string pattern, option_spec options=DEFAULT)
```

Makes a pattern that the other routines can use.

**Parameters:**

- `pattern`: the pattern, as a text
- `options`: see [Options](#options)

**Returns:** The pattern, or 0 if there is an error in it: see [`error_message`].

**Example:**

```euphoria
constant WORD = regex:new(`[a-z]+`, CASELESS)
? regex:matches(WORD, "12 Apples")      -- {"Apples"}
```

**See also:** [`error_message`], [`escape`]

### error_message

```euphoria
function error_message(object re)
```

Tells what is wrong with a pattern.

**Parameters:**

- `re`: the 0 that [`new`] gave

**Returns:** A text, or 0 if there is no error.

**Example:**

```euphoria
object pattern = regex:new("[a-z")
if atom(pattern) then
    printf(1, "Wrong pattern: %s\n", {regex:error_message(pattern)})
end if
```

**See also:** [`new`]

## Help with patterns

### escape

```euphoria
function escape(string s)
```

Puts a `\` before each character that has a meaning in a pattern. Use it for a text that someone
has typed, to find exactly that.

**Parameters:**

- `s`: the text

**Example:**

```euphoria
? regex:escape("$5.00")      -- `\$5\.00`
```

**See also:** [`new`]

### get_ovector_size

```euphoria
function get_ovector_size(regex ex, integer maxsize=0)
```

Gives the number of groups in a pattern.

**Parameters:**

- `ex`: the pattern
- `maxsize`: the highest number that you want back, or 0 for no limit

**Example:**

```euphoria
? regex:get_ovector_size(regex:new(`(\d+)-(\d+)`))      -- 2
```

## Finding

### find

```euphoria
function find(regex re, string haystack, integer from=1, option_spec options=DEFAULT, integer size = get_ovector_size(re, 30))
```

Finds the first place that fits, and gives its position. If you want the text, use [`matches`].

**Parameters:**

- `re`: the pattern
- `haystack`: the text to look in
- `from`: the position to begin at
- `options`: see [Options](#options)
- `size`: how many groups you want at most. Leave it out

**Returns:** A sequence of `{first, last}`: one for the whole, and then one for each group. If nothing fits, it
is a number below 0: mostly -1, `ERROR_NOMATCH`. So test it with `sequence`, not with `if` alone.

A group that took no part has `{0, 0}`. If no group after it took part either, it is left out.

**Example:**

```euphoria
constant PERSON = regex:new(`([A-Za-z]+) ([0-9]+)`)
? regex:find(PERSON, "John 20")      -- {{1, 7}, {1, 4}, {6, 7}}
? regex:find(PERSON, "John")         -- -1
```

**See also:** [`find_all`], [`matches`], [`has_match`]

### find_all

```euphoria
function find_all(regex re, string haystack, integer from=1, option_spec options=DEFAULT, integer size = get_ovector_size(re, 30))
```

Finds all places that fit, and gives their positions.

**Parameters:**

- `re`: the pattern
- `haystack`: the text to look in
- `from`: the position to begin at
- `options`: see [Options](#options)
- `size`: how many groups you want at most. Leave it out

**Returns:** A sequence with for each place what [`find`](#find) gives. It is empty if nothing fits.

**Example:**

```euphoria
? regex:find_all(regex:new("[0-9]+"), "10 20 30")
-- {{{1, 2}}, {{4, 5}}, {{7, 8}}}
```

**See also:** [`all_matches`], [`find`](#find)

### has_match

```euphoria
function has_match(regex re, string haystack, integer from=1, option_spec options=DEFAULT)
```

Says whether the pattern fits somewhere in a text.

**Parameters:**

- `re`: the pattern
- `haystack`: the text
- `from`: the position to begin at
- `options`: see [Options](#options)

**Returns:** 1 or 0.

**Example:**

```euphoria
? regex:has_match(regex:new("[0-9]"), "room 12")      -- 1
```

**See also:** [`is_match`], [`find`](#find)

### is_match

```euphoria
function is_match(regex re, string haystack, integer from=1, option_spec options=DEFAULT)
```

Says whether the pattern fits the whole text.

**Parameters:**

- `re`: the pattern
- `haystack`: the text
- `from`: the position to begin at
- `options`: see [Options](#options)

**Returns:** 1 or 0.

It looks only at the first way in which the pattern fits. With alternatives, that can be too short.
Put the pattern between `^(?:` and `)$` to be sure.

**Example:**

```euphoria
? regex:is_match(regex:new("[0-9]+"), "12")                 -- 1
? regex:is_match(regex:new("[0-9]+"), "room 12")            -- 0
? regex:is_match(regex:new("car|carpet"), "carpet")         -- 0
? regex:is_match(regex:new("^(?:car|carpet)$"), "carpet")   -- 1
```

**See also:** [`has_match`]

### matches

```euphoria
function matches(regex re, string haystack, integer from=1, option_spec options=DEFAULT)
```

Finds the first place that fits, and gives its text.

**Parameters:**

- `re`: the pattern
- `haystack`: the text to look in
- `from`: the position to begin at
- `options`: see [Options](#options). With `STRING_OFFSETS` you get the positions too

**Returns:** A sequence with the whole text that fits, and then the text of each group. If nothing fits, it is
-1, `ERROR_NOMATCH`.

With `STRING_OFFSETS`, each of them is `{text, first, last}`.

A group that took no part is an empty text. If no group after it took part either, it is left out.

**Example:**

```euphoria
constant NAME = regex:new("([A-Z][a-z]+) ([A-Z][a-z]+)")
? regex:matches(NAME, "John Doe and Jane Doe")      -- {"John Doe", "John", "Doe"}
? regex:matches(NAME, "John Doe", 1, STRING_OFFSETS)
-- {{"John Doe", 1, 8}, {"John", 1, 4}, {"Doe", 6, 8}}
```

**See also:** [`all_matches`], [`find`](#find)

### all_matches

```euphoria
function all_matches(regex re, string haystack, integer from=1, option_spec options=DEFAULT)
```

Finds all places that fit, and gives their texts.

**Parameters:**

- `re`: the pattern
- `haystack`: the text to look in
- `from`: the position to begin at
- `options`: see [Options](#options). With `STRING_OFFSETS` you get the positions too

**Returns:** A sequence with for each place what [`matches`] gives. If nothing fits, it is -1, `ERROR_NOMATCH`.

**Example:**

```euphoria
constant NAME = regex:new("([A-Z][a-z]+) ([A-Z][a-z]+)")
? regex:all_matches(NAME, "John Doe and Jane Roe")
-- {{"John Doe", "John", "Doe"}, {"Jane Roe", "Jane", "Roe"}}
```

**See also:** [`matches`], [`find_all`]

## Splitting

### split

```euphoria
function split(regex re, string text, integer from=1, option_spec options=DEFAULT)
```

Cuts a text at each place that fits.

**Parameters:**

- `re`: the pattern of what stands between the pieces
- `text`: the text to cut
- `from`: the position to begin looking at
- `options`: see [Options](#options)

**Returns:** A sequence with the pieces. If nothing fits, it has only the whole text.

**Example:**

```euphoria
? regex:split(regex:new(`,\s*`), "red, blue,green")      -- {"red", "blue", "green"}
? regex:split(regex:new(","), ",a,")                     -- {"", "a", ""}
```

**See also:** [`split_limit`], [`stdseq:split`]

### split_limit

```euphoria
function split_limit(regex re, string text, integer limit=0, integer from=1, option_spec options=DEFAULT)
```

Does the same as [`split`], but cuts not more than a number of times.

**Parameters:**

- `re`: the pattern of what stands between the pieces
- `text`: the text to cut
- `limit`: how many times, or 0 for no limit
- `from`: the position to begin looking at
- `options`: see [Options](#options)

**Returns:** A sequence with the pieces. The last one is the rest.

**Example:**

```euphoria
? regex:split_limit(regex:new(","), "a,b,c", 1)      -- {"a", "b,c"}
```

**See also:** [`split`]

## Replacing

### find_replace

```euphoria
function find_replace(regex ex, string text, sequence replacement, integer from=1, option_spec options=DEFAULT)
```

Puts another text in each place that fits.

**Parameters:**

- `ex`: the pattern
- `text`: the text to change
- `replacement`: what to put there. The table shows what it can have
- `from`: the position to begin at
- `options`: see [Options](#options)

**Returns:** The new text.

| In the replacement | What comes there |
| --- | --- |
| `\0` | All that was found |
| `\1` to `\9` | The text of that group |
| `\u`, `\l` | The next character as a capital, or as a small letter |
| `\U`, `\L` | All as capitals, or as small letters, up to `\E` or `\e` |
| `\n`, `\r`, `\t` | A new line, a carriage return, a tab |
| `\\` | A `\` |

**Example:**

```euphoria
? regex:find_replace(regex:new(`\d+`), "room 12", `[\0]`)
-- "room [12]"
? regex:find_replace(regex:new(`(\w+)\.(\w+)`), "notes.txt", `\u\1, \U\2\E file`)
-- "Notes, TXT file"
```

**See also:** [`find_replace_limit`], [`find_replace_callback`]

### find_replace_limit

```euphoria
function find_replace_limit(regex ex, string text, sequence replacement, integer limit, integer from=1, option_spec options=DEFAULT)
```

Does the same as [`find_replace`], but not more than a number of times.

**Parameters:**

- `ex`: the pattern
- `text`: the text to change
- `replacement`: what to put there, as for [`find_replace`]
- `limit`: how many times. With 0 it changes nothing, and with -1 there is no limit
- `from`: the position to begin at
- `options`: see [Options](#options)

**Example:**

```euphoria
? regex:find_replace_limit(regex:new("b"), "abcb", "X", 1)      -- "aXcb"
```

**See also:** [`find_replace`]

### find_replace_callback

```euphoria
function find_replace_callback(regex ex, string text, object rid, integer limit=0, integer from=1, option_spec options=DEFAULT)
```

Calls a function of yours for each place that fits, and puts there what it returns.

**Parameters:**

- `ex`: the pattern
- `text`: the text to change
- `rid`: the function. It gets one sequence: the whole text that fits, and then the text of each
  group, or 0 for a group that took no part. It returns the new text
- `limit`: how many times, or 0 for no limit
- `from`: the position to begin at
- `options`: see [Options](#options)

**Example:**

```euphoria
include std/convert.e

function double(sequence found)
    return sprintf("%d", 2 * to_number(found[1]))
end function

? regex:find_replace_callback(regex:new("[0-9]+"), "3 eggs, 50 g sugar", double)
-- "6 eggs, 100 g sugar"
```

**See also:** [`find_replace`]

[`all_matches`]: #all_matches
[`error_message`]: #error_message
[`error_to_string`]: #error_to_string
[`escape`]: #escape
[`find_all`]: #find_all
[`find_replace_callback`]: #find_replace_callback
[`find_replace_limit`]: #find_replace_limit
[`find_replace`]: #find_replace
[`has_match`]: #has_match
[`is_match`]: #is_match
[`matches`]: #matches
[`new`]: #new
[`split_limit`]: #split_limit
[`split`]: #split
[`std/wildcard.e`]: wildcard.md
[`stdseq:split`]: sequence.md#split

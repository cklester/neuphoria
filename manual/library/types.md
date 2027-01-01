<!-- Made from include/std/types.e by source/make_library.neu: change the comments there -->
# More types

```euphoria
include std/types.e
```

Its namespace is `types`.

## OBJ_UNASSIGNED

```euphoria
constant OBJ_UNASSIGNED
```

Object not assigned

## OBJ_INTEGER

```euphoria
constant OBJ_INTEGER
```

Object is integer

## OBJ_ATOM

```euphoria
constant OBJ_ATOM
```

Object is atom

## OBJ_SEQUENCE

```euphoria
constant OBJ_SEQUENCE
```

Object is sequence

## OBJ_MAP

```euphoria
constant OBJ_MAP
```

Object is map

## OBJ_ROUTINE

```euphoria
constant OBJ_ROUTINE
```

Object is a function or a procedure

## object

```euphoria
type object(object x)
```

Returns information about the object type of the supplied argument `x`.

**Returns:**

- An integer,
  - `OBJ_UNASSIGNED` if `x` has not been assigned anything yet.
  - `OBJ_INTEGER` if `x` holds an integer value.
  - `OBJ_ATOM` if `x` holds a number that is not an integer.
  - `OBJ_SEQUENCE` if `x` holds a sequence value.
  - `OBJ_MAP` if `x` holds a map.
  - `OBJ_ROUTINE` if `x` holds a function or a procedure.

**Example:**

```euphoria
? object(1) --> OBJ_INTEGER
? object(1.1) --> OBJ_ATOM
? object("1") --> OBJ_SEQUENCE
object x
? object(x) --> OBJ_UNASSIGNED
```

**See also:** [`sequence`], [`integer`], [`atom`]

## integer

```euphoria
type integer(object x)
```

Tests the supplied argument `x` to see if it is an integer or not.

**Returns:**

- An integer.
  - 1 if `x` is an integer.
  - 0 if `x` is not an integer.

**Example:**

```euphoria
? integer(1) --> 1
? integer(1.1) --> 0
? integer("1") --> 0
```

**See also:** [`sequence`], [`object`], [`atom`]

## atom

```euphoria
type atom(object x)
```

Tests the supplied argument `x` to see if it is an atom or not.

**Returns:**

- An integer,
  - 1 if `x` is an atom.
  - 0 if `x` is not an atom.

**Example:**

```euphoria
? atom(1) --> 1
? atom(1.1) --> 1
? atom("1") --> 0
```

**See also:** [`sequence`], [`object`], [`integer`]

## sequence

```euphoria
type sequence( object x)
```

Tests the supplied argument `x` to see if it is a sequence or not.

**Returns:**

- An integer,
  - 1 if `x` is a sequence.
  - 0 if `x` is not an sequence.

**Example:**

```euphoria
? sequence(1) --> 0
? sequence({1}) --> 1
? sequence("1") --> 1
```

**See also:** [`integer`], [`object`], [`atom`]

## FALSE

```euphoria
constant FALSE
```

Boolean FALSE value

## TRUE

```euphoria
constant TRUE
```

Boolean TRUE value

- [Predefined Character Sets](#predefined-character-sets)
- [Support Functions](#support-functions): [`char_test`](#char_test), [`set_default_charsets`](#set_default_charsets), [`get_charsets`](#get_charsets), [`set_charsets`](#set_charsets)
- [Types](#types): [`boolean`](#boolean), [`t_boolean`](#t_boolean), [`t_alnum`](#t_alnum), [`t_identifier`](#t_identifier), [`t_alpha`](#t_alpha), [`t_ascii`](#t_ascii), [`t_cntrl`](#t_cntrl), [`t_digit`](#t_digit), [`t_graph`](#t_graph), [`t_specword`](#t_specword), [`t_bytearray`](#t_bytearray), [`t_lower`](#t_lower), [`t_print`](#t_print), [`t_display`](#t_display), [`t_punct`](#t_punct), [`t_space`](#t_space), [`t_upper`](#t_upper), [`t_xdigit`](#t_xdigit), [`t_vowel`](#t_vowel), [`t_consonant`](#t_consonant), [`integer_array`](#integer_array), [`t_text`](#t_text), [`number_array`](#number_array), [`sequence_array`](#sequence_array), [`ascii_string`](#ascii_string), [`all_characters`](#all_characters), [`cstring`](#cstring), [`INVALID_ROUTINE_ID`](#invalid_routine_id), [`NO_ROUTINE_ID`](#no_routine_id), [`t_integer32`](#t_integer32)

## Predefined Character Sets

Letters, capitals, small letters and what can be shown are those of every alphabet:
`t_alpha("Ж中")` is TRUE. Digits, punctuation, white space, vowels, consonants and
the characters of a [`t_identifier`] are those of ASCII. If a program defines a set itself with
[`set_charsets`], the set has only what the program gives.

`CS_FIRST`, `CS_Consonant`, `CS_Vowel`, `CS_Hexadecimal`, `CS_Whitespace`, `CS_Punctuation`, `CS_Printable`, `CS_Displayable`, `CS_Lowercase`, `CS_Uppercase`, `CS_Alphanumeric`, `CS_Identifier`, `CS_Alphabetic`, `CS_ASCII`, `CS_Control`, `CS_Digit`, `CS_Graphic`, `CS_Bytes`, `CS_SpecWord`, `CS_Boolean`, `CS_LAST`

## Support Functions

### char_test

```euphoria
function char_test(object test_data, sequence char_set)
```

Determines whether one or more characters are in a given character set.

**Parameters:**

- `test_data`: an object to test, either a character or a string
- `char_set`: a sequence, either a list of allowable characters, or a list of pairs representing allowable ranges.

**Returns:** An integer, 1 if all characters are allowed, else 0.

`pCharset` is either a simple sequence of characters (such as `"qwertyuiop[]\"`)
or a sequence of character pairs, which represent allowable ranges
of characters. For example  Alphabetic is defined as `{{'a','z'}, {'A', 'Z'}}`.

To add an isolated character to a character set which is defined using ranges, present it as a range of length 1, like in `{%,%}`.

**Example:**

```euphoria
char_test("ABCD", {{'A', 'D'}})
-- TRUE, every char is in the range 'A' to 'D'

char_test("ABCD", {{'A', 'C'}})
-- FALSE, not every char is in the range 'A' to 'C'

char_test("Harry", {{'a', 'z'}, {'D', 'J'}})
-- TRUE, every char is either in the range 'a' to 'z',
--       or in the range 'D' to 'J'

char_test("Potter", "novel")
-- FALSE, not every character is in the set 'n', 'o', 'v', 'e', 'l'
```

### set_default_charsets

```euphoria
procedure set_default_charsets()
```

Sets all the defined character sets to their default definitions.

**Example:**

```euphoria
set_default_charsets()
```

### get_charsets

```euphoria
function get_charsets()
```

Gets the definition for each of the defined character sets.

**Returns:** A sequence, of pairs. The first element of each pair
is the character set id ( such as `CS_Whitespace` ) and the second is the definition
of that character set.

This is the same format required for the [`set_charsets`] routine.

**Example:**

```euphoria
sequence sets
sets = get_charsets()
```

**See also:** [`set_charsets`], [`set_default_charsets`]

### set_charsets

```euphoria
procedure set_charsets(sequence charset_list)
```

Sets the definition for one or more defined character sets.

**Parameters:**

- `charset_list`: a sequence of zero or more character set definitions.

`charset_list` must be a sequence of pairs. The first element of each pair
is the character set id (such as `CS_Whitespace`) and the second is the definition
of that character set.

This is the same format returned by the [`get_charsets`] routine.

You cannot create new character sets using this routine.

**Example:**

```euphoria
set_charsets({{CS_Whitespace, " \t"}})
t_space('\n') --> FALSE

t_specword('$') --> FALSE
set_charsets({{CS_SpecWord, "_-#$%"}})
t_specword('$') --> TRUE
```

**See also:** [`get_charsets`]

## Types

### boolean

```euphoria
type boolean(object test_data)
```

Test for an integer boolean.

**Returns:** Returns TRUE if argument is 1 or 0

Returns FALSE if the argument is anything else other than 1 or 0.

**Example:**

```euphoria
boolean(-1)            -- FALSE
boolean(0)             -- TRUE
boolean(1)             -- TRUE
boolean(1.234)         -- FALSE
boolean('A')           -- FALSE
boolean('9')           -- FALSE
boolean('?')           -- FALSE
boolean("abc")         -- FALSE
boolean("ab3")         -- FALSE
boolean({1,2,"abc"})   -- FALSE
boolean({1, 2, 9.7)    -- FALSE
boolean({})            -- FALSE (empty sequence)
```

### t_boolean

```euphoria
type t_boolean(object test_data)
```

Tests elements for boolean.

**Returns:** Returns TRUE if argument is boolean (1 or 0) or if every element of
the argument is boolean.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-boolean elements

**Example:**

```euphoria
t_boolean(-1)            -- FALSE
t_boolean(0)             -- TRUE
t_boolean(1)             -- TRUE
t_boolean({1, 1, 0})     -- TRUE
t_boolean({1, 1, 9.7})    -- FALSE
t_boolean({})            -- FALSE (empty sequence)
```

### t_alnum

```euphoria
type t_alnum(object test_data)
```

Tests for  alphanumeric character.

**Returns:** Returns TRUE if argument is an alphanumeric character or if every element of
the argument is an alphanumeric character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-alphanumeric elements

**Example:**

```euphoria
t_alnum(-1)            -- FALSE
t_alnum(0)             -- FALSE
t_alnum(1)             -- FALSE
t_alnum(1.234)         -- FALSE
t_alnum('A')           -- TRUE
t_alnum('9')           -- TRUE
t_alnum('?')           -- FALSE
t_alnum("abc")         -- TRUE (every element is alphabetic or a digit)
t_alnum("ab3")         -- TRUE
t_alnum({1, 2, "abc"}) -- FALSE (contains a sequence)
t_alnum({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_alnum({})            -- FALSE (empty sequence)
```

### t_identifier

```euphoria
type t_identifier(object test_data)
```

Tests string if it is an valid identifier.

**Returns:** Returns TRUE if argument is an alphanumeric character or if every element of
the argument is an alphanumeric character and that the first character is not
numeric and the whole group of characters are not all numeric.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-alphanumeric elements

**Example:**

```euphoria
t_identifier(-1)            -- FALSE
t_identifier(0)             -- FALSE
t_identifier(1)             -- FALSE
t_identifier(1.234)         -- FALSE
t_identifier('A')           -- TRUE
t_identifier('9')           -- FALSE
t_identifier('?')           -- FALSE
t_identifier("abc")         -- TRUE (every element is alphabetic or a digit)
t_identifier("ab3")         -- TRUE
t_identifier("ab_3")        -- TRUE (underscore is allowed)
t_identifier("1abc")        -- FALSE (identifier cannot start with a number)
t_identifier("102")         -- FALSE (identifier cannot be all numeric)
t_identifier({1, 2, "abc"}) -- FALSE (contains a sequence)
t_identifier({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_identifier({})            -- FALSE (empty sequence)
```

### t_alpha

```euphoria
type t_alpha(object test_data)
```

Tests for alphabetic characters.

**Returns:** Returns TRUE if argument is an alphabetic character or if every element of
the argument is an alphabetic character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-alphabetic elements

**Example:**

```euphoria
t_alpha(-1)            -- FALSE
t_alpha(0)             -- FALSE
t_alpha(1)             -- FALSE
t_alpha(1.234)         -- FALSE
t_alpha('A')           -- TRUE
t_alpha('9')           -- FALSE
t_alpha('?')           -- FALSE
t_alpha("abc")         -- TRUE (every element is alphabetic)
t_alpha("ab3")         -- FALSE
t_alpha({1, 2, "abc"}) -- FALSE (contains a sequence)
t_alpha({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_alpha({})            -- FALSE (empty sequence)
```

### t_ascii

```euphoria
type t_ascii(object test_data)
```

Tests for ASCII characters.

**Returns:** Returns TRUE if argument is an ASCII character or if every element of
the argument is an ASCII character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-ASCII elements

**Example:**

```euphoria
t_ascii(-1)            -- FALSE
t_ascii(0)             -- TRUE
t_ascii(1)             -- TRUE
t_ascii(1.234)         -- FALSE
t_ascii('A')           -- TRUE
t_ascii('9')           -- TRUE
t_ascii('?')           -- TRUE
t_ascii("abc")         -- TRUE (every element is ascii)
t_ascii("ab3")         -- TRUE
t_ascii({1, 2, "abc"}) -- FALSE (contains a sequence)
t_ascii({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_ascii({})            -- FALSE (empty sequence)
```

### t_cntrl

```euphoria
type t_cntrl(object test_data)
```

Tests for control characters.

**Returns:** Returns TRUE if argument is an Control character or if every element of
the argument is an Control character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-Control elements

**Example:**

```euphoria
t_cntrl(-1)            -- FALSE
t_cntrl(0)             -- TRUE
t_cntrl(1)             -- TRUE
t_cntrl(1.234)         -- FALSE
t_cntrl('A')           -- FALSE
t_cntrl('9')           -- FALSE
t_cntrl('?')           -- FALSE
t_cntrl("abc")         -- FALSE (every element is ascii)
t_cntrl("ab3")         -- FALSE
t_cntrl({1, 2, "abc"}) -- FALSE (contains a sequence)
t_cntrl({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_cntrl({1, 2, 'a'})    -- FALSE (contains a non-control)
t_cntrl({})            -- FALSE (empty sequence)
```

### t_digit

```euphoria
type t_digit(object test_data)
```

Tests for digits.

**Returns:** Returns TRUE if argument is an digit character or if every element of
the argument is an digit character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-digits

**Example:**

```euphoria
t_digit(-1)            -- FALSE
t_digit(0)             -- FALSE
t_digit(1)             -- FALSE
t_digit(1.234)         -- FALSE
t_digit('A')           -- FALSE
t_digit('9')           -- TRUE
t_digit('?')           -- FALSE
t_digit("abc")         -- FALSE
t_digit("ab3")         -- FALSE
t_digit("123")         -- TRUE
t_digit({1, 2, "abc"}) -- FALSE (contains a sequence)
t_digit({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_digit({1, 2, 'a'})    -- FALSE (contains a non-digit)
t_digit({})            -- FALSE (empty sequence)
```

### t_graph

```euphoria
type t_graph(object test_data)
```

Test for glyphs (printable) characters.

**Returns:** Returns TRUE if argument is a glyph character or if every element of
the argument is a glyph character. (One that is visible when displayed)

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-glyph

**Example:**

```euphoria
t_graph(-1)            -- FALSE
t_graph(0)             -- FALSE
t_graph(1)             -- FALSE
t_graph(1.234)         -- FALSE
t_graph('A')           -- TRUE
t_graph('9')           -- TRUE
t_graph('?')           -- TRUE
t_graph(' ')           -- FALSE
t_graph("abc")         -- TRUE
t_graph("ab3")         -- TRUE
t_graph("123")         -- TRUE
t_graph({1, 2, "abc"}) -- FALSE (contains a sequence)
t_graph({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_graph({1, 2, 'a'})    -- FALSE (control chars (1,2) don't have glyphs)
t_graph({})            -- FALSE (empty sequence)
```

### t_specword

```euphoria
type t_specword(object test_data)
```

Tests for a special word character.

**Returns:** Returns TRUE if argument is a special word character or if every element of
the argument is a special word character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-special-word characters.

A *special word character* is any character that is not normally part of
a word but in certain cases may be considered. This is most commonly used
when looking for words in programming source code which allows an underscore
as a word character.

**Example:**

```euphoria
t_specword(-1)            -- FALSE
t_specword(0)             -- FALSE
t_specword(1)             -- FALSE
t_specword(1.234)         -- FALSE
t_specword('A')           -- FALSE
t_specword('9')           -- FALSE
t_specword('?')           -- FALSE
t_specword('_')           -- TRUE
t_specword("abc")         -- FALSE
t_specword("ab3")         -- FALSE
t_specword("123")         -- FALSE
t_specword({1, 2, "abc"}) -- FALSE (contains a sequence)
t_specword({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_specword({1, 2, 'a'})    -- FALSE (control chars (1,2) don't have glyphs)
t_specword({})            -- FALSE (empty sequence)
```

### t_bytearray

```euphoria
type t_bytearray(object test_data)
```

Tests for bytes.

**Returns:** Returns TRUE if argument is a byte or if every element of
the argument is a byte. (Integers from 0 to 255)

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-byte

**Example:**

```euphoria
t_bytearray(-1)            -- FALSE (contains value less than zero)
t_bytearray(0)             -- TRUE
t_bytearray(1)             -- TRUE
t_bytearray(10)            -- TRUE
t_bytearray(100)           -- TRUE
t_bytearray(1000)          -- FALSE (greater than 255)
t_bytearray(1.234)         -- FALSE (contains a floating number)
t_bytearray('A')           -- TRUE
t_bytearray('9')           -- TRUE
t_bytearray('?')           -- TRUE
t_bytearray(' ')           -- TRUE
t_bytearray("abc")         -- TRUE
t_bytearray("ab3")         -- TRUE
t_bytearray("123")         -- TRUE
t_bytearray({1, 2, "abc"}) -- FALSE (contains a sequence)
t_bytearray({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_bytearray({1, 2, 'a'})    -- TRUE
t_bytearray({})            -- FALSE (empty sequence)
```

### t_lower

```euphoria
type t_lower(object test_data)
```

Tests for lowercase characters.

**Returns:** Returns TRUE if argument is a lowercase character or if every element of
the argument is an lowercase character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-lowercase

**Example:**

```euphoria
t_lower(-1)            -- FALSE
t_lower(0)             -- FALSE
t_lower(1)             -- FALSE
t_lower(1.234)         -- FALSE
t_lower('A')           -- FALSE
t_lower('9')           -- FALSE
t_lower('?')           -- FALSE
t_lower("abc")         -- TRUE
t_lower("ab3")         -- FALSE
t_lower("123")         -- TRUE
t_lower({1, 2, "abc"}) -- FALSE (contains a sequence)
t_lower({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_lower({1, 2, 'a'})    -- FALSE (contains a non-digit)
t_lower({})            -- FALSE (empty sequence)
```

### t_print

```euphoria
type t_print(object test_data)
```

Tests for ASCII glyph characters.

**Returns:** Returns TRUE if argument is a character that has an ASCII glyph or if every element of
the argument is a character that has an ASCII glyph.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains characters that do not have an ASCII glyph.

**Example:**

```euphoria
t_print(-1)            -- FALSE
t_print(0)             -- FALSE
t_print(1)             -- FALSE
t_print(1.234)         -- FALSE
t_print('A')           -- TRUE
t_print('9')           -- TRUE
t_print('?')           -- TRUE
t_print("abc")         -- TRUE
t_print("ab3")         -- TRUE
t_print("123")         -- TRUE
t_print("123 ")        -- FALSE (contains a space)
t_print("123\n")       -- FALSE (contains a new-line)
t_print({1, 2, "abc"}) -- FALSE (contains a sequence)
t_print({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_print({1, 2, 'a'})    -- FALSE
t_print({})            -- FALSE (empty sequence)
```

### t_display

```euphoria
type t_display(object test_data)
```

Tests for printable characters.

**Returns:** Returns TRUE if argument is a character that can be displayed or if every element of
the argument is a character that can be displayed.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains characters that cannot be displayed.

**Example:**

```euphoria
t_display(-1)            -- FALSE
t_display(0)             -- FALSE
t_display(1)             -- FALSE
t_display(1.234)         -- FALSE
t_display('A')           -- TRUE
t_display('9')           -- TRUE
t_display('?')           -- TRUE
t_display("abc")         -- TRUE
t_display("ab3")         -- TRUE
t_display("123")         -- TRUE
t_display("123 ")        -- TRUE
t_display("123\n")       -- TRUE
t_display({1, 2, "abc"}) -- FALSE (contains a sequence)
t_display({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_display({1, 2, 'a'})    -- FALSE
t_display({})            -- FALSE (empty sequence)
```

### t_punct

```euphoria
type t_punct(object test_data)
```

Tests for punctuation characters.

**Returns:** Returns TRUE if argument is an punctuation character or if every element of
the argument is an punctuation character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-punctuation symbols.

**Example:**

```euphoria
t_punct(-1)            -- FALSE
t_punct(0)             -- FALSE
t_punct(1)             -- FALSE
t_punct(1.234)         -- FALSE
t_punct('A')           -- FALSE
t_punct('9')           -- FALSE
t_punct('?')           -- TRUE
t_punct("abc")         -- FALSE
t_punct("(-)")         -- TRUE
t_punct("123")         -- TRUE
t_punct({1, 2, "abc"}) -- FALSE (contains a sequence)
t_punct({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_punct({1, 2, 'a'})    -- FALSE (contains a non-digit)
t_punct({})            -- FALSE (empty sequence)
```

### t_space

```euphoria
type t_space(object test_data)
```

Tests for whitespace characters.

**Returns:** Returns TRUE if argument is a whitespace character or if every element of
the argument is an whitespace character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-whitespace character.

**Example:**

```euphoria
t_space(-1)            -- FALSE
t_space(0)             -- FALSE
t_space(1)             -- FALSE
t_space(1.234)         -- FALSE
t_space('A')           -- FALSE
t_space('9')           -- FALSE
t_space('\t')          -- TRUE
t_space("abc")         -- FALSE
t_space("123")         -- FALSE
t_space({1, 2, "abc"}) -- FALSE (contains a sequence)
t_space({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_space({1, 2, 'a'})    -- FALSE (contains a non-digit)
t_space({})            -- FALSE (empty sequence)
```

### t_upper

```euphoria
type t_upper(object test_data)
```

Tests for uppercase characters.

**Returns:** Returns TRUE if argument is an uppercase character or if every element of
the argument is an uppercase character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-uppercase characters.

**Example:**

```euphoria
t_upper(-1)            -- FALSE
t_upper(0)             -- FALSE
t_upper(1)             -- FALSE
t_upper(1.234)         -- FALSE
t_upper('A')           -- TRUE
t_upper('9')           -- FALSE
t_upper('?')           -- FALSE
t_upper("abc")         -- FALSE
t_upper("ABC")         -- TRUE
t_upper("123")         -- FALSE
t_upper({1, 2, "abc"}) -- FALSE (contains a sequence)
t_upper({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_upper({1, 2, 'a'})    -- FALSE (contains a non-digit)
t_upper({})            -- FALSE (empty sequence)
```

### t_xdigit

```euphoria
type t_xdigit(object test_data)
```

Tests for hexadecimal characters.

**Returns:** Returns TRUE if argument is an hexadecimal digit character or if every element of
the argument is an hexadecimal digit character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-hexadecimal character.

**Example:**

```euphoria
t_xdigit(-1)            -- FALSE
t_xdigit(0)             -- FALSE
t_xdigit(1)             -- FALSE
t_xdigit(1.234)         -- FALSE
t_xdigit('A')           -- TRUE
t_xdigit('9')           -- TRUE
t_xdigit('?')           -- FALSE
t_xdigit("abc")         -- TRUE
t_xdigit("fgh")         -- FALSE
t_xdigit("123")         -- TRUE
t_xdigit({1, 2, "abc"}) -- FALSE (contains a sequence)
t_xdigit({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_xdigit({1, 2, 'a'})    -- FALSE (contains a non-digit)
t_xdigit({})            -- FALSE (empty sequence)
```

### t_vowel

```euphoria
type t_vowel(object test_data)
```

Tests for vowel characters.

**Returns:** Returns TRUE if argument is a vowel or if every element of
the argument is a vowel character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-vowels

**Example:**

```euphoria
t_vowel(-1)            -- FALSE
t_vowel(0)             -- FALSE
t_vowel(1)             -- FALSE
t_vowel(1.234)         -- FALSE
t_vowel('A')           -- TRUE
t_vowel('9')           -- FALSE
t_vowel('?')           -- FALSE
t_vowel("abc")         -- FALSE
t_vowel("aiu")         -- TRUE
t_vowel("123")         -- FALSE
t_vowel({1, 2, "abc"}) -- FALSE (contains a sequence)
t_vowel({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_vowel({1, 2, 'a'})    -- FALSE (contains a non-digit)
t_vowel({})            -- FALSE (empty sequence)
```

### t_consonant

```euphoria
type t_consonant(object test_data)
```

Tests for consonant characters.

**Returns:** Returns TRUE if argument is a consonant character or if every element of
the argument is an consonant character.

Returns FALSE if the argument is an empty sequence, or contains sequences,
or contains non-consonant character.

**Example:**

```euphoria
t_consonant(-1)            -- FALSE
t_consonant(0)             -- FALSE
t_consonant(1)             -- FALSE
t_consonant(1.234)         -- FALSE
t_consonant('A')           -- FALSE
t_consonant('9')           -- FALSE
t_consonant('?')           -- FALSE
t_consonant("abc")         -- FALSE
t_consonant("rTfM")        -- TRUE
t_consonant("123")         -- FALSE
t_consonant({1, 2, "abc"}) -- FALSE (contains a sequence)
t_consonant({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_consonant({1, 2, 'a'})    -- FALSE (contains a non-digit)
t_consonant({})            -- FALSE (empty sequence)
```

### integer_array

```euphoria
type integer_array(object x)
```

Tests for integer elements.

**Returns:** TRUE if argument is a sequence that only contains zero or more integers.

**Example:**

```euphoria
integer_array(-1)            -- FALSE (not a sequence)
integer_array("abc")         -- TRUE (all single characters)
integer_array({1, 2, "abc"}) -- FALSE (contains a sequence)
integer_array({1, 2, 9.7})    -- FALSE (contains a non-integer)
integer_array({1, 2, 'a'})    -- TRUE
integer_array({})            -- TRUE
```

### t_text

```euphoria
type t_text(object x)
```

Tests for text characters.

**Returns:** TRUE if argument is a sequence that only contains zero or more characters.

A **character** is defined as a positive integer or zero. This is a broad
definition: [`all_characters`] accepts only the numbers that Unicode has.

**Example:**

```euphoria
t_text(-1)            -- FALSE (not a sequence)
t_text("abc")         -- TRUE (all single characters)
t_text({1, 2, "abc"}) -- FALSE (contains a sequence)
t_text({1, 2, 9.7})    -- FALSE (contains a non-integer)
t_text({1, 2, 'a'})    -- TRUE
t_text({1, -2, 'a'})   -- FALSE (contains a negative integer)
t_text({})            -- TRUE
```

### number_array

```euphoria
type number_array(object x)
```

Tests for atom elements.

**Returns:** TRUE if argument is a sequence that only contains zero or more numbers.

**Example:**

```euphoria
number_array(-1)            -- FALSE (not a sequence)
number_array("abc")         -- TRUE (all single characters)
number_array({1, 2, "abc"}) -- FALSE (contains a sequence)
number_array(1, 2, 9.7})    -- TRUE
number_array(1, 2, 'a'})    -- TRUE
number_array({})            -- TRUE
```

### sequence_array

```euphoria
type sequence_array(object x)
```

Tests for sequence with possible nested sequences.

**Returns:** TRUE if argument is a sequence that only contains zero or more sequences.

**Example:**

```euphoria
sequence_array(-1)            -- FALSE (not a sequence)
sequence_array("abc")         -- FALSE (all single characters)
sequence_array({1, 2, "abc"}) -- FALSE (contains some atoms)
sequence_array({1, 2, 9.7})   -- FALSE
sequence_array({1, 2, 'a'})   -- FALSE
sequence_array({"abc", {3.4, 99182.78737}}) -- TRUE
sequence_array({})            -- TRUE
```

### ascii_string

```euphoria
type ascii_string(object x)
```

Tests for ASCII elements.

**Returns:** TRUE if argument is a sequence that only contains zero or more ASCII characters.

An ASCII 'character' is defined as a integer in the range [0 to 127].

**Example:**

```euphoria
ascii_string(-1)            -- FALSE (not a sequence)
ascii_string("abc")         -- TRUE (all single ASCII characters)
ascii_string({1, 2, "abc"}) -- FALSE (contains a sequence)
ascii_string({1, 2, 9.7})    -- FALSE (contains a non-integer)
ascii_string({1, 2, 'a'})    -- TRUE
ascii_string({1, -2, 'a'})   -- FALSE (contains a negative integer)
ascii_string({})            -- TRUE
```

### all_characters

```euphoria
type all_characters(object x)
```

Tests whether every element of a sequence is a character.

**Returns:** TRUE if argument is a sequence that only contains zero or more characters.

A character is an integer in the range [0 to #10FFFF]. A list of them passes this test,
and so does a string. The built-in type `string` tells those two apart: a variable of
that type turns such a list into a string.

**Example:**

```euphoria
all_characters(-1)            -- FALSE (not a sequence)
all_characters("abc'6")       -- TRUE (all single characters)
all_characters({1, 2, "abc'6"}) -- FALSE (contains a sequence)
all_characters({1, 2, 9.7})    -- FALSE (contains a non-integer)
all_characters({1, 2, 'a'})    -- TRUE
all_characters({1, 2, 'a', 0}) -- TRUE (even though it contains a null)
all_characters({1, -2, 'a'})   -- FALSE (contains a negative integer)
all_characters({})            -- TRUE
```

### cstring

```euphoria
type cstring(object x)
```

Tests for a string sequence (that has no null character).

**Returns:** TRUE if argument is a sequence that only contains zero or more characters, and no null.

A character is an integer in the range [1 to #10FFFF].

**Example:**

```euphoria
cstring(-1)            -- FALSE (not a sequence)
cstring("abc'6")       -- TRUE (all single characters)
cstring({1, 2, "abc'6"}) -- FALSE (contains a sequence)
cstring({1, 2, 9.7})    -- FALSE (contains a non-integer)
cstring({1, 2, 'a'})    -- TRUE
cstring({1, 2, 'a', 0}) -- FALSE (contains a null)
cstring({1, -2, 'a'})   -- FALSE (contains a negative integer)
cstring({})            -- TRUE
```

### INVALID_ROUTINE_ID

```euphoria
constant INVALID_ROUTINE_ID
```

Value returned from [`routine_id`]
when the routine does not exist or is out of scope.
This is typically seen as -1 in legacy code.

### NO_ROUTINE_ID

```euphoria
constant NO_ROUTINE_ID
```

To be used as a flag for no [`routine_id`] supplied.

### t_integer32

```euphoria
type t_integer32(object o)
```

Tests for Neuphoria integer.

**Returns:** TRUE if the argument is a valid 31-bit Neuphoria integer.

This function is the same as `integer(o)` on 32-bit Neuphoria,
but is portable to 64-bit architectures.

[`all_characters`]: #all_characters
[`atom`]: #atom
[`get_charsets`]: #get_charsets
[`integer`]: #integer
[`object`]: #object
[`routine_id`]: machine.md#routine_id
[`sequence`]: #sequence
[`set_charsets`]: #set_charsets
[`set_default_charsets`]: #set_default_charsets
[`t_identifier`]: #t_identifier

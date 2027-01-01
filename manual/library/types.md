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

[`object`] gives this for a variable that has no value yet.

## OBJ_INTEGER

```euphoria
constant OBJ_INTEGER
```

[`object`] gives this for an integer.

## OBJ_ATOM

```euphoria
constant OBJ_ATOM
```

[`object`] gives this for a number that is not an integer.

## OBJ_SEQUENCE

```euphoria
constant OBJ_SEQUENCE
```

[`object`] gives this for a sequence.

## OBJ_MAP

```euphoria
constant OBJ_MAP
```

[`object`] gives this for a map.

## OBJ_ROUTINE

```euphoria
constant OBJ_ROUTINE
```

[`object`] gives this for a function or a procedure.

## object

```euphoria
type object(object x)
```

Says what kind of value this is, or whether a variable has a value at all.

**Returns:** [`OBJ_UNASSIGNED`], [`OBJ_INTEGER`], [`OBJ_ATOM`], [`OBJ_SEQUENCE`], [`OBJ_MAP`] or
[`OBJ_ROUTINE`]. The first one is 0, and the others are not.

**Example:**

```euphoria
? object(5) = OBJ_INTEGER         -- 1
? object(5.5) = OBJ_ATOM          -- 1
? object("5") = OBJ_SEQUENCE      -- 1
object x
? object(x) = OBJ_UNASSIGNED      -- 1
```

**See also:** [`integer`], [`atom`], [`sequence`]

## integer

```euphoria
type integer(object x)
```

Says whether a value is an integer: a whole number that is not too large.

**Returns:** 1 or 0.

**Example:**

```euphoria
? integer(5)        -- 1
? integer(5.5)      -- 0
? integer("5")      -- 0
```

**See also:** [`atom`], [`sequence`], [`object`], [the kinds of values](../language/values.md)

## atom

```euphoria
type atom(object x)
```

Says whether a value is a number.

**Returns:** 1 or 0.

**Example:**

```euphoria
? atom(5)        -- 1
? atom(5.5)      -- 1
? atom("5")      -- 0
```

**See also:** [`integer`], [`sequence`], [`object`]

## sequence

```euphoria
type sequence( object x)
```

Says whether a value is a sequence. A text is one too.

**Returns:** 1 or 0.

**Example:**

```euphoria
? sequence({5})      -- 1
? sequence("5")      -- 1
? sequence(5)        -- 0
```

**See also:** [`integer`], [`atom`], [`object`]

## FALSE

```euphoria
constant FALSE
```

The value of something that is not true: 0.

## TRUE

```euphoria
constant TRUE
```

The value of something that is true: 1.

- [Sets of characters](#sets-of-characters)
- [Changing and testing the sets](#changing-and-testing-the-sets): [`char_test`](#char_test), [`set_default_charsets`](#set_default_charsets), [`get_charsets`](#get_charsets), [`set_charsets`](#set_charsets)
- [Types](#types): [`boolean`](#boolean), [`t_boolean`](#t_boolean), [`t_alnum`](#t_alnum), [`t_identifier`](#t_identifier), [`t_alpha`](#t_alpha), [`t_ascii`](#t_ascii), [`t_cntrl`](#t_cntrl), [`t_digit`](#t_digit), [`t_graph`](#t_graph), [`t_specword`](#t_specword), [`t_bytearray`](#t_bytearray), [`t_lower`](#t_lower), [`t_print`](#t_print), [`t_display`](#t_display), [`t_punct`](#t_punct), [`t_space`](#t_space), [`t_upper`](#t_upper), [`t_xdigit`](#t_xdigit), [`t_vowel`](#t_vowel), [`t_consonant`](#t_consonant), [`integer_array`](#integer_array), [`t_text`](#t_text), [`number_array`](#number_array), [`sequence_array`](#sequence_array), [`ascii_string`](#ascii_string), [`all_characters`](#all_characters), [`cstring`](#cstring), [`INVALID_ROUTINE_ID`](#invalid_routine_id), [`NO_ROUTINE_ID`](#no_routine_id), [`t_integer32`](#t_integer32)

## Sets of characters

Each type below that begins with `t_` has a set of characters, which a program can change with
[`set_charsets`]. These are the names of the sets:

| Set | Type | What is in it |
| --- | --- | --- |
| `CS_Alphabetic` | [`t_alpha`] | Letters |
| `CS_Alphanumeric` | [`t_alnum`] | Letters and digits |
| `CS_Uppercase`, `CS_Lowercase` | [`t_upper`], [`t_lower`] | Capitals, small letters |
| `CS_Digit`, `CS_Hexadecimal` | [`t_digit`], [`t_xdigit`] | 0 to 9, and with A to F |
| `CS_Identifier` | [`t_identifier`] | Letters without accents, digits and `_` |
| `CS_Vowel`, `CS_Consonant` | [`t_vowel`], [`t_consonant`] | a, e, i, o, u, and the other letters |
| `CS_Whitespace` | [`t_space`] | Space, tab, new line and the like |
| `CS_Punctuation` | [`t_punct`] | Signs such as `.` and `(`, and the space |
| `CS_Graphic` | [`t_graph`] | All that you can see |
| `CS_Printable` | [`t_print`] | The same, and the space |
| `CS_Displayable` | [`t_display`] | The same, and tab, new line, backspace and bell |
| `CS_Control` | [`t_cntrl`] | The numbers 0 to 31, and 127 |
| `CS_ASCII`, `CS_Bytes` | [`t_ascii`], [`t_bytearray`] | The numbers 0 to 127, and 0 to 255 |
| `CS_SpecWord` | [`t_specword`] | `_` |
| `CS_Boolean` | [`t_boolean`] | The numbers 0 and 1 |

Letters, capitals, small letters and what you can see are those of every alphabet. Digits, signs,
spaces, vowels and consonants are only those of English.

`CS_FIRST`, `CS_Consonant`, `CS_Vowel`, `CS_Hexadecimal`, `CS_Whitespace`, `CS_Punctuation`, `CS_Printable`, `CS_Displayable`, `CS_Lowercase`, `CS_Uppercase`, `CS_Alphanumeric`, `CS_Identifier`, `CS_Alphabetic`, `CS_ASCII`, `CS_Control`, `CS_Digit`, `CS_Graphic`, `CS_Bytes`, `CS_SpecWord`, `CS_Boolean`, `CS_LAST`

## Changing and testing the sets

### char_test

```euphoria
function char_test(object test_data, sequence char_set)
```

Says whether a character, or each one of a text, is in a set of your own.

**Parameters:**

- `test_data`: the character or the text
- `char_set`: a text with the characters, or a sequence of pairs `{first, last}`

**Returns:** 1 or 0. For an empty text it is 0.

**Example:**

```euphoria
? char_test("2A7F", "0123456789ABCDEF")          -- 1
? char_test("ABCD", {{'A', 'D'}})                -- 1
? char_test("Harry", {{'a', 'z'}, {'A', 'Z'}})   -- 1
? char_test("Potter", "novel")                   -- 0
```

**See also:** [`t_alpha`], [`regex:is_match`]

### set_default_charsets

```euphoria
procedure set_default_charsets()
```

Gives all sets what they had when the program started.

**See also:** [`set_charsets`]

### get_charsets

```euphoria
function get_charsets()
```

Gives what is in each set.

**Returns:** A sequence of `{set, characters}`, as [`set_charsets`] takes it. For the sets with letters of every
alphabet, it has only those of English.

**See also:** [`set_charsets`], [`set_default_charsets`]

### set_charsets

```euphoria
procedure set_charsets(sequence charset_list)
```

Changes what is in one or more of the sets.

**Parameters:**

- `charset_list`: a sequence of `{set, characters}`. The characters are a text, or a sequence of
  pairs `{first, last}`

The set then has only these characters. You cannot add a set of your own: use [`char_test`] for
that.

**Example:**

```euphoria
? t_specword("-$")                          -- 0
set_charsets({{CS_SpecWord, "_-#$%"}})
? t_specword("-$")                          -- 1
set_default_charsets()
```

**See also:** [`get_charsets`], [`set_default_charsets`]

## Types

You can call these as a function, or declare a variable with them. The program then stops if the
variable gets a value that does not fit.

Those that begin with `t_` take one character, or a text. For a text, each character must fit. They
give 0 for an empty text, for a number that is not whole, and for a sequence with others inside.

**Example:**

```euphoria
include std/types.e
? t_digit('7')         -- 1
? t_digit("1984")      -- 1
? t_digit("19.84")     -- 0
? t_digit("")          -- 0

t_digit year = "1984"
```

### boolean

```euphoria
type boolean(object test_data)
```

Says whether a value is 1 or 0.

**Example:**

```euphoria
? boolean(1)      -- 1
? boolean(5)      -- 0
? boolean({1, 0})      -- 0
```

**See also:** [`t_boolean`]

### t_boolean

```euphoria
type t_boolean(object test_data)
```

Says whether a value is 1 or 0, or a sequence of them.

**Example:**

```euphoria
? t_boolean(1)      -- 1
? t_boolean({1, 0, 1})      -- 1
? t_boolean({1, 5})      -- 0
```

**See also:** [`boolean`]

### t_alnum

```euphoria
type t_alnum(object test_data)
```

Says whether all characters are letters or digits, of any alphabet.

**Example:**

```euphoria
? t_alnum("ab3")      -- 1
? t_alnum("café")      -- 1
? t_alnum("a b")      -- 0
```

**See also:** [`t_alpha`], [`t_digit`], [`t_identifier`]

### t_identifier

```euphoria
type t_identifier(object test_data)
```

Says whether a text can be a name in a program: letters of English, digits and `_`, and no digit at the start.

It does not look whether the name is a word of Neuphoria, such as `if`.

**Example:**

```euphoria
? t_identifier("total_2")      -- 1
? t_identifier("2nd")      -- 0
? t_identifier("my name")      -- 0
```

**See also:** [`t_alnum`]

### t_alpha

```euphoria
type t_alpha(object test_data)
```

Says whether all characters are letters, of any alphabet.

**Example:**

```euphoria
? t_alpha("abc")      -- 1
? t_alpha("Жук")      -- 1
? t_alpha("ab3")      -- 0
```

**See also:** [`t_alnum`], [`t_upper`], [`t_lower`]

### t_ascii

```euphoria
type t_ascii(object test_data)
```

Says whether all characters have a number from 0 to 127.

**Example:**

```euphoria
? t_ascii("cafe")      -- 1
? t_ascii("café")      -- 0
```

**See also:** [`ascii_string`]

### t_cntrl

```euphoria
type t_cntrl(object test_data)
```

Says whether all characters are control characters: those with a number from 0 to 31, and 127.

**Example:**

```euphoria
? t_cntrl('\n')      -- 1
? t_cntrl("abc")      -- 0
```

**See also:** [`t_print`]

### t_digit

```euphoria
type t_digit(object test_data)
```

Says whether all characters are digits, 0 to 9.

To find out if a text is a number, use [`to_number`].

**Example:**

```euphoria
? t_digit("1984")      -- 1
? t_digit("-5")      -- 0
```

**See also:** [`t_xdigit`], [`t_alnum`]

### t_graph

```euphoria
type t_graph(object test_data)
```

Says whether you can see all characters. That leaves out the space.

**Example:**

```euphoria
? t_graph("abc!")      -- 1
? t_graph("a b")      -- 0
```

**See also:** [`t_print`], [`t_display`]

### t_specword

```euphoria
type t_specword(object test_data)
```

Says whether all characters are special ones that can be in a word. That is only `_`, until you change it with [`set_charsets`].

**Example:**

```euphoria
? t_specword('_')      -- 1
? t_specword('a')      -- 0
```

**See also:** [`set_charsets`]

### t_bytearray

```euphoria
type t_bytearray(object test_data)
```

Says whether all numbers are bytes: from 0 to 255.

**Example:**

```euphoria
? t_bytearray({0, 128, 255})      -- 1
? t_bytearray({1, 256})      -- 0
```

**See also:** [`t_ascii`]

### t_lower

```euphoria
type t_lower(object test_data)
```

Says whether all characters are small letters, of any alphabet.

**Example:**

```euphoria
? t_lower("abc")      -- 1
? t_lower("Abc")      -- 0
? t_lower("abc1")      -- 0
```

**See also:** [`t_upper`], [`lower`]

### t_print

```euphoria
type t_print(object test_data)
```

Says whether all characters can be seen, or are a space.

**Example:**

```euphoria
? t_print("a b")      -- 1
? t_print("a\n")      -- 0
```

**See also:** [`t_graph`], [`t_display`]

### t_display

```euphoria
type t_display(object test_data)
```

Says whether all characters can be seen, or are a space, tab, new line, backspace or bell.

**Example:**

```euphoria
? t_display("a b\n")      -- 1
? t_display({1, 2})      -- 0
```

**See also:** [`t_graph`], [`t_print`]

### t_punct

```euphoria
type t_punct(object test_data)
```

Says whether all characters are signs, such as `.`, `(` and `+`. The space counts too, and `@` does not.

**Example:**

```euphoria
? t_punct("(-)")      -- 1
? t_punct("a.")      -- 0
```

**See also:** [`t_alnum`]

### t_space

```euphoria
type t_space(object test_data)
```

Says whether all characters are white space: space, tab, new line, return, and the numbers 11 and 160.

**Example:**

```euphoria
? t_space(" \t\n")      -- 1
? t_space(" a")      -- 0
```

**See also:** [`trim`]

### t_upper

```euphoria
type t_upper(object test_data)
```

Says whether all characters are capitals, of any alphabet.

**Example:**

```euphoria
? t_upper("ABC")      -- 1
? t_upper("Abc")      -- 0
```

**See also:** [`t_lower`], [`upper`]

### t_xdigit

```euphoria
type t_xdigit(object test_data)
```

Says whether all characters are digits of a hexadecimal number.

**Example:**

```euphoria
? t_xdigit("2aF")      -- 1
? t_xdigit("2g")      -- 0
```

**See also:** [`t_digit`], [`hex_text`]

### t_vowel

```euphoria
type t_vowel(object test_data)
```

Says whether all characters are a vowel of English: a, e, i, o or u.

**Example:**

```euphoria
? t_vowel("aiu")      -- 1
? t_vowel("abc")      -- 0
```

**See also:** [`t_consonant`]

### t_consonant

```euphoria
type t_consonant(object test_data)
```

Says whether all characters are a letter of English that is not a vowel.

**Example:**

```euphoria
? t_consonant("rhythm")      -- 1
? t_consonant("abc")      -- 0
```

**See also:** [`t_vowel`]

### integer_array

```euphoria
type integer_array(object x)
```

Says whether a value is a sequence of integers. It can be empty.

**Example:**

```euphoria
? integer_array({1, 2, 3})      -- 1
? integer_array({1, 2.5})      -- 0
? integer_array(5)      -- 0
```

**See also:** [`number_array`], [`sequence_array`]

### t_text

```euphoria
type t_text(object x)
```

Says whether a value is a sequence of whole numbers that are not below 0. It can be empty.

For a text, use [`all_characters`]: it takes only numbers that are a character.

**Example:**

```euphoria
? t_text("abc")      -- 1
? t_text({1, -2})      -- 0
? t_text(65)      -- 0
```

**See also:** [`all_characters`], [`cstring`]

### number_array

```euphoria
type number_array(object x)
```

Says whether a value is a sequence of numbers. It can be empty.

**Example:**

```euphoria
? number_array({1, 2.5})      -- 1
? number_array({1, "abc"})      -- 0
```

**See also:** [`integer_array`], [`sequence_array`]

### sequence_array

```euphoria
type sequence_array(object x)
```

Says whether a value is a sequence of sequences. It can be empty.

**Example:**

```euphoria
? sequence_array({"abc", {1, 2}})      -- 1
? sequence_array({"abc", 5})      -- 0
```

**See also:** [`integer_array`], [`number_array`]

### ascii_string

```euphoria
type ascii_string(object x)
```

Says whether a value is a sequence of numbers from 0 to 127. It can be empty.

**Example:**

```euphoria
? ascii_string("cafe")      -- 1
? ascii_string("café")      -- 0
? ascii_string("")      -- 1
```

**See also:** [`t_ascii`], [`all_characters`]

### all_characters

```euphoria
type all_characters(object x)
```

Says whether a value is a sequence of characters: whole numbers from 0 to #10FFFF. It can be empty.

So `{65, 66}` and `"AB"` both fit. The type `string` of the language tells them apart: see
[the kinds of values](../language/values.md).

**Example:**

```euphoria
? all_characters("abc")      -- 1
? all_characters({65, 66})      -- 1
? all_characters({1, -2})      -- 0
```

**See also:** [`cstring`], [`t_text`]

### cstring

```euphoria
type cstring(object x)
```

Says whether a value is a text without the character 0, which ends a text in C. It can be empty.

**Example:**

```euphoria
? cstring("abc")      -- 1
? cstring({65, 0})      -- 0
```

**See also:** [`all_characters`], [`allocate_string`]

### INVALID_ROUTINE_ID

```euphoria
constant INVALID_ROUTINE_ID
```

[`routine_id`] gives this if there is no routine with that name: -1.

### NO_ROUTINE_ID

```euphoria
constant NO_ROUTINE_ID
```

Some routines of the library take this where you do not give them a function.

### t_integer32

```euphoria
type t_integer32(object o)
```

Says whether a value is an integer that also fits in Euphoria for 32 bits: from -1073741824 to 1073741823.

**Example:**

```euphoria
? t_integer32(1000)      -- 1
? t_integer32(5_000_000_000)      -- 0
```

**See also:** [`integer`]

[`OBJ_ATOM`]: #obj_atom
[`OBJ_INTEGER`]: #obj_integer
[`OBJ_MAP`]: #obj_map
[`OBJ_ROUTINE`]: #obj_routine
[`OBJ_SEQUENCE`]: #obj_sequence
[`OBJ_UNASSIGNED`]: #obj_unassigned
[`all_characters`]: #all_characters
[`allocate_string`]: machine.md#allocate_string
[`ascii_string`]: #ascii_string
[`atom`]: #atom
[`boolean`]: #boolean
[`char_test`]: #char_test
[`cstring`]: #cstring
[`get_charsets`]: #get_charsets
[`hex_text`]: convert.md#hex_text
[`integer_array`]: #integer_array
[`integer`]: #integer
[`lower`]: text.md#lower
[`number_array`]: #number_array
[`object`]: #object
[`regex:is_match`]: regex.md#is_match
[`routine_id`]: machine.md#routine_id
[`sequence_array`]: #sequence_array
[`sequence`]: #sequence
[`set_charsets`]: #set_charsets
[`set_default_charsets`]: #set_default_charsets
[`t_alnum`]: #t_alnum
[`t_alpha`]: #t_alpha
[`t_ascii`]: #t_ascii
[`t_boolean`]: #t_boolean
[`t_bytearray`]: #t_bytearray
[`t_cntrl`]: #t_cntrl
[`t_consonant`]: #t_consonant
[`t_digit`]: #t_digit
[`t_display`]: #t_display
[`t_graph`]: #t_graph
[`t_identifier`]: #t_identifier
[`t_lower`]: #t_lower
[`t_print`]: #t_print
[`t_punct`]: #t_punct
[`t_space`]: #t_space
[`t_specword`]: #t_specword
[`t_text`]: #t_text
[`t_upper`]: #t_upper
[`t_vowel`]: #t_vowel
[`t_xdigit`]: #t_xdigit
[`to_number`]: convert.md#to_number
[`trim`]: text.md#trim
[`upper`]: text.md#upper

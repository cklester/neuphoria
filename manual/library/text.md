<!-- Made from include/std/text.e by source/make_library.neu: change the comments there -->
# Working with text

```euphoria
include std/text.e
```

Its namespace is `text`.

## Routines

### sprintf

```euphoria
function sprintf(sequence format, object values)
```

Puts values into a text, and gives the text. [`printf`] does the same and writes it, and its
page has the list of what can be in `format`.

**Parameters:**

- `format`: the text, with a code such as `%d` or `%s` for each value
- `values`: a sequence of the values. If there is only one and it is an atom, the braces can be
  left out

**Example:**

```euphoria
? sprintf("%s has %d points", {"Ann", 12})      -- "Ann has 12 points"
? sprintf("%08d", 12345)                        -- "00012345"
? sprintf("%.2f", 2 / 3)                        -- "0.67"
```

**See also:** [`printf`], [`format`], [`sprint`]

### sprint

```euphoria
function sprint(object x)
```

Gives a value as text, in the way that [`print`] writes it.

**Parameters:**

- `x`: a value of any kind

Numbers have ten digits at most.

**Example:**

```euphoria
? sprint(12345)                         -- "12345"
? sprint({1, {2.5, "ab"}, 1 / 3})       -- `{1,{2.5,"ab"},0.3333333333}`
```

**See also:** [`sprintf`], [`pretty_sprint`]

### trim_head

```euphoria
function trim_head(sequence source, object what=" \t\r\n", integer ret_index = 0)
```

Removes spaces, tabs and line ends from the start of a text. It can remove other things too.

**Parameters:**

- `source`: the text
- `what`: the characters to remove
- `ret_index`: with 1, you get the position of the first character that stays

**Example:**

```euphoria
? trim_head("  a line\n")            -- "a line\n"
? trim_head("007", "0")              -- "7"
? trim_head("  a line\n", , 1)       -- 3
```

**See also:** [`trim_tail`], [`trim`]

### trim_tail

```euphoria
function trim_tail(sequence source, object what=" \t\r\n", integer ret_index = 0)
```

Removes spaces, tabs and line ends from the end of a text. It can remove other things too.

**Parameters:**

- `source`: the text
- `what`: the characters to remove
- `ret_index`: with 1, you get the position of the last character that stays

**Example:**

```euphoria
? trim_tail("  a line\n")            -- "  a line"
? trim_tail("1.500", "0")            -- "1.5"
? trim_tail("  a line\n", , 1)       -- 8
```

**See also:** [`trim_head`], [`trim`]

### trim

```euphoria
function trim(sequence source, object what=" \t\r\n", integer ret_index = 0)
```

Removes spaces, tabs and line ends from both ends of a text. It can remove other things too.

**Parameters:**

- `source`: the text
- `what`: the characters to remove
- `ret_index`: with 1, you get `{first, last}`: the positions of what stays. If nothing stays,
  `last` is less than `first`

**Example:**

```euphoria
? trim("  a line\n")            -- "a line"
? trim("--help--", "-")         -- "help"
? trim("  a line\n", , 1)       -- {3, 8}
```

**See also:** [`trim_head`], [`trim_tail`]

### set_encoding_properties

```euphoria
procedure set_encoding_properties(sequence en = "", sequence lc = "", sequence uc = "")
```

Says which letters [`lower`] and [`upper`] change. You only need it for texts in an old code
page, in which a letter is one byte. Without it, they know the letters of every alphabet.

**Parameters:**

- `en`: the name of the code page, such as `"1251"`. With only this, its table is read from the
  file `ecp.dat`, which [`locate_file`] has to find
- `lc`, `uc`: the small letters and the capitals, in the same order, for a table of your own

Without any parameter, everything is as it was at the start.

**Example:**

```euphoria
set_encoding_properties("mine", "aeiou", "AEIOU")
? upper("neuphoria")                                    -- "nEUphOrIA"
set_encoding_properties()
? upper("neuphoria")                                    -- "NEUPHORIA"
```

**See also:** [`get_encoding_properties`]

### get_encoding_properties

```euphoria
function get_encoding_properties()
```

Gives what was set with [`set_encoding_properties`].

**Returns:** `{name, small letters, capitals}`. If nothing was set it is `{"ASCII", "", ""}`.

### lower

```euphoria
function lower(object x)
```

Changes capitals to small letters, in every alphabet that has them.

**Parameters:**

- `x`: a text, a character, or a sequence of texts

A number that is not meant as a character changes too if it is that of a capital, such as 65.

**Example:**

```euphoria
? lower("Neuphoria")             -- "neuphoria"
? lower('B')                     -- 'b'
? lower({"ÉTÉ", "ОКНО"})         -- {"été", "окно"}
```

**See also:** [`upper`], [`proper`], [`lower_case`]

### upper

```euphoria
function upper(object x)
```

Changes small letters to capitals, in every alphabet that has them.

**Parameters:**

- `x`: a text, a character, or a sequence of texts

The length stays the same, so a letter whose capital is two letters does not change.
[`upper_case`] does change it.

A number that is not meant as a character changes too if it is that of a small letter, such as
97.

**Example:**

```euphoria
? upper("Neuphoria")             -- "NEUPHORIA"
? upper('b')                     -- 'B'
? upper({"été", "Straße"})       -- {"ÉTÉ", "STRAßE"}
```

**See also:** [`lower`], [`proper`], [`upper_case`]

### proper

```euphoria
function proper(sequence x)
```

Gives each word a capital, and makes the rest of it small.

**Parameters:**

- `x`: a text, or a sequence of texts

A sequence that also has other things than characters is no text, and its characters stay as
they are. The texts inside it do change.

**Example:**

```euphoria
? proper("the old man")                     -- "The Old Man"
? proper({"THE OLD MAN", "and", 3.5})       -- {"The Old Man", "And", 3.5}
```

**See also:** [`lower`], [`upper`]

### keyvalues

```euphoria
function keyvalues(sequence source, object pair_delim = ";,", object kv_delim = ":=", object quotes =  "\"'`", object whitespace = " \t\n\r", integer haskeys = 1)
```

Reads a text with names and values, such as `size=10, color=red`.

**Parameters:**

- `source`: the text
- `pair_delim`: the characters that can end a pair
- `kv_delim`: the characters that can come between a name and its value
- `quotes`: the characters that can be around a name or a value
- `whitespace`: the characters that count as space
- `haskeys`: with 0, there are only values

**Returns:** A sequence of pairs, `{name, value}`. Both are texts, also if the value is a number. With
`haskeys` 0 it is a sequence of the values.

- Something without a name gets one: `p[1]` if it comes first, `p[2]` if it is the second, and
  so on.
- A value that has one of the special characters in it needs quotes around it.
- A value in `( )` is a list of pairs again. A value in `[ ]` or `{ }` is a list of values.
- A `~` at the start of a value says that the bracket after it is an ordinary character. The `~` itself goes.

**Example 1:**

```euphoria
? keyvalues("size=10, color=red")
-- {{"size", "10"}, {"color", "red"}}

? keyvalues("say='hello, you'; to:Ann")
-- {{"say", "hello, you"}, {"to", "Ann"}}

? keyvalues("copy, from=here")
-- {{"p[1]", "copy"}, {"from", "here"}}
```

**Example 2:**

```euphoria
? keyvalues("box=(w=3, h=4)")
-- {{"box", {{"w", "3"}, {"h", "4"}}}}

? keyvalues("colors=[red, blue]")
-- {{"colors", {"red", "blue"}}}

? keyvalues("colors=~[red, blue]")
-- {{"colors", "[red, blue]"}}
```

**See also:** [`split`], [`split_any`]

### escape

```euphoria
function escape(sequence s, sequence what="\"")
```

Puts a `\` before some of the characters in a text.

**Parameters:**

- `s`: the text
- `what`: the characters that get one. Without it, that is only `"`

**Example:**

```euphoria
? escape(`say "hi"`)            -- `say \"hi\"`
? escape("50%, a_b", "%_")      -- `50\%, a\_b`
```

**See also:** [`quote`]

### quote

```euphoria
function quote(sequence text_in, object quote_pair = {"\"", "\""}, integer esc = -1, t_text sp = "")
```

Puts quotes around a text.

**Parameters:**

- `text_in`: the text, or a sequence of texts
- `quote_pair`: the two quotes: `{"(", ")"}`. If they are the same, one is enough: `"'"`
- `esc`: a character to put before each quote that is in the text. Without it they stay as they
  are
- `sp`: characters. If you give some, only a text that has one of them gets quotes

An empty text stays empty.

**Example:**

```euphoria
? quote("a b")                                    -- `"a b"`
? quote("a b", {"<", ">"})                        -- "<a b>"
? quote("it's", "'", '\\')                        -- `'it\'s'`
? quote({"a b", "cd"}, "'", , " ")                -- {"'a b'", "cd"}
```

**See also:** [`dequote`], [`escape`]

### dequote

```euphoria
function dequote(sequence text_in, object quote_pairs = {{"\"", "\""}}, integer esc = -1)
```

Removes the quotes around a text. If there are none, it stays as it is.

**Parameters:**

- `text_in`: the text, or a sequence of texts
- `quote_pairs`: a list of pairs, such as `{{"(", ")"}, {"<", ">"}}`, or one character. Without
  it, that is `"`
- `esc`: the character that is before each quote that belongs to the text. It is removed too

**Example:**

```euphoria
? dequote(`"a b"`)                                -- "a b"
? dequote("<a b>", {{"(", ")"}, {"<", ">"}})      -- "a b"
? dequote(`'it\'s'`, '\'', '\\')                  -- "it's"
```

**See also:** [`quote`]

### format

```euphoria
function format(sequence format_pattern, object arg_list = {})
```

Puts values into a text, and gives the text. Where a value has to go, `[]` is written.
[`sprintf`] does the same with other codes.

**Parameters:**

- `format_pattern`: the text
- `arg_list`: a sequence of the values, or one number

Without anything between the brackets, a value is written in its shortest way, and the first
`[]` gets the first value, and so on. These go between them, in any order:

| Code | What it does |
| --- | --- |
| `2` | Takes the second value |
| `{id}` | Takes the value that starts with `id=` |
| `%NAME%` | Takes an environment variable |
| `[` | Writes a `[`, and takes no value |
| `:8` | Makes it 8 characters long, by adding spaces or cutting off |
| `:08` or `z:8` | Adds zeros instead of spaces, for a number |
| `<`, `>`, `c` | With a length: to the left, to the right, or in the middle |
| `.2` | Two digits after the decimal point |
| `,,` | A comma for each three digits. The second character is what is written. With `,.` the decimal point becomes a comma |
| `+` | A `+` before a number above 0 |
| `(` | A number below 0 in parentheses |
| `b` | With a length: 0 is written as spaces |
| `X`, `B` | A whole number in hexadecimal or binary |
| `T` | A number as the character that it stands for |
| `u`, `l`, `w` | In capitals, in small letters, or with a capital for each word |
| `s` | A space if the value is empty |
| `t` | Trims what is written so far |
| `?` | The value is a pair of texts. The second is used if the value before it was 1, or a text that is not empty, and the first one if not |

If there is no value, nothing is written. A sequence that is no text is written in braces.

**Example 1:**

```euphoria
? format("Cannot open '[]', code [].", {"work.dat", 32})       -- "Cannot open 'work.dat', code 32."
? format("Code [2]: '[1]'", {"work.dat", 32})                  -- "Code 32: 'work.dat'"
? format("[{day}] at [{time}]", {"time=12:30", "day=Monday"})  -- "Monday at 12:30"
? format("[] file[?]", {1, {"s", ""}})                         -- "1 file"
? format("[] file[?]", {5, {"s", ""}})                         -- "5 files"
? format("seq is []", {{1.2, "ab", {3}}})                      -- `seq is {1.2,"ab",{3}}`
? format("'A' is [T]", 65)                                     -- "'A' is A"
```

**Example 2:**

```euphoria
? format("[:8]|[<:8]|[c:8]", {12, 12, 12})       -- "      12|12      |   12   "
? format("[:5]|[>:5]", {"abcdefg", "abcdefg"})   -- "abcde|cdefg"
? format("[:08] [.2]", {12, 2 / 3})              -- "00000012 0.67"
? format("[,,.2] [,..2]", {1234.5, 1234.5})      -- "1,234.50 1.234,50"
? format("[X] [B]", {255, 5})                    -- "FF 101"
? format("[u] [w]", {"abc", "john doe"})         -- "ABC John Doe"
```

**See also:** [`sprintf`]

### wrap

```euphoria
function wrap(sequence content, integer width = 78, sequence wrap_with = "\n", sequence wrap_at = " \t")
```

Divides a long text into lines.

**Parameters:**

- `content`: the text
- `width`: each line is shorter than this. Only a word that is too long itself makes a longer line
- `wrap_with`: what to put between the lines. With `"\n  "` all lines but the first start
  with two spaces
- `wrap_at`: the characters after which a line can end

Line ends that are already in the text are not seen as such, so give it one paragraph at a time.

**Example:**

```euphoria
sequence s = "Today we are going to learn about apples."
? wrap(s, 20)            -- "Today we are going\nto learn about\napples."
? wrap(s, 25, "\n  ")    -- "Today we are going to\n  learn about apples."
```

[`dequote`]: #dequote
[`escape`]: #escape
[`format`]: #format
[`get_encoding_properties`]: #get_encoding_properties
[`locate_file`]: filesys.md#locate_file
[`lower_case`]: unicode.md#lower_case
[`lower`]: #lower
[`pretty_sprint`]: pretty.md#pretty_sprint
[`print`]: io.md#print
[`printf`]: io.md#printf
[`proper`]: #proper
[`quote`]: #quote
[`set_encoding_properties`]: #set_encoding_properties
[`split_any`]: sequence.md#split_any
[`split`]: sequence.md#split
[`sprint`]: #sprint
[`sprintf`]: #sprintf
[`trim_head`]: #trim_head
[`trim_tail`]: #trim_tail
[`trim`]: #trim
[`upper_case`]: unicode.md#upper_case
[`upper`]: #upper

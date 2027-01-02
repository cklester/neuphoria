<!-- Made from include/std/locale.e by source/make_library.neu: change the comments there -->
# Languages and countries

```euphoria
include std/locale.e
```

Its namespace is `locale`.

Writes numbers, money and dates the way a country does, and shows the texts of a program in
another language.

```euphoria
include std/locale.e
include std/datetime.e as dt

if locale:set("de_DE") then
    puts(1, number(1234.5) & "\n")      -- 1.234,50
    puts(1, money(1234.5) & "\n")       -- 1.234,50 €
    puts(1, locale:datetime("%A, %d. %B %Y", dt:new(2027, 3, 6)) & "\n")
                                        -- Samstag, 06. März 2027
end if
```

A **locale** is a language and a country. Its name is `de_DE` for German in Germany, and `de_AT`
for German in Austria. [Names of languages and countries](localeconv.md) has a list.

Windows knows all of them. On Linux, only those that are installed work: `locale -a` lists them.

- [Texts in other languages](#texts-in-other-languages): [`set_lang_path`](#set_lang_path), [`get_lang_path`](#get_lang_path), [`lang_load`](#lang_load), [`set_def_lang`](#set_def_lang), [`get_def_lang`](#get_def_lang), [`translate`](#translate), [`trsprintf`](#trsprintf)
- [Numbers, money and dates](#numbers-money-and-dates): [`set`](#set), [`get`](#get), [`money`](#money), [`number`](#number), [`datetime`](#datetime), [`get_text`](#get_text)

## Texts in other languages

Put the texts of each language in a file of its own, and ask for them with [`translate`]:

```text
# de.lng
hello Hallo
greeting = %s, %s!
file not found = Die Datei gibt es nicht
```

```euphoria
set_lang_path("languages")       -- the folder with the files
locale:set("de_DE")              -- reads de_DE.lng, or else de.lng
puts(1, translate("hello"))      -- Hallo
```

### set_lang_path

```euphoria
procedure set_lang_path(object pp)
```

Sets the folder in which [`set`] and [`lang_load`] look for language files.

**Parameters:**

- `pp`: the folder, `""` for the usual places of [`locate_file`], or 0, as at the start. With 0,
  [`set`] reads no language file.

**See also:** [`get_lang_path`], [`set`]

### get_lang_path

```euphoria
function get_lang_path()
```

Returns the folder that [`set_lang_path`] has set, or 0.

### lang_load

```euphoria
function lang_load(sequence filename)
```

Reads a language file.

**Parameters:**

- `filename`: the file. Without an extension, it is `.lng`.

**Returns:** The texts, for [`translate`] and [`set_def_lang`], or 0 if the file cannot be read.

Each line of the file is one of these:

| Line | Meaning |
| --- | --- |
| `# anything` | a comment |
| `hello Hallo` | the text for a word: it starts after the first space |
| `not found = Nicht gefunden` | the text for anything up to the first `=` |
| empty | nothing |

So a text that has a `=` in it always needs one before it too: `sum = a = b`.

A text that ends with `&` goes on in the next line:

```text
help = &
The first line &
and the second
```

The file is in UTF-8.

**See also:** [`translate`], [`set_lang_path`]

### set_def_lang

```euphoria
procedure set_def_lang(object langmap)
```

Sets the texts that [`translate`] uses when you do not give it any.

**Parameters:**

- `langmap`: what [`lang_load`] has returned, or 0 for none

**Example:**

```euphoria
set_def_lang(lang_load("german"))
```

**See also:** [`get_def_lang`], [`set`]

### get_def_lang

```euphoria
function get_def_lang()
```

Returns the texts that [`translate`] uses when you do not give it any, or 0 if there are none.

**See also:** [`set_def_lang`]

### translate

```euphoria
function translate(sequence word, object langmap = 0, object defval="", integer mode = 0)
```

Gives the text for a word in another language.

**Parameters:**

- `word`: the word, as it is in the language file
- `langmap`: what [`lang_load`] has returned, or 0, the default, for the texts of [`set`] or
  [`set_def_lang`]
- `defval`: what to return if there is no text for it. The default is `""`. `PINF`, from
  `std/mathcons.e`, is for the word itself.
- `mode`: 1 to go the other way: from the text to the word

**Returns:** The text, or `defval`.

**Example:**

```euphoria
include std/io.e
write_file("german.lng", "hello Hallo\nnot found = Nicht gefunden\n")
object german = lang_load("german")
? translate("hello", german)                 -- "Hallo"
? translate("not found", german)             -- "Nicht gefunden"
? translate("bye", german)                   -- ""
? translate("bye", german, "bye")            -- "bye"
? translate("Hallo", german, "", 1)          -- "hello"
```

**See also:** [`trsprintf`], [`lang_load`]

### trsprintf

```euphoria
function trsprintf(sequence fmt, sequence data, object langmap = 0)
```

Works as [`sprintf`], but translates the format first, and each text that goes into it.

**Parameters:**

- `fmt`: the format, or a word for it in the language file
- `data`: the values
- `langmap`: what [`lang_load`] has returned, or 0, the default, for the texts of [`set`] or
  [`set_def_lang`]

**Returns:** The text. What is not in the language file stays as it is.

Put `__` before something that should not be translated, such as a name that is also a word. The two
signs are left out.

**Example:**

```euphoria
include std/io.e
write_file("spanish.lng", "hello Hola\nRose Rosa\ngreeting = %s, %s!\n")
object spanish = lang_load("spanish")
? trsprintf("greeting", {"hello", "Rose"}, spanish)        -- "Hola, Rosa!"
? trsprintf("greeting", {"hello", "__Rose"}, spanish)      -- "Hola, Rose!"
```

**See also:** [`translate`]

## Numbers, money and dates

### set

```euphoria
function set(sequence new_locale)
```

Chooses the locale for [`number`], [`money`] and [`datetime`](#datetime), and the language file.

**Parameters:**

- `new_locale`: a name, such as `"fr_FR"`. `""` is the one that the user has chosen for the
  computer, and `"C"`, as at the start, is none.

**Returns:** 1, or 0 if the system does not have this locale. Then the one before stays.

- If [`set_lang_path`] has set a folder, this also reads the language file of the locale: for
  `fr_BE` it is `fr_BE.lng`, or else `fr.lng`. It does so even if it returns 0. If there is no such
  file, [`translate`] has no texts.
- `"fr-FR"` works as well. On Linux and macOS, `fr_FR` stands for `fr_FR.UTF-8`.
- [`printf`], [`sprintf`] and `?` do not change: they always write `1.5`.

**Example:**

```euphoria
if not locale:set("") then
    puts(2, "The locale of this computer is not installed\n")
end if
```

**See also:** [`get`], [`set_lang_path`]

### get

```euphoria
function get()
```

Returns the name of the locale, as it was given to [`set`]. At the start it is `"C"`. After
`set("")` it is the one of the user.

**See also:** [`set`]

### money

```euphoria
function money(object amount)
```

Writes an amount of money.

**Parameters:**

- `amount`: a number

**Returns:** The text, with the sign of the money and as many decimals as it has in that country.

This does not convert money: 5 is `$5.00` in one country and `5,00 €` in another.

At the start, without a locale, there is no money of a country: use [`set`] first.

**Example:**

```euphoria
locale:set("en_US")
puts(1, money(1020.5))      -- $1,020.50
```

**See also:** [`number`], [`set`]

### number

```euphoria
function number(object num)
```

Writes a number, with a sign between the thousands.

**Parameters:**

- `num`: a number

**Returns:** The text. A whole number has no decimals, and any other number has two.

At the start, without a locale, Windows writes `1,020.50`, and Linux and macOS write `1020.50`.
For a number that looks the same everywhere, use [`format`](text.md#format) or [`sprintf`].

**Example:**

```euphoria
locale:set("en_US")
puts(1, number(1020.5))      -- 1,020.50
puts(1, number(1020))        -- 1,020
```

**See also:** [`money`], [`set`]

### datetime

```euphoria
function datetime(sequence fmt, datetime:datetime dtm)
```

Writes a date, with the names of days and months in the language of the locale.

**Parameters:**

- `fmt`: a text with codes in it
- `dtm`: a date of [`std/datetime.e`](datetime.md)

**Returns:** The text.

These are the codes that one needs most:

| Code | Gives | Code | Gives |
| --- | --- | --- | --- |
| `%A`, `%a` | the day, whole and short | `%H`, `%M`, `%S` | hour, minute, second |
| `%B`, `%b` | the month, whole and short | `%I`, `%p` | hour from 1 to 12, AM or PM |
| `%d`, `%m`, `%Y` | day, month, year | `%x`, `%X` | the date and the time, as the country writes them |
| `%j` | the day of the year | `%%` | a `%` |

They are those of `strftime` in C, and not all the same as those of
[`format`](datetime.md#format) in `std/datetime.e`.

**Example:**

```euphoria
include std/datetime.e as dt
? locale:datetime("%A, %B %d, %Y", dt:new(2027, 3, 6))      -- "Saturday, March 06, 2027"
```

**See also:** [`set`], [`std/datetime.e`](datetime.md)

### get_text

```euphoria
function get_text(integer MsgNum, sequence LocalQuals = {}, sequence DBBase = "teksto")
```

Gets a text by its number from a database. The messages of Neuphoria itself can be translated this
way: see `-l` and `-ldb` in [Command line switches](../using/command-line.md). For your own program,
[`translate`] is easier.

**Parameters:**

- `MsgNum`: the number of the text
- `LocalQuals`: the languages to look for, in this order, such as `{"de_AT", "de"}`, or one of them
- `DBBase`: the start of the name of the databases

**Returns:** The text, or 0 if there is none.

The databases are those of [`std/eds.e`](eds.md), and the texts are in their table `"1"`. With
`"de"` and `"texts"`, this looks for the number 42 in these places:

1. the key `42` in `texts_de.edb`
2. the keys `{"de", 42}`, `{"", 42}` and `42` in `texts.edb`

**See also:** [`translate`], [`locate_file`]

[`get_def_lang`]: #get_def_lang
[`get_lang_path`]: #get_lang_path
[`get`]: #get
[`lang_load`]: #lang_load
[`locate_file`]: filesys.md#locate_file
[`money`]: #money
[`number`]: #number
[`printf`]: io.md#printf
[`set_def_lang`]: #set_def_lang
[`set_lang_path`]: #set_lang_path
[`set`]: #set
[`sprintf`]: text.md#sprintf
[`translate`]: #translate
[`trsprintf`]: #trsprintf

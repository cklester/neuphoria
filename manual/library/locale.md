<!-- Made from include/std/locale.e by source/make_library.neu: change the comments there -->
# Languages and countries

```euphoria
include std/locale.e
```

Its namespace is `locale`.

- [Message Translation Functions](#message-translation-functions): [`set_lang_path`](#set_lang_path), [`get_lang_path`](#get_lang_path), [`lang_load`](#lang_load), [`set_def_lang`](#set_def_lang), [`get_def_lang`](#get_def_lang), [`translate`](#translate), [`trsprintf`](#trsprintf)
- [Time and Number Translation](#time-and-number-translation): [`set`](#set), [`get`](#get), [`money`](#money), [`number`](#number), [`datetime`](#datetime), [`get_text`](#get_text)

## Message Translation Functions

### set_lang_path

```euphoria
procedure set_lang_path(object pp)
```

Sets the language path.

**Parameters:**

- `pp`: an object, either an actual path or an atom.

When the language path is not set, and it is unset by default, [`set`] does not load any language file.

**See also:** [`set`]

### get_lang_path

```euphoria
function get_lang_path()
```

Gets the language path.

**Returns:** An object, the current language path.

**See also:** [`get_lang_path`]

### lang_load

```euphoria
function lang_load(sequence filename)
```

Loads a language file.

**Parameters:**

- `filename`: a sequence, the name of the file to load. If no file
  extension is supplied, then `".lng"` is used.

**Returns:** A language map, if successful. This is to be used when calling [`translate`].

If the load fails it returns a zero.

The language file must be made of lines which are either comments, empty lines
or translations. Note that leading whitespace is ignored on all lines except
continuation lines.

- *Comments* are lines that begin with a `#` character and extend to the end of the line.
- *Empty Lines* are ignored.
- *Translations* have two forms.

```text
keyword translation_text
```

In which the 'keyword' is a word that must not have any spaces in it.

```text
keyphrase = translation_text
```

In which the 'keyphrase' is anything up to the first `'='` symbol.

It is possible to have the translation text span multiple lines. You do this by
having `'&'` as the last character of the line. These are placed by newline characters
when loading.

**Example:**

```text
# Example translation file
#


hello Hola
world Mundo
greeting %s, %s!

help text = &
This is an example of some &
translation text that spans &
multiple lines.

# End of example PO #2
```

**See also:** [`translate`]

### set_def_lang

```euphoria
procedure set_def_lang(object langmap)
```

Sets the default language (translation) map.

**Parameters:**

- `langmap`: A value returned by [`lang_load`], or zero to remove any default map.

**Example:**

```euphoria
set_def_lang( lang_load("appmsgs") )
```

### get_def_lang

```euphoria
function get_def_lang()
```

Gets the default language (translation) map.

**Parameters:** none.

**Returns:** An object, a language map, or zero if there is no default language map yet.

**Example:**

```euphoria
object langmap = get_def_lang()
```

### translate

```euphoria
function translate(sequence word, object langmap = 0, object defval="", integer mode = 0)
```

Translates a word, using the current language file.

**Parameters:**

- `word`: a sequence, the word to translate.
- `langmap`: Either a value returned by [`lang_load`] or zero to use the default language map
- `defval`: a object. The value to return if the word cannot be translated.
  Default is "". If `defval` is `PINF` then the `word` is returned
  if it can not be translated.
- `mode`: an integer. If zero (the default) it uses `word` as the keyword and returns
  the translation text. If not zero it uses `word`
  as the translation and returns the keyword.

**Returns:** A sequence, the value associated with `word`, or `defval` if there
is no association.

**Example 1:**

```euphoria
sequence newword
newword = translate(msgtext)
if length(msgtext) = 0 then
   error_message(msgtext)
else
   error_message(newword)
end if
```

**Example 2:**

```euphoria
error_message(translate(msgtext, , PINF))
```

**See also:** [`set`], [`lang_load`]

### trsprintf

```euphoria
function trsprintf(sequence fmt, sequence data, object langmap = 0)
```

Returns a formatted string with automatic translation performed on the parameters.

**Parameters:**

- `fmt`: A sequence. Contains the formatting string. See [`printf`] for details.
- `data`: A sequence. Contains the data that goes into the formatted result. see [`printf`] for details.
- `langmap`: An object. Either 0 (the default) to use the default language maps, or
  the result returned from [`lang_load`] to specify a particular
  language map.

**Returns:** A sequence, the formatted result.

This works very much like the [`sprintf`] function. The difference is that the `fmt` sequence
and sequences contained in the `data` parameter are [`translated`][`translate`] before
passing them to [`sprintf`]. If an item has no translation, it remains unchanged.

Further more, after the translation pass, if the result text begins with `"__"`,
the `"__"` is removed.
This function can be used when you do not want an item to be translated.

**Example:**

```euphoria
-- Assuming a language has been loaded and
--   "greeting" translates as '%s %s, %s'
--   "hello"  translates as "G'day"
--   "how are you today" translates as "How's the family?"
sequence UserName = "Bob"
sequence result = trsprintf( "greeting", {"hello", "__" & UserName, "how are you today"})
   --> "G'day Bob, How's the family?"
```

## Time and Number Translation

### set

```euphoria
function set(sequence new_locale)
```

Sets the computer locale, and possibly loads an appropriate translation file.

**Parameters:**

- `new_locale`: a sequence representing a new locale.

**Returns:** An integer, either 0 on failure or 1 on success.

Locale strings have the following format: `xx_YY` or `xx_YY.xyz` .
The `xx` part refers to a culture, or main language or script. For instance, `"en"` refers to
English, `"de"` refers to German, and so on. For some languages, a script may be specified,
like `"mn_Cyrl_MN"` (Mongolian in cyrillic transcription).

The `YY` part refers to a subculture, or variant, of the main language. For instance, `"fr_FR"`
refers to metropolitan France, while `"fr_BE"` refers to the variant spoken in Wallonie, the
French speaking region of Belgium.

The optional `.xyz` part specifies an encoding, like `.utf8` or `.1252` . This is required in some cases.

### get

```euphoria
function get()
```

Gets the current locale string.

**Returns:** A sequence, a locale string.

**See also:** [`set`]

### money

```euphoria
function money(object amount)
```

Converts an amount of currency into a string representing that amount.

**Parameters:**

- `amount`: an atom, the value to write out.

**Returns:** A sequence, a string that writes out `amount` of current currency.

**Example:**

```euphoria
-- Assuming an en_US locale
money(1020.5) -- returns"$1,020.50"
```

**See also:** [`set`], [`number`]

### number

```euphoria
function number(object num)
```

Converts a number into a string representing that number.

**Parameters:**

- `num`: an atom, the value to write out.

**Returns:** A sequence, a string that writes out `num`.

**Example:**

```euphoria
-- Assuming an en_US locale
number(1020.5) -- returns "1,020.50"
```

**See also:** [`set`], [`money`]

### datetime

```euphoria
function datetime(sequence fmt, datetime:datetime dtm)
```

Formats a date according to current locale.

**Parameters:**

- `fmt`: A format string, as described in datetime:[`format`]
- `dtm`: the datetime to write out.

**Returns:** A sequence, representing the formatted date.

**Example:**

```euphoria
include std/datetime.e

datetime("Today is a %A", datetime:now())
```

**See also:** [`datetime:format`]

### get_text

```euphoria
function get_text(integer MsgNum, sequence LocalQuals = {}, sequence DBBase = "teksto")
```

Gets the text associated with the message number in the requested locale.

**Parameters:**

- `MsgNum`: An integer. The message number whose text you are trying to get.
- `LocalQuals`: A sequence. Zero or more locale codes. Default is `{}`.
- `DBBase`: A sequence. The base name for the database files containing the
  locale text strings. The default is `"teksto"`.

**Returns:** A string sequence, the text associated with the message number and locale.
The integer zero, if associated text can not be found for any reason.

- This first scans the database or databases linked to the locale codes supplied.
- The database name for each locale takes the format of `"<DBBase>_<Locale>.edb"`
  so if the default `DBBase` is used, and the locales supplied are `{"enus", "enau"}`
  the databases scanned are `"teksto_enus.edb"` and `"teksto_enau.edb"`.
  The database table name searched is `"1"` with the key being the message number,
  and the text is the record data.
- If the message is not found in these databases (or the databases do not exist)
  a database called `"<DBBase>.edb"` is searched. Again the table name is `"1"` but
  it first looks for keys with the format `{<locale>,msgnum}` and failing that it
  looks for keys in the format `{"", msgnum}`, and if that fails it looks for a
  key of just the `msgnum`.

[`datetime:format`]: datetime.md#format
[`format`]: datetime.md#format
[`get_lang_path`]: #get_lang_path
[`lang_load`]: #lang_load
[`money`]: #money
[`number`]: #number
[`printf`]: io.md#printf
[`set`]: #set
[`sprintf`]: text.md#sprintf
[`translate`]: #translate

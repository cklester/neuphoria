# Unicode in Neuphoria

`include/std/unicode.e` has its work done in C, by the first two of these files:

- `source/be_utf8.c` converts UTF-8 and UTF-16. It has no tables, and any part of
  the runtime can call it: see `be_unicode.h`.
- `source/be_unicode.c` does case, normal forms and characters, with the tables in
  `source/be_unicode_data.h`. A translated program has it only if it uses it: on
  Windows x64 a program that prints "hello" is 790 KB, one that calls
  `upper_case()` 926 KB.
- `source/be_letters.c` has the letters, capitals and small letters of every alphabet for
  `upper()`, `lower()`, `t_alpha()` and the like, which give one character for each: 20 KB of
  tables in `source/be_letters_data.h`, in every program.

The tables are made from the
**Unicode Character Database 18.0.0** (published 2026-09-01; licence: `LICENSE`)
by the program here, `mkunicode.ex`.

## Why these tables, and not utf8proc

[utf8proc](https://github.com/JuliaStrings/utf8proc) is a good C library for
the same job. Measured on 2026-12-23 on Windows x64, with version 2.12.0:

| | Tables made here, in C | utf8proc | The same tables in Euphoria code |
| --- | --- | --- | --- |
| Added to `neu`, and to a translated program that uses them | 139 KB | 352 KB | 0 (a 247 KB include file) |
| Added to each start of a program that uses them | nothing measurable | not measured | about 42 ms |
| NFC of 1 MB of UTF-8 of European text | 10 ms | 13 ms | not measured |
| The same, of Korean and Japanese text | 7 ms | 6 ms | not measured |
| The same, of 80 KB of accents alone, made to waste time | 0.2 ms, and time grows with length only | 322 ms, and grows with the square of the length | not measured |
| Upper case of `ß` | `SS`, as Unicode has it | `ẞ`: one code point for one only | |

So the tables made here are smaller, about as fast, and do all of case mapping.
utf8proc would still have needed code of ours for that, and to turn sequences
into its arrays and back.

## A new version of Unicode

1. Download these files of the new version, from
   `https://www.unicode.org/Public/<version>/ucd/`, into one folder:
   `UnicodeData.txt`, `CaseFolding.txt`, `SpecialCasing.txt`,
   `CompositionExclusions.txt`, `DerivedCoreProperties.txt`,
   `NormalizationTest.txt`, `auxiliary/GraphemeBreakProperty.txt`,
   `auxiliary/GraphemeBreakTest.txt` and `emoji/emoji-data.txt`.
2. Make the tables and the tests, from the top of the repository:

   ```
   neu source/unicode/mkunicode.ex <folder> source/be_unicode_data.h
   neu source/unicode/mkunicode.ex -letters <folder> source/be_letters_data.h
   neu source/unicode/mkunicode.ex -tests <folder> tests/unicode
   ```

3. Read what changed in [UAX #29](https://www.unicode.org/reports/tr29/), the
   rules for where a character ends: `breaks_before()` in `be_unicode.c` follows
   them. In 18.0 rule GB9c changed, for example.
4. Update the version in `std/unicode.e`, `tests/t_unicode.e` and here, build,
   and run `tests/t_unicode.e`.

## The tests

`tests/unicode/normalization.txt` has every line of `NormalizationTest.txt`
except those for single Hangul syllables, 11172 of 20171. Those follow a rule,
and `t_unicode.e` makes them itself. It also checks that every code point the
file does not list stays as it is, as the file asks. `graphemes.txt` has all of
`GraphemeBreakTest.txt`.

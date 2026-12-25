# Next release

## A string type

- **`string name = "Ann"`** holds only text. Anything else put in it is an error, also a single element such as `3.5`.
- **`string(x)`** tells text from a list of numbers. The two are still equal: `"Hi"` equals `{72,105}`, and everything that works on a sequence works on a string.
- **`?`, `print` and `sprint` show text as text:** `"Hi"` instead of `{72,105}`.
- **Text takes far less memory**, a byte for a character instead of eight, and searching, comparing and joining it is much faster.

### What to change in a program

The page "Coming from Euphoria 4: Strings" in the manual has the details. **None of these gives an error:**

- What `? "Hi"`, `print` and `sprint` write has quotes now. `value()` and `get()` read both forms, but Euphoria 4 reads only the simple ones.
- `string({72,105})` is 0. The type `string` in `std/types.e` accepted every list of characters; that test is now `all_characters(x)`.
- Text that starts as `{}`, or comes from `repeat(' ', 10)`, is a list of numbers. It works as before, but it is shown as numbers. Start with `""`, or use a `string` variable.
- Text read from an EDS database is a list of numbers too. Put it in a `string` variable.
- `json_from_data` and `json_reply` write a string as a JSON string and any other sequence as an array. `{72,105}` becomes `[72,105]`, not `"Hi"`, and `{}` becomes `[]`, not `""`. Text that starts as `{}` is written as numbers.

A program that has its own type named `string` keeps it. `serialize()` marks strings, so Euphoria 4 cannot read what it writes now; Neuphoria reads old files.

Two old errors are gone: `s = tail(s, n)` with all of `s` freed it too early, and `insert` or `splice` after a slice could write past the end of the sequence.

## Keeping values by name

- **`std/store.e`** is new: a file that works like a map. `store_put(s, "window", {800, 600})` keeps any value, and `store_get(s, "window")` gives it back, also the next time the program runs. The file is an SQLite database, so a crash does not damage it, and several programs can use it at once.
- **`std/store_eds.e`** copies the tables of an old EDS database to a store.

## Text in any language

- **A text is a sequence of characters.** `length("中文")` is 2, and `s[i]` is a whole character. Files in text mode, the console, pipes, web pages, JSON, SQLite and C functions are converted from and to UTF-8 for you.
- **Text and comments of a program** can have any character, and `'é'` is one.
- **File names, program arguments and environment variables** work in any language on Windows too.
- **`upper`, `lower`, `t_alpha`, `t_upper`** and the like know every alphabet. Regular expressions work on characters.
- **`std/unicode.e`** is new: full rules for upper and lower case, normal forms, the characters a reader sees, UTF-8 and UTF-16.
- **`read_bytes` and `write_bytes`** in `std/pipeio.e`.
- **Keys have one set of numbers** on Windows, Linux and macOS, with names in `std/console.e`: `KC_LEFT`, `KC_F1`, `KC_LEFT + KM_CONTROL`. A typed character is its own number.

### What to change in a program

English text and files in binary mode work as before. Look at the page "Coming from Euphoria 4: Text" in the manual if a program

- reads or writes a picture or other data with `read_file` or `write_file` and no mode: add `BINARY_MODE`. **Nothing warns you: the data is damaged without an error**;
- writes data to a file opened with `"w"`, or reads it with `"r"`: use `"wb"` and `"rb"`;
- writes UTF-8 by hand, such as `"\xC3\xA9"`, or converts text itself;
- sends accented text through a socket: use `utf8_encode`;
- has accented text in an EDS database: old records hold bytes;
- uses `length(text)` as a size in bytes;
- compares keys with numbers. On Linux and macOS, Enter is 13 now, not 10, and Backspace 8, not 127. **Nothing warns you.** Special keys have the same numbers as on Windows, and `key_codes` and `set_keycodes` are gone.

Writing a value above 255 to a file in binary mode now stops the program with an error. It used to write only a part of the value.

**Windows 10 version 1903 or later** is needed.

`uname()` gives the real version of Windows: `"Windows10"` or `"Windows11"`, with its build number. It used to say `"Windows8"` on both.

`split` and `split_limit` in `std/regex.e` give every piece. They dropped a last piece that was empty or had one character: `"a,b,"` split at the commas is now `{"a", "b", ""}`, and an empty text gives `{""}`.

`get_ovector_size` in `std/regex.e` gives the number of groups in a pattern, as the manual says. Without a maximum it gave 0 for a pattern with groups, and with one it gave one too many. `find` gives the same groups as before.

## Pointers and handles from C are exact

On a 64-bit system, a pointer or handle with its highest bit set came back from C as a different one, because it was rounded. Windows gives such handles by chance, so a program could draw with the wrong pen, or fail, in one run and not in the next. The demos `taskwire` and `winwire` did.

- **`C_POINTER` and `peek_pointer` give a signed integer**, so `INVALID_HANDLE_VALUE` is `-1`, as in C.
- **A pointer is never rounded.** A number that is too large to be one is an error.
- **`C_SIZE_T` and `C_UINTPTR` are unsigned numbers**, no longer other names for `C_POINTER`.

### What to change in a program

- Test a handle with `= 0` or `!= 0`. **Nothing warns you if you use `> 0` or `<= 0`**, and a good handle can be negative now.
- Write `-1` for a pointer that is all ones, not `#FFFFFFFFFFFFFFFF`.
- Use `C_ULONGLONG` or `peek8u` for a 64-bit number that is not a pointer.

"Pointers and Handles" in the manual has the details.

## Call-backs in eu.ex

Call-backs work in `eu.ex`, the interpreter written in Euphoria, on every 64-bit system: `call_back(id)`, which crashed there when C called it, and `call_back(id, arg_types, return_type)`, which was refused. On a 32-bit system `call_back` is an error in `eu.ex`; `neu` and `neuc` are as before.

`call_stack()` in `eu.ex` gives the calls of the program that it runs. It gave those of the interpreter itself.

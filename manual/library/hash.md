<!-- Made from include/std/hash.e by source/make_library.neu: change the comments there -->
# Hashes

```euphoria
include std/hash.e
```

Its namespace is `stdhash`.

## Type Constants

`HSIEH30`, `HSIEH32`, `ADLER32`, `FLETCHER32`, `SHA256`

## Routines

### hash

```euphoria
function hash(object source, atom algo)
```

Calculates a hash value for a *key* using the algorithm `algo`.

**Parameters:**

- `source`: Any Neuphoria object
- `algo`: A code indicating which algorithm to use.
  - `HSIEH30` uses Hsieh. Returns a 30-bit (a Neuphoria integer). Fast and good dispersion
  - `HSIEH32` uses Hsieh. Returns a 32-bit value. Fast and very good dispersion
  - `ADLER32` uses Adler. Very fast and reasonable dispersion, especially for small strings
  - `FLETCHER32` uses Fletcher. Very fast and good dispersion
  - `SHA256` uses SHA-256, for a `source` that is a sequence of bytes, 0 to 255.
    Slower, but nobody can find two sources with the same result, so it tells
    whether data is what it should be. See [`sha256`].
  - 0 and above (integers and decimals) and non-integers less than zero use
    the cyclic variant `(hash = hash * algo + c)`.
    This is a fast and good to excellent
    dispersion depending on the value of *algo*. Decimals give better
    dispersion but are slightly slower.

**Returns:**

- For `HSIEH30`, an integer of 30 bits.
- For `SHA256`, a sequence of 8 integers of 32 bits.
- For all others, an integer of 32 bits.

- For `algo` values from zero to less than one, that actual value used is `(algo + 69096)`.

**Example:**

```euphoria
? hash("The quick brown fox jumps over the lazy dog", 0         ) --> 3071488335
? hash("The quick brown fox jumps over the lazy dog", 99        ) --> 4122557553
? hash("The quick brown fox jumps over the lazy dog", 99.94     ) -->   95918096
? hash("The quick brown fox jumps over the lazy dog", -99.94    ) --> 4175585990
? hash("The quick brown fox jumps over the lazy dog", HSIEH30   ) -->   96435427
? hash("The quick brown fox jumps over the lazy dog", HSIEH32   ) -->   96435427
? hash("The quick brown fox jumps over the lazy dog", ADLER32   ) --> 1541148634
? hash("The quick brown fox jumps over the lazy dog", FLETCHER32) --> 1730140417
? hash(123,                                           99        ) --> 1188623852
? hash(1.23,                                          99        ) --> 3808916725
? hash({1, {2,3, {4,5,6}, 7}, 8.9},                   99        ) -->  526266621
```

### sha256

```euphoria
function sha256(sequence bytes)
```

Calculates the SHA-256 of some bytes, as text.

**Parameters:**

- `bytes`: a sequence of bytes, 0 to 255

**Returns:** A sequence, 64 hexadecimal digits in lower case, as other programs and download
pages show it.

Text with other characters than those of English has to be made bytes first, with
[`utf8_encode`]. A sequence with anything but bytes in it is an error.

This is not a way to store passwords: it is fast, so many can be tried. Use
[`hash_password`] for them.

**Example:**

```euphoria
puts(1, sha256("abc"))
-- ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad
```

**See also:** [`sha256_file`], [`hash`]

### sha256_file

```euphoria
function sha256_file(sequence name)
```

Calculates the SHA-256 of a file.

**Parameters:**

- `name`: a sequence, the name of the file

**Returns:** An object, 64 hexadecimal digits in lower case, or -1 if the file cannot be read.

**Example:**

```euphoria
if not equal(sha256_file("neuphoria.zip"), expected) then
    puts(1, "This is not the file it should be.\n")
end if
```

**See also:** [`sha256`]

[`hash_password`]: password.md#hash_password
[`hash`]: #hash
[`sha256_file`]: #sha256_file
[`sha256`]: #sha256
[`utf8_encode`]: unicode.md#utf8_encode

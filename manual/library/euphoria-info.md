<!-- Made from include/euphoria/info.e by source/make_library.neu: change the comments there -->
# Version and build of Neuphoria

```euphoria
include euphoria/info.e
```

Its namespace is `info`.

The version here is that of the language, which is 4.2.0. Neuphoria itself has its own version, such as
1.0.0-alpha.8: `neu -version` shows it.

```euphoria
include euphoria/info.e

? version()                              -- 40200
puts(1, version_string_long() & "\n")
-- such as 4.2.0 development (8c454fd3a1b2, 2027-01-02 03:04:12) for Windows 64-bit
```

- [The version](#the-version): [`is_developmental`](#is_developmental), [`is_release`](#is_release), [`version`](#version), [`version_major`](#version_major), [`version_minor`](#version_minor), [`version_patch`](#version_patch), [`version_node`](#version_node), [`version_revision`](#version_revision), [`version_date`](#version_date), [`version_type`](#version_type), [`version_string`](#version_string), [`version_string_short`](#version_string_short), [`version_string_long`](#version_string_long)
- [The system](#the-system): [`platform_name`](#platform_name), [`arch_bits`](#arch_bits)
- [Copyrights](#copyrights): [`euphoria_copyright`](#euphoria_copyright), [`pcre_copyright`](#pcre_copyright), [`all_copyrights`](#all_copyrights)
- [The start](#the-start): [`start_time`](#start_time)
- [Folders of libraries](#folders-of-libraries): [`include_paths`](#include_paths)

## The version

### is_developmental

```euphoria
constant is_developmental
```

1 if this is a development version, otherwise 0. So far all versions are.

### is_release

```euphoria
constant is_release
```

1 if this is not a development version, otherwise 0.

### version

```euphoria
function version()
```

Gives the version of the language as one number, which is easy to compare.

**Returns:** An integer: 10000 times the first part, plus 100 times the second, plus the third. So 4.2.0 is 40200.

**Example:**

```euphoria
if version() < 40200 then
    puts(2, "This program needs a newer Neuphoria.\n")
    abort(1)
end if
```

**See also:** [`version_string_short`]

### version_major

```euphoria
function version_major()
```

Gives the first part of the version: 4 for 4.2.0.

### version_minor

```euphoria
function version_minor()
```

Gives the second part of the version: 2 for 4.2.0.

### version_patch

```euphoria
function version_patch()
```

Gives the third part of the version: 0 for 4.2.0.

### version_node

```euphoria
function version_node(integer full = 0, integer n = 12)
```

Gives the commit that this Neuphoria was built from.

**Parameters:**

- `full`: 1 to have the whole id. The default is 0.
- `n`: how many characters to give otherwise. The default is 12.

**Returns:** A text: the start of the commit's id, or all 40 characters of it.

### version_revision

```euphoria
function version_revision()
```

Gives the number of the revision. It is always -1, because git has no such numbers: use
[`version_node`].

### version_date

```euphoria
function version_date(integer full = 0)
```

Gives the date of the commit that this Neuphoria was built from, in UTC.

**Parameters:**

- `full`: 1 to have the time too. A development version always gives it. The default is 0.

**Returns:** A text, such as `"2027-01-02"` or `"2027-01-02 03:04:12"`.

### version_type

```euphoria
function version_type()
```

Gives the kind of version.

**Returns:** A text: `"development"`, or another word in a version that is not one.

### version_string

```euphoria
function version_string(integer full = 0)
```

Gives the version with the commit it was built from.

**Parameters:**

- `full`: 1 to have the time of the commit too. A development version always shows it. The default is 0.

**Returns:** A text, such as `"4.2.0 development (8c454fd3a1b2, 2027-01-02 03:04:12)"`.

**See also:** [`version_string_long`], [`version_string_short`]

### version_string_short

```euphoria
function version_string_short()
```

Gives the version as a text.

**Example:**

```euphoria
puts(1, version_string_short() & "\n")
-- such as 4.2.0
```

**See also:** [`version`], [`version_string`]

### version_string_long

```euphoria
function version_string_long(integer full = 0)
```

Gives what [`version_string`] does, with the system and the number of bits.

**Parameters:**

- `full`: as for [`version_string`].

**Returns:** A text, such as `"4.2.0 development (8c454fd3a1b2, 2027-01-02 03:04:12) for Windows 64-bit"`.

## The system

### platform_name

```euphoria
function platform_name()
```

Gives the name of the system that the program runs on.

**Returns:** A text: `"Windows"`, `"Linux"`, `"OS X"` (which is macOS), `"FreeBSD"`, `"OpenBSD"` or `"NetBSD"`.

**See also:** [`platform`]

### arch_bits

```euphoria
function arch_bits()
```

Gives how many bits an address has in this Neuphoria.

**Returns:** A text: `"64-bit"` or `"32-bit"`.

## Copyrights

### euphoria_copyright

```euphoria
function euphoria_copyright()
```

Gives the copyright of Neuphoria itself.

**Returns:** `{name and version, copyright}`: two texts.

### pcre_copyright

```euphoria
function pcre_copyright()
```

Gives the copyright of PCRE, which does the regular expressions.

**Returns:** `{name and version, copyright}`: two texts.

### all_copyrights

```euphoria
function all_copyrights()
```

Gives the copyrights of Neuphoria and of what it has inside. `neu -copyright` shows them. The
licences themselves are in the folder `licenses` of a download.

**Returns:** A sequence of pairs: `{name, copyright}`.

## The start

### start_time

```euphoria
function start_time()
```

Gives when Neuphoria started, before it read the program.

**Returns:** An atom, to compare with [`time`].

**Example:**

```euphoria
printf(1, "Ready after %.2f seconds\n", time() - start_time())
-- such as Ready after 0.05 seconds
```

## Folders of libraries

### include_paths

```euphoria
function include_paths(integer convert)
```

Gives the folders in which Neuphoria looks for the files of an `include`.

**Parameters:**

- `convert`: has no effect. It is there for older programs.

**Returns:** A sequence of paths, in the order in which they are searched.

In a program made with `neuc` the list is empty. The folders would be those of the computer that made the
program, and it does not tell others about them.

**Example:**

```euphoria
for folder in include_paths(0) do
    puts(1, folder & "\n")
end for
```

**See also:** [eu.cfg](../configuration.md), [include](../language/include.md), [`option_switches`]

[`option_switches`]: cmdline.md#option_switches
[`platform`]: os.md#platform
[`time`]: datetime.md#time
[`version_node`]: #version_node
[`version_string_long`]: #version_string_long
[`version_string_short`]: #version_string_short
[`version_string`]: #version_string
[`version`]: #version

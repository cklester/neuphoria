<!-- Made from include/euphoria/info.e by source/make_library.neu: change the comments there -->
# Version and build of Neuphoria

```euphoria
include euphoria/info.e
```

Its namespace is `info`.

- [Build Type Constants](#build-type-constants): [`is_developmental`](#is_developmental), [`is_release`](#is_release)
- [Numeric Version Information](#numeric-version-information)
- [Compiled Platform Information](#compiled-platform-information): [`platform_name`](#platform_name), [`arch_bits`](#arch_bits), [`version`](#version), [`version_major`](#version_major), [`version_minor`](#version_minor), [`version_patch`](#version_patch), [`version_node`](#version_node), [`version_revision`](#version_revision), [`version_date`](#version_date)
- [String Version Information](#string-version-information): [`version_type`](#version_type), [`version_string`](#version_string), [`version_string_short`](#version_string_short), [`version_string_long`](#version_string_long)
- [Copyright Information](#copyright-information): [`euphoria_copyright`](#euphoria_copyright), [`pcre_copyright`](#pcre_copyright), [`all_copyrights`](#all_copyrights)
- [Timing Information](#timing-information): [`start_time`](#start_time)
- [Configure Information](#configure-information): [`include_paths`](#include_paths)

## Build Type Constants

### is_developmental

```euphoria
constant is_developmental
```

Is this build a developmental build?

### is_release

```euphoria
constant is_release
```

Is this build a release build?

## Numeric Version Information

## Compiled Platform Information

### platform_name

```euphoria
function platform_name()
```

Get the platform name

**Returns:** A sequence, containing the platform name, i.e. Windows, Linux, FreeBSD or OS X.

### arch_bits

```euphoria
function arch_bits()
```

Get the native architecture word size.

**Returns:** A sequence in the form of "%d-bit", where %d is the word size for the
architecture for which this version of euphoria was built.

### version

```euphoria
function version()
```

Get the version, as an integer, of the host Neuphoria

**Returns:** An integer, representing Major, Minor and Patch versions. Version
4.0.0 will return 40000, 4.0.1 will return 40001,
5.6.2 will return 50602, 5.12.24 will return 512624, etc...

### version_major

```euphoria
function version_major()
```

Get the major version of the host Neuphoria

**Returns:** An integer, representing the Major version number. Version 4.0.0 will
return 4, version 5.6.2 will return 5, etc...

### version_minor

```euphoria
function version_minor()
```

Get the minor version of the hosting Neuphoria

**Returns:** An integer, representing the Minor version number. Version 4.0.0
will return 0, 4.1.0 will return 1, 5.6.2 will return 6, etc...

### version_patch

```euphoria
function version_patch()
```

Get the patch version of the hosting Neuphoria

**Returns:** An integer, representing the Path version number. Version 4.0.0
will return 0, 4.0.1 will return 1, 5.6.2 will return 2, etc...

### version_node

```euphoria
function version_node(integer full = 0, integer n = 12)
```

Get the source code node id of the hosting Neuphoria

**Parameters:**

- `full`: If TRUE, the full node id is returned. If FALSE
  only the first `n` characters of the node id is returned.
  Typically the short node id is considered unique.
- `n`: Maximum number of characters to return.

**Returns:** A text sequence, containing the source code management systems
node id that globally identifies the executing Neuphoria.

### version_revision

```euphoria
function version_revision()
```

Get the source code revision of the hosting Neuphoria

**Returns:** A text sequence, containing the source code management systems
revision number that the executing Neuphoria was built from.

### version_date

```euphoria
function version_date(integer full = 0)
```

Get the compilation date of the hosting Neuphoria

**Parameters:**

- `full`: Standard return value is a string formatted as `CCYY-MM-DD`. However,
  if this is a development build or the `full` parameter is TRUE (1), then
  the result will be formatted as `CCYY-MM-DD HH:MM:SS`.

**Returns:** A text sequence containing the commit date of the
the associated SCM revision.

The date/time is UTC.

## String Version Information

### version_type

```euphoria
function version_type()
```

Get the type version of the hosting Neuphoria

**Returns:** A sequence, representing the Type version string. Version 4.0.0 alpha 1
will return `alpha 1`. 4.0.0 beta 2 will return `beta 2`. 4.0.0 final,
or release, will return `release`.

### version_string

```euphoria
function version_string(integer full = 0)
```

Get a normal version string

**Parameters:**

- `full`: Return full version information regardless of
  developmental/production status.

**Returns:** A **#sequence**, representing the entire version information in one string.
The amount of detail you get depends on if this version of Neuphoria has
been compiled as a developmental version (more detailed version information)
or if you have indicated TRUE for the `full` argument.

Example return values

- "4.0.0 alpha 3 (ab8e98ab3ce4,2010-11-18)"
- "4.0.0 release (8d8874dc9e0a, 2010-12-22)"
- "4.1.5 development (12332:e8d8787af7de, 2011-07-18 12:55:03)"

### version_string_short

```euphoria
function version_string_short()
```

Get a short version string

**Returns:** A sequence, representing the Major, Minor and Patch all in
one string.

Example return values:

- "4.0.0"
- "4.0.2"
- "5.6.2"

### version_string_long

```euphoria
function version_string_long(integer full = 0)
```

Get a long version string

**Parameters:**

- `full`: Return full version information regardless of
  developmental/production status.

**Returns:** A **#sequence**, representing the entire version information in one string.
The amount of detail you get depends on if this version of Neuphoria has
been compiled as a developmental version (more detailed version information)
or if you have indicated TRUE for the `full` argument.

Example return values

- "4.0.0 alpha 3 (ab8e98ab3ce4,2010-11-18) for Windows 32-bit"
- "4.0.0 release (8d8874dc9e0a, 2010-12-22) for Linux 32-bit"
- "4.1.5 development (12332:e8d8787af7de, 2011-07-18 12:55:03) for OS X 64-bit"

## Copyright Information

### euphoria_copyright

```euphoria
function euphoria_copyright()
```

Get the copyright statement for Neuphoria

**Returns:** A sequence, containing 2 sequences: product name and copyright message

**Example:**

```euphoria
sequence info = euphoria_copyright()
-- info = {
--     "Euphoria v4.0.0 alpha 3",
--     "Copyright (c) XYZ, ABC\n" &
--     "Copyright (c) ABC, DEF"
-- }
```

### pcre_copyright

```euphoria
function pcre_copyright()
```

Get the copyright statement for PCRE.

**Returns:** A sequence, containing 2 sequences: product name and copyright message.

**See also:** [`euphoria_copyright`]

### all_copyrights

```euphoria
function all_copyrights()
```

Get all copyrights associated with this version of Neuphoria.

**Returns:** A sequence, of product names and copyright messages.

```euphoria
{
    { ProductName, CopyrightMessage },
    { ProductName, CopyrightMessage },
    ...
}
```

## Timing Information

### start_time

```euphoria
function start_time()
```

Neuphoria start time.

This time represents the time Neuphoria itself started. This
time is recorded before any of the users code is opened, parsed
or executed. It can provide accurate timing information as to
how long it takes for your application to go from start time
to usable time.

**Returns:** An atom representing the start time of Neuphoria itself

## Configure Information

### include_paths

```euphoria
function include_paths(integer convert)
```

Returns the list of include paths, in the order in which they are searched

**Parameters:**

- `convert`: an integer, which has no effect. It is there for older programs.

**Returns:** A sequence, of strings, each holding a fully qualified include path.

The paths are ordered in the order they are searched:

1. current directory
2. configuration file,
3. command line switches,
4. EUINC
5. a default based on EUDIR.

In a program made with `neuc` the list is empty: the folders are those of the computer
that made the program, and it does not tell others about them.

**Example:**

```euphoria
sequence s = include_paths(0)
-- s might contain
{
  "/usr/euphoria/tests",
  "/usr/euphoria/include",
  "./include",
  "../include"
}
```

**See also:** [eu.cfg](../configuration.md), [include](../language/include.md), [`option_switches`]

[`euphoria_copyright`]: #euphoria_copyright
[`option_switches`]: cmdline.md#option_switches

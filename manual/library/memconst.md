<!-- Made from include/std/memconst.e by source/make_library.neu: change the comments there -->
# Names for the protection of memory

```euphoria
include std/memconst.e
```

Its namespace is `memconst`.

- [Microsoft Windows Memory Protection Constants](#microsoft-windows-memory-protection-constants): [`PAGE_EXECUTE`](#page_execute), [`PAGE_EXECUTE_READ`](#page_execute_read), [`PAGE_EXECUTE_READWRITE`](#page_execute_readwrite), [`PAGE_EXECUTE_WRITECOPY`](#page_execute_writecopy), [`PAGE_WRITECOPY`](#page_writecopy), [`PAGE_READWRITE`](#page_readwrite), [`PAGE_READONLY`](#page_readonly), [`PAGE_NOACCESS`](#page_noaccess)
- [Standard Library Memory Protection Constants](#standard-library-memory-protection-constants): [`PAGE_NONE`](#page_none), [`PAGE_READ_EXECUTE`](#page_read_execute), [`PAGE_READ_WRITE`](#page_read_write), [`PAGE_READ`](#page_read), [`PAGE_READ_WRITE_EXECUTE`](#page_read_write_execute), [`PAGE_WRITE_EXECUTE_COPY`](#page_write_execute_copy), [`PAGE_WRITE_COPY`](#page_write_copy)

## Microsoft Windows Memory Protection Constants

These constant names are taken right from Microsoft's Memory Protection constants.

### PAGE_EXECUTE

```euphoria
constant PAGE_EXECUTE
```

You may run the data in this page

### PAGE_EXECUTE_READ

```euphoria
constant PAGE_EXECUTE_READ
```

You may read or run the data

### PAGE_EXECUTE_READWRITE

```euphoria
constant PAGE_EXECUTE_READWRITE
```

You may run, read or write in this page

### PAGE_EXECUTE_WRITECOPY

```euphoria
constant PAGE_EXECUTE_WRITECOPY
```

You may run or write in this page

### PAGE_WRITECOPY

```euphoria
constant PAGE_WRITECOPY
```

You may write to this page.

### PAGE_READWRITE

```euphoria
constant PAGE_READWRITE
```

You may read or write in this page.

### PAGE_READONLY

```euphoria
constant PAGE_READONLY
```

You may only read data in this page

### PAGE_NOACCESS

```euphoria
constant PAGE_NOACCESS
```

You have no access to this page

## Standard Library Memory Protection Constants

Memory Protection Constants are the same constants names and meaning
across all platforms yet possibly of different numeric value.
They are only necessary for [`allocate_protect`]

The constant names are created like this:  You have four aspects of protection
READ, WRITE, EXECUTE and COPY.
You take the word PAGE and you concatonate an underscore and the aspect
in the order above.  For example: PAGE_WRITE_EXECUTE
The sole exception to this nomenclature is when you will have no acesss to the page the
constant is called PAGE_NONE.

### PAGE_NONE

```euphoria
constant PAGE_NONE
```

You have no access to this page.

### PAGE_READ_EXECUTE

```euphoria
constant PAGE_READ_EXECUTE
```

You may read or run the data
An alias to PAGE_EXECUTE_READ

### PAGE_READ_WRITE

```euphoria
constant PAGE_READ_WRITE
```

You may read or write to this page
An alias to PAGE_READWRITE

### PAGE_READ

```euphoria
constant PAGE_READ
```

You may only read to this page
An alias to PAGE_READONLY

### PAGE_READ_WRITE_EXECUTE

```euphoria
constant PAGE_READ_WRITE_EXECUTE
```

You may run, read or write in this page
An alias to PAGE_EXECUTE_READWRITE

### PAGE_WRITE_EXECUTE_COPY

```euphoria
constant PAGE_WRITE_EXECUTE_COPY
```

You may run or write to this page.  Data
will copied for use with other processes when
you first write to it.

### PAGE_WRITE_COPY

```euphoria
constant PAGE_WRITE_COPY
```

You may write to this page.  Data
will copied for use with other processes when
you first write to it.

[`allocate_protect`]: machine.md#allocate_protect

<!-- Made from include/std/serialize.e by source/make_library.neu: change the comments there -->
# Values as bytes

```euphoria
include std/serialize.e
```

Its namespace is `serialize`.

## Routines

### deserialize

```euphoria
function deserialize(object sdata, integer pos = 1)
```

Converts a serialized object in to a standard Neuphoria object.

**Parameters:**

- `sdata`: either a sequence containing one or more concatenated serialized objects or
  an open file handle. If this is a file handle, the current position in the
  file is assumed to be at a serialized object in the file.
- `pos`: optional index into `sdata`. If omitted 1 is assumed. The index must
  point to the start of a serialized object.

**Returns:** The return **value**, depends on the input type.

- If `sdata` is a file handle then
  this function returns a Neuphoria object that had been stored in the file, and
  moves the current file to the first byte after the stored object.
- If `sdata` is a sequence then this returns a two-element sequence.
  The *first* element is the Neuphoria object that corresponds to the serialized
  object that begins at index `pos`, and the *second* element is the index
  position in the input parameter just after the serialized object.

**Errors:** Stops with an error if the data is damaged, or ends too early, or if sequences in it are
more than 1024 deep in each other. For data from outside, use a `try` block.

A serialized object is one that has been returned from the [`serialize`] function.

**Example 1:**

```euphoria
sequence objcache
objcache = serialize(FirstName) &
           serialize(LastName) &
           serialize(PhoneNumber) &
           serialize(Address)

sequence res
integer pos = 1
res = deserialize( objcache , pos)
FirstName = res[1] pos = res[2]
res = deserialize( objcache , pos)
LastName = res[1] pos = res[2]
res = deserialize( objcache , pos)
PhoneNumber = res[1] pos = res[2]
res = deserialize( objcache , pos)
Address = res[1] pos = res[2]
```

**Example 2:**

```euphoria
sequence objcache
objcache = serialize({FirstName,
                     LastName,
                     PhoneNumber,
                     Address})

sequence res
res = deserialize( objcache )
FirstName = res[1][1]
LastName = res[1][2]
PhoneNumber = res[1][3]
Address = res[1][4]
```

**Example 3:**

```euphoria
integer fh
fh = open("cust.dat", "wb")
puts(fh, serialize(FirstName))
puts(fh, serialize(LastName))
puts(fh, serialize(PhoneNumber))
puts(fh, serialize(Address))
close(fh)

fh = open("cust.dat", "rb")
FirstName = deserialize(fh)
LastName = deserialize(fh)
PhoneNumber = deserialize(fh)
Address = deserialize(fh)
close(fh)
```

**Example 4:**

```euphoria
integer fh
fh = open("cust.dat", "wb")
puts(fh, serialize({FirstName,
                    LastName,
                    PhoneNumber,
                    Address}))
close(fh)

sequence res
fh = open("cust.dat", "rb")
res = deserialize(fh)
close(fh)
FirstName = res[1]
LastName = res[2]
PhoneNumber = res[3]
Address = res[4]
```

### serialize

```euphoria
function serialize(object x)
```

Converts a standard Neuphoria object in to a serialized version of it.

**Parameters:**

- `euobj`: any Neuphoria object.

**Returns:** A sequence, this is the serialized version of the input object.

A serialized object is one that has been converted to a set of byte values. This
can then by written directly out to a file for storage.

You can use the [`deserialize`] function to convert it back into a standard
Neuphoria object.

**Errors:** Sequences and maps can be 1024 deep in each other. Deeper is an error.

**Example 1:**

```euphoria
integer fh
fh = open("cust.dat", "wb")
puts(fh, serialize(FirstName))
puts(fh, serialize(LastName))
puts(fh, serialize(PhoneNumber))
puts(fh, serialize(Address))
close(fh)

fh = open("cust.dat", "rb")
FirstName = deserialize(fh)
LastName = deserialize(fh)
PhoneNumber = deserialize(fh)
Address = deserialize(fh)
close(fh)
```

**Example 2:**

```euphoria
integer fh
fh = open("cust.dat", "wb")
puts(fh, serialize({FirstName,
                    LastName,
                    PhoneNumber,
                    Address}))
close(fh)

sequence res
fh = open("cust.dat", "rb")
res = deserialize(fh)
close(fh)
FirstName = res[1]
LastName = res[2]
PhoneNumber = res[3]
Address = res[4]
```

### dump

```euphoria
function dump(sequence data, sequence filename)
```

Saves a Neuphoria object to disk in a binary format.

**Parameters:**

- `data`: any Neuphoria object.
- `filename`: the name of the file to save it to.

**Returns:** An integer, 0 if the file cannot be made or written, otherwise the number of bytes in the
created file.

If the named file does not exist it is created, otherwise it is overwritten.

You can use the [`load`] function to recover the data from the file.

**Example:**

```euphoria
include std/serialize.e
integer size = dump(myData, theFileName)
if size = 0 then
    puts(1, "Failed to save data to file\n")
else
    printf(1, "Saved file is %d bytes long\n", size)
end if
```

### load

```euphoria
function load(sequence filename)
```

Restores a Neuphoria object that has been saved to disk by [`dump`].

**Parameters:**

- `filename`: the name of the file to restore it from.

**Returns:** A sequence, the first element is the result code. If the result code is 0
then it means that the function failed: there is no such file, or it is damaged. Otherwise the restored data is in the
second element.

This is used to load back data from a file created by the [`dump`]
function.

**Example:**

```euphoria
include std/serialize.e
sequence mydata = load(theFileName)
if mydata[1] = 0 then
    puts(1, "Failed to load data from file\n")
else
    mydata = mydata[2] -- Restored data is in second element.
end if
```

[`deserialize`]: #deserialize
[`dump`]: #dump
[`load`]: #load
[`serialize`]: #serialize

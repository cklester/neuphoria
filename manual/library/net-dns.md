<!-- Made from include/std/net/dns.e by source/make_library.neu: change the comments there -->
# Names of computers

```euphoria
include std/net/dns.e
```

Its namespace is `dns`.

Finds the address of a computer from its name, and the other way round. [`connect`] and
[`send_to`] need an address. The web client does not: give it the name.

## What is found

Use these with what [`host_by_name`] and [`host_by_addr`] return.

| Name | Meaning |
| --- | --- |
| `HOST_OFFICIAL_NAME` | The name that the computer itself has |
| `HOST_ALIASES` | A sequence of its other names |
| `HOST_IPS` | A sequence of its addresses |
| `HOST_TYPE` | The family of the addresses, always that of IPv4 |

## Asking

Both routines wait for the answer, and stop all tasks meanwhile.

### host_by_name

```euphoria
function host_by_name(sequence name)
```

Finds the addresses of a computer from its name.

**Parameters:**

- `name`: the name, such as `"example.com"`

**Returns:** `{name, other names, addresses, type}`, or an atom if there is no such computer or nobody
could be asked. Look with `sequence(...)`, because the atom can be any number.

The addresses are texts such as `"93.184.216.34"`, for IPv4 only.

**Example:**

```euphoria
include std/net/dns.e

object found = host_by_name("localhost")
if sequence(found) then
    puts(1, found[HOST_IPS][1] & "\n")
else
    puts(1, "There is no such computer\n")
end if
```

**See also:** [`host_by_addr`], [`connect`]

### host_by_addr

```euphoria
function host_by_addr(sequence address)
```

Finds the name of a computer from its address.

**Parameters:**

- `address`: the address, such as `"127.0.0.1"`

**Returns:** The same as [`host_by_name`], or an atom if nothing was found or `address` is not an address.

Many addresses have no name. What you get may also be a name that the owner of the address made
up, so do not take it as proof of who somebody is.

**See also:** [`host_by_name`]

[`connect`]: socket.md#connect
[`host_by_addr`]: #host_by_addr
[`host_by_name`]: #host_by_name
[`send_to`]: socket.md#send_to

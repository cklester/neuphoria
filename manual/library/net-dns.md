<!-- Made from include/std/net/dns.e by source/make_library.neu: change the comments there -->
# DNS

```euphoria
include std/net/dns.e
```

Its namespace is `dns`.

- [Constants](#constants)
- [General Routines](#general-routines): [`dnsquery`](#dnsquery), [`getmxrr`](#getmxrr), [`getnsrr`](#getnsrr), [`getaddrinfo`](#getaddrinfo), [`host_by_name`](#host_by_name), [`host_by_addr`](#host_by_addr)

## Constants

`ADDR_FLAGS`, `ADDR_FAMILY`, `ADDR_TYPE`, `ADDR_PROTOCOL`, `ADDR_ADDRESS`

`HOST_OFFICIAL_NAME`, `HOST_ALIASES`, `HOST_IPS`, `HOST_TYPE`

`DNS_QUERY_STANDARD`, `DNS_QUERY_ACCEPT_TRUNCATED_RESPONSE`, `DNS_QUERY_USE_TCP_ONLY`, `DNS_QUERY_NO_RECURSION`, `DNS_QUERY_BYPASS_CACHE`, `DNS_QUERY_NO_WIRE_QUERY`, `DNS_QUERY_NO_LOCAL_NAME`, `DNS_QUERY_NO_HOSTS_FILE`, `DNS_QUERY_NO_NETBT`, `DNS_QUERY_WIRE_ONLY`, `DNS_QUERY_RETURN_MESSAGE`, `DNS_QUERY_TREAT_AS_FQDN`, `DNS_QUERY_DONT_RESET_TTL_VALUES`, `DNS_QUERY_RESERVED`, `NS_C_IN`, `NS_C_ANY`, `NS_KT_RSA`, `NS_KT_DH`, `NS_KT_DSA`, `NS_KT_PRIVATE`, `NS_T_A`, `NS_T_NS`, `NS_T_PTR`, `NS_T_MX`, `NS_T_AAAA`, `NS_T_A6`, `NS_T_ANY`

## General Routines

### dnsquery

```euphoria
function dnsquery(sequence dname, integer q_type, atom options)
```

Query DNS info.

**Parameters:**

- `dname`: a string, the name to look up
- `q_type`: an integer, the type of lookup requested
- `options`: an atom,

**Returns:** An object, either a negative integer on error, or a sequence of sequences in the form {{string ip_address, integer query_type, integer priority},...}.

For standard A record lookups, getaddrinfo is preferred.
But sometimes, more advanced DNS lookups are required.  Eventually,
this routine will support all types of DNS lookups.  In Neuphoria
4.0, only NS, MX, and A lookups are accepted.

**Example:**

```euphoria
result = dnsquery("yahoo.com",NS_T_MX,0)
if atom(result) then
    puts(1,"Uh, oh!")
else
    for ctr = 1 to length(result) do
        printf(1,"%s\t%d\t%d\n",result[ctr])
    end for
end if
```

**See also:** [`getaddrinfo`], [`getmxrr`], [`getnsrr`]

### getmxrr

```euphoria
function getmxrr(sequence dname, atom options)
```

Find a mail server for a given domain. If none can be found,
attempt a smart query by looking up common variations on
domain_name.

**Parameters:**

- `dname`: a string, the name to look up
- `options`: an atom,

**Returns:** An object, either a negative integer on error, or a sequence of sequences in the form {{string ip_address, integer query_type, integer priority},...}.

**See also:** [`dnsquery`]

### getnsrr

```euphoria
function getnsrr(sequence dname, atom options)
```

Find a name server for a given domain. If none can be found,
attempt a smart query by looking up common variations on
domain_name.

**Parameters:**

- `dname`: a string, the name to look up
- `options`: an atom,

**Returns:** An object, either a negative integer on error, or a sequence of sequences in the form {{string ip_address, integer query_type, integer priority},...}.

**See also:** [`dnsquery`]

### getaddrinfo

```euphoria
function getaddrinfo(object node, object service, object hints)
```

Retrieve information about a given server name and named service.

**Parameters:**

- `node`: an object, ???
- `service`: an object, ???
- `hints`: an object, currently not used

**Returns:** A sequence, of sequences containing the requested information.
The inner sequences have fields that can be accessed with public constants

- ADDR_FLAGS
- ADDR_FAMILY
- ADDR_TYPE
- ADDR_PROTOCOL
- ADDR_ADDRESS

Different DNS servers may return conflicting information about a
name, but getaddrinfo will only return the first.  Future
versions will allow multiple entries to be returned, so this
return format will keep programs using this library from breaking
when the functionality is added.  The hints parameter is not
currently used.  Service may be either a string containing the
service name, a string containing the port number, or an integer
port number between 0 and 65535.

**Example:**

```euphoria
puts(1,"The IP address and port for http://www.yahoo.com is "&
getaddrinfo("www.yahoo.com","http",0)&"\n")
```

### host_by_name

```euphoria
function host_by_name(sequence name)
```

Get the host information by name.

**Parameters:**

- `name`: host name

**Returns:** A `sequence`, containing

```euphoria
{
  official name,
  { alias1, alias2, ... },
  { ip1, ip2, ... },
  address_type
}
```

**Example:**

```euphoria
object data = host_by_name("www.google.com")
-- data = {
--   "www.l.google.com",
--   {
--     "www.google.com"
--   },
--   {
--     "74.125.93.104",
--     "74.125.93.147",
--     ...
--   },
--   2
-- }
```

### host_by_addr

```euphoria
function host_by_addr(sequence address)
```

Get the host information by address.

**Parameters:**

- `address`: host address

**Returns:** A `sequence`, containing

```euphoria
{
  official name,
  { alias1, alias2, ... },
  { ip1, ip2, ... },
  address_type
}
```

**Example:**

```euphoria
object data = host_by_addr("74.125.93.147")
-- data = {
--   "www.l.google.com",
--   {
--     "www.google.com"
--   },
--   {
--     "74.125.93.104",
--     "74.125.93.147",
--     ...
--   },
--   2
-- }
```

[`dnsquery`]: #dnsquery
[`getaddrinfo`]: #getaddrinfo
[`getmxrr`]: #getmxrr
[`getnsrr`]: #getnsrr

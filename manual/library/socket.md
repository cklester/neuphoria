<!-- Made from include/std/socket.e by source/make_library.neu: change the comments there -->
# Sockets

```euphoria
include std/socket.e
```

Its namespace is `sockets`.

A socket is an end of a connection to another program, on this computer or any other. This
file gives you the system's own sockets. For web pages there are easier ways: the
[web client](net-webclient.md) and the [web server](net-server.md).

There are two kinds:

- With **TCP** ([`SOCK_STREAM`]), two programs are connected. What one sends arrives complete and
  in order, but not in the same pieces: two calls of [`send`] can arrive as one, and one as two.
- With **UDP** ([`SOCK_DGRAM`]), a program sends single packets to an address, without a
  connection. A packet arrives whole or not at all.

A client connects to a server, which waits for it at a port:

```euphoria
include std/socket.e

-- the server
socket server = create(AF_INET, SOCK_STREAM, 0)
if bind(server, "127.0.0.1", 5000) != OK or listen(server, 10) != OK then
    printf(2, "The port cannot be used: error %d\n", error_code())
    abort(1)
end if
sequence visitor = accept(server)  -- waits for a client
send(visitor[1], "Hello!\n")
sockets:close(visitor[1])
sockets:close(server)
```

```euphoria
include std/socket.e

-- the client
socket s = create(AF_INET, SOCK_STREAM, 0)
if connect(s, "127.0.0.1", 5000) = OK then
    object text = receive(s)
    while sequence(text) do
        puts(1, text)
        text = receive(s)
    end while
end if
sockets:close(s)
```

- Write [`sockets:close`](#close), with the name of the file's namespace. `close` alone is the
  built-in routine for files.
- What you send and receive is bytes. Use [`utf8_encode`] and [`utf8_decode`] for text in any
  language.
- Addresses are numbers such as `"127.0.0.1"`, for IPv4. [`host_by_name`] finds the one of a name.
- Most of these routines wait, and stop all tasks meanwhile. See [`set_blocking`] and [`poll`]
  for a program that talks to many others.

- [Errors](#errors): [`error_code`](#error_code)
- [Numbers of the system](#numbers-of-the-system)
- [Kinds of sockets](#kinds-of-sockets)
- [What select returns](#what-select-returns)
- [Ways to shut down](#ways-to-shut-down)
- [Options](#options)
- [Flags](#flags)
- [For servers and clients](#for-servers-and-clients): [`socket`](#socket), [`create`](#create), [`close`](#close), [`shutdown`](#shutdown), [`select`](#select), [`send`](#send), [`receive`](#receive), [`set_blocking`](#set_blocking), [`poll`](#poll), [`get_option`](#get_option), [`set_option`](#set_option), [`local_address`](#local_address)
- [For clients](#for-clients): [`connect`](#connect)
- [For servers](#for-servers): [`bind`](#bind), [`listen`](#listen), [`accept`](#accept)
- [UDP](#udp): [`send_to`](#send_to), [`receive_from`](#receive_from), [`join_multicast`](#join_multicast), [`leave_multicast`](#leave_multicast), [`set_multicast_ttl`](#set_multicast_ttl), [`set_multicast_loop`](#set_multicast_loop), [`set_multicast_interface`](#set_multicast_interface)
- [Services and numbers](#services-and-numbers): [`service_by_name`](#service_by_name), [`service_by_port`](#service_by_port), [`info`](#info)

## Errors

A routine that fails returns one of these numbers, which are all negative. An error that is not
here is the system's own number for it with its sign changed.

### error_code

```euphoria
function error_code()
```

Gives the error of the last routine of this file that failed.

**Returns:** One of the `ERR_...` constants. Call it at once after the routine that failed. One that
works does not set it back to [`OK`].

Most often you do not need it, because the routine returned the same number.

### The errors

| Name | Meaning |
| --- | --- |
| `OK` | There was no error |
| `ERR_ACCESS` | You may not do this: use a port that is kept for the system or taken by another program, or send to everyone without `SO_BROADCAST` |
| `ERR_ADDRINUSE` | The address and port are in use |
| `ERR_ADDRNOTAVAIL` | This computer does not have that address |
| `ERR_AFNOSUPPORT` | The address is not of the family of the socket |
| `ERR_AGAIN` | There is nothing now: try again later |
| `ERR_ALREADY` | The socket is connecting already |
| `ERR_CONNABORTED` | The system ended the connection |
| `ERR_CONNREFUSED` | Nothing listens at that port |
| `ERR_CONNRESET` | The other end broke the connection off |
| `ERR_DESTADDRREQ` | An address to send to is missing |
| `ERR_FAULT` | The address is not an address |
| `ERR_HOSTUNREACH` | There is no way to that computer |
| `ERR_INPROGRESS` | The socket is still connecting |
| `ERR_INTR` | The wait was interrupted |
| `ERR_INVAL` | The call is not right here, such as [`accept`] before [`listen`] |
| `ERR_IO` | Reading or writing failed (Unix sockets) |
| `ERR_ISCONN` | The socket is connected already |
| `ERR_ISDIR` | The path is a folder, or empty (Unix sockets) |
| `ERR_LOOP` | The path has too many links (Unix sockets) |
| `ERR_MFILE` | The program has too many sockets or files open |
| `ERR_MSGSIZE` | The packet is too large |
| `ERR_NAMETOOLONG` | The path is too long (Unix sockets) |
| `ERR_NETDOWN` | The network is down |
| `ERR_NETRESET` | The network ended the connection |
| `ERR_NETUNREACH` | There is no way to that network |
| `ERR_NFILE` | The system has too many files open |
| `ERR_NOBUFS` | The system has no room for more |
| `ERR_NOENT` | The path does not exist (Unix sockets) |
| `ERR_NOTCONN` | The socket is not connected |
| `ERR_NOTDIR` | A part of the path is not a folder (Unix sockets) |
| `ERR_NOTINITIALISED` | The system's sockets were not started (Windows) |
| `ERR_NOTSOCK` | This is not a socket, or it was closed |
| `ERR_OPNOTSUPP` | This kind of socket cannot do that, or not with these flags |
| `ERR_PROTONOSUPPORT` | The system does not have that protocol |
| `ERR_PROTOTYPE` | The protocol does not fit the type of the socket |
| `ERR_ROFS` | The disk can only be read (Unix sockets) |
| `ERR_SHUTDOWN` | That direction was shut down |
| `ERR_SOCKTNOSUPPORT` | The system does not have that type of socket |
| `ERR_TIMEDOUT` | There was no answer in time |
| `ERR_WOULDBLOCK` | There is nothing now: try again later |
| `ERR_NOT_BYTES` | What was to be sent has an element that is not a byte, 0 to 255 |

## Numbers of the system

Each system has its own numbers for kinds of sockets and for options. [`info`] asks for
them, and the constants further down have them. You need the ones in this section only to call
[`info`] yourself.

| Name | Meaning |
| --- | --- |
| `ESOCK_UNDEFINED_VALUE` | The system does not have this |
| `ESOCK_UNKNOWN_FLAG` | There is no such entry |
| `ESOCK_TYPE_AF` | Asks for the families of addresses, `AF_...` |
| `ESOCK_TYPE_TYPE` | Asks for the types of sockets, `SOCK_...` |
| `ESOCK_TYPE_OPTION` | Asks for the options, `SO_...` |

### Places in the lists of info

Where a number is in what [`info`] returns. These are the same on every system.

| Name | Meaning |
| --- | --- |
| `EAF_UNSPEC` | Any family |
| `EAF_UNIX` | Programs on the same computer, at a path |
| `EAF_INET` | IPv4 |
| `EAF_INET6` | IPv6 |
| `EAF_APPLETALK` | AppleTalk, of old Macs |
| `EAF_BTH` | Bluetooth, on Windows |
| `ESOCK_STREAM` | A connection, over which bytes arrive complete and in order: TCP |
| `ESOCK_DGRAM` | Single packets, which can be lost: UDP |
| `ESOCK_RAW` | Packets as the network has them, which only an administrator may use |
| `ESOCK_RDM` | Packets that are not lost, in any order |
| `ESOCK_SEQPACKET` | Packets that arrive in order, over a connection |

## Kinds of sockets

For [`create`]. Only `AF_INET` can be used with the rest of this file, because all its addresses
are IPv4. A kind that the system does not have is -9999.

| Name | Meaning |
| --- | --- |
| `AF_UNSPEC` | Any family |
| `AF_UNIX` | Programs on the same computer, at a path |
| `AF_INET` | IPv4 |
| `AF_INET6` | IPv6 |
| `AF_APPLETALK` | AppleTalk, of old Macs |
| `AF_BTH` | Bluetooth, on Windows |

| Name | Meaning |
| --- | --- |
| `SOCK_STREAM` | A connection, over which bytes arrive complete and in order: TCP |
| `SOCK_DGRAM` | Single packets, which can be lost: UDP |
| `SOCK_RAW` | Packets as the network has them, which only an administrator may use |
| `SOCK_RDM` | Packets that are not lost, in any order |
| `SOCK_SEQPACKET` | Packets that arrive in order, over a connection |

## What select returns

Use these with each element that [`select`] returns.

| Name | Meaning |
| --- | --- |
| `SELECT_SOCKET` | The socket |
| `SELECT_IS_READABLE` | 1 if there is something to receive or accept, or the other end has closed |
| `SELECT_IS_WRITABLE` | 1 if there is room to send |
| `SELECT_IS_ERROR` | 1 if there is an error |

## Ways to shut down

For [`shutdown`].

| Name | Meaning |
| --- | --- |
| `SD_SEND` | Nothing more will be sent from here |
| `SD_RECEIVE` | Nothing more will be received here |
| `SD_BOTH` | Both |

## Options

For [`get_option`] and [`set_option`]. Few programs need any. What they do is in the
description of `setsockopt` of your system. One that your system does not have is -9999.

### On every system

`SOL_SOCKET`, `SO_DEBUG`, `SO_ACCEPTCONN`, `SO_REUSEADDR`, `SO_KEEPALIVE`, `SO_DONTROUTE`, `SO_BROADCAST`, `SO_LINGER`, `SO_SNDBUF`, `SO_RCVBUF`, `SO_SNDLOWAT`, `SO_RCVLOWAT`, `SO_SNDTIMEO`, `SO_RCVTIMEO`, `SO_ERROR`, `SO_TYPE`, `SO_OOBINLINE`

### For TCP

`set_option(s, IPPROTO_TCP, TCP_NODELAY, 1)` sends small pieces at once. Otherwise the system
can wait for more to go with them.

`IPPROTO_TCP`, `TCP_NODELAY`

### Mostly on Windows

`SO_REUSEPORT` is the exception: Windows does not have it, and the others do.

`SO_USELOOPBACK`, `SO_DONTLINGER`, `SO_REUSEPORT`, `SO_CONNDATA`, `SO_CONNOPT`, `SO_DISCDATA`, `SO_DISCOPT`, `SO_CONNDATALEN`, `SO_CONNOPTLEN`, `SO_DISCDATALEN`, `SO_DISCOPTLEN`, `SO_OPENTYPE`, `SO_MAXDG`, `SO_MAXPATHDG`, `SO_SYNCHRONOUS_ALTERT`, `SO_SYNCHRONOUS_NONALERT`

### On Linux

`SO_SNDBUFFORCE`, `SO_RCVBUFFORCE`, `SO_NO_CHECK`, `SO_PRIORITY`, `SO_BSDCOMPAT`, `SO_PASSCRED`, `SO_PEERCRED`

### Security on Linux

The first three do nothing.

`SO_SECURITY_AUTHENTICATION`, `SO_SECURITY_ENCRYPTION_TRANSPORT`, `SO_SECURITY_ENCRYPTION_NETWORK`, `SO_BINDTODEVICE`

### Filters and more on Linux

`SO_ATTACH_FILTER`, `SO_DETACH_FILTER`, `SO_PEERNAME`, `SO_TIMESTAMP`, `SCM_TIMESTAMP`, `SO_PEERSEC`, `SO_PASSSEC`, `SO_TIMESTAMPNS`, `SCM_TIMESTAMPNS`, `SO_MARK`, `SO_TIMESTAMPING`, `SCM_TIMESTAMPING`, `SO_PROTOCOL`, `SO_DOMAIN`, `SO_RXQ_OVFL`

## Flags

For [`send`], [`receive`], [`send_to`] and [`receive_from`]. Add several together.

They work on every system that can do it. `MSG_NOSIGNAL`, `MSG_MORE` and `MSG_CONFIRM` have no effect outside
of Linux. With any other that the system does not have, you get [`ERR_OPNOTSUPP`].

| Name | Meaning |
| --- | --- |
| `MSG_OOB` | Sends or gets urgent data |
| `MSG_PEEK` | Gets data and leaves it there, so that the next call gets it again |
| `MSG_DONTROUTE` | Sends only to computers on the same network |
| `MSG_TRYHARD` | Is the same number |
| `MSG_CTRUNC` | Says that control data was cut |
| `MSG_PROXY` | Is for the system's own use |
| `MSG_TRUNC` | Says that a packet was cut |
| `MSG_DONTWAIT` | Does not wait: returns [`ERR_AGAIN`] or [`ERR_WOULDBLOCK`] instead. On Windows, a large text can still wait: use [`set_blocking`] there |
| `MSG_EOR` | Ends a record, with `SOCK_SEQPACKET` |
| `MSG_WAITALL` | Waits until as much has arrived as was asked for |
| `MSG_FIN` | Is for the system's own use |
| `MSG_SYN` | Is for the system's own use |
| `MSG_CONFIRM` | Tells the system that the other end answers |
| `MSG_RST` | Is for the system's own use |
| `MSG_ERRQUEUE` | Gets errors that the system has kept |
| `MSG_NOSIGNAL` | Does not stop the program when the other end has left: [`send`] returns an error |
| `MSG_MORE` | Says that more follows at once, so that the system can send it together |

## For servers and clients

### socket

```euphoria
type socket(object o)
```

Is the type of a socket.

**Returns:** 1 for a sequence of two atoms, which is what [`create`] returns. It does not tell whether
the socket is open.

### create

```euphoria
function create(integer family, integer sock_type, integer protocol)
```

Makes a socket.

**Parameters:**

- `family`: [`AF_INET`]
- `sock_type`: [`SOCK_STREAM`] for TCP, or [`SOCK_DGRAM`] for UDP
- `protocol`: 0

**Returns:** The socket, or an atom, which is an error.

Close it when you need it no more, with `sockets:close`.

**Example:**

```euphoria
object s = create(AF_INET, SOCK_STREAM, 0)
if atom(s) then
    printf(2, "There is no socket: error %d\n", s)
    abort(1)
end if
```

**See also:** [`connect`], [`bind`], [`close`](#close)

### close

```euphoria
function close(socket sock)
```

Closes a socket.

**Parameters:**

- `sock`: the socket

**Returns:** 0, or an error.

Write `sockets:close(s)`: without `sockets:` it is the built-in routine for files.

What was sent still arrives. On Linux and macOS, a server that has closed its socket may have
to wait a minute or so before it can [`bind`] to the same port again, unless it sets
`SO_REUSEADDR` before.

**Example:**

```euphoria
socket s = create(AF_INET, SOCK_STREAM, 0)
? sockets:close(s)  -- 0
```

**See also:** [`create`], [`shutdown`]

### shutdown

```euphoria
function shutdown(socket sock, atom method=SD_BOTH)
```

Ends a connection in one direction or in both. The socket stays open until you close it.

**Parameters:**

- `sock`: the socket
- `method`: [`SD_SEND`], [`SD_RECEIVE`] or [`SD_BOTH`]

**Returns:** 0, or an error, such as [`ERR_NOTCONN`].

With `SD_SEND` you say that you have sent everything. The other end then gets 0 from
[`receive`] after the last byte, and can still answer.

**See also:** [`close`](#close)

### select

```euphoria
function select(object sockets_read, object sockets_write, object sockets_err, integer timeout=0, integer timeout_micro=0)
```

Tells which sockets have something to do, and can wait for it. [`poll`] does the same, is easier
to use, and takes any number of sockets.

**Parameters:**

- `sockets_read`: a socket, or a sequence of them, to look at for something to receive or accept
- `sockets_write`: the same, for room to send
- `sockets_err`: the same, for errors
- `timeout`: how many seconds to wait at most. With 0 it only looks.
- `timeout_micro`: millionths of a second to wait besides

**Returns:** A sequence with an element for each different socket, `{socket, readable, writable, error}`.
The last three are 1 or 0. The order is not that in which you gave them. An atom is an error.

It takes at most 64 sockets on Windows, and 1024 elsewhere. Give `{}` for a list that you do
not need. Windows gives an error if all three are empty.

**Example:**

```euphoria
socket a = create(AF_INET, SOCK_DGRAM, 0), b = create(AF_INET, SOCK_DGRAM, 0)
sequence found = select({a, b}, {}, {}, 5)
for s in found do
    if s[SELECT_IS_READABLE] then
        object text = receive(s[SELECT_SOCKET])
    end if
end for
```

**See also:** [`poll`]

### send

```euphoria
function send(socket sock, sequence data, atom flags=0, integer from=0)
```

Sends bytes over a connection.

**Parameters:**

- `sock`: the socket
- `data`: the bytes
- `flags`: a sum of [flags](#flags), most often 0
- `from`: the index in `data` to start at. See below.

**Returns:** How many bytes were sent, or a negative number, which is an error. It waits until the system has
taken them all.

Without `from`, an element that is not a byte stops the program. On Linux, so does sending to
somebody who has left, unless `flags` is [`MSG_NOSIGNAL`].

With `from`, even 1, neither does: you get [`ERR_NOT_BYTES`] or another error. This is also the way
for a socket that never waits ([`set_blocking`]). It sends as much as there is room for,
perhaps nothing, and returns how much that was. Later you go on from there.

**Example:**

```euphoria
socket s = create(AF_INET, SOCK_STREAM, 0)
sequence text = repeat('a', 1000000)
connect(s, "127.0.0.1", 5000)

integer next = 1
while next <= length(text) do
    integer sent = send(s, text, 0, next)
    if sent < 0 then
        exit -- the connection is over
    end if
    next += sent
end while
```

**See also:** [`receive`], [`send_to`]

### receive

```euphoria
function receive(socket sock, atom flags=0, integer most=1023)
```

Gets what has arrived over a connection.

**Parameters:**

- `sock`: the socket
- `flags`: a sum of [flags](#flags), most often 0
- `most`: the most bytes to get at once, up to 65536

**Returns:** A sequence of bytes, 0 if the other end has closed the connection, or a negative number, which
is an error.

It waits until something has arrived, and returns that, even if it is a single byte. So go on
until you have all that you expect. To wait for a limited time, call [`poll`] before.

**Example:**

```euphoria
socket s = create(AF_INET, SOCK_STREAM, 0)
connect(s, "127.0.0.1", 5000)

sequence all = ""
object piece = receive(s)
while sequence(piece) do
    all &= piece
    piece = receive(s)
end while
```

**See also:** [`send`], [`poll`], [`receive_from`]

### set_blocking

```euphoria
function set_blocking(socket sock, integer on)
```

Says whether the routines wait for a socket.

**Parameters:**

- `sock`: the socket
- `on`: 1 to wait, as with every new socket, or 0 never to

**Returns:** 0, or an error.

When a socket that never waits has nothing to give, [`receive`] and [`accept`] return
[`ERR_WOULDBLOCK`] or [`ERR_AGAIN`] at once. [`poll`] tells when to try again.

**See also:** [`poll`], [`send`]

### What poll looks for

Give these to [`poll`], which also returns them.

| Name | Meaning |
| --- | --- |
| `POLL_READ` | There is something to receive or accept, or the other end has closed |
| `POLL_WRITE` | The socket takes more to send |
| `POLL_GONE` | The connection is over. [`poll`] always tells this. |

#### poll

```euphoria
function poll(sequence sockets, sequence wanted, atom seconds)
```

Waits until one of many sockets has something to do.

**Parameters:**

- `sockets`: a sequence of sockets
- `wanted`: a sequence as long, with `POLL_READ`, `POLL_WRITE` or their sum for each socket
- `seconds`: how long to wait at most. It can be a fraction. With 0 it only looks.

**Returns:** A sequence `{index, found, index, found, ...}`: the index of a socket in `sockets`, and a sum of
`POLL_...` values. It is empty if the time was up. An atom is an error.

**Example:**

```euphoria
socket a = create(AF_INET, SOCK_DGRAM, 0), b = create(AF_INET, SOCK_DGRAM, 0)
sequence found = poll({a, b}, {POLL_READ, POLL_READ}, 0.5)
for i = 1 to length(found) by 2 do
    printf(1, "socket %d has something\n", found[i])
end for
```

**See also:** [`set_blocking`], [`select`]

#### get_option

```euphoria
function get_option(socket sock, integer level, integer optname)
```

Gives an option of a socket.

**Parameters:**

- `sock`: the socket
- `level`: [`SOL_SOCKET`], or [`IPPROTO_TCP`] for [`TCP_NODELAY`]
- `optname`: one of the [options](#options)

**Returns:** Its value, or a negative number, which is an error. One that is on can have another value than 1.

Only options that are a single integer can be used. `SO_LINGER` is not one, nor are
`SO_SNDTIMEO` and `SO_RCVTIMEO` on other systems than Windows.

**Example:**

```euphoria
socket s = create(AF_INET, SOCK_STREAM, 0)
? get_option(s, SOL_SOCKET, SO_KEEPALIVE)     -- 0
? set_option(s, SOL_SOCKET, SO_KEEPALIVE, 1)  -- 1
```

**See also:** [`set_option`]

#### set_option

```euphoria
function set_option(socket sock, integer level, integer optname, object val)
```

Changes an option of a socket.

**Parameters:**

- `sock`: the socket
- `level`: [`SOL_SOCKET`], or [`IPPROTO_TCP`] for [`TCP_NODELAY`]
- `optname`: one of the [options](#options)
- `val`: an integer, the new value. 1 turns an option on, and 0 off.

**Returns:** The new value, or a negative number, which is an error. So 1 means that the option is on now.

**See also:** [`get_option`]

#### local_address

```euphoria
function local_address(socket sock)
```

Gives the address and the port that a socket has on this computer.

**Parameters:**

- `sock`: the socket

**Returns:** `{address, port}`, or an atom, which is an error.

When you [`bind`] a socket to port 0, the system picks a free one. This tells which.

A socket has no address before [`bind`], [`connect`] or [`send_to`]. Then this is an error on
Windows, and `{"0.0.0.0", 0}` elsewhere.

**Example:**

```euphoria
socket server = create(AF_INET, SOCK_STREAM, 0)
if bind(server, "127.0.0.1", 0) = OK then
    sequence here = local_address(server)
    printf(1, "listening on port %d\n", here[2])
end if
```

**See also:** [`bind`]

## For clients

### connect

```euphoria
function connect(socket sock, sequence address, integer port=-1)
```

Connects to a server.

**Parameters:**

- `sock`: the socket
- `address`: the address, which can have a colon and the port at its end
- `port`: the port. If it is missing in both places, it is 80.

**Returns:** 0, or an error: [`ERR_CONNREFUSED`] if nothing listens at that port, [`ERR_TIMEDOUT`] if nobody
answers, or [`ERR_FAULT`] if `address` is not an address. For a name, ask [`host_by_name`].

On macOS a socket that has failed to connect cannot try again: make a new one.

**Example:**

```euphoria
include std/socket.e
include std/net/dns.e

object found = host_by_name("example.com")
if sequence(found) then
    socket s = create(AF_INET, SOCK_STREAM, 0)
    if connect(s, found[HOST_IPS][1], 80) = OK then
        puts(1, "connected\n")
    end if
end if
```

**See also:** [`create`], [`send`], [`receive`]

## For servers

### bind

```euphoria
function bind(socket sock, sequence address, integer port=-1)
```

Gives a socket an address and a port on this computer. A server needs that, and so does a
program that waits for UDP packets.

**Parameters:**

- `sock`: the socket
- `address`: an address of this computer, which can have a colon and the port at its end
- `port`: the port. If it is missing in both places, it is 80. With 0 the system picks a free one.

**Returns:** 0, or an error: [`ERR_ADDRINUSE`] if another program has the port, [`ERR_ACCESS`] if you may not
use it, or [`ERR_ADDRNOTAVAIL`] if this computer does not have the address.

- With `"127.0.0.1"`, only programs on this computer can reach the server.
- With `"0.0.0.0"`, others can too. The system's firewall may ask first.

**Example:**

```euphoria
socket s = create(AF_INET, SOCK_STREAM, 0)
if bind(s, "127.0.0.1", 8080) = ERR_ADDRINUSE then
    puts(2, "Another program uses port 8080\n")
end if
```

**See also:** [`listen`], [`local_address`]

### listen

```euphoria
function listen(socket sock, integer backlog)
```

Lets a server's socket take connections. Call it once, after [`bind`]. It is for TCP only.

**Parameters:**

- `sock`: the socket
- `backlog`: how many clients may wait for [`accept`] before the system turns others away

**Returns:** 0, or an error.

**See also:** [`accept`]

### accept

```euphoria
function accept(socket sock)
```

Takes the next connection to a server.

**Parameters:**

- `sock`: the server's socket, after [`listen`]

**Returns:** `{socket, address}`: a new socket for this client, and the client's address as a text. An atom is
an error.

It waits until somebody connects. The server's own socket goes on listening. Close the client's
socket when you are done with it.

**See also:** [`listen`], [`receive`], [`send`]

## UDP

### send_to

```euphoria
function send_to(socket sock, sequence data, sequence address, integer port=-1, atom flags=0)
```

Sends a packet.

**Parameters:**

- `sock`: a socket of the type [`SOCK_DGRAM`]
- `data`: the bytes, at most 65507, or 9216 on macOS. Keep it below about 1400 if you can: larger packets go
  in parts, and are lost if one of them is.
- `address`: the address to send it to, which can have a colon and the port at its end
- `port`: the port
- `flags`: a sum of [flags](#flags), most often 0

**Returns:** How many bytes were sent, or a negative number, which is an error: [`ERR_MSGSIZE`] if there
are too many, or [`ERR_FAULT`] if `address` is not an address.

That it was sent does not mean that it arrives.

To send to everyone on the local network, use the address `"255.255.255.255"`. First turn
`SO_BROADCAST` on, with [`set_option`].

**Example:**

```euphoria
socket a = create(AF_INET, SOCK_DGRAM, 0), b = create(AF_INET, SOCK_DGRAM, 0)
bind(a, "127.0.0.1", 0)
sequence here = local_address(a)
? send_to(b, "hello", here[1], here[2])  -- 5
sequence packet = receive_from(a)
? packet[3]                              -- "hello"
```

**See also:** [`receive_from`]

### receive_from

```euphoria
function receive_from(socket sock, atom flags=0)
```

Waits for a packet.

**Parameters:**

- `sock`: a socket of the type [`SOCK_DGRAM`], after [`bind`]
- `flags`: a sum of [flags](#flags), most often 0

**Returns:** `{address, port, data}`: who sent it, and the bytes, which can be none. An atom is an error.

To answer, give the address and the port to [`send_to`]. To wait for a limited time, call
[`poll`] before.

**See also:** [`send_to`], [`poll`]

### Multicast

A packet sent to the address of a group, from `224.0.0.0` to
`239.255.255.255`, arrives at every socket that has joined the group. So
programs on a local network can find one another without knowing an address. Use
one from `239.0.0.0` up for a program of your own.

```euphoria
-- hear what is sent to the group
socket s = create(AF_INET, SOCK_DGRAM, 0)
set_option(s, SOL_SOCKET, SO_REUSEADDR, 1) -- others here may listen too
bind(s, "0.0.0.0", 45454)
join_multicast(s, "239.10.20.30")
object packet = receive_from(s)

-- in another program, on this computer or another
socket t = create(AF_INET, SOCK_DGRAM, 0)
send_to(t, "is anyone there?", "239.10.20.30", 45454)
```

On macOS and the BSDs, several programs that listen on one port need
[`SO_REUSEPORT`] instead of `SO_REUSEADDR`.

#### join_multicast

```euphoria
function join_multicast(socket sock, sequence group, sequence interface = "0.0.0.0")
```

Joins a multicast group: the socket receives what is sent to the group.

**Parameters:**

- `sock`: the socket, of type [`SOCK_DGRAM`]
- `group`: the address of the group
- `interface`: the address that this computer has on the network to listen
  to. By default the system chooses.

**Returns:** An integer, 0 on success and an error code if not.

**See also:** [`leave_multicast`], [`receive_from`]

#### leave_multicast

```euphoria
function leave_multicast(socket sock, sequence group, sequence interface = "0.0.0.0")
```

Leaves a multicast group. A socket that is closed leaves its groups by itself.

**Parameters:**

- `sock`: the socket
- `group`: the address of the group
- `interface`: as it was given to [`join_multicast`]

**Returns:** An integer, 0 on success and an error code if not.

#### set_multicast_ttl

```euphoria
function set_multicast_ttl(socket sock, integer ttl)
```

Sets how far the packets go that a socket sends to a group.

**Parameters:**

- `sock`: the socket
- `ttl`: an integer from 0 to 255: how many networks they may pass. With 1,
  as every new socket has, they stay on the local network.

**Returns:** An integer, 0 on success and an error code if not.

#### set_multicast_loop

```euphoria
function set_multicast_loop(socket sock, integer on)
```

Sets if programs on this computer get what is sent to a group from here too.

**Parameters:**

- `sock`: the socket. It is the one that sends on Unix, and the one that
  receives on Windows.
- `on`: an integer, 1 if they do, as with every new socket, or 0

**Returns:** An integer, 0 on success and an error code if not.

#### set_multicast_interface

```euphoria
function set_multicast_interface(socket sock, sequence interface)
```

Sets the network to which a socket sends its packets for a group.

**Parameters:**

- `sock`: the socket
- `interface`: the address that this computer has on that network

**Returns:** An integer, 0 on success and an error code if not.

## Services and numbers

### service_by_name

```euphoria
function service_by_name(sequence name, object protocol=0)
```

Gives the port that a service most often has.

**Parameters:**

- `name`: the name of the service, such as `"http"`
- `protocol`: `"tcp"` or `"udp"`, or 0 for either

**Returns:** `{name, protocol, port}`, or an atom if the system does not know it. Look with `sequence(...)`,
because the atom can be any number. A small Linux system may have no list of services at all.

**Example:**

```euphoria
? service_by_name("http", "tcp")  -- such as {"http", "tcp", 80}
```

**See also:** [`service_by_port`]

### service_by_port

```euphoria
function service_by_port(integer port, object protocol=0)
```

Gives the service that most often has a port.

**Parameters:**

- `port`: the number of the port
- `protocol`: `"tcp"` or `"udp"`, or 0 for either

**Returns:** The same as [`service_by_name`].

**Example:**

```euphoria
? service_by_port(80, "tcp")  -- such as {"http", "tcp", 80}
```

**See also:** [`service_by_name`]

### info

```euphoria
function info(integer Type)
```

Gives the numbers that this system has for kinds of sockets and for options. The constants of this
file have them already.

**Parameters:**

- `Type`: [`ESOCK_TYPE_AF`], [`ESOCK_TYPE_TYPE`] or [`ESOCK_TYPE_OPTION`]

**Returns:** A sequence of numbers, with -9999 for what the system does not have, or -1 for another `Type`.

**Example:**

```euphoria
? info(ESOCK_TYPE_AF)[EAF_INET] = AF_INET  -- 1
```

[`AF_INET`]: #kinds-of-sockets
[`ERR_ACCESS`]: #the-errors
[`ERR_ADDRINUSE`]: #the-errors
[`ERR_ADDRNOTAVAIL`]: #the-errors
[`ERR_AGAIN`]: #the-errors
[`ERR_CONNREFUSED`]: #the-errors
[`ERR_FAULT`]: #the-errors
[`ERR_MSGSIZE`]: #the-errors
[`ERR_NOTCONN`]: #the-errors
[`ERR_NOT_BYTES`]: #the-errors
[`ERR_OPNOTSUPP`]: #the-errors
[`ERR_TIMEDOUT`]: #the-errors
[`ERR_WOULDBLOCK`]: #the-errors
[`ESOCK_TYPE_AF`]: #numbers-of-the-system
[`ESOCK_TYPE_OPTION`]: #numbers-of-the-system
[`ESOCK_TYPE_TYPE`]: #numbers-of-the-system
[`IPPROTO_TCP`]: #for-tcp
[`MSG_NOSIGNAL`]: #flags
[`OK`]: #the-errors
[`SD_BOTH`]: #ways-to-shut-down
[`SD_RECEIVE`]: #ways-to-shut-down
[`SD_SEND`]: #ways-to-shut-down
[`SOCK_DGRAM`]: #kinds-of-sockets
[`SOCK_STREAM`]: #kinds-of-sockets
[`SOL_SOCKET`]: #on-every-system
[`SO_REUSEPORT`]: #mostly-on-windows
[`TCP_NODELAY`]: #for-tcp
[`accept`]: #accept
[`bind`]: #bind
[`connect`]: #connect
[`create`]: #create
[`get_option`]: #get_option
[`host_by_name`]: net-dns.md#host_by_name
[`info`]: #info
[`join_multicast`]: #join_multicast
[`leave_multicast`]: #leave_multicast
[`listen`]: #listen
[`local_address`]: #local_address
[`poll`]: #poll
[`receive_from`]: #receive_from
[`receive`]: #receive
[`select`]: #select
[`send_to`]: #send_to
[`send`]: #send
[`service_by_name`]: #service_by_name
[`service_by_port`]: #service_by_port
[`set_blocking`]: #set_blocking
[`set_option`]: #set_option
[`shutdown`]: #shutdown
[`utf8_decode`]: unicode.md#utf8_decode
[`utf8_encode`]: unicode.md#utf8_encode

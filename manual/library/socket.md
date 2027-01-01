<!-- Made from include/std/socket.e by source/make_library.neu: change the comments there -->
# Sockets

```euphoria
include std/socket.e
```

Its namespace is `sockets`.

- [Error Information](#error-information): [`error_code`](#error_code), [`OK`](#ok), [`ERR_ACCESS`](#err_access), [`ERR_ADDRINUSE`](#err_addrinuse), [`ERR_ADDRNOTAVAIL`](#err_addrnotavail), [`ERR_AFNOSUPPORT`](#err_afnosupport), [`ERR_AGAIN`](#err_again), [`ERR_ALREADY`](#err_already), [`ERR_CONNABORTED`](#err_connaborted), [`ERR_CONNREFUSED`](#err_connrefused), [`ERR_CONNRESET`](#err_connreset), [`ERR_DESTADDRREQ`](#err_destaddrreq), [`ERR_FAULT`](#err_fault), [`ERR_HOSTUNREACH`](#err_hostunreach), [`ERR_INPROGRESS`](#err_inprogress), [`ERR_INTR`](#err_intr), [`ERR_INVAL`](#err_inval), [`ERR_IO`](#err_io), [`ERR_ISCONN`](#err_isconn), [`ERR_ISDIR`](#err_isdir), [`ERR_LOOP`](#err_loop), [`ERR_MFILE`](#err_mfile), [`ERR_MSGSIZE`](#err_msgsize), [`ERR_NAMETOOLONG`](#err_nametoolong), [`ERR_NETDOWN`](#err_netdown), [`ERR_NETRESET`](#err_netreset), [`ERR_NETUNREACH`](#err_netunreach), [`ERR_NFILE`](#err_nfile), [`ERR_NOBUFS`](#err_nobufs), [`ERR_NOENT`](#err_noent), [`ERR_NOTCONN`](#err_notconn), [`ERR_NOTDIR`](#err_notdir), [`ERR_NOTINITIALISED`](#err_notinitialised), [`ERR_NOTSOCK`](#err_notsock), [`ERR_OPNOTSUPP`](#err_opnotsupp), [`ERR_PROTONOSUPPORT`](#err_protonosupport), [`ERR_PROTOTYPE`](#err_prototype), [`ERR_ROFS`](#err_rofs), [`ERR_SHUTDOWN`](#err_shutdown), [`ERR_SOCKTNOSUPPORT`](#err_socktnosupport), [`ERR_TIMEDOUT`](#err_timedout), [`ERR_WOULDBLOCK`](#err_wouldblock), [`ERR_NOT_BYTES`](#err_not_bytes)
- [Socket Backend Constants](#socket-backend-constants)
- [Socket Type Neuphoria Constants](#socket-type-neuphoria-constants)
- [Socket Type Constants](#socket-type-constants)
- [Select Accessor Constants](#select-accessor-constants)
- [Shutdown Options](#shutdown-options)
- [Socket Options](#socket-options)
- [Send Flags](#send-flags)
- [Server and Client Sides](#server-and-client-sides): [`socket`](#socket), [`create`](#create), [`close`](#close), [`shutdown`](#shutdown), [`select`](#select), [`send`](#send), [`receive`](#receive), [`set_blocking`](#set_blocking), [`poll`](#poll), [`get_option`](#get_option), [`set_option`](#set_option), [`local_address`](#local_address)
- [Client Side Only](#client-side-only): [`connect`](#connect)
- [Server Side Only](#server-side-only): [`bind`](#bind), [`listen`](#listen), [`accept`](#accept)
- [UDP Only](#udp-only): [`send_to`](#send_to), [`receive_from`](#receive_from), [`join_multicast`](#join_multicast), [`leave_multicast`](#leave_multicast), [`set_multicast_ttl`](#set_multicast_ttl), [`set_multicast_loop`](#set_multicast_loop), [`set_multicast_interface`](#set_multicast_interface)
- [Information](#information): [`service_by_name`](#service_by_name), [`service_by_port`](#service_by_port), [`info`](#info)

## Error Information

### error_code

```euphoria
function error_code()
```

Gets the error code.

**Returns:** Integer [`OK`] on no error, otherwise any one of the `ERR_` constants to
follow.

### OK

```euphoria
constant OK
```

No error occurred.

### ERR_ACCESS

```euphoria
constant ERR_ACCESS
```

Permission has been denied. This can happen when using a send_to call on a broadcast
address without setting the socket option SO_BROADCAST. Another, possibly more common,
reason is you have tried to bind an address that is already exclusively bound by
another application.

May occur on a Unix Domain Socket when the socket directory or file could not be
accessed due to security.

### ERR_ADDRINUSE

```euphoria
constant ERR_ADDRINUSE
```

Address is already in use.

### ERR_ADDRNOTAVAIL

```euphoria
constant ERR_ADDRNOTAVAIL
```

The specified address is not a valid local IP address on this computer.

### ERR_AFNOSUPPORT

```euphoria
constant ERR_AFNOSUPPORT
```

Address family not supported by the protocol family.

### ERR_AGAIN

```euphoria
constant ERR_AGAIN
```

Kernel resources to complete the request are temporarly unavailable.

### ERR_ALREADY

```euphoria
constant ERR_ALREADY
```

Operation is already in progress.

### ERR_CONNABORTED

```euphoria
constant ERR_CONNABORTED
```

Software has caused a connection to be aborted.

### ERR_CONNREFUSED

```euphoria
constant ERR_CONNREFUSED
```

Connection was refused.

### ERR_CONNRESET

```euphoria
constant ERR_CONNRESET
```

An incomming connection was supplied however it was terminated by the remote peer.

### ERR_DESTADDRREQ

```euphoria
constant ERR_DESTADDRREQ
```

Destination address required.

### ERR_FAULT

```euphoria
constant ERR_FAULT
```

Address creation has failed internally.

### ERR_HOSTUNREACH

```euphoria
constant ERR_HOSTUNREACH
```

No route to the host specified could be found.

### ERR_INPROGRESS

```euphoria
constant ERR_INPROGRESS
```

A blocking call is inprogress.

### ERR_INTR

```euphoria
constant ERR_INTR
```

A blocking call was cancelled or interrupted.

### ERR_INVAL

```euphoria
constant ERR_INVAL
```

An invalid sequence of command calls were made, for instance trying to `accept`
before an actual `listen` was called.

### ERR_IO

```euphoria
constant ERR_IO
```

An I/O error occurred while making the directory entry or allocating the
inode. (Unix Domain Socket).

### ERR_ISCONN

```euphoria
constant ERR_ISCONN
```

Socket is already connected.

### ERR_ISDIR

```euphoria
constant ERR_ISDIR
```

An empty pathname was specified. (Unix Domain Socket).

### ERR_LOOP

```euphoria
constant ERR_LOOP
```

Too many symbolic links were encountered. (Unix Domain Socket).

### ERR_MFILE

```euphoria
constant ERR_MFILE
```

The queue is not empty upon routine call.

### ERR_MSGSIZE

```euphoria
constant ERR_MSGSIZE
```

Message is too long for buffer size. This would indicate an internal error to
Neuphoria as Neuphoria sets a dynamic buffer size.

### ERR_NAMETOOLONG

```euphoria
constant ERR_NAMETOOLONG
```

Component of the path name exceeded 255 characters or the entire path
exceeded 1023 characters. (Unix Domain Socket).

### ERR_NETDOWN

```euphoria
constant ERR_NETDOWN
```

The network subsystem is down or has failed

### ERR_NETRESET

```euphoria
constant ERR_NETRESET
```

Network has dropped it's connection on reset.

### ERR_NETUNREACH

```euphoria
constant ERR_NETUNREACH
```

Network is unreachable.

### ERR_NFILE

```euphoria
constant ERR_NFILE
```

Not a file. (Unix Domain Sockets).

### ERR_NOBUFS

```euphoria
constant ERR_NOBUFS
```

No buffer space is available.

### ERR_NOENT

```euphoria
constant ERR_NOENT
```

Named socket does not exist. (Unix Domain Socket).

### ERR_NOTCONN

```euphoria
constant ERR_NOTCONN
```

Socket is not connected.

### ERR_NOTDIR

```euphoria
constant ERR_NOTDIR
```

Component of the path prefix is not a directory. (Unix Domain Socket).

### ERR_NOTINITIALISED

```euphoria
constant ERR_NOTINITIALISED
```

Socket system is not initialized (Windows only)

### ERR_NOTSOCK

```euphoria
constant ERR_NOTSOCK
```

The descriptor is not a socket.

### ERR_OPNOTSUPP

```euphoria
constant ERR_OPNOTSUPP
```

Operation is not supported on this type of socket.

### ERR_PROTONOSUPPORT

```euphoria
constant ERR_PROTONOSUPPORT
```

Protocol not supported.

### ERR_PROTOTYPE

```euphoria
constant ERR_PROTOTYPE
```

Protocol is the wrong type for the socket.

### ERR_ROFS

```euphoria
constant ERR_ROFS
```

The name would reside on a read-only file system. (Unix Domain Socket).

### ERR_SHUTDOWN

```euphoria
constant ERR_SHUTDOWN
```

The socket has been shutdown. Possibly a send/receive call after a shutdown took
place.

### ERR_SOCKTNOSUPPORT

```euphoria
constant ERR_SOCKTNOSUPPORT
```

Socket type is not supported.

### ERR_TIMEDOUT

```euphoria
constant ERR_TIMEDOUT
```

Connection has timed out.

### ERR_WOULDBLOCK

```euphoria
constant ERR_WOULDBLOCK
```

The operation would block on a socket marked as non-blocking.

### ERR_NOT_BYTES

```euphoria
constant ERR_NOT_BYTES
```

What was to be sent has an element that is not a byte, 0 to 255.

## Socket Backend Constants

These values are used by the Neuphoria backend to pass information to this
library. The TYPE constants are used to identify to the [`info`] function
which family of constants are being retrieved (AF protocols, socket types,
and socket options, respectively).

| Name | Meaning |
| --- | --- |
| `ESOCK_UNDEFINED_VALUE` | When a particular constant was not defined by C, the backend returns this value |
| `ESOCK_UNKNOWN_FLAG` | If the backend doesn't recognize the flag in question |
| `ESOCK_TYPE_AF` |  |
| `ESOCK_TYPE_TYPE` |  |
| `ESOCK_TYPE_OPTION` |  |

## Socket Type Neuphoria Constants

These values are used to retrieve the known values for `family` and
`sock_type` parameters of the [`create`] function from the Neuphoria
backend. (The reason for doing it this way is to retrieve the values defined
in C, instead of duplicating them here.) These constants are guarranteed
to never change, and to be the same value across platforms.

| Name | Meaning |
| --- | --- |
| `EAF_UNSPEC` | Address family is unspecified |
| `EAF_UNIX` | Local communications |
| `EAF_INET` | IPv4 Internet protocols |
| `EAF_INET6` | IPv6 Internet protocols |
| `EAF_APPLETALK` | Appletalk |
| `EAF_BTH` | Bluetooth (currently Windows-only) |
| `ESOCK_STREAM` | Provides sequenced, reliable, two-way, connection-based byte streams. An out-of-band data transmission mechanism may be supported. |
| `ESOCK_DGRAM` | Supports datagrams (connectionless, unreliable messages of a fixed maximum length). |
| `ESOCK_RAW` | Provides raw network protocol access. |
| `ESOCK_RDM` | Provides a reliable datagram layer that does not guarantee ordering. |
| `ESOCK_SEQPACKET` | Obsolete and should not be used in new programs |

## Socket Type Constants

These values are passed as the `family` and `sock_type` parameters of
the [`create`] function. They are OS-dependent.

| Name | Meaning |
| --- | --- |
| `AF_UNSPEC` | Address family is unspecified |
| `AF_UNIX` | Local communications |
| `AF_INET` | IPv4 Internet protocols |
| `AF_INET6` | IPv6 Internet protocols |
| `AF_APPLETALK` | Appletalk |
| `AF_BTH` | Bluetooth (currently Windows-only) |

| Name | Meaning |
| --- | --- |
| `SOCK_STREAM` | Provides sequenced, reliable, two-way, connection-based byte streams. An out-of-band data transmission mechanism may be supported. |
| `SOCK_DGRAM` | Supports datagrams (connectionless, unreliable messages of a fixed maximum length). |
| `SOCK_RAW` | Provides raw network protocol access. |
| `SOCK_RDM` | Provides a reliable datagram layer that does not guarantee ordering. |
| `SOCK_SEQPACKET` | Obsolete and should not be used in new programs |

## Select Accessor Constants

Use with the result of [`select`].

| Name | Meaning |
| --- | --- |
| `SELECT_SOCKET` | The socket |
| `SELECT_IS_READABLE` | Boolean (1/0) value indicating the readability. |
| `SELECT_IS_WRITABLE` | Boolean (1/0) value indicating the writeability. |
| `SELECT_IS_ERROR` | Boolean (1/0) value indicating the error state. |

## Shutdown Options

Pass one of the following to the `method` parameter of [`shutdown`].

| Name | Meaning |
| --- | --- |
| `SD_SEND` | Shutdown the send operations. |
| `SD_RECEIVE` | Shutdown the receive operations. |
| `SD_BOTH` | Shutdown both send and receive operations. |

## Socket Options

Pass to the `optname` parameter of the functions [`get_option`]
and [`set_option`].

These options are highly OS specific and are normally not needed for most
socket communication. They are provided here for your convenience. If you should
need to set socket options, please refer to your OS reference material.

There may be other values that your OS defines and some defined here are not
supported on all operating systems.

### Socket Options In Common

`SOL_SOCKET`, `SO_DEBUG`, `SO_ACCEPTCONN`, `SO_REUSEADDR`, `SO_KEEPALIVE`, `SO_DONTROUTE`, `SO_BROADCAST`, `SO_LINGER`, `SO_SNDBUF`, `SO_RCVBUF`, `SO_SNDLOWAT`, `SO_RCVLOWAT`, `SO_SNDTIMEO`, `SO_RCVTIMEO`, `SO_ERROR`, `SO_TYPE`, `SO_OOBINLINE`

### Options for TCP

`set_option(sock, IPPROTO_TCP, TCP_NODELAY, 1)` sends small pieces at once
instead of waiting for more to go with them.

`IPPROTO_TCP`, `TCP_NODELAY`

### Windows Socket Options

`SO_USELOOPBACK`, `SO_DONTLINGER`, `SO_REUSEPORT`, `SO_CONNDATA`, `SO_CONNOPT`, `SO_DISCDATA`, `SO_DISCOPT`, `SO_CONNDATALEN`, `SO_CONNOPTLEN`, `SO_DISCDATALEN`, `SO_DISCOPTLEN`, `SO_OPENTYPE`, `SO_MAXDG`, `SO_MAXPATHDG`, `SO_SYNCHRONOUS_ALTERT`, `SO_SYNCHRONOUS_NONALERT`

### LINUX Socket Options

`SO_SNDBUFFORCE`, `SO_RCVBUFFORCE`, `SO_NO_CHECK`, `SO_PRIORITY`, `SO_BSDCOMPAT`, `SO_PASSCRED`, `SO_PEERCRED`

### - Security levels - as per NRL IPv6 - do not actually do anything

`SO_SECURITY_AUTHENTICATION`, `SO_SECURITY_ENCRYPTION_TRANSPORT`, `SO_SECURITY_ENCRYPTION_NETWORK`, `SO_BINDTODEVICE`

### LINUX Socket Filtering Options

`SO_ATTACH_FILTER`, `SO_DETACH_FILTER`, `SO_PEERNAME`, `SO_TIMESTAMP`, `SCM_TIMESTAMP`, `SO_PEERSEC`, `SO_PASSSEC`, `SO_TIMESTAMPNS`, `SCM_TIMESTAMPNS`, `SO_MARK`, `SO_TIMESTAMPING`, `SCM_TIMESTAMPING`, `SO_PROTOCOL`, `SO_DOMAIN`, `SO_RXQ_OVFL`

## Send Flags

Pass to the `flags` parameter of [`send`] and [`receive`]

| Name | Meaning |
| --- | --- |
| `MSG_OOB` | Sends out-of-band data on sockets that support this notion (e.g., of type [`SOCK_STREAM`]); the underlying protocol must also support out-of-band data. |
| `MSG_PEEK` | This flag causes the receive operation to return data from the beginning of the receive queue without removing that data from the queue.  Thus, a subsequent receive call will return the same data. |
| `MSG_DONTROUTE` | Do not use a gateway to send out the packet, only send to hosts on directly connected networks.  This is usually used only by diagnostic or routing programs.  This is only defined for protocol families that route; packet sockets do not. |
| `MSG_TRYHARD` |  |
| `MSG_CTRUNC` | Indicates that some control data were discarded due to lack of space in the buffer for ancillary data. |
| `MSG_PROXY` |  |
| `MSG_TRUNC` | Indicates that the trailing portion of a datagram was discarded because the datagram was larger than the buffer supplied. |
| `MSG_DONTWAIT` | Enables non-blocking operation; if the operation would block, EAGAIN or EWOULDBLOCK is returned. |
| `MSG_EOR` | Terminates a record (when this notion is supported, as for sockets of type [`SOCK_SEQPACKET`]). |
| `MSG_WAITALL` | This flag requests that the operation block until the full request is satisfied.  However, the call may still return less data than requested if a signal is caught, an error or disconnect occurs, or the next data to be received is of a different type than that returned. |
| `MSG_FIN` |  |
| `MSG_SYN` |  |
| `MSG_CONFIRM` | Tell the link layer that forward progress happened: you got a successful reply from the other side.  If the link layer doesn't get this it will regularly reprobe the neighbor (e.g., via a unicast ARP). Only valid on [`SOCK_DGRAM`] and [`SOCK_RAW`] sockets and currently only implemented for IPv4 and IPv6. |
| `MSG_RST` |  |
| `MSG_ERRQUEUE` | Indicates that no data was received but an extended error from the socket error queue. |
| `MSG_NOSIGNAL` | Requests not to send SIGPIPE on errors on stream oriented sockets when the other end breaks the connection. The EPIPE error is still returned. |
| `MSG_MORE` | The caller has more data to send. This flag is used with TCP sockets to obtain the same effect as the TCP_CORK socket option, with the difference that this flag can be set on a per-call basis. |

## Server and Client Sides

### socket

```euphoria
type socket(object o)
```

Socket type

### create

```euphoria
function create(integer family, integer sock_type, integer protocol)
```

Creates a new socket.

**Parameters:**

- `family`: an integer
- `sock_type`: an integer, the type of socket to create
- `protocol`: an integer, the communication protocol being used

`family` options:

- [`AF_UNIX`]
- [`AF_INET`]
- [`AF_INET6`]
- [`AF_APPLETALK`]
- [`AF_BTH`]

`sock_type` options:

- [`SOCK_STREAM`]
- [`SOCK_DGRAM`]
- [`SOCK_RAW`]
- [`SOCK_RDM`]
- [`SOCK_SEQPACKET`]

**Returns:** An object, an atom, representing an integer code on failure, else a sequence representing a valid socket id.

On Windows you must have Windows Sockets version 2.2 or greater installed.  This means at
least Windows 2000 Professional or Windows 2000 Server.

**Example:**

```euphoria
socket = create(AF_INET, SOCK_STREAM, 0)
```

### close

```euphoria
function close(socket sock)
```

Closes a socket.

**Parameters:**

- `sock`: the socket to close

**Returns:** An integer, 0 on success and -1 on error.

It may take several minutes for the OS to declare the socket as closed.

### shutdown

```euphoria
function shutdown(socket sock, atom method=SD_BOTH)
```

Partially or fully close a socket.

**Parameters:**

- `sock`: the socket to shutdown
- `method`: the way used to close the socket

**Returns:** An integer, 0 on success and -1 on error.

Three constants are defined that can be sent to `method`:

- [`SD_SEND`] -- shutdown the send operations.
- [`SD_RECEIVE`] -- shutdown the receive operations.
- [`SD_BOTH`] -- shutdown both send and receive operations.

It may take several minutes for the OS to declare the socket as closed.

### select

```euphoria
function select(object sockets_read, object sockets_write, object sockets_err, integer timeout=0, integer timeout_micro=0)
```

Determines the read, write and error status of one or more sockets.

**Parameters:**

- `sockets_read`: either one socket or a sequence of sockets to check for reading.
- `sockets_write`: either one socket or a sequence of sockets to check for writing.
- `sockets_err`: either one socket or a sequence of sockets to check for errors.
- `timeout`: maximum time to wait to determine a sockets status, seconds part
- `timeout_micro`: maximum time to wait to determine a sockets status, microsecond part

**Returns:** A sequence, of the same size of all unique sockets containing
`{ socket, read_status, write_status, error_status }` for each socket passed
2 to the function.
Note that the sockets returned are not guaranteed to be in any particular order.

Using select, you can check to see if a socket has data waiting and
is read to be read, if a socket can be written to and if a socket has
an error status.

`select` allows for fine-grained control over your sockets; it allows you
to specify that a given socket only be checked for reading or for only
reading and writing, etc.

### send

```euphoria
function send(socket sock, sequence data, atom flags=0, integer from=0)
```

Sends TCP data to a socket connected remotely.

**Parameters:**

- `sock`: the socket to send data to
- `data`: a sequence of atoms, what to send
- `flags`: flags (see [Send Flags])
- `from`: an integer, the index in `data` to start at. See below.

**Returns:** An integer, the number of characters sent, or a negative number for an

**Errors:** see [`error_code`].

With `from`, a socket that does not block ([`set_blocking`]) can send a
long text in pieces: it sends as much as the system takes now, which may be
nothing, and returns how much that was. Then the other end having left
never stops the program, and an element that is not a byte is an error,
[`ERR_NOT_BYTES`].

### receive

```euphoria
function receive(socket sock, atom flags=0, integer most=1023)
```

Receives data from a bound socket.

**Parameters:**

- `sock`: the socket to get data from
- `flags`: flags (see [Send Flags])
- `most`: an integer, the most bytes to get at once, up to 65536

**Returns:** A sequence, either a full string of data on success, or an atom indicating
the error code. 0 means that the other end has closed the connection.

This function will not return until data is actually received on the socket,
unless the flags parameter contains [`MSG_DONTWAIT`].

[`MSG_DONTWAIT`] only works on Linux kernels 2.4 and above. To be cross-platform
you should use [`select`] to determine if a socket is readable, i.e. has data
waiting.

### set_blocking

```euphoria
function set_blocking(socket sock, integer on)
```

Tells whether a socket makes the program wait.

**Parameters:**

- `sock`: the socket
- `on`: an integer, 0 for a socket that never waits, and 1 for one that
  does, as every new socket

**Returns:** An integer, 0 on success and an error code if not.

When a socket that does not block has nothing to give, [`receive`] and
[`accept`] return [`ERR_WOULDBLOCK`] or [`ERR_AGAIN`] at once. Use
[`poll`] to learn when to try again.

What to wait for with [`poll`], and what it found

| Name | Meaning |
| --- | --- |
| `POLL_READ` | There is something to receive or accept, or the other end has closed |
| `POLL_WRITE` | The socket takes more to send |
| `POLL_GONE` | The connection is over. [`poll`] always tells this. |

### poll

```euphoria
function poll(sequence sockets, sequence wanted, atom seconds)
```

Waits until one of many sockets has something to do.

**Parameters:**

- `sockets`: a sequence of sockets
- `wanted`: a sequence as long, with `POLL_READ`, `POLL_WRITE` or
  their sum for each socket
- `seconds`: an atom, the most seconds to wait. 0 only looks.

**Returns:** A sequence of pairs in a row, `{index, found, index, found, ...}`:
the index of a socket in `sockets`, and a sum of `POLL_...` values. It is
empty if the time was up. An atom is an error code.

[`select`] does the same for a few sockets, but at most 64 on Windows and
1024 elsewhere. This has no limit.

**Example:**

```euphoria
sequence found = poll({a, b}, {POLL_READ, POLL_READ}, 0.5)
for i = 1 to length(found) by 2 do
    -- socket number found[i] is ready
end for
```

### get_option

```euphoria
function get_option(socket sock, integer level, integer optname)
```

Gets options for a socket.

**Parameters:**

- `sock`: the socket
- `level`: an integer, the option level
- `optname`: requested option (See [Socket Options])

**Returns:** An object, either:

- On error, {"ERROR",error_code}.
- On success, either an atom or a sequence containing the option value, depending on the option.

Primarily for use in multicast or more advanced socket
applications.  `Level` is the option level, and `option_name` is the
option for which values are being sought. `Level` is usually
[`SOL_SOCKET`].

**Returns:**

- On error, an atom indicating the error code.
- On success, either an atom or
a sequence containing the option value.

**See also:** [`get_option`]

### set_option

```euphoria
function set_option(socket sock, integer level, integer optname, object val)
```

Sets options for a socket.

**Parameters:**

- `sock`: an atom, the socket id
- `level`: an integer, the option level
- `optname`: requested option (See [Socket Options])
- `val`: an object, the new value for the option

**Returns:** An integer, 0 on success, -1 on error.

Primarily for use in multicast or more advanced socket
applications.  `Level` is the option level, and `option_name` is the
option for which values are being set.  `Level` is usually
[`SOL_SOCKET`].

**See also:** [`get_option`]

### local_address

```euphoria
function local_address(socket sock)
```

Gets the address and the port that a socket has on this computer.

**Parameters:**

- `sock`: the socket

**Returns:** A sequence, `{address, port}`, or an atom, an error code.

When you [`bind`] a socket to port 0, the system picks a free port. This tells
which one it is.

A socket has no address before [`bind`], [`connect`] or [`send_to`]. Then
this gives an error on Windows, and `{"0.0.0.0", 0}` elsewhere.

**Example:**

```euphoria
if bind(server, "127.0.0.1", 0) = OK then
    sequence here = local_address(server)
    printf(1, "listening on port %d\n", here[2])
end if
```

**See also:** [`bind`]

## Client Side Only

### connect

```euphoria
function connect(socket sock, sequence address, integer port=-1)
```

Establishes an outgoing connection to a remote computer. Only works with TCP sockets.

**Parameters:**

- `sock`: the socket
- `address`: ip address to connect, optionally with :PORT at the end
- `port`: port number

**Returns:** An integer, 0 for success and non-zero on failure.  See the `ERR_*` constants
for supported values.

`address` can contain a port number. If it does not, it has to be supplied
to the `port` parameter.

**Example:**

```euphoria
success = connect(sock, "11.1.1.1") -- uses default port 80
success = connect(sock, "11.1.1.1:110") -- uses port 110
success = connect(sock, "11.1.1.1", 345) -- uses port 345
```

## Server Side Only

### bind

```euphoria
function bind(socket sock, sequence address, integer port=-1)
```

Joins a socket to a specific local internet address and port so
later calls only need to provide the socket.

**Parameters:**

- `sock`: the socket
- `address`: the address to bind the socket to
- `port`: optional, if not specified you must include :PORT in
  the address parameter.

**Returns:** An integer, 0 on success and -1 on failure.

**Example:**

```euphoria
-- Bind to all interfaces on the default port 80.
success = bind(socket, "0.0.0.0")
-- Bind to all interfaces on port 8080.
success = bind(socket, "0.0.0.0:8080")
-- Bind only to the 243.17.33.19 interface on port 345.
success = bind(socket, "243.17.33.19", 345)
```

### listen

```euphoria
function listen(socket sock, integer backlog)
```

Starts monitoring a connection. Only works with TCP sockets.

**Parameters:**

- `sock`: the socket
- `backlog`: the number of connection requests that
  can be kept waiting before the OS refuses to hear any more.

**Returns:** An integer, 0 on success and an error code on failure.

Once the socket is created and bound, this will indicate to the
operating system that you are ready to being listening for connections.

The value of `backlog` is strongly dependent on both the hardware
and the amount of time it takes the program to process each
connection request.

This function must be executed after [`bind`].

### accept

```euphoria
function accept(socket sock)
```

Produces a new socket for an incoming connection.

**Parameters:**

- `sock`: the server socket

**Returns:**

- On error, an atom.
- On success, a sequence: `{socket client, sequence client_ip_address}`.

Using this function allows communication to occur on a
"side channel" while the main server socket remains available
for new connections.

`accept` must be called after `bind` and `listen`.

## UDP Only

### send_to

```euphoria
function send_to(socket sock, sequence data, sequence address, integer port=-1, atom flags=0)
```

Sends a UDP packet to a given socket.

**Parameters:**

- `sock`: the server socket
- `data`: the data to be sent
- `ip`: the ip where the data is to be sent to (ip:port)
  is acceptable
- `port`: the port where the data is to be sent on (if not supplied with the ip)
- `flags`: flags (see [Send Flags])

**Returns:** An `integer` status code.

**See also:** [`receive_from`]

### receive_from

```euphoria
function receive_from(socket sock, atom flags=0)
```

Receives a UDP packet from a given socket.

**Parameters:**

- `sock`: the server socket
- `flags`: flags (see [Send Flags])

**Returns:** A `sequence` containing { client_ip, client_port, data } or an `atom` error code.

To answer, give the address and the port to [`send_to`].

**See also:** [`send_to`]

### Multicast

A packet sent to the address of a group, from `224.0.0.0` to
`239.255.255.255`, arrives at every socket that has joined the group. So
programs on a local network can find one another without knowing an address. Use
one from `239.0.0.0` up for a program of your own.

**Example:**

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

## Information

### service_by_name

```euphoria
function service_by_name(sequence name, object protocol=0)
```

Gets service information by name.

**Parameters:**

- `name`: service name.
- `protocol`: protocol. Default is not to search by protocol.

**Returns:** A sequence, containing `{ official protocol name, protocol, port number }` or
an atom indicating the error code.

**Example:**

```euphoria
object result = getservbyname("http")
-- result = { "http", "tcp", 80 }
```

**See also:** [`service_by_port`]

### service_by_port

```euphoria
function service_by_port(integer port, object protocol=0)
```

Gets service information by port number.

**Parameters:**

- `port`: port number.
- `protocol`: protocol. Default is not to search by protocol.

**Returns:** A sequence, containing `{ official protocol name, protocol, port number }` or
an atom indicating the error code.

**Example:**

```euphoria
object result = getservbyport(80)
-- result = { "http", "tcp", 80 }
```

**See also:** [`service_by_name`]

### info

```euphoria
function info(integer Type)
```

Gets constant definitions from the backend.

**Parameters:**

- `type`: The type of information requested.

**Returns:** A sequence, containing the list of definitions from the backend.
The resulting list can be indexed into using the Neuphoria constants.
Or an atom indicating an error.

**Example:**

```euphoria
object result = info(ESOCK_TYPE_AF)
-- result = { AF_UNIX, AF_INET, AF_INET6, AF_APPLETALK, AF_BTH, AF_UNSPEC }
```

**See also:** [Socket Options], [Socket Backend Constants],
[Socket Type Neuphoria Constants]

[Send Flags]: #send-flags
[Socket Backend Constants]: #socket-backend-constants
[Socket Options]: #socket-options
[Socket Type Neuphoria Constants]: #socket-type-neuphoria-constants
[`AF_APPLETALK`]: #socket-type-constants
[`AF_BTH`]: #socket-type-constants
[`AF_INET6`]: #socket-type-constants
[`AF_INET`]: #socket-type-constants
[`AF_UNIX`]: #socket-type-constants
[`ERR_AGAIN`]: #err_again
[`ERR_NOT_BYTES`]: #err_not_bytes
[`ERR_WOULDBLOCK`]: #err_wouldblock
[`MSG_DONTWAIT`]: #send-flags
[`OK`]: #ok
[`SD_BOTH`]: #shutdown-options
[`SD_RECEIVE`]: #shutdown-options
[`SD_SEND`]: #shutdown-options
[`SOCK_DGRAM`]: #socket-type-constants
[`SOCK_RAW`]: #socket-type-constants
[`SOCK_RDM`]: #socket-type-constants
[`SOCK_SEQPACKET`]: #socket-type-constants
[`SOCK_STREAM`]: #socket-type-constants
[`SOL_SOCKET`]: #socket-options-in-common
[`SO_REUSEPORT`]: #windows-socket-options
[`accept`]: #accept
[`bind`]: #bind
[`connect`]: #connect
[`create`]: #create
[`error_code`]: #error_code
[`get_option`]: #get_option
[`info`]: #info
[`join_multicast`]: #join_multicast
[`leave_multicast`]: #leave_multicast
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

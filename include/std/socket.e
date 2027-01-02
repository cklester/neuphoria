--****
-- # Sockets
--
-- A socket is an end of a connection to another program, on this computer or any other. This
-- file gives you the system's own sockets. For web pages there are easier ways: the
-- [web client](net-webclient.md) and the [web server](net-server.md).
--
-- There are two kinds:
--
-- - With **TCP** ([`SOCK_STREAM`]), two programs are connected. What one sends arrives complete and
--   in order, but not in the same pieces: two calls of [`send`] can arrive as one, and one as two.
-- - With **UDP** ([`SOCK_DGRAM`]), a program sends single packets to an address, without a
--   connection. A packet arrives whole or not at all.
--
-- A client connects to a server, which waits for it at a port:
--
-- ```
-- include std/socket.e
--
-- -- the server
-- socket server = create(AF_INET, SOCK_STREAM, 0)
-- if bind(server, "127.0.0.1", 5000) != OK or listen(server, 10) != OK then
--     printf(2, "The port cannot be used: error %d\n", error_code())
--     abort(1)
-- end if
-- sequence visitor = accept(server)  -- waits for a client
-- send(visitor[1], "Hello!\n")
-- sockets:close(visitor[1])
-- sockets:close(server)
-- ```
--
-- ```
-- include std/socket.e
--
-- -- the client
-- socket s = create(AF_INET, SOCK_STREAM, 0)
-- if connect(s, "127.0.0.1", 5000) = OK then
--     object text = receive(s)
--     while sequence(text) do
--         puts(1, text)
--         text = receive(s)
--     end while
-- end if
-- sockets:close(s)
-- ```
--
-- - Write [`sockets:close`](#close), with the name of the file's namespace. `close` alone is the
--   built-in routine for files.
-- - What you send and receive is bytes. Use [`utf8_encode`] and [`utf8_decode`] for text in any
--   language.
-- - Addresses are numbers such as `"127.0.0.1"`, for IPv4. [`host_by_name`] finds the one of a name.
-- - Most of these routines wait, and stop all tasks meanwhile. See [`set_blocking`] and [`poll`]
--   for a program that talks to many others.
namespace sockets

include std/machine.e
include std/sequence.e

include std/net/common.e


enum
	M_SOCK_GETSERVBYNAME = 77,
	M_SOCK_GETSERVBYPORT,
	M_SOCK_SOCKET = 81,
	M_SOCK_CLOSE,
	M_SOCK_SHUTDOWN,
	M_SOCK_CONNECT,
	M_SOCK_SEND,
	M_SOCK_RECV,
	M_SOCK_BIND,
	M_SOCK_LISTEN,
	M_SOCK_ACCEPT,
	M_SOCK_SETSOCKOPT,
	M_SOCK_GETSOCKOPT,
	M_SOCK_SELECT,
	M_SOCK_SENDTO,
	M_SOCK_RECVFROM,
	M_SOCK_ERROR_CODE = 96,
	M_SOCK_BLOCKING = 118,
	M_SOCK_POLL,
	M_SOCK_LOCAL_ADDRESS = 127,
	M_SOCK_MULTICAST

constant M_SOCK_INFO = 4

--****
-- ## Errors
--
-- A routine that fails returns one of these numbers, which are all negative. An error that is not
-- here is the system's own number for it with its sign changed.

--**
-- Gives the error of the last routine of this file that failed.
--
-- Returns:
-- One of the `ERR_...` constants. Call it at once after the routine that failed. One that
-- works does not set it back to [`OK`].
--
-- Most often you do not need it, because the routine returned the same number.

public function error_code()
	return machine_func(M_SOCK_ERROR_CODE, {})
end function


--****
-- ### The errors

public constant
	--** There was no error
	OK = 0,
	--** You may not do this: use a port that is kept for the system or taken by another program, or send to everyone without `SO_BROADCAST`
	ERR_ACCESS = -1,
	--** The address and port are in use
	ERR_ADDRINUSE = -2,
	--** This computer does not have that address
	ERR_ADDRNOTAVAIL = -3,
	--** The address is not of the family of the socket
	ERR_AFNOSUPPORT = -4,
	--** There is nothing now: try again later
	ERR_AGAIN = -5,
	--** The socket is connecting already
	ERR_ALREADY = -6,
	--** The system ended the connection
	ERR_CONNABORTED = -7,
	--** Nothing listens at that port
	ERR_CONNREFUSED = -8,
	--** The other end broke the connection off
	ERR_CONNRESET = -9,
	--** An address to send to is missing
	ERR_DESTADDRREQ = -10,
	--** The address is not an address
	ERR_FAULT = -11,
	--** There is no way to that computer
	ERR_HOSTUNREACH = -12,
	--** The socket is still connecting
	ERR_INPROGRESS = -13,
	--** The wait was interrupted
	ERR_INTR = -14,
	--** The call is not right here, such as [`accept`] before [`listen`]
	ERR_INVAL = -15,
	--** Reading or writing failed (Unix sockets)
	ERR_IO = -16,
	--** The socket is connected already
	ERR_ISCONN = -17,
	--** The path is a folder, or empty (Unix sockets)
	ERR_ISDIR = -18,
	--** The path has too many links (Unix sockets)
	ERR_LOOP = -19,
	--** The program has too many sockets or files open
	ERR_MFILE = -20,
	--** The packet is too large
	ERR_MSGSIZE = -21,
	--** The path is too long (Unix sockets)
	ERR_NAMETOOLONG = -22,
	--** The network is down
	ERR_NETDOWN = -23,
	--** The network ended the connection
	ERR_NETRESET = -24,
	--** There is no way to that network
	ERR_NETUNREACH = -25,
	--** The system has too many files open
	ERR_NFILE = -26,
	--** The system has no room for more
	ERR_NOBUFS = -27,
	--** The path does not exist (Unix sockets)
	ERR_NOENT = -28,
	--** The socket is not connected
	ERR_NOTCONN = -29,
	--** A part of the path is not a folder (Unix sockets)
	ERR_NOTDIR = -30,
	--** The system's sockets were not started (Windows)
	ERR_NOTINITIALISED = -31,
	--** This is not a socket, or it was closed
	ERR_NOTSOCK = -32,
	--** This kind of socket cannot do that, or not with these flags
	ERR_OPNOTSUPP = -33,
	--** The system does not have that protocol
	ERR_PROTONOSUPPORT = -34,
	--** The protocol does not fit the type of the socket
	ERR_PROTOTYPE = -35,
	--** The disk can only be read (Unix sockets)
	ERR_ROFS = -36,
	--** That direction was shut down
	ERR_SHUTDOWN = -37,
	--** The system does not have that type of socket
	ERR_SOCKTNOSUPPORT = -38,
	--** There was no answer in time
	ERR_TIMEDOUT = -39,
	--** There is nothing now: try again later
	ERR_WOULDBLOCK = -40,
	--** What was to be sent has an element that is not a byte, 0 to 255
	ERR_NOT_BYTES = -41

--****
-- ## Numbers of the system
--
-- Each system has its own numbers for kinds of sockets and for options. [`info`] asks for
-- them, and the constants further down have them. You need the ones in this section only to call
-- [`info`] yourself.

public constant
	--** The system does not have this
	ESOCK_UNDEFINED_VALUE	= -9999,
	--** There is no such entry
	ESOCK_UNKNOWN_FLAG	    = -9998,
	--** Asks for the families of addresses, `AF_...`
	ESOCK_TYPE_AF		    = 1,
	--** Asks for the types of sockets, `SOCK_...`
	ESOCK_TYPE_TYPE		    = 2,
	--** Asks for the options, `SO_...`
	ESOCK_TYPE_OPTION	    = 3

--****
-- ### Places in the lists of info
--
-- Where a number is in what [`info`] returns. These are the same on every system.

public constant
	--** Any family
	EAF_UNSPEC = 6,
	--** Programs on the same computer, at a path
	EAF_UNIX = 1,
	--** IPv4
	EAF_INET = 2,
	--** IPv6
	EAF_INET6 = 3,
	--** AppleTalk, of old Macs
	EAF_APPLETALK = 4,
	--** Bluetooth, on Windows
	EAF_BTH = 5,
	--** A connection, over which bytes arrive complete and in order: TCP
	ESOCK_STREAM = 1,
	--** Single packets, which can be lost: UDP
	ESOCK_DGRAM = 2,
	--** Packets as the network has them, which only an administrator may use
	ESOCK_RAW = 3,
	--** Packets that are not lost, in any order
	ESOCK_RDM = 4,
	--** Packets that arrive in order, over a connection
	ESOCK_SEQPACKET = 5

--****
-- ## Kinds of sockets
--
-- For [`create`]. Only `AF_INET` can be used with the rest of this file, because all its addresses
-- are IPv4. A kind that the system does not have is -9999.
sequence sockinfo = info(ESOCK_TYPE_AF)
public constant
	--** Any family
	AF_UNSPEC = sockinfo[EAF_UNSPEC],
	--** Programs on the same computer, at a path
	AF_UNIX = sockinfo[EAF_UNIX],
	--** IPv4
	AF_INET = sockinfo[EAF_INET],
	--** IPv6
	AF_INET6 = sockinfo[EAF_INET6],
	--** AppleTalk, of old Macs
	AF_APPLETALK = sockinfo[EAF_APPLETALK],
	--** Bluetooth, on Windows
	AF_BTH = sockinfo[EAF_BTH]

sockinfo = info(ESOCK_TYPE_TYPE)
public constant
	--** A connection, over which bytes arrive complete and in order: TCP
	SOCK_STREAM = sockinfo[ESOCK_STREAM],
	--** Single packets, which can be lost: UDP
	SOCK_DGRAM = sockinfo[ESOCK_DGRAM],
	--** Packets as the network has them, which only an administrator may use
	SOCK_RAW = sockinfo[ESOCK_RAW],
	--** Packets that are not lost, in any order
	SOCK_RDM = sockinfo[ESOCK_RDM],
	--** Packets that arrive in order, over a connection
	SOCK_SEQPACKET = sockinfo[ESOCK_SEQPACKET]

--****
-- ## What select returns
--
-- Use these with each element that [`select`] returns.

public enum
	--** The socket
	SELECT_SOCKET,

	--** 1 if there is something to receive or accept, or the other end has closed
	SELECT_IS_READABLE,

	--** 1 if there is room to send
	SELECT_IS_WRITABLE,

	--** 1 if there is an error
	SELECT_IS_ERROR

--****
-- ## Ways to shut down
--
-- For [`shutdown`].

public constant
	--** Nothing more will be sent from here
	SD_SEND = 1,

	--** Nothing more will be received here
	SD_RECEIVE = 0,

	--** Both
	SD_BOTH = 2

constant
	ESOL_SOCKET = 1,
	ESO_DEBUG = 2,
	ESO_ACCEPTCONN = 3,
	ESO_REUSEADDR = 4,
	ESO_KEEPALIVE = 5,
	ESO_DONTROUTE = 6,
	ESO_BROADCAST = 7,
	ESO_LINGER = 8,
	ESO_SNDBUF = 9,
	ESO_RCVBUF = 10,
	ESO_SNDLOWAT = 11,
	ESO_RCVLOWAT = 12,
	ESO_SNDTIMEO = 13,
	ESO_RCVTIMEO = 14,
	ESO_ERROR = 15,
	ESO_TYPE = 16,

	ESO_OOBINLINE = 17,

	ESO_USELOOPBACK = 18,
	ESO_DONTLINGER = 19,
	ESO_REUSEPORT = 20,
	ESO_CONNDATA = 21,
	ESO_CONNOPT = 22,
	ESO_DISCDATA = 23,
	ESO_DISCOPT = 24,
	ESO_CONNDATALEN = 25,
	ESO_CONNOPTLEN = 26,
	ESO_DISCDATALEN = 27,
	ESO_DISCOPTLEN = 28,
	ESO_OPENTYPE = 29,
	ESO_MAXDG = 30,
	ESO_MAXPATHDG = 31,
	ESO_SYNCHRONOUS_ALTERT = 32,
	ESO_SYNCHRONOUS_NONALERT = 33,

	ESO_SNDBUFFORCE = 34,
	ESO_RCVBUFFORCE = 35,
	ESO_NO_CHECK = 36,
	ESO_PRIORITY = 37,
	ESO_BSDCOMPAT = 38,

	ESO_PASSCRED = 39,
	ESO_PEERCRED = 40,

	ESO_SECURITY_AUTHENTICATION = 41,
	ESO_SECURITY_ENCRYPTION_TRANSPORT = 42,
	ESO_SECURITY_ENCRYPTION_NETWORK = 43,

	ESO_BINDTODEVICE = 44,

	ESO_ATTACH_FILTER = 45,
	ESO_DETACH_FILTER = 46,

	ESO_PEERNAME = 47,
	ESO_TIMESTAMP = 48,
	ESCM_TIMESTAMP = 49,

	ESO_PEERSEC = 50,
	ESO_PASSSEC = 51,
	ESO_TIMESTAMPNS = 52,
	ESCM_TIMESTAMPNS = 53,

	ESO_MARK = 54,

	ESO_TIMESTAMPING = 55,
	ESCM_TIMESTAMPING = 56,

	ESO_PROTOCOL = 57,
	ESO_DOMAIN = 58,

	ESO_RXQ_OVFL = 59

--****
-- ## Options
--
-- For [`get_option`] and [`set_option`]. Few programs need any. What they do is in the
-- description of `setsockopt` of your system. One that your system does not have is -9999.
sockinfo = info(ESOCK_TYPE_OPTION)

--****
-- ### On every system
public constant
	SOL_SOCKET = sockinfo[ESOL_SOCKET],
	SO_DEBUG = sockinfo[ESO_DEBUG],
	SO_ACCEPTCONN = sockinfo[ESO_ACCEPTCONN],
	SO_REUSEADDR = sockinfo[ESO_REUSEADDR],
	SO_KEEPALIVE = sockinfo[ESO_KEEPALIVE],
	SO_DONTROUTE = sockinfo[ESO_DONTROUTE],
	SO_BROADCAST = sockinfo[ESO_BROADCAST],
	SO_LINGER = sockinfo[ESO_LINGER],
	SO_SNDBUF = sockinfo[ESO_SNDBUF],
	SO_RCVBUF = sockinfo[ESO_RCVBUF],
	SO_SNDLOWAT = sockinfo[ESO_SNDLOWAT],
	SO_RCVLOWAT = sockinfo[ESO_RCVLOWAT],
	SO_SNDTIMEO = sockinfo[ESO_SNDTIMEO],
	SO_RCVTIMEO = sockinfo[ESO_RCVTIMEO],
	SO_ERROR = sockinfo[ESO_ERROR],
	SO_TYPE = sockinfo[ESO_TYPE],
	SO_OOBINLINE = sockinfo[ESO_OOBINLINE]

--****
-- ### For TCP
--
-- `set_option(s, IPPROTO_TCP, TCP_NODELAY, 1)` sends small pieces at once. Otherwise the system
-- can wait for more to go with them.
public constant
	IPPROTO_TCP = 6,
	TCP_NODELAY = 1

--****
-- ### Mostly on Windows
--
-- `SO_REUSEPORT` is the exception: Windows does not have it, and the others do.
public constant
	SO_USELOOPBACK = sockinfo[ESO_USELOOPBACK],
	SO_DONTLINGER = sockinfo[ESO_DONTLINGER],
	SO_REUSEPORT = sockinfo[ESO_REUSEPORT],
	SO_CONNDATA = sockinfo[ESO_CONNDATA],
	SO_CONNOPT = sockinfo[ESO_CONNOPT],
	SO_DISCDATA = sockinfo[ESO_DISCDATA],
	SO_DISCOPT = sockinfo[ESO_DISCOPT],
	SO_CONNDATALEN = sockinfo[ESO_CONNDATALEN],
	SO_CONNOPTLEN = sockinfo[ESO_CONNOPTLEN],
	SO_DISCDATALEN = sockinfo[ESO_DISCDATALEN],
	SO_DISCOPTLEN = sockinfo[ESO_DISCOPTLEN],
	SO_OPENTYPE = sockinfo[ESO_OPENTYPE],
	SO_MAXDG = sockinfo[ESO_MAXDG],
	SO_MAXPATHDG = sockinfo[ESO_MAXPATHDG],
	SO_SYNCHRONOUS_ALTERT = sockinfo[ESO_SYNCHRONOUS_ALTERT],
	SO_SYNCHRONOUS_NONALERT = sockinfo[ESO_SYNCHRONOUS_NONALERT]

--****
-- ### On Linux
public constant
	SO_SNDBUFFORCE = sockinfo[ESO_SNDBUFFORCE],
	SO_RCVBUFFORCE = sockinfo[ESO_RCVBUFFORCE],
	SO_NO_CHECK = sockinfo[ESO_NO_CHECK],
	SO_PRIORITY = sockinfo[ESO_PRIORITY],
	SO_BSDCOMPAT = sockinfo[ESO_BSDCOMPAT],
	SO_PASSCRED = sockinfo[ESO_PASSCRED],
	SO_PEERCRED = sockinfo[ESO_PEERCRED]

--****
-- ### Security on Linux
--
-- The first three do nothing.
public constant
	SO_SECURITY_AUTHENTICATION = sockinfo[ESO_SECURITY_AUTHENTICATION],
	SO_SECURITY_ENCRYPTION_TRANSPORT = sockinfo[ESO_SECURITY_ENCRYPTION_TRANSPORT],
	SO_SECURITY_ENCRYPTION_NETWORK = sockinfo[ESO_SECURITY_ENCRYPTION_NETWORK],
	SO_BINDTODEVICE = sockinfo[ESO_BINDTODEVICE]

--****
-- ### Filters and more on Linux
public constant
	SO_ATTACH_FILTER = sockinfo[ESO_ATTACH_FILTER],
	SO_DETACH_FILTER = sockinfo[ESO_DETACH_FILTER],
	SO_PEERNAME = sockinfo[ESO_PEERNAME],
	SO_TIMESTAMP = sockinfo[ESO_TIMESTAMP],
	SCM_TIMESTAMP = sockinfo[ESCM_TIMESTAMP],
	SO_PEERSEC = sockinfo[ESO_PEERSEC],
	SO_PASSSEC = sockinfo[ESO_PASSSEC],
	SO_TIMESTAMPNS = sockinfo[ESO_TIMESTAMPNS],
	SCM_TIMESTAMPNS = sockinfo[ESCM_TIMESTAMPNS],
	SO_MARK = sockinfo[ESO_MARK],
	SO_TIMESTAMPING = sockinfo[ESO_TIMESTAMPING],
	SCM_TIMESTAMPING = sockinfo[ESCM_TIMESTAMPING],
	SO_PROTOCOL = sockinfo[ESO_PROTOCOL],
	SO_DOMAIN = sockinfo[ESO_DOMAIN],
	SO_RXQ_OVFL = sockinfo[ESO_RXQ_OVFL]

--****
-- ## Flags
--
-- For [`send`], [`receive`], [`send_to`] and [`receive_from`]. Add several together.
--
-- They work on every system that can do it. `MSG_NOSIGNAL`, `MSG_MORE` and `MSG_CONFIRM` have no effect outside
-- of Linux. With any other that the system does not have, you get [`ERR_OPNOTSUPP`].

public constant
	--** Sends or gets urgent data
	MSG_OOB = #1,
	--** Gets data and leaves it there, so that the next call gets it again
	MSG_PEEK = #2,
	--** Sends only to computers on the same network
	MSG_DONTROUTE = #4,
	--** Is the same number
	MSG_TRYHARD = #4,
	--** Says that control data was cut
	MSG_CTRUNC = #8,
	--** Is for the system's own use
	MSG_PROXY = #10,
	--** Says that a packet was cut
	MSG_TRUNC = #20,
	--** Does not wait: returns [`ERR_AGAIN`] or [`ERR_WOULDBLOCK`] instead. On Windows, a large text can still wait: use [`set_blocking`] there
	MSG_DONTWAIT = #40,
	--** Ends a record, with `SOCK_SEQPACKET`
	MSG_EOR = #80,
	--** Waits until as much has arrived as was asked for
	MSG_WAITALL = #100,
	--** Is for the system's own use
	MSG_FIN = #200,
	--** Is for the system's own use
	MSG_SYN = #400,
	--** Tells the system that the other end answers
	MSG_CONFIRM = #800,
	--** Is for the system's own use
	MSG_RST = #1000,
	--** Gets errors that the system has kept
	MSG_ERRQUEUE = #2000,
	--** Does not stop the program when the other end has left: [`send`] returns an error
	MSG_NOSIGNAL = #4000,
	--** Says that more follows at once, so that the system can send it together
	MSG_MORE = #8000

--****
-- ## For servers and clients

-- **
-- @devdoc@
--
-- Not made public as the end user should have no need of accessing one value
-- or the other.
-- 
-- Why even export them?
export enum
	--**
	-- Accessor index for socket handle of a socket type

	SOCKET_SOCKET,

	--**
	-- Accessor index for the sockaddr_in pointer of a socket type

	SOCKET_SOCKADDR_IN

--**
-- Is the type of a socket.
--
-- Returns:
-- 1 for a sequence of two atoms, which is what [`create`] returns. It does not tell whether
-- the socket is open.

public type socket(object o)
	if not sequence(o) then 
        return 0 
    end if
	
    if length(o) != 2 then 
        return 0 
    end if
	
    if not atom(o[1]) then 
        return 0 
    end if
	
    if not atom(o[2]) then 
        return 0 
    end if

	return 1
end type

procedure delete_socket(object o)
	if not socket(o) then
		return
	end if

	if o[SOCKET_SOCKADDR_IN] = 0 then
		return
	end if

	machine:free(o[SOCKET_SOCKADDR_IN])
end procedure
integer delete_socket_rid = routine_id("delete_socket")

--**
-- Makes a socket.
--
-- Parameters:
-- - `family`: [`AF_INET`]
-- - `sock_type`: [`SOCK_STREAM`] for TCP, or [`SOCK_DGRAM`] for UDP
-- - `protocol`: 0
--
-- Returns:
-- The socket, or an atom, which is an error.
--
-- Close it when you need it no more, with `sockets:close`.
--
-- Example:
-- ```
-- object s = create(AF_INET, SOCK_STREAM, 0)
-- if atom(s) then
--     printf(2, "There is no socket: error %d\n", s)
--     abort(1)
-- end if
-- ```
--
-- See Also:
-- [`connect`], [`bind`], [`close`](#close)

public function create(integer family, integer sock_type, integer protocol)
	object o = machine_func(M_SOCK_SOCKET, { family, sock_type, protocol })
	if atom(o) then
        return o 
    end if
	
    return delete_routine(o, delete_socket_rid)
end function

--**
-- Closes a socket.
--
-- Parameters:
-- - `sock`: the socket
--
-- Returns:
-- 0, or an error.
--
-- Write `sockets:close(s)`: without `sockets:` it is the built-in routine for files.
--
-- What was sent still arrives. On Linux and macOS, a server that has closed its socket may have
-- to wait a minute or so before it can [`bind`] to the same port again, unless it sets
-- `SO_REUSEADDR` before.
--
-- Example:
-- ```
-- socket s = create(AF_INET, SOCK_STREAM, 0)
-- ? sockets:close(s)  -- 0
-- ```
--
-- See Also:
-- [`create`], [`shutdown`]

public function close(socket sock)
	return machine_func(M_SOCK_CLOSE, { sock })
end function

--**
-- Ends a connection in one direction or in both. The socket stays open until you close it.
--
-- Parameters:
-- - `sock`: the socket
-- - `method`: [`SD_SEND`], [`SD_RECEIVE`] or [`SD_BOTH`]
--
-- Returns:
-- 0, or an error, such as [`ERR_NOTCONN`].
--
-- With `SD_SEND` you say that you have sent everything. The other end then gets 0 from
-- [`receive`] after the last byte, and can still answer.
--
-- See Also:
-- [`close`](#close)

public function shutdown(socket sock, atom method=SD_BOTH)
	return machine_func(M_SOCK_SHUTDOWN, { sock, method })
end function

--**
-- Tells which sockets have something to do, and can wait for it. [`poll`] does the same, is easier
-- to use, and takes any number of sockets.
--
-- Parameters:
-- - `sockets_read`: a socket, or a sequence of them, to look at for something to receive or accept
-- - `sockets_write`: the same, for room to send
-- - `sockets_err`: the same, for errors
-- - `timeout`: how many seconds to wait at most. With 0 it only looks.
-- - `timeout_micro`: millionths of a second to wait besides
--
-- Returns:
-- A sequence with an element for each different socket, `{socket, readable, writable, error}`.
-- The last three are 1 or 0. The order is not that in which you gave them. An atom is an error.
--
-- It takes at most 64 sockets on Windows, and 1024 elsewhere. Give `{}` for a list that you do
-- not need. Windows gives an error if all three are empty.
--
-- Example:
-- ```
-- socket a = create(AF_INET, SOCK_DGRAM, 0), b = create(AF_INET, SOCK_DGRAM, 0)
-- sequence found = select({a, b}, {}, {}, 5)
-- for s in found do
--     if s[SELECT_IS_READABLE] then
--         object text = receive(s[SELECT_SOCKET])
--     end if
-- end for
-- ```
--
-- See Also:
-- [`poll`]


public function select(object sockets_read, object sockets_write,
		object sockets_err, integer timeout=0,
		integer timeout_micro=0)
	sequence sockets_all

	if length(sockets_read) and socket(sockets_read) then
		sockets_read = { sockets_read }
	end if
	if length(sockets_write) and socket(sockets_write) then
		sockets_write = { sockets_write }
	end if
	if length(sockets_err) and socket(sockets_err) then
		sockets_err = { sockets_err }
	end if

	-- if the user has passed in one socket (or set of sockets) for
	-- all three lists, then save time by not bothering to sort the list
	-- or remove duplicates
	if equal(sockets_err, sockets_read) and
			equal(sockets_write, sockets_read) then
		sockets_all = sockets_read
	else
		sockets_all = stdseq:remove_dups(sockets_read & sockets_write
			& sockets_err, stdseq:RD_SORT)
	end if

	return machine_func(M_SOCK_SELECT, { sockets_read, sockets_write,
		sockets_err, sockets_all, timeout_micro, timeout })
end function

--**
-- Sends bytes over a connection.
--
-- Parameters:
-- - `sock`: the socket
-- - `data`: the bytes
-- - `flags`: a sum of [flags](#flags), most often 0
-- - `from`: the index in `data` to start at. See below.
--
-- Returns:
-- How many bytes were sent, or a negative number, which is an error. It waits until the system has
-- taken them all.
--
-- Without `from`, an element that is not a byte stops the program. On Linux, so does sending to
-- somebody who has left, unless `flags` is [`MSG_NOSIGNAL`].
--
-- With `from`, even 1, neither does: you get [`ERR_NOT_BYTES`] or another error. This is also the way
-- for a socket that never waits ([`set_blocking`]). It sends as much as there is room for,
-- perhaps nothing, and returns how much that was. Later you go on from there.
--
-- Example:
-- ```
-- socket s = create(AF_INET, SOCK_STREAM, 0)
-- sequence text = repeat('a', 1000000)
-- connect(s, "127.0.0.1", 5000)
--
-- integer next = 1
-- while next <= length(text) do
--     integer sent = send(s, text, 0, next)
--     if sent < 0 then
--         exit -- the connection is over
--     end if
--     next += sent
-- end while
-- ```
--
-- See Also:
-- [`receive`], [`send_to`]

public function send(socket sock, sequence data, atom flags=0, integer from=0)
	if from then
		return machine_func(M_SOCK_SEND, { sock, data, flags, from })
	end if
	return machine_func(M_SOCK_SEND, { sock, data, flags })
end function

--**
-- Gets what has arrived over a connection.
--
-- Parameters:
-- - `sock`: the socket
-- - `flags`: a sum of [flags](#flags), most often 0
-- - `most`: the most bytes to get at once, up to 65536
--
-- Returns:
-- A sequence of bytes, 0 if the other end has closed the connection, or a negative number, which
-- is an error.
--
-- It waits until something has arrived, and returns that, even if it is a single byte. So go on
-- until you have all that you expect. To wait for a limited time, call [`poll`] before.
--
-- Example:
-- ```
-- socket s = create(AF_INET, SOCK_STREAM, 0)
-- connect(s, "127.0.0.1", 5000)
--
-- sequence all = ""
-- object piece = receive(s)
-- while sequence(piece) do
--     all &= piece
--     piece = receive(s)
-- end while
-- ```
--
-- See Also:
-- [`send`], [`poll`], [`receive_from`]

public function receive(socket sock, atom flags=0, integer most=1023)
	return machine_func(M_SOCK_RECV, { sock, flags, most })
end function

--**
-- Says whether the routines wait for a socket.
--
-- Parameters:
-- - `sock`: the socket
-- - `on`: 1 to wait, as with every new socket, or 0 never to
--
-- Returns:
-- 0, or an error.
--
-- When a socket that never waits has nothing to give, [`receive`] and [`accept`] return
-- [`ERR_WOULDBLOCK`] or [`ERR_AGAIN`] at once. [`poll`] tells when to try again.
--
-- See Also:
-- [`poll`], [`send`]

public function set_blocking(socket sock, integer on)
	return machine_func(M_SOCK_BLOCKING, { sock, on })
end function

--****
-- ### What poll looks for
--
-- Give these to [`poll`], which also returns them.

public constant
	--** There is something to receive or accept, or the other end has closed
	POLL_READ = 1,
	--** The socket takes more to send
	POLL_WRITE = 2,
	--** The connection is over. [`poll`] always tells this.
	POLL_GONE = 4

--**
-- Waits until one of many sockets has something to do.
--
-- Parameters:
-- - `sockets`: a sequence of sockets
-- - `wanted`: a sequence as long, with `POLL_READ`, `POLL_WRITE` or their sum for each socket
-- - `seconds`: how long to wait at most. It can be a fraction. With 0 it only looks.
--
-- Returns:
-- A sequence `{index, found, index, found, ...}`: the index of a socket in `sockets`, and a sum of
-- `POLL_...` values. It is empty if the time was up. An atom is an error.
--
-- Example:
-- ```
-- socket a = create(AF_INET, SOCK_DGRAM, 0), b = create(AF_INET, SOCK_DGRAM, 0)
-- sequence found = poll({a, b}, {POLL_READ, POLL_READ}, 0.5)
-- for i = 1 to length(found) by 2 do
--     printf(1, "socket %d has something\n", found[i])
-- end for
-- ```
--
-- See Also:
-- [`set_blocking`], [`select`]

public function poll(sequence sockets, sequence wanted, atom seconds)
	return machine_func(M_SOCK_POLL, { sockets, wanted, floor(seconds * 1000 + 0.999) })
end function

--**
-- Gives an option of a socket.
--
-- Parameters:
-- - `sock`: the socket
-- - `level`: [`SOL_SOCKET`], or [`IPPROTO_TCP`] for [`TCP_NODELAY`]
-- - `optname`: one of the [options](#options)
--
-- Returns:
-- Its value, or a negative number, which is an error. One that is on can have another value than 1.
--
-- Only options that are a single integer can be used. `SO_LINGER` is not one, nor are
-- `SO_SNDTIMEO` and `SO_RCVTIMEO` on other systems than Windows.
--
-- Example:
-- ```
-- socket s = create(AF_INET, SOCK_STREAM, 0)
-- ? get_option(s, SOL_SOCKET, SO_KEEPALIVE)     -- 0
-- ? set_option(s, SOL_SOCKET, SO_KEEPALIVE, 1)  -- 1
-- ```
--
-- See Also:
-- [`set_option`]

public function get_option(socket sock, integer level, integer optname)
	return machine_func(M_SOCK_GETSOCKOPT, { sock, level, optname })
end function

--**
-- Changes an option of a socket.
--
-- Parameters:
-- - `sock`: the socket
-- - `level`: [`SOL_SOCKET`], or [`IPPROTO_TCP`] for [`TCP_NODELAY`]
-- - `optname`: one of the [options](#options)
-- - `val`: an integer, the new value. 1 turns an option on, and 0 off.
--
-- Returns:
-- The new value, or a negative number, which is an error. So 1 means that the option is on now.
--
-- See Also:
-- [`get_option`]

public function set_option(socket sock, integer level, integer optname, object val)
	return machine_func(M_SOCK_SETSOCKOPT, { sock, level, optname, val })
end function

--**
-- Gives the address and the port that a socket has on this computer.
--
-- Parameters:
-- - `sock`: the socket
--
-- Returns:
-- `{address, port}`, or an atom, which is an error.
--
-- When you [`bind`] a socket to port 0, the system picks a free one. This tells which.
--
-- A socket has no address before [`bind`], [`connect`] or [`send_to`]. Then this is an error on
-- Windows, and `{"0.0.0.0", 0}` elsewhere.
--
-- Example:
-- ```
-- socket server = create(AF_INET, SOCK_STREAM, 0)
-- if bind(server, "127.0.0.1", 0) = OK then
--     sequence here = local_address(server)
--     printf(1, "listening on port %d\n", here[2])
-- end if
-- ```
--
-- See Also:
-- [`bind`]

public function local_address(socket sock)
	return machine_func(M_SOCK_LOCAL_ADDRESS, { sock })
end function

--****
-- ## For clients

--**
-- Connects to a server.
--
-- Parameters:
-- - `sock`: the socket
-- - `address`: the address, which can have a colon and the port at its end
-- - `port`: the port. If it is missing in both places, it is 80.
--
-- Returns:
-- 0, or an error: [`ERR_CONNREFUSED`] if nothing listens at that port, [`ERR_TIMEDOUT`] if nobody
-- answers, or [`ERR_FAULT`] if `address` is not an address. For a name, ask [`host_by_name`].
--
-- On macOS a socket that has failed to connect cannot try again: make a new one.
--
-- Example:
-- ```
-- include std/socket.e
-- include std/net/dns.e
--
-- object found = host_by_name("example.com")
-- if sequence(found) then
--     socket s = create(AF_INET, SOCK_STREAM, 0)
--     if connect(s, found[HOST_IPS][1], 80) = OK then
--         puts(1, "connected\n")
--     end if
-- end if
-- ```
--
-- See Also:
-- [`create`], [`send`], [`receive`]

public function connect(socket sock, sequence address, integer port=-1)
	object sock_data = common:parse_ip_address(address, port)

	return machine_func(M_SOCK_CONNECT, { sock, sock_data[1], sock_data[2] })
end function

--****
-- ## For servers

--**
-- Gives a socket an address and a port on this computer. A server needs that, and so does a
-- program that waits for UDP packets.
--
-- Parameters:
-- - `sock`: the socket
-- - `address`: an address of this computer, which can have a colon and the port at its end
-- - `port`: the port. If it is missing in both places, it is 80. With 0 the system picks a free one.
--
-- Returns:
-- 0, or an error: [`ERR_ADDRINUSE`] if another program has the port, [`ERR_ACCESS`] if you may not
-- use it, or [`ERR_ADDRNOTAVAIL`] if this computer does not have the address.
--
-- - With `"127.0.0.1"`, only programs on this computer can reach the server.
-- - With `"0.0.0.0"`, others can too. The system's firewall may ask first.
--
-- Example:
-- ```
-- socket s = create(AF_INET, SOCK_STREAM, 0)
-- if bind(s, "127.0.0.1", 8080) = ERR_ADDRINUSE then
--     puts(2, "Another program uses port 8080\n")
-- end if
-- ```
--
-- See Also:
-- [`listen`], [`local_address`]

public function bind(socket sock, sequence address, integer port=-1)
	object sock_data = common:parse_ip_address(address, port)

	return machine_func(M_SOCK_BIND, { sock, sock_data[1], sock_data[2] })
end function

--**
-- Lets a server's socket take connections. Call it once, after [`bind`]. It is for TCP only.
--
-- Parameters:
-- - `sock`: the socket
-- - `backlog`: how many clients may wait for [`accept`] before the system turns others away
--
-- Returns:
-- 0, or an error.
--
-- See Also:
-- [`accept`]

public function listen(socket sock, integer backlog)
	return machine_func(M_SOCK_LISTEN, { sock, backlog })
end function

--**
-- Takes the next connection to a server.
--
-- Parameters:
-- - `sock`: the server's socket, after [`listen`]
--
-- Returns:
-- `{socket, address}`: a new socket for this client, and the client's address as a text. An atom is
-- an error.
--
-- It waits until somebody connects. The server's own socket goes on listening. Close the client's
-- socket when you are done with it.
--
-- See Also:
-- [`listen`], [`receive`], [`send`]

public function accept(socket sock)
	return machine_func(M_SOCK_ACCEPT, { sock })
end function

--****
-- ## UDP

--**
-- Sends a packet.
--
-- Parameters:
-- - `sock`: a socket of the type [`SOCK_DGRAM`]
-- - `data`: the bytes, at most 65507, or 9216 on macOS. Keep it below about 1400 if you can: larger packets go
--   in parts, and are lost if one of them is.
-- - `address`: the address to send it to, which can have a colon and the port at its end
-- - `port`: the port
-- - `flags`: a sum of [flags](#flags), most often 0
--
-- Returns:
-- How many bytes were sent, or a negative number, which is an error: [`ERR_MSGSIZE`] if there
-- are too many, or [`ERR_FAULT`] if `address` is not an address.
--
-- That it was sent does not mean that it arrives.
--
-- To send to everyone on the local network, use the address `"255.255.255.255"`. First turn
-- `SO_BROADCAST` on, with [`set_option`].
--
-- Example:
-- ```
-- socket a = create(AF_INET, SOCK_DGRAM, 0), b = create(AF_INET, SOCK_DGRAM, 0)
-- bind(a, "127.0.0.1", 0)
-- sequence here = local_address(a)
-- ? send_to(b, "hello", here[1], here[2])  -- 5
-- sequence packet = receive_from(a)
-- ? packet[3]                              -- "hello"
-- ```
--
-- See Also:
-- [`receive_from`]

public function send_to(socket sock, sequence data, sequence address, integer port=-1,
    	atom flags=0)
	object sock_data = common:parse_ip_address(address, port)

    return machine_func(M_SOCK_SENDTO, { sock, data, flags, sock_data[1], sock_data[2] })
end function

--**
-- Waits for a packet.
--
-- Parameters:
-- - `sock`: a socket of the type [`SOCK_DGRAM`], after [`bind`]
-- - `flags`: a sum of [flags](#flags), most often 0
--
-- Returns:
-- `{address, port, data}`: who sent it, and the bytes, which can be none. An atom is an error.
--
-- To answer, give the address and the port to [`send_to`]. To wait for a limited time, call
-- [`poll`] before.
--
-- See Also:
-- [`send_to`], [`poll`]

public function receive_from(socket sock, atom flags=0)
    return machine_func(M_SOCK_RECVFROM, { sock, flags })
end function

--****
-- ### Multicast
--
-- A packet sent to the address of a group, from `224.0.0.0` to
-- `239.255.255.255`, arrives at every socket that has joined the group. So
-- programs on a local network can find one another without knowing an address. Use
-- one from `239.0.0.0` up for a program of your own.
--
-- ```
-- -- hear what is sent to the group
-- socket s = create(AF_INET, SOCK_DGRAM, 0)
-- set_option(s, SOL_SOCKET, SO_REUSEADDR, 1) -- others here may listen too
-- bind(s, "0.0.0.0", 45454)
-- join_multicast(s, "239.10.20.30")
-- object packet = receive_from(s)
--
-- -- in another program, on this computer or another
-- socket t = create(AF_INET, SOCK_DGRAM, 0)
-- send_to(t, "is anyone there?", "239.10.20.30", 45454)
-- ```
--
-- On macOS and the BSDs, several programs that listen on one port need
-- [`SO_REUSEPORT`] instead of `SO_REUSEADDR`.

enum
	MULTICAST_JOIN,
	MULTICAST_LEAVE,
	MULTICAST_TTL,
	MULTICAST_LOOP,
	MULTICAST_INTERFACE

--**
-- Joins a multicast group: the socket receives what is sent to the group.
--
-- Parameters:
-- - `sock`: the socket, of type [`SOCK_DGRAM`]
-- - `group`: the address of the group
-- - `interface`: the address that this computer has on the network to listen
--   to. By default the system chooses.
--
-- Returns:
-- An integer, 0 on success and an error code if not.
--
-- See Also:
-- [`leave_multicast`], [`receive_from`]

public function join_multicast(socket sock, sequence group, sequence interface = "0.0.0.0")
	return machine_func(M_SOCK_MULTICAST, { sock, MULTICAST_JOIN, group, interface })
end function

--**
-- Leaves a multicast group. A socket that is closed leaves its groups by itself.
--
-- Parameters:
-- - `sock`: the socket
-- - `group`: the address of the group
-- - `interface`: as it was given to [`join_multicast`]
--
-- Returns:
-- An integer, 0 on success and an error code if not.

public function leave_multicast(socket sock, sequence group, sequence interface = "0.0.0.0")
	return machine_func(M_SOCK_MULTICAST, { sock, MULTICAST_LEAVE, group, interface })
end function

--**
-- Sets how far the packets go that a socket sends to a group.
--
-- Parameters:
-- - `sock`: the socket
-- - `ttl`: an integer from 0 to 255: how many networks they may pass. With 1,
--   as every new socket has, they stay on the local network.
--
-- Returns:
-- An integer, 0 on success and an error code if not.

public function set_multicast_ttl(socket sock, integer ttl)
	return machine_func(M_SOCK_MULTICAST, { sock, MULTICAST_TTL, ttl, 0 })
end function

--**
-- Sets if programs on this computer get what is sent to a group from here too.
--
-- Parameters:
-- - `sock`: the socket. It is the one that sends on Unix, and the one that
--   receives on Windows.
-- - `on`: an integer, 1 if they do, as with every new socket, or 0
--
-- Returns:
-- An integer, 0 on success and an error code if not.

public function set_multicast_loop(socket sock, integer on)
	return machine_func(M_SOCK_MULTICAST, { sock, MULTICAST_LOOP, on, 0 })
end function

--**
-- Sets the network to which a socket sends its packets for a group.
--
-- Parameters:
-- - `sock`: the socket
-- - `interface`: the address that this computer has on that network
--
-- Returns:
-- An integer, 0 on success and an error code if not.

public function set_multicast_interface(socket sock, sequence interface)
	return machine_func(M_SOCK_MULTICAST, { sock, MULTICAST_INTERFACE, 0, interface })
end function

--****
-- ## Services and numbers

--**
-- Gives the port that a service most often has.
--
-- Parameters:
-- - `name`: the name of the service, such as `"http"`
-- - `protocol`: `"tcp"` or `"udp"`, or 0 for either
--
-- Returns:
-- `{name, protocol, port}`, or an atom if the system does not know it. Look with `sequence(...)`,
-- because the atom can be any number. A small Linux system may have no list of services at all.
--
-- Example:
-- ```
-- ? service_by_name("http", "tcp")  -- such as {"http", "tcp", 80}
-- ```
--
-- See Also:
-- [`service_by_port`]

public function service_by_name(sequence name, object protocol=0)
	return machine_func(M_SOCK_GETSERVBYNAME, { name, protocol })
end function

--**
-- Gives the service that most often has a port.
--
-- Parameters:
-- - `port`: the number of the port
-- - `protocol`: `"tcp"` or `"udp"`, or 0 for either
--
-- Returns:
-- The same as [`service_by_name`].
--
-- Example:
-- ```
-- ? service_by_port(80, "tcp")  -- such as {"http", "tcp", 80}
-- ```
--
-- See Also:
-- [`service_by_name`]

public function service_by_port(integer port, object protocol=0)
	return machine_func(M_SOCK_GETSERVBYPORT, { port, protocol })
end function

--**
-- Gives the numbers that this system has for kinds of sockets and for options. The constants of this
-- file have them already.
--
-- Parameters:
-- - `Type`: [`ESOCK_TYPE_AF`], [`ESOCK_TYPE_TYPE`] or [`ESOCK_TYPE_OPTION`]
--
-- Returns:
-- A sequence of numbers, with -9999 for what the system does not have, or -1 for another `Type`.
--
-- Example:
-- ```
-- ? info(ESOCK_TYPE_AF)[EAF_INET] = AF_INET  -- 1
-- ```

public function info(integer Type)
	return machine_func(M_SOCK_INFO, Type)
end function

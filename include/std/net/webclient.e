--****
-- == Web Client: HTTPS and WebSockets
--
-- <<LEVELTOC level=2 depth=4>>
--
-- HTTP, HTTPS and WebSocket (##ws:~//## and ##wss:~//##) clients, made with
-- [[https://curl.se/libcurl/|libcurl]].
--
-- libcurl is not part of Euphoria: this file uses the system's.
-- * //Linux// has it in nearly every installation (##libcurl.so.4##; the
--   package is called ##libcurl4##, ##libcurl4t64## or ##libcurl##).
-- * //macOS// has it. Homebrew's (##brew install curl##) is used first, if
--   there is one, because it is newer.
-- * //Windows// does not have it. Download curl for Windows from
--   [[https://curl.se/windows/]] and put ##libcurl-x64.dll## next to your
--   program, or in a folder on ##PATH##.
--
-- Without libcurl a program that includes this file still starts:
-- [[:web_available]] returns 0, and every request returns an error value.
--
-- WebSockets need a libcurl that was built with them. That is usual from
-- version 8.11 on; before that they were an experiment that most builds left
-- out. [[:ws_available]] tells.
--
-- === Coming from Euphoria 4
--
-- This file takes the place of Euphoria 4's ##std/net/http.e##, which had no
-- HTTPS. To move a program to it, mind these differences:
-- * An answer is ##{status, headers, body}##, not ##{headers, body}##. The
--   status line is no longer the first of the headers.
-- * A failure is ##{code, message}##, not a negative integer. Test for it with
--   [[:is_error]].
-- * The arguments of ##http_get## and ##http_post## after the headers are not
--   the most redirects to follow and the timeout, but the timeout only.
-- * To send no headers, leave them out or give ##{}##, not 0.
-- * ##http_post## sends a form of ##{name, value}## pairs or bytes. It does not
--   make ##multipart/form-data##.
-- * There is no ##set_proxy_server##: libcurl reads the environment variables
--   ##http_proxy## and ##https_proxy##.
--
-- === Text
--
-- Text is characters of any language on the side of the program, and UTF-8 on the
-- network. The ##Content-Type## decides which data is text: ##text/~*##, JSON, XML,
-- JavaScript and the fields of a form. Such an answer comes as characters, and such
-- data is encoded when it is sent, also when no ##Content-Type## is given. Any other
-- data, such as a picture, is a sequence of bytes both ways. An answer in another
-- character set than UTF-8, which is rare, stays bytes too.
--
-- To get the bytes of an answer whatever its type is, use [[:http_download]].
--
-- === Waiting
--
-- A request waits for its answer, but only the task that made it does: the
-- others go on meanwhile. In a program without tasks nothing is different.
--
-- To make several requests at once, or one that does not hold up a program's
-- window, start them as jobs with [[:async]] of ##std/async.e##. When such a
-- job is cancelled, its request stops and returns ##CANCELLED##, which is an
-- error value like the others here.
--
-- <eucode>
-- atom a = async(routine_id("http_get"), {url_a, {}, 30})
-- atom b = async(routine_id("http_get"), {url_b, {}, 30})
-- sequence answers = wait_all({a, b})
-- </eucode>
--
-- The same goes for WebSockets: [[:ws_connect]], [[:ws_send]] and
-- [[:ws_close]] let the other tasks go on while they wait, and [[:ws_recv]]
-- never waits. Several tasks can use one WebSocket: a message is sent whole
-- before the next one starts.
--
-- === Errors
--
-- Any function here that can fail returns an **error value** when it does:
-- ##{code, message}##, where ##code## is negative and ##message## says in
-- English what went wrong. [[:is_error]] tells an error value from a result.
-- A code from -1 down to -999 is a libcurl error code with its sign changed
-- (-28: timed out; see ##CURLE_~## in ##std/net/curl.e##). The others are
-- ##WEB_ERR_~##.
--
-- An answer with a status such as 404 is not an error here: the server was
-- reached, and it answered.
--
-- === Security
--
-- The server's certificate and host name are checked for ##https:~//## and
-- ##wss:~//##. Leave it so: see [[:set_verify_certificates]]. Redirects are
-- followed only to ##http:~//## and ##https:~//## addresses, never to
-- ##file:~//## or anything else libcurl can open.
--

-- std/net/curl.e is the binding, which bin/neubind.neu made from the headers of
-- curl 8.19.0. To make it again, for a new curl, run this from the
-- repository's root. The target is Windows on purpose: there curl_off_t is a
-- long long, C_LONGLONG, which is right everywhere; on Linux it is a long,
-- which is not right on Windows. (In Git Bash set MSYS_NO_PATHCONV=1 first.)
--
--   neu bin/neubind.neu -ns curl -optional
--     -winlib libcurl-x64.dll -winlib libcurl.dll -winlib libcurl-4.dll
--     -maclib /opt/homebrew/opt/curl/lib/libcurl.4.dylib
--     -maclib /usr/local/opt/curl/lib/libcurl.4.dylib
--     -maclib libcurl.4.dylib
--     -unixlib libcurl.so.4 -unixlib libcurl-gnutls.so.4
--     -prefix curl -prefix CURL -prefix LIBCURL
--     -skip CURL_FORMAT_CURL_OFF_T -skip CURL_FORMAT_CURL_OFF_TU
--     -skip curl_sockaddr -skip CURL_PULL_SYS_TYPES_H
--     -type curl_socket_t=C_UINTPTR,C_INT -D CURL_DISABLE_TYPECHECK
--     -target x86_64-windows-gnu -I path/to/include
--     -o include/std/net/curl.e path/to/include/curl/curl.h

namespace web

include std/async.e
include std/error.e
include std/filesys.e
include std/machine.e
include std/os.e
include std/seqops.e
include std/search.e
include std/sequence.e
include std/text.e
include std/types.e
include std/net/curl.e
include euphoria/info.e

--****
-- === Constants

public constant
	--** libcurl was not found, or could not be started
	WEB_ERR_NO_LIBRARY = -1000,
	--** this libcurl was built without WebSockets
	WEB_ERR_NO_WEBSOCKETS = -1001,
	--** an argument cannot be sent: a URL or header with a line break, say
	WEB_ERR_BAD_ARGUMENT = -1002,
	--** the WebSocket is closed, or was never open
	WEB_ERR_CLOSED = -1003,
	--** the file of [[:http_download]] cannot be written
	WEB_ERR_FILE = -1004

public enum
	--** the index of the status, such as 200, in an answer
	HTTP_STATUS,
	--** the index of the headers in an answer
	HTTP_HEADERS,
	--** the index of the body in an answer; for [[:http_download]], of its
	-- size
	HTTP_BODY

public enum
	--** a WebSocket text message
	WS_TEXT,
	--** a WebSocket binary message
	WS_BINARY,
	--** the WebSocket was closed
	WS_CLOSE

constant USER_AGENT = sprintf("Neuphoria/%d.%d", {version_major(), version_minor()})

constant BUFFER_SIZE = 65536

-- the biggest C long that every platform has
constant LONG_MAX = #7FFFFFFF

integer started = 0      -- 0: not tried, 1: libcurl is ready, -1: it failed
sequence ca_file = ""
integer verify = 1

--****
-- === What libcurl can do

function start()
	if started = 0 then
		started = -1
		if curl_has() then
			if curl_global_init(CURL_GLOBAL_DEFAULT) = CURLE_OK then
				started = 1
			end if
		end if
	end if
	return started = 1
end function

function no_library()
	return {WEB_ERR_NO_LIBRARY, "libcurl was not found, or could not be started"}
end function

--**
-- tells whether libcurl was found, so that requests can work.
--
-- Returns:
--   An **integer**, 1 if it was and 0 if not.
--
-- See Also:
--   [[:ws_available]], [[:web_info]]

public function web_available()
	return start()
end function

--**
-- describes the libcurl that was found.
--
-- Returns:
--   A **sequence**, ##{version, tls, protocols}##, or an error value.
--   ##version## is text such as ##"8.19.0"##, ##tls## the name of the library
--   that does its encryption (##""## if it has none), and ##protocols## a list
--   of the protocols it was built with, such as ##"https"## and ##"wss"##.
--
-- Example 1:
-- <eucode>
-- sequence info = web_info()
-- if not is_error(info) then
--     printf(1, "libcurl %s with %s\n", {info[1], info[2]})
-- end if
-- </eucode>

public function web_info()
	if not start() then
		return no_library()
	end if
	atom data = curl_version_info(CURLVERSION_FIRST)
	-- An older libcurl's struct is shorter than the one in curl.e, so read
	-- single members: these have been there since the first version.
	atom p = c_struct_get(data, curl_version_info_data, "ssl_version")
	sequence tls = ""
	if p then
		tls = peek_string(p)
	end if
	sequence protocols = {}
	p = c_struct_get(data, curl_version_info_data, "protocols")
	if p then
		atom name = peek_pointer(p)
		while name do
			protocols = append(protocols, peek_string(name))
			p += sizeof(C_POINTER)
			name = peek_pointer(p)
		end while
	end if
	return {peek_string(c_struct_get(data, curl_version_info_data, "version")), tls, protocols}
end function

--**
-- tells whether libcurl was found and has WebSockets.
--
-- Parameters:
--   # ##secure## : an integer. 1 (the default) asks about ##wss:~//##, 0
--     about ##ws:~//##.
--
-- Returns:
--   An **integer**, 1 if it has them and 0 if not.
--
-- See Also:
--   [[:ws_connect]]

public function ws_available(integer secure = 1)
	sequence info = web_info()
	if is_error(info) then
		return 0
	end if
	if not curl_has("curl_ws_recv") or not curl_has("curl_ws_send") then
		return 0
	end if
	if secure then
		return find("wss", info[3]) != 0
	end if
	return find("ws", info[3]) != 0
end function

--**
-- tells an error value from a result.
--
-- Parameters:
--   # ##x## : an object that a function of this file returned
--
-- Returns:
--   An **integer**, 1 if ##x## is an error value, ##{code, message}##, and
--   0 if it is not.
--
-- Example 1:
-- <eucode>
-- sequence r = http_get("https://example.com/")
-- if is_error(r) then
--     puts(2, r[2] & "\n")
-- end if
-- </eucode>

public function is_error(object x)
	if atom(x) then
		return 0
	end if
	if length(x) != 2 or sequence(x[1]) then
		return 0
	end if
	return x[1] < 0
end function

--****
-- === libcurl's options
--
-- ##curl_easy_setopt## and ##curl_easy_getinfo## take a C argument whose type
-- depends on the option. These two functions work it out. They are for
-- programs that use ##std/net/curl.e## themselves; the functions further down
-- need no options.

--**
-- sets an option of a libcurl handle, with the C type that the option takes.
--
-- Parameters:
--   # ##h## : an atom, a handle from ##curl_easy_init##
--   # ##option## : an integer, one of the ##CURLOPT_~## constants of
--     ##std/net/curl.e##
--   # ##value## : an object: a number, an address, or, for an option that
--     takes a string or a blob, a sequence of bytes
--
-- Returns:
--   An **integer**, ##CURLE_OK## (0) or a libcurl error code.
--
-- Comments:
--   libcurl copies a string, except that of ##CURLOPT_POSTFIELDS##. It would
--   keep the address of a string that is gone when this function returns, so
--   give that option the address of memory you allocated, or use
--   ##CURLOPT_COPYPOSTFIELDS##.
--
-- Example 1:
-- <eucode>
-- if curl_setopt(h, CURLOPT_URL, "https://example.com/") != CURLE_OK then
--     puts(2, "cannot set the URL\n")
-- end if
-- </eucode>

public function curl_setopt(atom h, integer option, object value)
	atom ctype
	if option < CURLOPTTYPE_OBJECTPOINT then
		ctype = C_LONG
	elsif option < CURLOPTTYPE_FUNCTIONPOINT then
		ctype = C_POINTER
		if sequence(value) then
			if option = CURLOPT_POSTFIELDS then
				error:crash("curl_setopt: libcurl does not copy the string of " &
					"CURLOPT_POSTFIELDS; use CURLOPT_COPYPOSTFIELDS")
			end if
			ctype = C_STRING
		end if
	elsif option < CURLOPTTYPE_OFF_T then
		ctype = C_POINTER
	elsif option < CURLOPTTYPE_BLOB then
		ctype = C_LONGLONG
	else
		ctype = C_POINTER
		if sequence(value) then
			atom data = machine:allocate(length(value) + 1)
			poke(data, value)
			atom blob = machine:allocate(sizeof(curl_blob))
			poke_c(blob, curl_blob, {data, length(value), CURL_BLOB_COPY})
			integer rc = curl_easy_setopt(h, option, {blob}, {C_POINTER})
			machine:free(blob)
			machine:free(data)
			return rc
		end if
	end if
	return curl_easy_setopt(h, option, {value}, {ctype})
end function

--**
-- gets information about a libcurl handle's last transfer.
--
-- Parameters:
--   # ##h## : an atom, a handle from ##curl_easy_init##
--   # ##info## : an integer, one of the ##CURLINFO_~## constants of
--     ##std/net/curl.e##
--
-- Returns:
--   An **object**: a number, a string for those that are one (0 when there
--   is none), or an address. If libcurl does not know ##info##, an error value.
--
-- Example 1:
-- <eucode>
-- object status = curl_getinfo(h, CURLINFO_RESPONSE_CODE)
-- </eucode>

public function curl_getinfo(atom h, integer info)
	atom ctype
	integer kind = and_bits(info, CURLINFO_TYPEMASK)
	if kind = CURLINFO_LONG then
		ctype = C_LONG
	elsif kind = CURLINFO_DOUBLE then
		ctype = C_DOUBLE
	elsif kind = CURLINFO_OFF_T then
		ctype = C_LONGLONG
	elsif kind = CURLINFO_SOCKET then
		ctype = curl_socket_t
	else
		ctype = C_POINTER
	end if
	atom result = machine:allocate(8)
	poke(result, repeat(0, 8))
	integer rc = curl_easy_getinfo(h, info, {result}, {C_POINTER})
	object value = peek_c(result, ctype)
	machine:free(result)
	if rc != CURLE_OK then
		return {-rc, curl_easy_strerror(rc)}
	end if
	if kind = CURLINFO_STRING then
		if value != 0 then
			return peek_string(value)
		end if
	end if
	return value
end function

--****
-- === Settings

--**
-- sets a file of certificate authorities to trust.
--
-- Parameters:
--   # ##path## : a sequence, the name of a file of certificates in PEM form,
--     or ##""## for what libcurl trusts by itself, which is the default
--
-- Comments:
--   Use this for a server whose certificate your own authority signed, rather
--   than turning the checks off.
--
-- See Also:
--   [[:set_verify_certificates]]

public procedure set_ca_file(sequence path)
	ca_file = path
end procedure

--**
-- turns the check of the server's certificate off or on.
--
-- Parameters:
--   # ##on## : an integer, 1 to check it, which is the default, or 0 not to
--
-- Comments:
--   Without this check, anyone between you and the server can read and change
--   all that is sent, passwords included. Turn it off only to experiment with
--   a server of your own; [[:set_ca_file]] is the better way for that too.

public procedure set_verify_certificates(integer on)
	verify = on != 0
end procedure

-- Shared parts -------------------------------------------------------------

function is_bytes(object s)
	if atom(s) then
		return 0
	end if
	for i = 1 to length(s) do
		if not integer(s[i]) then
			return 0
		end if
		if s[i] < 0 or s[i] > 255 then
			return 0
		end if
	end for
	return 1
end function

-- whether a Content-Type is that of text in UTF-8
function is_text_type(object kind)
	if atom(kind) then
		return 0
	end if
	kind = lower(kind)
	integer k = match("charset=", kind)
	if k then
		sequence set = trim(kind[k + 8 .. $], " \t\"'")
		if not begins("utf-8", set) and not begins("utf8", set) and not begins("us-ascii", set) then
			return 0
		end if
	end if
	k = find(';', kind)
	if k then
		kind = trim(kind[1 .. k - 1])
	end if
	return begins("text/", kind) or ends("+json", kind) or ends("+xml", kind) or
		find(kind, {"application/json", "application/xml", "application/javascript",
			"application/x-javascript", "application/x-www-form-urlencoded",
			"application/graphql", "application/yaml", "application/x-ndjson"})
end function

-- the value of a header in {{name, value}, ...}, or 0
function find_header(sequence headers, sequence name)
	for i = 1 to length(headers) do
		if equal(lower(headers[i][1]), name) then
			return headers[i][2]
		end if
	end for
	return 0
end function

-- A URL with the characters after its host that are not ASCII as "%C3%A9"
function ascii_url(sequence url)
	integer k = match("://", url)
	if k then
		k = find('/', url, k + 3)
	end if
	if k = 0 then
		return url
	end if
	sequence rest = seqops:text_to_bytes(url[k .. $]), encoded = url[1 .. k - 1]
	for i = 1 to length(rest) do
		if rest[i] < 128 then
			encoded &= rest[i]
		else
			encoded &= upper(sprintf("%%%02x", rest[i]))
		end if
	end for
	return encoded
end function

-- text for a URL or a header: a line break in it would start a header of its
-- own, and a zero byte would end the C string
function is_line(object s)
	if not types:all_characters(s) then
		return 0
	end if
	for i = 1 to length(s) do
		if s[i] < 32 and s[i] != '\t' then
			return 0
		end if
	end for
	return 1
end function

-- {{name, value}, ...} as a curl_slist, or an error value
function header_list(sequence headers)
	atom list = 0
	for i = 1 to length(headers) do
		object h = headers[i]
		integer ok = 0
		if sequence(h) and length(h) = 2 then
			if is_line(h[1]) and is_line(h[2]) then
				if length(h[1]) and not find(':', h[1]) and not find(';', h[1])
						and not find(' ', h[1]) then
					ok = 1
				end if
			end if
		end if
		if not ok then
			curl_slist_free_all(list)
			return {WEB_ERR_BAD_ARGUMENT,
				sprintf("header %d is not {name, value}, each a line of text", i)}
		end if
		sequence line = h[1] & ": " & h[2]
		if length(trim(h[2])) = 0 then
			-- to curl "Name:" means not to send its own header of that
			-- name, and "Name;" to send one that is empty
			line = h[1] & ";"
		end if
		list = curl_slist_append(list, line)
	end for
	return list
end function

function failure(integer rc, atom buffer)
	sequence message = peek_string(buffer)
	if length(message) = 0 then
		message = curl_easy_strerror(rc)
	end if
	return {-rc, message}
end function

-- let the handle use these protocols only, for its URL and its redirects
function allow_protocols(atom h, sequence names, atom bits)
	integer rc = curl_setopt(h, CURLOPT_PROTOCOLS_STR, names)
	if rc = CURLE_OK then
		return curl_setopt(h, CURLOPT_REDIR_PROTOCOLS_STR, names)
	end if
	-- before curl 7.85 there were only these
	rc = curl_setopt(h, CURLOPT_PROTOCOLS, bits)
	if rc = CURLE_OK then
		rc = curl_setopt(h, CURLOPT_REDIR_PROTOCOLS, bits)
	end if
	return rc
end function

-- the options that every handle gets
function set_common(atom h, atom buffer, sequence url, atom headers, atom timeout)
	poke(buffer, 0)
	atom milliseconds = floor(timeout * 1000)
	if milliseconds > LONG_MAX then
		milliseconds = LONG_MAX
	elsif milliseconds = 0 and timeout > 0 then
		milliseconds = 1 -- 0 would be no limit
	end if
	sequence options = {
		{CURLOPT_ERRORBUFFER, buffer},
		{CURLOPT_URL, url},
		{CURLOPT_USERAGENT, USER_AGENT},
		{CURLOPT_HTTPHEADER, headers},
		{CURLOPT_TIMEOUT_MS, milliseconds},
		{CURLOPT_SSL_VERIFYPEER, verify},
		{CURLOPT_SSL_VERIFYHOST, verify * 2}
	}
	if length(ca_file) then
		options = append(options, {CURLOPT_CAINFO, ca_file})
	end if
	for i = 1 to length(options) do
		integer rc = curl_setopt(h, options[i][1], options[i][2])
		if rc != CURLE_OK then
			return rc
		end if
	end for
	ifdef WINDOWS then
		-- A libcurl that uses OpenSSL has no certificates of its own to
		-- trust: let it use those of Windows. One that uses Schannel does
		-- so anyway, and one without TLS refuses the option.
		if length(ca_file) = 0 then
			integer ignored = curl_setopt(h, CURLOPT_SSL_OPTIONS, CURLSSLOPT_NATIVE_CA)
		end if
	end ifdef
	return CURLE_OK
end function

--****
-- === HTTP requests

-- One libcurl multi handle does all requests, so several can go on at once,
-- and they share the connections that it keeps open.
atom multi = 0
atom body_callback = 0, header_callback = 0

-- a request that is going on, or 0 in a place that is free
enum
	T_EASY,
	T_ERROR,      -- the CURLOPT_ERRORBUFFER
	T_HEADERS,
	T_BODY,
	T_FILE,       -- a file for the body, or 0
	T_SIZE,       -- the bytes written to that
	T_RESULT,     -- a CURLE_ code, or -1 before the end
	T_EVENT       -- signalled at the end
sequence transfers = {}

-- easy handles that are free, each {handle, error buffer}
sequence spare = {}

function on_body(atom data, atom size, atom count, atom user)
	sequence bytes = peek({data, size * count})
	if transfers[user][T_FILE] then
		try
			puts(transfers[user][T_FILE], bytes)
		catch e
			return 0 -- libcurl stops, and says that writing failed
		end try
		transfers[user][T_SIZE] += length(bytes)
	else
		-- take the body out while it grows, or each time would copy it all
		sequence body = transfers[user][T_BODY]
		transfers[user][T_BODY] = 0
		body &= bytes
		transfers[user][T_BODY] = body
	end if
	return size * count
end function

function on_header(atom data, atom size, atom count, atom user)
	sequence line = trim(seqops:bytes_to_text(peek({data, size * count})))
	if begins("HTTP/", line) then
		-- another answer: after a redirect, or after "100 Continue"
		transfers[user][T_HEADERS] = {}
	else
		integer k = find(':', line)
		if k then
			transfers[user][T_HEADERS] = append(transfers[user][T_HEADERS],
				{lower(line[1 .. k - 1]), trim(line[k + 1 .. $])})
		end if
	end if
	return size * count
end function

function start_multi()
	if multi = 0 then
		multi = curl_multi_init()
		if multi = 0 then
			return 0
		end if
		body_callback = call_back(routine_id("on_body"),
			{C_POINTER, C_SIZE_T, C_SIZE_T, C_POINTER}, C_SIZE_T)
		header_callback = call_back(routine_id("on_header"),
			{C_POINTER, C_SIZE_T, C_SIZE_T, C_POINTER}, C_SIZE_T)
	end if
	return 1
end function

-- a place for a new request, with a handle that has no options set; 0 if
-- libcurl has no handle
function new_transfer(integer fn)
	sequence h
	if length(spare) then
		h = spare[$]
		spare = spare[1 .. $ - 1]
		curl_easy_reset(h[1])
	else
		h = {curl_easy_init(), 0}
		if h[1] = 0 then
			return 0
		end if
		h[2] = machine:allocate(CURL_ERROR_SIZE)
	end if
	sequence transfer = {h[1], h[2], {}, "", fn, 0, -1, new_event()}
	integer t = find(0, transfers)
	if t then
		transfers[t] = transfer
	else
		transfers = append(transfers, transfer)
		t = length(transfers)
	end if
	return t
end function

procedure free_transfer(integer t)
	spare = append(spare, {transfers[t][T_EASY], transfers[t][T_ERROR]})
	transfers[t] = 0
end procedure

-- Move all requests on, after waiting up to so many seconds for one that can.
-- Returns 1 while there are any.
function move_on(atom seconds)
	atom out = machine:allocate(8)
	integer rc
	if seconds > 0 then
		integer milliseconds = -floor(-seconds * 1000)
		if curl_has("curl_multi_poll") then
			rc = curl_multi_poll(multi, 0, 0, milliseconds, out)
		else
			-- before curl 7.66. It returns at once when there is no
			-- connection yet to wait for.
			rc = curl_multi_wait(multi, 0, 0, milliseconds, out)
			if rc = CURLM_OK and peek4s(out) = 0 then
				os:sleep(0.002)
			end if
		end if
	end if
	rc = curl_multi_perform(multi, out)
	integer running = peek4s(out)
	while 1 do
		atom message = curl_multi_info_read(multi, out)
		if message = 0 then
			exit
		end if
		-- struct CURLMsg {CURLMSG msg; CURL *easy_handle; CURLcode result;}
		atom h = peek_pointer(message + 8)
		integer result = peek4s(message + 16)
		for t = 1 to length(transfers) do
			if sequence(transfers[t]) and transfers[t][T_EASY] = h then
				transfers[t][T_RESULT] = result
				signal(transfers[t][T_EVENT])
			end if
		end for
	end while
	machine:free(out)
	return running > 0
end function
constant MOVE_ON = routine_id("move_on")

-- seconds between two calls of a progress routine
constant PROGRESS_STEP = 0.1

-- Do the request, and return a CURLE_ code or CANCELLED. With keep, a handle
-- that succeeds stays in the multi handle: taking it out would close the
-- connection of a WebSocket. And with stop_at it ends at that time, 0 for
-- none: once connected, libcurl has no time limit for the handshake of a
-- WebSocket.
function perform(integer t, integer progress, integer keep = 0, atom stop_at = 0)
	atom h = transfers[t][T_EASY], event = transfers[t][T_EVENT]
	integer rc = curl_multi_add_handle(multi, h)
	if rc != CURLM_OK then
		return CURLE_FAILED_INIT
	end if
	object result = 0
	atom told = time()
	while transfers[t][T_RESULT] = -1 do
		if stop_at and time() >= stop_at then
			transfers[t][T_RESULT] = CURLE_OPERATION_TIMEDOUT
			exit
		end if
		if is_alone() then
			-- no other task would run, so wait right here
			integer busy = move_on(PROGRESS_STEP)
		else
			atom limit = 0
			if progress != -1 then
				limit = PROGRESS_STEP
			elsif stop_at then
				limit = stop_at - time()
				if limit <= 0 then
					limit = 0.001
				end if
			end if
			add_poller(MOVE_ON)
			result = wait_for(event, limit)
			if was_cancelled(result) then
				exit
			end if
		end if
		if progress != -1 and time() - told >= PROGRESS_STEP then
			told = time()
			call_proc(progress, {transfers[t][T_SIZE],
				curl_getinfo(h, CURLINFO_CONTENT_LENGTH_DOWNLOAD_T)})
		end if
	end while
	if not keep or transfers[t][T_RESULT] != CURLE_OK then
		rc = curl_multi_remove_handle(multi, h)
	end if
	if transfers[t][T_RESULT] = -1 then
		return CANCELLED
	end if
	return transfers[t][T_RESULT]
end function

--**
-- makes an HTTP or HTTPS request.
--
-- Parameters:
--   # ##method## : a sequence, such as ##"GET"## or ##"PUT"##
--   # ##url## : a sequence, the address, with ##http:~//## or ##https:~//##
--   # ##headers## : a sequence, headers to send, each ##{name, value}##
--   # ##body## : a sequence to send: characters if it is text, or else bytes. See
--     //Text// above.
--   # ##timeout## : an atom, the seconds the whole request may take; 0
--     for no limit
--
-- Returns:
--   A **sequence**, ##{status, headers, body}##, or an error value (see
--   [[:is_error]]).
--   * ##status## is the server's answer, such as 200 or 404.
--   * ##headers## is a list of ##{name, value}##, with the names in lower
--     case.
--   * ##body## is a sequence of characters if the answer is text, or else of
--     bytes. See //Text// above.
--
-- Comments:
--   Redirects are followed, up to ten, for GET, HEAD and POST. Another method,
--   and a GET or HEAD with a body, gets the redirect itself (status 301, 302,
--   303, 307 or 308) as its answer.
--
--   A redirect can lead to another host. libcurl does not send the headers
--   ##Authorization## and ##Cookie## there, but it does send any others you
--   gave, such as ##X-Api-Key##.
--
--   Only the current task waits for the answer. A program with a window must
--   not call this from the loop that draws it: see //Waiting// above.
--
--   Connections are kept open for the next request to the same server.
--
--   Compression of the body is undone.
--
-- Example 1:
-- <eucode>
-- sequence r = http_request("DELETE", "https://example.com/notes/7",
--     {{"Authorization", "Bearer " & token}})
-- if is_error(r) then
--     puts(2, r[2] & "\n")
-- elsif r[HTTP_STATUS] = 204 then
--     puts(1, "deleted\n")
-- end if
-- </eucode>
--
-- See Also:
--   [[:http_get]], [[:http_post]], [[:http_header]]

public function http_request(sequence method, sequence url, sequence headers = {},
		sequence body = "", atom timeout = 30)
	return request(method, url, headers, body, timeout, 0, -1)
end function

-- fn: a file for the body, or 0 to return it
function request(sequence method, sequence url, sequence headers, sequence body,
		atom timeout, integer fn, integer progress)
	integer rc
	if not start() then
		return no_library()
	end if
	if not is_line(url) then
		return {WEB_ERR_BAD_ARGUMENT, "the URL is not a line of text"}
	end if
	if length(method) = 0 or not t_alpha(method) or not t_ascii(method) then
		return {WEB_ERR_BAD_ARGUMENT, "the method is not a word such as GET"}
	end if
	if timeout < 0 then
		return {WEB_ERR_BAD_ARGUMENT, "the timeout is negative"}
	end if
	object list = header_list(headers)
	if sequence(list) then
		return list
	end if
	object kind = find_header(headers, "content-type")
	if atom(kind) or is_text_type(kind) then
		if not types:all_characters(body) then
			curl_slist_free_all(list)
			return {WEB_ERR_BAD_ARGUMENT, "the body is not a sequence of characters"}
		end if
		body = seqops:text_to_bytes(body)
	elsif not is_bytes(body) then
		curl_slist_free_all(list)
		return {WEB_ERR_BAD_ARGUMENT, "the body is not a sequence of bytes, 0 to 255"}
	end if

	integer t = 0
	if start_multi() then
		t = new_transfer(fn)
	end if
	if t = 0 then
		curl_slist_free_all(list)
		return {WEB_ERR_NO_LIBRARY, "curl_easy_init failed"}
	end if
	atom easy = transfers[t][T_EASY]

	rc = set_common(easy, transfers[t][T_ERROR], ascii_url(url), list, timeout)
	if rc = CURLE_OK then
		rc = allow_protocols(easy, "http,https", CURLPROTO_HTTP + CURLPROTO_HTTPS)
	end if
	integer has_body = length(body) > 0 or equal(method, "POST")
	integer follow = 1
	sequence options = {
		{CURLOPT_WRITEFUNCTION, body_callback},
		{CURLOPT_WRITEDATA, t},
		{CURLOPT_HEADERFUNCTION, header_callback},
		{CURLOPT_HEADERDATA, t}
	}
	if has_body then
		-- the size first: COPYPOSTFIELDS copies that many bytes
		options = append(options, {CURLOPT_POSTFIELDSIZE_LARGE, length(body)})
	end if
	if equal(method, "HEAD") and not has_body then
		options = append(options, {CURLOPT_NOBODY, 1})
	elsif not equal(method, "POST") and (has_body or not equal(method, "GET")) then
		-- curl would use this method after a redirect too, even where the
		-- redirect says GET, so leave redirects to the caller
		options = append(options, {CURLOPT_CUSTOMREQUEST, method})
		follow = 0
	end if
	options &= {{CURLOPT_FOLLOWLOCATION, follow}, {CURLOPT_MAXREDIRS, 10}}
	for i = 1 to length(options) do
		if rc = CURLE_OK then
			rc = curl_setopt(easy, options[i][1], options[i][2])
		end if
	end for
	if rc = CURLE_OK and has_body then
		atom data = machine:allocate(length(body) + 1)
		poke(data, body)
		rc = curl_setopt(easy, CURLOPT_COPYPOSTFIELDS, data)
		machine:free(data)
	end if
	object outcome = rc
	if rc = CURLE_OK then
		-- "": every compression this libcurl knows; it may know none
		integer ignored = curl_setopt(easy, CURLOPT_ACCEPT_ENCODING, "")
		outcome = perform(t, progress)
	end if

	sequence result
	if sequence(outcome) then
		result = outcome -- cancelled
	elsif outcome = CURLE_OK then
		result = {curl_getinfo(easy, CURLINFO_RESPONSE_CODE), transfers[t][T_HEADERS],
			transfers[t][T_BODY]}
		if fn then
			result[HTTP_BODY] = transfers[t][T_SIZE]
		elsif is_text_type(find_header(result[HTTP_HEADERS], "content-type")) then
			result[HTTP_BODY] = seqops:bytes_to_text(result[HTTP_BODY])
		end if
	else
		result = failure(outcome, transfers[t][T_ERROR])
	end if
	free_transfer(t)
	curl_slist_free_all(list)
	return result
end function

--**
-- gets the resource at an address.
--
-- Parameters:
--   # ##url## : a sequence, the address, with ##http:~//## or ##https:~//##
--   # ##headers## : a sequence, headers to send, each ##{name, value}##
--   # ##timeout## : an atom, the seconds the whole request may take
--
-- Returns:
--   A **sequence**, ##{status, headers, body}##, or an error value. See
--   [[:http_request]].
--
-- Example 1:
-- <eucode>
-- include std/net/webclient.e
--
-- sequence r = http_get("https://example.com/")
-- if is_error(r) then
--     puts(2, "failed: " & r[2] & "\n")
-- else
--     printf(1, "status %d, %d bytes\n", {r[HTTP_STATUS], length(r[HTTP_BODY])})
-- end if
-- </eucode>
--
-- See Also:
--   [[:http_post]], [[:http_request]]

public function http_get(sequence url, sequence headers = {}, atom timeout = 30)
	return http_request("GET", url, headers, "", timeout)
end function

function form_encode(sequence s)
	sequence r = ""
	s = seqops:text_to_bytes(s)
	for i = 1 to length(s) do
		integer c = s[i]
		if (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or (c >= '0' and c <= '9')
				or find(c, "-._~") then
			r &= c
		else
			r &= "%" & upper(sprintf("%02x", c))
		end if
	end for
	return r
end function

--**
-- sends data to an address.
--
-- Parameters:
--   # ##url## : a sequence, the address, with ##http:~//## or ##https:~//##
--   # ##data## : a sequence, either text or bytes to send, or the fields
--     of a form, each ##{name, value}##, which are encoded
--   # ##headers## : a sequence, headers to send, each ##{name, value}##
--   # ##timeout## : an atom, the seconds the whole request may take
--
-- Returns:
--   A **sequence**, ##{status, headers, body}##, or an error value. See
--   [[:http_request]].
--
-- Comments:
--   The data is sent as ##application/x-www-form-urlencoded##, unless
--   ##headers## has a ##Content-Type##.
--
-- Example 1:
-- <eucode>
-- sequence r = http_post("https://example.com/login",
--     {{"name", "euphoria"}, {"city", "Small Town"}})
-- </eucode>
--
-- Example 2:
-- <eucode>
-- sequence r = http_post("https://example.com/api", `{"price": 5}`,
--     {{"Content-Type", "application/json"}})
-- </eucode>
--
-- See Also:
--   [[:http_get]], [[:http_request]]

public function http_post(sequence url, sequence data, sequence headers = {}, atom timeout = 30)
	integer fields = 0
	if length(data) then
		fields = sequence(data[1])
	end if
	if fields then
		sequence form = ""
		for i = 1 to length(data) do
			integer ok = 0
			if sequence(data[i]) and length(data[i]) = 2 then
				if types:all_characters(data[i][1]) and types:all_characters(data[i][2]) then
					ok = 1
				end if
			end if
			if not ok then
				return {WEB_ERR_BAD_ARGUMENT, sprintf("form field %d is not {name, value}", i)}
			end if
			if i > 1 then
				form &= '&'
			end if
			form &= form_encode(data[i][1]) & "=" & form_encode(data[i][2])
		end for
		data = form
	end if
	return http_request("POST", url, headers, data, timeout)
end function

--**
-- gets the resource at an address and writes it to a file.
--
-- Parameters:
--   # ##url## : a sequence, the address, with ##http:~//## or ##https:~//##
--   # ##filename## : a sequence, the file. One that is there is replaced.
--   # ##progress## : an integer, the routine id of a procedure to call about
--     ten times a second, or -1, the default, for none. It gets the number of
--     bytes that have arrived, and the number there will be, or -1 if the
--     server did not tell.
--   # ##headers## : a sequence, headers to send, each ##{name, value}##
--   # ##timeout## : an atom, the seconds the whole download may take, or 0,
--     the default, for no limit
--
-- Returns:
--   A **sequence**, ##{status, headers, size}##, where ##size## is the number
--   of bytes written, or an error value. See [[:http_request]].
--
-- Comments:
--   The file is made only by a download that is complete and has a status from
--   200 to 299. Until then the data is in a file of the same name with
--   ##.part## at the end, which is deleted if the download fails or is
--   cancelled.
--
-- Example 1:
-- <eucode>
-- procedure show(atom received, atom total)
--     if total > 0 then
--         percent = floor(100 * received / total)
--     end if
-- end procedure
--
-- atom job = async(routine_id("http_download"),
--     {url, "map.png", routine_id("show"), {}, 0})
-- -- and when the user has had enough:
-- cancel(job)
-- </eucode>
--
-- See Also:
--   [[:http_get]], [[:http_request]]

public function http_download(sequence url, sequence filename, integer progress = -1,
		sequence headers = {}, atom timeout = 0)
	sequence part = filename & ".part"
	integer fn = open(part, "wb")
	if fn = -1 then
		return {WEB_ERR_FILE, "cannot write " & part}
	end if
	sequence result = request("GET", url, headers, "", timeout, fn, progress)
	try
		close(fn)
	catch e
		result = {WEB_ERR_FILE, "cannot write " & part & ": " & e["message"]}
	end try
	integer good = 0
	if not is_error(result) then
		good = result[HTTP_STATUS] >= 200 and result[HTTP_STATUS] < 300
	end if
	if good then
		if filesys:move_file(part, filename, 1) then
			return result
		end if
		result = {WEB_ERR_FILE, "cannot write " & filename}
	elsif not is_error(result) then
		result[HTTP_BODY] = 0
	end if
	integer deleted = filesys:delete_file(part)
	return result
end function

--**
-- finds a header in an answer.
--
-- Parameters:
--   # ##response## : a sequence that [[:http_request]], [[:http_get]] or
--     [[:http_post]] returned
--   # ##name## : a sequence, the header's name, in upper or lower case
--
-- Returns:
--   An **object**, the header's value, or 0 if there is no such header. If
--   it is there more than once, the first.
--
-- Example 1:
-- <eucode>
-- object t = http_header(r, "Content-Type") -- "text/html; charset=UTF-8"
-- </eucode>

public function http_header(sequence response, sequence name)
	if length(response) != 3 then
		return 0
	end if
	name = lower(name)
	for i = 1 to length(response[HTTP_HEADERS]) do
		if equal(response[HTTP_HEADERS][i][1], name) then
			return response[HTTP_HEADERS][i][2]
		end if
	end for
	return 0
end function

--****
-- === WebSockets

-- One element for each open WebSocket. S_KIND and S_DATA are the message that
-- is arriving, S_CONTROL the ping, pong or close frame that is. S_CLOSED is 0,
-- or what ws_recv() returns from now on. S_ANSWER tells whether to answer pings
-- here, and S_PONG is an answer that is still to be sent, or 0. S_BUSY is 1
-- while a task sends, and S_CLOSING once one is in ws_close().
--
-- While a task waits, another may close a WebSocket or open one, so an index
-- in here is good only until the next wait. The id always is.
enum S_ID, S_EASY, S_ERROR, S_KIND, S_DATA, S_CONTROL, S_CLOSED, S_ANSWER, S_PONG,
	S_BUSY, S_CLOSING
sequence sockets = {}
integer next_id = 1
atom receive_buffer = 0, count_out = 0, frame_out = 0

function socket_index(integer ws)
	for i = 1 to length(sockets) do
		if sockets[i][S_ID] = ws then
			return i
		end if
	end for
	return 0
end function

constant IS_CLOSED = {WEB_ERR_CLOSED, "this WebSocket was closed"}

-- Let the other tasks run for a moment. Returns 1 if the job that waits was
-- cancelled.
function pause_for(atom seconds)
	if is_alone() then
		os:sleep(seconds)
		return 0
	end if
	return was_cancelled(wait_for(after(seconds)))
end function

--**
-- opens a WebSocket.
--
-- Parameters:
--   # ##url## : a sequence, the address, with ##ws:~//## or ##wss:~//##
--   # ##headers## : a sequence, headers to send, each ##{name, value}##
--   # ##timeout## : an atom, the seconds that connecting may take
--
-- Returns:
--   An **object**, an integer greater than 0 that stands for the WebSocket,
--   or an error value (see [[:is_error]]). The error is
--   ##WEB_ERR_NO_WEBSOCKETS## when libcurl was built without them.
--
-- Comments:
--   Only the current task waits for the connection. To connect without
--   holding up a window, do it in a job: see //Waiting// above.
--
-- Example 1:
-- <eucode>
-- object ws = ws_connect("wss://example.com/prices")
-- if is_error(ws) then
--     puts(2, ws[2] & "\n")
--     abort(1)
-- end if
-- </eucode>
--
-- See Also:
--   [[:ws_recv]], [[:ws_send]], [[:ws_close]], [[:ws_available]]

public function ws_connect(sequence url, sequence headers = {}, atom timeout = 30)
	if not start() then
		return no_library()
	end if
	if not is_line(url) then
		return {WEB_ERR_BAD_ARGUMENT, "the URL is not a line of text"}
	end if
	integer secure = begins("wss://", lower(url))
	if not secure and not begins("ws://", lower(url)) then
		return {WEB_ERR_BAD_ARGUMENT, "a WebSocket's URL starts with ws:// or wss://"}
	end if
	if timeout < 0 then
		return {WEB_ERR_BAD_ARGUMENT, "the timeout is negative"}
	end if
	if not ws_available(secure) then
		sequence info = web_info()
		return {WEB_ERR_NO_WEBSOCKETS, sprintf("libcurl %s was built without WebSockets; " &
			"version 8.11 or newer usually has them", {info[1]})}
	end if
	object list = header_list(headers)
	if sequence(list) then
		return list
	end if
	integer t = 0
	if start_multi() then
		t = new_transfer(0)
	end if
	if t = 0 then
		curl_slist_free_all(list)
		return {WEB_ERR_NO_LIBRARY, "curl_easy_init failed"}
	end if
	atom h = transfers[t][T_EASY], buffer = transfers[t][T_ERROR]
	integer rc = set_common(h, buffer, ascii_url(url), list, timeout)
	if rc = CURLE_OK then
		rc = curl_setopt(h, CURLOPT_PROTOCOLS_STR, "ws,wss")
	end if
	-- libcurl can answer pings by itself, but some versions keep the answer
	-- until the program sends something, and a server hangs up on a client
	-- that does not answer. Where that can be turned off, from 8.14 on,
	-- ws_recv() answers.
	integer answer = c_struct_get(curl_version_info(CURLVERSION_FIRST),
		curl_version_info_data, "version_num") >= #080E00
	if rc = CURLE_OK and answer then
		rc = curl_setopt(h, CURLOPT_WS_OPTIONS, CURLWS_NOAUTOPONG)
	end if
	if rc = CURLE_OK then
		-- 2: do the WebSocket handshake too, then leave the connection to
		-- curl_ws_send() and curl_ws_recv()
		rc = curl_setopt(h, CURLOPT_CONNECT_ONLY, 2)
	end if
	object outcome = rc
	if rc = CURLE_OK then
		atom stop_at = 0
		if timeout then
			stop_at = time() + timeout
		end if
		outcome = perform(t, -1, 1, stop_at)
	end if
	if not equal(outcome, CURLE_OK) then
		if atom(outcome) then
			outcome = failure(outcome, buffer)
		end if
		free_transfer(t)
		curl_slist_free_all(list)
		return outcome
	end if
	-- the handle is the WebSocket's from now on
	transfers[t] = 0
	-- the time limit was for connecting only, and the list is sent
	rc = curl_setopt(h, CURLOPT_TIMEOUT_MS, 0)
	rc = curl_setopt(h, CURLOPT_HTTPHEADER, 0)
	curl_slist_free_all(list)
	if receive_buffer = 0 then
		receive_buffer = machine:allocate(BUFFER_SIZE)
		count_out = machine:allocate(sizeof(C_SIZE_T))
		frame_out = machine:allocate(sizeof(C_POINTER))
	end if
	integer id = next_id
	next_id += 1
	sockets = append(sockets, {id, h, buffer, 0, "", "", 0, answer, 0, 0, 0})
	return id
end function

-- Have a WebSocket to send with, for this task alone. Returns 0 or an error
-- value. closing is for ws_close(), the only one that may still send then.
function take_turn(integer ws, atom stop_at, integer closing = 0)
	while 1 do
		integer s = socket_index(ws)
		if s = 0 then
			return IS_CLOSED
		end if
		if sequence(sockets[s][S_CLOSED]) or (sockets[s][S_CLOSING] and not closing) then
			return IS_CLOSED
		end if
		if not sockets[s][S_BUSY] then
			sockets[s][S_BUSY] = 1
			return 0
		end if
		if time() >= stop_at then
			return {-CURLE_OPERATION_TIMEDOUT, curl_easy_strerror(CURLE_OPERATION_TIMEDOUT)}
		end if
		if pause_for(0.001) then
			return CANCELLED
		end if
	end while
end function

procedure end_turn(integer ws)
	integer s = socket_index(ws)
	if s then
		sockets[s][S_BUSY] = 0
	end if
end procedure

-- Send a frame. The connection does not block, so libcurl may take only a
-- part of it, or none while the network is busy: try until stop_at, or just
-- once if that is 0. Returns 0 or an error value. It must be this task's turn,
-- unless stop_at is 0 and it is nobody's.
function send_frame(integer ws, sequence data, integer flags, atom stop_at)
	integer n = length(data), at = 0, rc
	atom memory = machine:allocate(n + 1)
	poke(memory, data)
	object result = 0
	while 1 do
		integer s = socket_index(ws)
		if s = 0 or sequence(sockets[s][S_CLOSED]) then
			-- closed during the wait below
			result = IS_CLOSED
			exit
		end if
		poke(sockets[s][S_ERROR], 0)
		poke_c(count_out, C_SIZE_T, 0)
		rc = curl_ws_send(sockets[s][S_EASY], memory + at, n - at, count_out, 0, flags)
		at += peek_c(count_out, C_SIZE_T)
		if rc = CURLE_OK and at >= n then
			exit
		end if
		if rc != CURLE_OK and rc != CURLE_AGAIN then
			result = failure(rc, sockets[s][S_ERROR])
			exit
		end if
		if time() >= stop_at then
			result = failure(CURLE_OPERATION_TIMEDOUT, sockets[s][S_ERROR])
			exit
		end if
		if rc = CURLE_AGAIN then
			if pause_for(0.001) then
				result = CANCELLED
				exit
			end if
		end if
	end while
	machine:free(memory)
	return result
end function

-- Send the answer to a ping, if there is one to send, trying until stop_at.
-- When the network is too busy to take it, it stays for the next time. libcurl
-- may have a part of it by then, so nothing else can be sent before the rest.
-- Returns 0 or an error value: then it was not sent.
function send_pong(integer ws, atom stop_at)
	integer s = socket_index(ws)
	if s = 0 or atom(sockets[s][S_PONG]) then
		return 0
	end if
	object result = send_frame(ws, sockets[s][S_PONG], CURLWS_PONG, stop_at)
	if is_error(result) then
		if result[1] = -CURLE_OPERATION_TIMEDOUT or was_cancelled(result) then
			return result
		end if
		-- ws_recv() will find out what is wrong with the connection
	end if
	s = socket_index(ws)
	if s then
		sockets[s][S_PONG] = 0
	end if
	return 0
end function

--**
-- receives a message from a WebSocket, if one has arrived. It never waits.
--
-- Parameters:
--   # ##ws## : an integer from [[:ws_connect]]
--
-- Returns:
--   An **object**:
--   * 0 if no whole message has arrived yet
--   * ##{WS_TEXT, characters}## or ##{WS_BINARY, bytes}##, a message
--   * ##{WS_CLOSE, {code, reason}}## if the WebSocket was closed; ##code##
--     is 1000 for a normal end, 1005 if the server gave none, and 1006 if
--     the connection just ended
--   * an error value (see [[:is_error]]). The WebSocket is of no more use
--     then.
--
-- Comments:
--   Call it often, such as once for each frame that you draw, and until it
--   returns 0, because several messages may have arrived since the last time.
--
--   A message in several parts is returned as one, when its last part is
--   there. A server's pings are answered while this function runs, which is
--   one more reason to call it often: a server may hang up on a client that
--   does not answer.
--
--   After ##WS_CLOSE## or an error, call [[:ws_close]] to free the WebSocket.
--
-- Example 1:
-- <eucode>
-- object m = ws_recv(ws)
-- while sequence(m) do
--     if is_error(m) or m[1] = WS_CLOSE then
--         connected = 0
--         exit
--     end if
--     show(m[2])
--     m = ws_recv(ws)
-- end while
-- </eucode>
--
-- See Also:
--   [[:ws_connect]], [[:ws_send]]

public function ws_recv(integer ws)
	integer s = socket_index(ws)
	if s = 0 then
		return {WEB_ERR_CLOSED, "this WebSocket is not open"}
	end if
	if sockets[s][S_CLOSING] then
		return IS_CLOSED
	end if
	return receive(ws)
end function

-- ws_recv(), for ws_close() too. No other task runs during this, so the index
-- stays good.
function receive(integer ws)
	integer s = socket_index(ws)
	if sequence(sockets[s][S_CLOSED]) then
		return sockets[s][S_CLOSED]
	end if
	object ignored
	if not sockets[s][S_BUSY] then
		ignored = send_pong(ws, 0)
	end if
	while 1 do
		poke(sockets[s][S_ERROR], 0)
		integer rc = curl_ws_recv(sockets[s][S_EASY], receive_buffer, BUFFER_SIZE,
			count_out, frame_out)
		if rc = CURLE_AGAIN then
			return 0
		elsif rc = CURLE_GOT_NOTHING then
			sockets[s][S_CLOSED] = {WS_CLOSE, {1006, ""}}
			return sockets[s][S_CLOSED]
		elsif rc != CURLE_OK then
			sockets[s][S_CLOSED] = failure(rc, sockets[s][S_ERROR])
			return sockets[s][S_CLOSED]
		end if
		sequence data = peek({receive_buffer, peek_c(count_out, C_SIZE_T)})
		atom frame = peek_pointer(frame_out)
		integer flags = c_struct_get(frame, curl_ws_frame, "flags")
		-- whether this is the last of the frame
		integer whole = c_struct_get(frame, curl_ws_frame, "bytesleft") = 0
		if and_bits(flags, CURLWS_PING + CURLWS_PONG + CURLWS_CLOSE) then
			-- these may come between the parts of a message
			sockets[s][S_CONTROL] &= data
			if whole then
				data = sockets[s][S_CONTROL]
				sockets[s][S_CONTROL] = ""
				if and_bits(flags, CURLWS_CLOSE) then
					sequence reason = {1005, ""}
					if length(data) >= 2 then
						reason = {data[1] * 256 + data[2], seqops:bytes_to_text(data[3 .. $])}
						data = data[1 .. 2]
					end if
					if not sockets[s][S_BUSY] then
						-- the answer to a close frame is one with the
						-- same code; it cannot go into the middle of a
						-- message that another task is sending
						ignored = send_frame(ws, data, CURLWS_CLOSE, 0)
					end if
					sockets[s][S_CLOSED] = {WS_CLOSE, reason}
					return sockets[s][S_CLOSED]
				elsif and_bits(flags, CURLWS_PING) and sockets[s][S_ANSWER] then
					sockets[s][S_PONG] = data
					if not sockets[s][S_BUSY] then
						ignored = send_pong(ws, 0)
					end if
				end if
			end if
		else
			if sockets[s][S_KIND] = 0 then
				if and_bits(flags, CURLWS_BINARY) then
					sockets[s][S_KIND] = WS_BINARY
				else
					sockets[s][S_KIND] = WS_TEXT
				end if
			end if
			sockets[s][S_DATA] &= data
			if whole and not and_bits(flags, CURLWS_CONT) then
				sequence message = {sockets[s][S_KIND], sockets[s][S_DATA]}
				if message[1] = WS_TEXT then
					message[2] = seqops:bytes_to_text(message[2])
				end if
				sockets[s][S_KIND] = 0
				sockets[s][S_DATA] = ""
				return message
			end if
		end if
	end while
end function

--**
-- sends a message through a WebSocket.
--
-- Parameters:
--   # ##ws## : an integer from [[:ws_connect]]
--   # ##data## : a sequence of characters, or of bytes if ##kind## is
--     ##WS_BINARY##
--   # ##kind## : an integer, ##WS_TEXT## (the default) or ##WS_BINARY##
--   # ##timeout## : an atom, the seconds to wait for a network that is too
--     busy to take the message, and for messages that other tasks are sending
--
-- Returns:
--   An **object**, 0 if the message was sent or an error value (see
--   [[:is_error]]). The WebSocket is of no more use after an error from
--   libcurl, since a part of the message may have been sent.
--
-- Comments:
--   Most often the message goes at once. When it cannot, only the current task
--   waits. If that is a job, and it is cancelled while a part of the message
--   may have been sent, the WebSocket is of no more use either.
--
-- Example 1:
-- <eucode>
-- object e = ws_send(ws, `{"subscribe": "BTC-USD"}`)
-- if is_error(e) then
--     puts(2, e[2] & "\n")
-- end if
-- </eucode>
--
-- See Also:
--   [[:ws_connect]], [[:ws_recv]]

public function ws_send(integer ws, sequence data, integer kind = WS_TEXT, atom timeout = 10)
	integer s = socket_index(ws)
	if s = 0 then
		return {WEB_ERR_CLOSED, "this WebSocket is not open"}
	end if
	if sequence(sockets[s][S_CLOSED]) then
		return {WEB_ERR_CLOSED, "this WebSocket was closed"}
	end if
	integer flags
	if kind = WS_TEXT then
		flags = CURLWS_TEXT
		if not types:all_characters(data) then
			return {WEB_ERR_BAD_ARGUMENT, "the message is not a sequence of characters"}
		end if
		data = seqops:text_to_bytes(data)
	elsif kind = WS_BINARY then
		flags = CURLWS_BINARY
		if not is_bytes(data) then
			return {WEB_ERR_BAD_ARGUMENT, "the message is not a sequence of bytes, 0 to 255"}
		end if
	else
		return {WEB_ERR_BAD_ARGUMENT, "the kind of message is not WS_TEXT or WS_BINARY"}
	end if
	atom stop_at = time() + timeout
	object result = take_turn(ws, stop_at)
	if is_error(result) then
		return result -- nothing was sent
	end if
	result = send_pong(ws, stop_at)
	if not is_error(result) then
		result = send_frame(ws, data, flags, stop_at)
	end if
	s = socket_index(ws)
	if s and is_error(result) and atom(sockets[s][S_CLOSED]) then
		if was_cancelled(result) then
			sockets[s][S_CLOSED] = {WEB_ERR_CLOSED, "a message was cancelled half-way"}
		else
			sockets[s][S_CLOSED] = result
		end if
	end if
	end_turn(ws)
	return result
end function

--**
-- closes a WebSocket and frees it.
--
-- Parameters:
--   # ##ws## : an integer from [[:ws_connect]]
--   # ##code## : an integer, the reason as a number: 1000 for a normal end,
--     or 3000 to 4999 for your own
--   # ##reason## : a sequence, the reason as text, at most 123 bytes
--   # ##timeout## : an atom, the seconds to wait for the server's answer.
--     Messages that arrive in that time are lost.
--
-- Comments:
--   Nothing happens if ##ws## was closed with this procedure before.
--
--   Only the current task waits. For the others the WebSocket is closed as
--   soon as this is called. A message that one of them is sending may still be
--   finished within ##timeout##.
--
--   A job that was cancelled does not wait: it hangs up.
--
-- See Also:
--   [[:ws_connect]]

public procedure ws_close(integer ws, integer code = 1000, sequence reason = "",
		atom timeout = 1)
	integer s = socket_index(ws)
	if s = 0 or sockets[s][S_CLOSING] then
		return
	end if
	sockets[s][S_CLOSING] = 1
	atom stop_at = time() + timeout
	-- whole characters, at most 123 bytes
	reason = head(reason, 123)
	while length(seqops:text_to_bytes(reason)) > 123 do
		reason = reason[1 .. $ - 1]
	end while
	object m = take_turn(ws, stop_at, 1)
	if not is_error(m) then
		m = send_pong(ws, stop_at)
		if not is_error(m) then
			m = send_frame(ws, floor(code / 256) & remainder(code, 256) &
				seqops:text_to_bytes(reason), CURLWS_CLOSE, stop_at)
		end if
		-- To hang up with data still unread can lose the frame just sent, so
		-- read until the server's close frame.
		while not is_error(m) and time() < stop_at do
			m = receive(ws)
			if atom(m) then
				if pause_for(0.005) then
					exit
				end if
			elsif m[1] = WS_CLOSE then
				exit
			end if
		end while
	end if
	s = socket_index(ws)
	integer rc = curl_multi_remove_handle(multi, sockets[s][S_EASY])
	curl_easy_cleanup(sockets[s][S_EASY])
	machine:free(sockets[s][S_ERROR])
	sockets = remove(sockets, s)
end procedure

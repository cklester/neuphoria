--****
-- # URLs
--
-- Takes the address of a page apart, and puts text in one. A URL holds only a few signs: others
-- are written as a percent sign and two hexadecimal digits, `%26` for `&`.
--
-- This file has a `decode` and an `encode`, as `std/base64.e` does. Write `url:decode` and
-- `url:encode` if you include both.
namespace url

include std/get.e
include std/map.e
include std/search.e
include std/seqops.e

--****
-- ## Taking a URL apart

constant HEX_DIGITS = "0123456789ABCDEFabcdef"

function hex_value(integer digit)
-- 0 to 15, or -1
	integer value = find(digit, HEX_DIGITS) - 1
	if value > 15 then
		value -= 6
	end if
	return value
end function

--**
-- Makes a map of the part of a URL after the question mark.
--
-- Parameters:
-- - `query_string`: such as `"name=Ann&age=18"`. Pairs can have `&` or `;` between them.
--
-- Returns:
-- A map of [`std/map.e`] from names to values, which are all texts. They are decoded, as [`decode`] does. A name
-- without `=` has the value `""`. If a name is there several times, the last one counts. For an
-- atom the map is empty.
--
-- Example:
-- ```
-- include std/map.e
-- include std/net/url.e
--
-- map:map asked = parse_querystring("name=Ann&city=Small+Town")
-- ? map:get(asked, "name")  -- "Ann"
-- ? map:get(asked, "city")  -- "Small Town"
-- ```
--
-- See Also:
-- [`parse`], [`param`]

public function parse_querystring(object query_string)
	map:map the_map = map:new()

	if atom(query_string) then
		return the_map
	end if

	integer from = 1
	for i = 1 to length(query_string) + 1 do
		if i > length(query_string) or find(query_string[i], "&;") then
			sequence pair = query_string[from .. i - 1]
			from = i + 1
			integer equals = find('=', pair)
			if equals then
				map:put(the_map, decode(pair[1 .. equals - 1]), decode(pair[equals + 1 .. $]))
			elsif length(pair) then
				map:put(the_map, decode(pair), "")
			end if
		end if
	end for

	return the_map
end function

--****
-- ### The parts of a URL
--
-- Use these with what [`parse`] returns.

public enum
	--** The protocol, without the colon
	URL_PROTOCOL,
	--** The name or the address of the computer
	URL_HOSTNAME,
	--** The port, a number
	URL_PORT,
	--** The path, from its slash on
	URL_PATH,
	--** The name of the user
	URL_USER,
	--** The password
	URL_PASSWORD,
	--** What is after the question mark
	URL_QUERY_STRING

--**
-- Takes a URL of any protocol apart.
--
-- Parameters:
-- - `url`: the URL
-- - `querystring_also`: 1 to get the query as a map, which [`parse_querystring`] makes. With 0 it
--   is a text.
--
-- Returns:
-- `{protocol, computer, port, path, user, password, query}`, or 0 if there is no colon in
-- `url`. A part that is missing is 0, and so is a port that is not a whole number from 1 to 65535.
--
-- The parts are as they are in the URL: only a map is decoded. A part after `#` stays at the end
-- of the query, or of the path if there is no query.
--
-- Example:
-- ```
-- sequence parts = parse("http://ann:secret@example.com:8080/index.html?page=2")
-- ? parts[URL_PROTOCOL]      -- "http"
-- ? parts[URL_HOSTNAME]      -- "example.com"
-- ? parts[URL_PORT]          -- 8080
-- ? parts[URL_PATH]          -- "/index.html"
-- ? parts[URL_USER]          -- "ann"
-- ? parts[URL_PASSWORD]      -- "secret"
-- ? parts[URL_QUERY_STRING]  -- "page=2"
--
-- ? parse("ftp://example.com")
-- -- {"ftp", "example.com", 0, 0, 0, 0, 0}
-- ```
--
-- See Also:
-- [`parse_querystring`], [`parse_url`]

public function parse(sequence url, integer querystring_also=0)
	object host_name = 0, path = 0, user_name = 0, password = 0, query_string = 0
	integer port = 0
	sequence protocol, server, user

	integer pos = find(':', url)
	if not pos then
		return 0
	end if
	protocol = url[1 .. pos - 1]
	url = url[pos + 1 .. $]

	-- the query string is what is after the first question mark
	pos = find('?', url)
	if pos then
		query_string = url[pos + 1 .. $]
		url = url[1 .. pos - 1]
		if querystring_also and length(query_string) then
			query_string = parse_querystring(query_string)
		end if
	end if

	-- One slash or two before the server. With three there is no server.
	for i = 1 to 2 do
		if length(url) and url[1] = '/' then
			url = url[2 .. $]
		end if
	end for

	-- the path is from the next slash on
	pos = find('/', url)
	server = url
	if pos then
		server = url[1 .. pos - 1]
		path = url[pos .. $]
	end if

	-- user:password@
	pos = search:rfind('@', server)
	if pos then
		user = server[1 .. pos - 1]
		server = server[pos + 1 .. $]
		pos = find(':', user)
		if pos then
			password = user[pos + 1 .. $]
			user = user[1 .. pos - 1]
		end if
		user_name = user
	end if

	-- The port. An IPv6 address has colons of its own, in brackets.
	pos = find(':', server, find(']', server) + 1)
	if pos then
		object number = stdget:defaulted_value(server[pos + 1 .. $], 0)
		if integer(number) and number > 0 and number <= 65_535 then
			port = number
		end if
		server = server[1 .. pos - 1]
	end if
	if length(server) then
		host_name = server
	end if

	return { protocol, host_name, port, path, user_name, password, query_string }
end function

--****
-- ## Text in a URL

constant
	alphanum = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789",
	hexnums = "0123456789ABCDEF"

--**
-- Writes a text so that it can be a part of a URL.
--
-- Parameters:
-- - `what`: the text, in any language
-- - `spacecode`: what to write for a space. `"+"` is right in a query; use `"%20"` in a path.
--
-- Returns:
-- The text, in which only letters from A to Z and digits are as they were. For each other sign
-- it has the bytes of its UTF-8, such as `%C3%A9` for é.
--
-- Encode each value on its own, and then put `=` and `&` between them.
--
-- Example:
-- ```
-- ? encode("Fred & Ethel")         -- "Fred+%26+Ethel"
-- ? encode("Fred & Ethel", "%20")  -- "Fred%20%26%20Ethel"
-- ? encode("café")                 -- "caf%C3%A9"
-- ```
--
-- See Also:
-- [`decode`]

public function encode(sequence what, sequence spacecode="+")
	sequence encoded = ""
	what = seqops:text_to_bytes(what)

	for i = 1 to length(what) do
		integer byte = what[i]
		if find(byte, alphanum) then
			encoded &= byte
		elsif byte = ' ' then
			encoded &= spacecode
		else
			encoded &= "%" & hexnums[floor(byte / 16) + 1] & hexnums[remainder(byte, 16) + 1]
		end if
	end for

	return encoded
end function

--**
-- Gives the text that a part of a URL stands for.
--
-- Parameters:
-- - `what`: the part
--
-- Returns:
-- The text, in which `+` has become a space, and `%` with two hexadecimal digits the sign that
-- it stands for. A `%` without them stays.
--
-- Example:
-- ```
-- ? decode("Fred+%26+Ethel")  -- "Fred & Ethel"
-- ? decode("caf%C3%A9")       -- "café"
-- ? decode("100%")            -- "100%"
-- ```
--
-- See Also:
-- [`encode`]

public function decode(sequence what)
	sequence decoded
	integer i = 1, size = 0

	what = seqops:text_to_bytes(what)
	decoded = what
	while i <= length(what) do
		integer byte = what[i]
		if byte = '+' then
			byte = ' '
		elsif byte = '%' and i + 2 <= length(what) then
			-- a % that no two hex digits follow stands for itself
			integer high = hex_value(what[i + 1]), low = hex_value(what[i + 2])
			if high >= 0 and low >= 0 then
				byte = high * 16 + low
				i += 2
			end if
		end if
		size += 1
		decoded[size] = byte
		i += 1
	end while
	return seqops:bytes_to_text(decoded[1 .. size])
end function

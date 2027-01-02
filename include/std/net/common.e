--****
-- # Internet addresses
--
-- Takes the address of a computer, such as `"127.0.0.1:8080"`, and that of a page apart.
namespace common

include std/get.e
include std/regex.e
include std/sequence.e as seq

constant
	DEFAULT_PORT = 80,
	re_ip = regex:new("""^(\d{1,2}|1\d\d|2[0-4]\d|25[0-5])\.(\d{1,2}|1\d\d|2[0-4]\d|25[0-5])\.(\d{1,2}|1\d\d|2[0-4]\d|25[0-5])\.(\d{1,2}|1\d\d|2[0-4]\d|25[0-5])(\:[0-9]+)?$"""),
	re_http_url = regex:new("""^(http|https|ftp|ftps|gopher|gophers)://([^/?]+)(/[^?]*)?(\?.*)?$""", regex:CASELESS),
	re_mail_url = regex:new("""^(mailto):(([^@]+)@([^?]+))(\?.*)?$""", regex:CASELESS)

--****
-- ## Addresses of computers
--
-- These are for IPv4, as all of [`std/socket.e`] is.

--**
-- Tells whether a text is the address of a computer: four numbers from 0 to 255 with dots
-- between them, and perhaps a colon and a port.
--
-- Parameters:
-- - `address`: the text
--
-- Returns:
-- 1 if it is one, or 0.
--
-- `0.0.0.0` counts too. A server takes it to mean every address that the computer has. The
-- port can be at most 65535.
--
-- Example:
-- ```
-- ? is_inetaddr("127.0.0.1")       -- 1
-- ? is_inetaddr("127.0.0.1:8080")  -- 1
-- ? is_inetaddr("300.0.0.1")       -- 0
-- ? is_inetaddr("localhost")       -- 0
-- ```
--
-- See Also:
-- [`host_by_name`]

public function is_inetaddr(sequence address)
	if not regex:is_match(re_ip, address) then
		return 0
	end if
	integer colon = eu:find(':', address)
	return colon = 0 or stdget:value(address[colon + 1 .. $])[2] <= 65_535
end function

--**
-- Takes an address and its port apart.
--
-- Parameters:
-- - `address`: the address, which can have a colon and a port at its end
-- - `port`: the port. If you give one from 0 to 65535, it counts, and not the one in `address`.
--
-- Returns:
-- `{address, port}`. The port is 80 if there is none, or none that can be used. The address
-- itself is not checked.
--
-- Example:
-- ```
-- ? parse_ip_address("11.1.1.1")           -- {"11.1.1.1", 80}
-- ? parse_ip_address("11.1.1.1:110")       -- {"11.1.1.1", 110}
-- ? parse_ip_address("11.1.1.1:110", 345)  -- {"11.1.1.1", 345}
-- ```
--
-- See Also:
-- [`is_inetaddr`]

public function parse_ip_address(sequence address, integer port = -1)
	address = seq:split(address, ':')
	if length(address) = 0 then
		address = {""}
	end if
	
	if length(address) = 1 then
		if port < 0 or port > 65_535 then
			address &= DEFAULT_PORT
		else
			address &= port
		end if
	else
		if port < 0 or port > 65_535 then
			address[2] = stdget:value(address[2])
			if address[2][1] != stdget:GET_SUCCESS or not integer(address[2][2])
					or address[2][2] < 0 or address[2][2] > 65_535 then
				address[2] = DEFAULT_PORT
			else
				address[2] = address[2][2]
			end if
		else
			address[2] = port
		end if
	end if
	
	return address
end function

--****
-- ## Addresses of pages
--
-- [`parse`] of `std/net/url.e` does more: it takes a port, a user name and a password apart
-- too, and knows any protocol.
--
-- What [`parse_url`] returns. The part at 3 is the computer or the whole mail address, depending
-- on the protocol.

public constant
	--** The whole address
	URL_ENTIRE = 1,
	--** The protocol, without the colon
	URL_PROTOCOL = 2,
	--** The computer, with its port if there is one
	URL_HTTP_DOMAIN = 3,
	--** The path, from its slash on
	URL_HTTP_PATH = 4,
	--** The query, from its question mark on
	URL_HTTP_QUERY = 5,
	--** With `mailto:`, the mail address
	URL_MAIL_ADDRESS = 3,
	--** With `mailto:`, what is before the `@`
	URL_MAIL_USER = 4,
	--** With `mailto:`, what is after the `@`
	URL_MAIL_DOMAIN = 5,
	--** With `mailto:`, the query, from its question mark on
	URL_MAIL_QUERY = 6

--**
-- Takes the address of a page, or of mail, apart.
--
-- Parameters:
-- - `url`: the address. It has to start with `http:`, `https:`, `ftp:`, `ftps:`, `gopher:`,
--   `gophers:` or `mailto:`.
--
-- Returns:
-- A sequence of texts, or -1 if it is no such address.
--
-- - For `mailto:`, six: the whole, the protocol, the mail address, the user, the computer and the
--   query.
-- - For the others, five: the whole, the protocol, the computer with its port, the path and the
--   query. The path is `"/"` if there is none.
--
-- A query starts with its question mark. It is empty if there is none.
--
-- Example:
-- ```
-- sequence page = parse_url("http://john.com/index.html?name=jeff")
-- ? page[URL_PROTOCOL]      -- "http"
-- ? page[URL_HTTP_DOMAIN]   -- "john.com"
-- ? page[URL_HTTP_PATH]     -- "/index.html"
-- ? page[URL_HTTP_QUERY]    -- "?name=jeff"
--
-- sequence mail = parse_url("mailto:john@mail.doe.com?subject=Hello")
-- ? mail[URL_MAIL_ADDRESS]  -- "john@mail.doe.com"
-- ? mail[URL_MAIL_USER]     -- "john"
-- ? mail[URL_MAIL_DOMAIN]   -- "mail.doe.com"
-- ? mail[URL_MAIL_QUERY]    -- "?subject=Hello"
--
-- ? parse_url("john.com")   -- -1
-- ```
--
-- See Also:
-- [`parse`]

public function parse_url(sequence url)
	object m

	m = regex:matches(re_http_url, url)
	if sequence(m) then
		if length(m) < URL_HTTP_PATH then
			m &= { "/" }
		elsif length(m[URL_HTTP_PATH]) = 0 then
			m[URL_HTTP_PATH] = "/"
		end if
		if length(m) < URL_HTTP_QUERY then
			m &= { "" }
		end if

		return m
	end if

	m = regex:matches(re_mail_url, url)
	if sequence(m) then
		if length(m) < URL_MAIL_QUERY then
			m &= { "" }
		end if

		return m
	end if

	return regex:ERROR_NOMATCH
end function

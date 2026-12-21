-- Programs written for Euphoria 4 include this file for its plain HTTP client.
-- That is std/net/http_deprecated.e now. This file stops such a program with a
-- message, instead of letting it fail in some less clear way. The string below
-- is a syntax error on purpose: the interpreter and the translator both show
-- the line, and they do so before they look for the names that are gone.
namespace http

"std/net/http.e has changed in Neuphoria. To keep your program as it is, include std/net/http_deprecated.e instead. For HTTPS and WebSockets, use std/net/webclient.e."

-- Programs written for Euphoria 4 include this file for its plain HTTP client,
-- which Neuphoria does not have. This file stops such a program with a message,
-- instead of letting it fail in some less clear way. The string below is a
-- syntax error on purpose: the interpreter and the translator both show the
-- line, and they do so before they look for the names that are gone.
namespace http

"Neuphoria has no std/net/http.e. Use std/net/webclient.e, which also has HTTPS. Its functions return other values: that file lists the differences."

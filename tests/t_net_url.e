include std/map.e
include std/unittest.e
include std/net/url.e

object o = parse_querystring("name=John&age=18&location=Small+Town%20Ohio")
test_equal("parse_querystring #1", "John", map:get(o, "name"))
test_equal("parse_querystring #2", "18", map:get(o, "age"))
test_equal("parse_querystring #3", "Small Town Ohio", map:get(o, "location"))

test_equal("encode 1", "Hello+%26+World", url:encode("Hello & World"))
test_equal("encode 2", "Hello%20%26%20World", url:encode("Hello & World", "%20"))

test_equal("decode #1", "Hello & World", url:decode("Hello+%26+World"))
test_equal("decode #2", "Hello & World", url:decode("Hello%20%26%20World"))

test_equal("parse #1", { 
    	"http", 
    	"www.debian.org", 
    	80, 
    	"/index.html", 
    	"user", 
    	"pass", 
    	"name=John&age=39" 
    },
    parse("http://user:pass@www.debian.org:80/index.html?name=John&age=39"))

test_equal("parse #2", {
        "ftp",
        "ftp.debian.org",
        0,
        0,
        0,
        0,
        0
    },
    parse("ftp://ftp.debian.org"))

test_equal("parse #3", {
    	"mailto",
    	"spam.com",
    	0,
    	0,
    	"john",
    	0,
    	"subject=Hello+World"
    },
    parse("mailto:john@spam.com?subject=Hello+World"))

test_equal("parse #4", {
    	"ftp",
    	"ftp.debian.org",
    	33,
    	"/file.txt",
    	"anonymous",
    	0,
    	0
	},
    parse("ftp://anonymous@ftp.debian.org:33/file.txt"))

test_equal("parse #5", {
		"mysql",
		"localhost",
		0,
		"/listfilt",
		0,
		0,
		"user=hello&password=goodbye"
	},
	parse("mysql://localhost/listfilt?user=hello&password=goodbye"))

o = parse("http://example.com?name=John&age=18", 1)
test_equal("parse #5", "John", map:get(o[URL_QUERY_STRING], "name"))
test_equal("parse #6", "18", map:get(o[URL_QUERY_STRING], "age"))

-- parts that are not there, and signs where they mean nothing
test_equal("parse, protocol only", {"http", 0, 0, 0, 0, 0, 0}, parse("http:"))
test_equal("parse, slashes only", {"http", 0, 0, 0, 0, 0, 0}, parse("http://"))
test_equal("parse, no server", {"file", 0, 0, "/etc/hosts", 0, 0, 0}, parse("file:///etc/hosts"))
test_equal("parse, no server but a query", {"file", 0, 0, "/a", 0, 0, "b"}, parse("file:///a?b"))
test_equal("parse, @ and : in the path", {"https", "example.com", 0, "/@user/a:b", 0, 0, 0},
	parse("https://example.com/@user/a:b"))
test_equal("parse, @ and / in the query", {"https", "example.com", 0, 0, 0, 0, "to=a@b.c/d:e"},
	parse("https://example.com?to=a@b.c/d:e"))
test_equal("parse, IPv6", {"http", "[::1]", 8080, "/", "me", 0, 0}, parse("http://me@[::1]:8080/"))
test_equal("parse, not a URL", 0, parse("example.com"))

test_equal("decode small letters", "a/b", url:decode("a%2fb"))
test_equal("decode at the end", {"100%", "100%5", "a%zzb"}, {url:decode("100%"), url:decode("100%5"), url:decode("a%zzb")})
test_equal("decode what encode makes", "50% of \u00e9 & 1+1", url:decode(url:encode("50% of \u00e9 & 1+1")))
o = parse_querystring("a=x%2fy&b=100%")
test_equal("parse_querystring, small letters", "x/y", map:get(o, "a"))
test_equal("parse_querystring, % at the end", "100%", map:get(o, "b"))
o = parse_querystring("a=b=c&word;last=&x=1&x=2&=3&end")
test_equal("parse_querystring, a second =", "b=c", map:get(o, "a"))
test_equal("parse_querystring, words without =", {"", "", ""}, {map:get(o, "word"), map:get(o, "last"), map:get(o, "end")})
test_equal("parse_querystring, the last counts", "2", map:get(o, "x"))
test_equal("parse_querystring, no name", "3", map:get(o, ""))
test_equal("parse_querystring, names", 6, map:size(o))

test_report()

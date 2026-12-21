-- a program for Euphoria 4's std/net/http.e is told what to do
include std/net/http.e
include std/unittest.e

object r = http_get("http://127.0.0.1/")
test_report()

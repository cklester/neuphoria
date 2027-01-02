include std/wildcard.e
include std/unittest.e

test_equal("is_match()", 1, is_match("A?B*", "AQBXXYY"))
test_equal("is_match()", 0, is_match("A?BZ*", "AQBXXYY"))
test_equal("is_match()", 0, is_match("A*B*C", "a111b222c"))
test_equal("is_match()", 1, is_match("HelloWorld*", "HelloWorld"))
-- a * in the text is a character like any other
test_equal("* in the text", {1, 1, 1, 0}, {is_match("*", "*x"), is_match("*b", "*ab"), is_match("a*c", "a*bc"),
	is_match("*b", "*a")})
test_equal("? needs a character", {0, 1, 0, 1}, {is_match("a?", "a"), is_match("a?", "ab"), is_match("*?*", ""),
	is_match("*?*", "a")})
test_report()

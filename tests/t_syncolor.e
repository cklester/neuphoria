include std/unittest.e
include euphoria/syncolor.e

set_colors({{"NORMAL", 1}, {"COMMENT", 2}, {"KEYWORD", 3}, {"BUILTIN", 4}, {"STRING", 5}, {"BRACKET", {6, 7}}})
test_equal("each color", {{3, "return "}, {4, "length"}, {6, "("}, {1, "x"}, {6, ") "}, {1, "& "}, {5, `"a" `}, {2, "-- b"}},
	SyntaxColor(`return length(x) & "a" -- b`))
test_equal("deep brackets", {{6, "("}, {7, "("}, {1, "(a)"}, {7, ")"}, {6, ")"}}, SyntaxColor("(((a)))"))
test_equal("an empty line", {{1, ""}}, SyntaxColor(""))

-- a comment in a comment, over three lines
test_equal("first line", {{1, "x "}, {2, "/* a /* b"}}, SyntaxColor("x /* a /* b"))
test_equal("second line", {{2, "c */"}}, SyntaxColor("c */", , last_multiline_token(), last_multiline_depth()))
test_equal("third line", {{2, "d */ "}, {1, "y"}}, SyntaxColor("d */ y", , last_multiline_token(), last_multiline_depth()))

atom own = syncolor:new()
syncolor:keep_newlines(1, own)
test_equal("with the line end", {{1, "x\n"}}, SyntaxColor("x", own))
test_equal("the shared state is another", {{1, "x"}}, SyntaxColor("x"))
SyntaxColor("((", own)
syncolor:reset(own)
test_equal("after reset", {{6, "("}}, SyntaxColor("(", own))

init_class()
test_equal("the first colors", {{#FF0055, "--"}}, SyntaxColor("--"))

test_report()

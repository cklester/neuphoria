include std/unittest.e

include euphoria/tokenize.e

sequence tokens

tokens = tokenize_string("abc+=10")

test_equal("tok_parse id #1",   T_IDENTIFIER, tokens[1][1][TTYPE])
test_equal("tok_parse +=",      T_PLUSEQ,     tokens[1][2][TTYPE])
test_equal("tok_parse integer", T_NUMBER,     tokens[1][3][TTYPE])

tokens = tokenize_string(`abc = "John"`)
test_equal("tok_parse id #2", T_IDENTIFIER, tokens[1][1][TTYPE])
test_equal("tok_parse =",     T_EQ,         tokens[1][2][TTYPE])
test_equal("tok_parse str",   T_STRING,     tokens[1][3][TTYPE])
test_equal("tok_parse str val", "John",     tokens[1][3][TDATA])

-- ticket:429
tokens = tokenize_string("puts(1, `hello`)")
test_equal("tok_parse `hello` (#429)", "hello", tokens[1][5][TDATA])

-- ticket:430
tokens = tokenize_string("`\\n\nHello`")
test_equal("tok_parse `\\nHello` (#430)", "\\n\nHello", tokens[1][1][TDATA])

-- ticket:431
tokenize:keep_newlines()
tokens = tokenize_string("abc=`\\x44Hello`\n? abc")
test_equal("tok_parse (#431) #1", 7, length(tokens[1]))
test_equal("tok_parse (#431) #2", `\x44Hello`, tokens[1][3][TDATA])
test_equal("tok_parse (#431) #3", T_QPRINT, tokens[1][5][TTYPE])

-- ticket:434
tokenize:string_numbers()
tokens = tokenize_string("integer a = #00A, b = 003")
test_equal("tok_parse (#434) #1", "#00A", tokens[1][4][TDATA])
test_equal("tok_parse (#434) #2", "003", tokens[1][8][TDATA])

-- ticket:435
tokenize:string_numbers()
tokens = tokenize_string("0b010, 0t017, 0d019, 0x01F")
test_equal("tok_parse (#435) #1", "0b010", tokens[1][1][TDATA])
test_equal("tok_parse (#435) #2", "0t017", tokens[1][3][TDATA])
test_equal("tok_parse (#435) #3", "0d019", tokens[1][5][TDATA])
test_equal("tok_parse (#435) #4", "0x01F", tokens[1][7][TDATA])

-- ticket:439
tokenize:string_numbers() 
tokens = tokenize_string("abc = x[1..5]") 
 
test_equal("tok_parse 1..5 #1",   "1", tokens[1][5][TDATA]) 
test_equal("tok_parse 1..5 #2",   "..", tokens[1][6][TDATA]) 
test_equal("tok_parse 1..5 #3",   "5", tokens[1][7][TDATA]) 
 
tokenize:string_numbers() 
tokens = tokenize_string("abc = x[1..$]") 
 
test_equal("tok_parse [1..$] #1",   "$", tokens[1][7][TDATA]) 

-- ticket:440
tokenize:string_numbers(0) 
tokens = tokenize_string("abc = 21 * .001 + 1e-1") 
 
test_equal("tok_parse 1e #1", 21, tokens[1][3][TDATA]) 
test_equal("tok_parse 1e #2", 0.001, tokens[1][5][TDATA]) 
test_equal("tok_parse 1e #3", 1e-1, tokens[1][7][TDATA]) 

tokenize:string_numbers(0)
tokenize:keep_newlines(0)
tokens = tokenize_string("\n\np[1][2..3]")
test_equal("tokenize_string ticket #549, 1", 9, length(tokens[1]))
test_equal("tokenize_string ticket #549, 2", 2, tokens[1][6][TDATA])
test_equal("tokenize_string ticket #549, 3", T_SLICE, tokens[1][7][TTYPE])
test_equal("tokenize_string ticket #549, 4", 3, tokens[1][8][TDATA])

tokenize_string( "'\\" )
test_pass("no infinite loop with a line ending in singlequote-backslash")
tokenize_string( `"\` )
test_pass("no infinite loop with a line ending in singlequote-backslash")

string_numbers( 1 )
{ tokens } = tokenize_string( ".1" )
test_equal( "don't prepend zero to FP numbers", ".1", tokens[1][TDATA] )

-- ticket 902: block comments nest, as they do in the interpreter
keep_comments( 1 )
constant nested = "/* one /* two */ still one */"
{ tokens } = tokenize_string( nested & " x" )
test_equal( "nested block comment is one token #902", 2, length( tokens ) )
test_equal( "nested block comment type #902", T_COMMENT, tokens[1][TTYPE] )
test_equal( "nested block comment text #902", nested, tokens[1][TDATA] )
test_equal( "token after nested block comment #902", "x", tokens[2][TDATA] )

{ tokens } = tokenize_string( "/* a */ x /* b */" )
test_equal( "two separate block comments #902", { T_COMMENT, T_IDENTIFIER, T_COMMENT },
	{ tokens[1][TTYPE], tokens[2][TTYPE], tokens[3][TTYPE] } )

{ tokens } = tokenize_string( "/*/ x */ y" )
test_equal( "/*/ does not close the comment it opens #902", "/*/ x */", tokens[1][TDATA] )

-- a nested comment left open on one line continues on the next
{ tokens } = tokenize_string( "/* one /* two" )
test_equal( "open nested comment: multiline token #902", TF_COMMENT_MULTIPLE, last_multiline_token() )
test_equal( "open nested comment: depth #902", 2, last_multiline_depth() )
{ tokens } = tokenize_string( "two */ still one */ x", , , TF_COMMENT_MULTIPLE, 2 )
test_equal( "resumed nested comment closes at depth 0 #902", "x", tokens[$][TDATA] )
test_equal( "resumed nested comment: no longer open #902", 0, last_multiline_token() )
{ tokens } = tokenize_string( "still open */ x", , , TF_COMMENT_MULTIPLE )
test_equal( "resume without depth closes after one */ #902", "x", tokens[$][TDATA] )
keep_comments( 0 )

{ tokens } = tokenize_string( "a%b) c %= 4 d /= 2 e != 3 f &= g / 2" )
sequence kinds = {}
for t in tokens do
	kinds = append( kinds, token_names[t[TTYPE]] )
end for
test_equal( "% and %=", { "T_IDENTIFIER", "T_REMAINDER", "T_IDENTIFIER", "T_RPAREN",
	"T_IDENTIFIER", "T_REMAINDEREQ", "T_NUMBER", "T_IDENTIFIER", "T_DIVIDEEQ", "T_NUMBER",
	"T_IDENTIFIER", "T_NOTEQ", "T_NUMBER", "T_IDENTIFIER", "T_CONCATEQ", "T_IDENTIFIER",
	"T_DIVIDE", "T_NUMBER" }, kinds )

-- kinds and values of the newer parts of the language
atom fresh = tokenize:new()
function short(string code, atom state = fresh)
	sequence result = {}
	for t in tokenize_string(code, state)[ET_TOKENS] do
		result = append(result, {t[TTYPE], t[TDATA]})
	end for
	return result
end function

test_equal("== and =>", {{T_IDENTIFIER, "a"}, {T_SAME, "=="}, {T_IDENTIFIER, "b"}, {T_ARROW, "=>"}, {T_NUMBER, 1}},
	short("a == b => 1"))
test_equal("names of the kinds", {"T_TEXT", "T_ARROW", "T_SAME"},
	{token_names[T_TEXT], token_names[T_ARROW], token_names[T_SAME]})
test_equal("fields", {{T_IDENTIFIER, "a"}, {T_PERIOD, "."}, {T_IDENTIFIER, "b"}}, short("a.b"))
test_equal("numbers with a base", {{T_NUMBER, 5}, {T_NUMBER, 15}, {T_NUMBER, 99}, {T_NUMBER, 255}, {T_NUMBER, 255}, {T_NUMBER, 255}},
	short("0b101 0t17 0d99 0xFF 0XF_F #ff"))
test_equal("numbers", {{T_NUMBER, 1000}, {T_NUMBER, 3.14159}, {T_NUMBER, 0.0015}, {T_NUMBER, 0.5}, {T_NUMBER, 1000}},
	short("1_000 3.14159 1.5e-3 .5 1e+3"))
test_equal("a number with a point between brackets", {{T_LBRACKET, "["}, {T_NUMBER, 1.5}, {T_RBRACKET, "]"}}, short("[1.5]"))
test_equal("escapes", {{T_STRING, `a\x41\u00e9\U0001F600\e\0`}}, short(`"a\x41\u00e9\U0001F600\e\0"`))
test_equal("a wrong escape", ERR_ESCAPE, tokenize_string(`"a\q"`, fresh)[ET_ERROR])
test_equal("words for each error", 1, length(error_string(ERR_EOF_STRING)) > 0 and length(error_string(ERR_HEX_STRING)) > 0)
test_equal("x and b texts", {{T_STRING, "AB"}, {T_STRING, {1, 2, 52}}}, short(`x"41 42" b"1 10 11_0100"`))
test_equal("values in a text", {{T_STRING, `{name} is {ages["a}"]} {{`}, {T_CONCAT, "&"}, {T_IDENTIFIER, "b"}},
	short(`$"{name} is {ages["a}"]} {{" & b`))
test_equal("signs that are not in the language", {{T_IDENTIFIER, "x"}, {T_TEXT, "@"}, {T_IDENTIFIER, "y"}}, short("x@y"))
test_equal("a word of its own after an include without a file", {{T_IDENTIFIER, "x"}, {T_EQ, "="}},
	(short("include") & short("x ="))[3 .. 4])

-- with all choices, the tokens together are the source
atom all = tokenize:new()
keep_builtins(1, all)
keep_whitespace(1, all)
keep_newlines(1, all)
keep_comments(1, all)
string_numbers(1, all)
return_literal_string(1, all)
string_strip_quotes(0, all)
function together(sequence code)
	sequence result = ""
	for t in short(code, all) do
		if t[1] = T_NEWLINE then
			result &= '\n'
		else
			result &= t[2]
		end if
	end for
	return result
end function
constant SOURCE = """
#!/usr/bin/neu
include std/io.e as io -- one
x = {1.5e-3, 0XfF, #ff, x"41", b"10 1", 'a', '\'', "a\"b"} /* two /* */ */
puts(1, $"{a["b"]} {x %-5s}\n") y.z == 3 => `raw \`
"""
test_equal("the tokens together", SOURCE & "\n", together(SOURCE))

-- a text with values that goes on in the next line
tokenize_string(`x = $""` & `"a {b`, all)
test_equal("open text with values", TF_STRING_VALUES, last_multiline_token())
{ tokens } = tokenize_string(`c} d""` & `" & e`, all, 0, TF_STRING_VALUES)
test_equal("the rest of it", `c} d""` & `"`, tokens[1][TDATA])
test_equal("no longer open", {0, "e"}, {last_multiline_token(), tokens[$ - 1][TDATA]})

test_report()


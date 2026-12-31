-- (c) Copyright - See License.txt
--
-- What to write in Neuphoria for words and signs of other languages. These lines go
-- after the error messages, for people who are used to Python, Lua, C or Rust.

namespace hints

constant WORDS = {
	{{"nil", "null", "NULL", "None", "none", "undefined", "nullptr"},
		"Neuphoria has no %s. Use a value that cannot be meant otherwise, such as 0, -1 or {}."},
	{{"true", "false", "True", "False"},
		"Write 1 for true and 0 for false, or TRUE and FALSE after \"include std/types.e\"."},
	{{"elif", "elseif"},
		"Write elsif."},
	{{"def", "fn", "func", "sub", "defun"},
		"A routine starts with \"function\" if it returns a value, or else with \"procedure\"."},
	{{"let", "var", "local", "auto", "mut", "dim"},
		"A variable is declared with its type: integer, atom (any number), sequence (a list or text) or object (anything)."},
	{{"int", "long", "short", "bool", "size_t", "i32", "i64", "u32", "u64", "usize"},
		"The type of a whole number is integer."},
	{{"float", "double", "number", "f32", "f64"},
		"The type of a number that need not be whole is atom."},
	{{"str", "String", "list", "array", "table", "vector", "Vec", "tuple"},
		"The type of a list or a text is sequence. Of a text only it is string, and of keys with values it is map."},
	{{"dict", "HashMap"},
		"The type of keys with values is map."},
	{{"void"},
		"A routine that returns nothing starts with \"procedure\"."},
	{{"const"},
		"Write constant."},
	{{"import", "require", "use", "using"},
		"Write include, such as \"include std/text.e\"."},
	{{"println", "echo", "cout", "print_r"},
		"To show a text, use puts(1, text), or printf(1, \"%%d\\n\", number) for values. \"? x\" shows any value."},
	{{"len", "strlen", "sizeof", "count"},
		"The number of elements is length(x)."},
	{{"foreach"},
		"Write \"for x in list do\"."},
	{{"lambda"},
		"Neuphoria has no functions without a name. Give it one, and pass its name: sort_by(by_age)."},
	{{"raise", "panic"},
		"Write throw(\"what went wrong\")."},
	{{"except", "rescue"},
		"Write \"catch e\"."},
	{{"struct", "class"},
		"Declare what it consists of as a record: record person, then a line for each field such as string name, and end record."},
	{{"iif", "ternary"},
		"Neuphoria has no choice within an expression. Use an if statement."}
}

constant SIGNS = {
	{"%", "For what is left after a division, use remainder(a, b)."},
	{"|", "Write or. For the bits of numbers there is or_bits(a, b)."},
	{"^", "For a power, use power(a, b)."},
	{"~", "For the bits of a number, use not_bits(a)."},
	{";", "Neuphoria needs no ; at the end of a statement."},
	{"&&", "Write and. A single & joins lists or texts, and for the bits of numbers there is and_bits(a, b)."},
	{"!", "Write not."},
	{"||", "Write or. For the bits of numbers there is or_bits(a, b)."},
	{"**", "For a power, use power(a, b)."},
	{"//", "A comment starts with --. To divide to a whole number, use floor(a / b)."},
	{"<<", "To move the bits of a number, use shift_bits(a, -n)."},
	{">>", "To move the bits of a number, use shift_bits(a, n)."},
	{"++", "To add 1, write x += 1."}
}

export function for_word( sequence word )
-- The line to put after an error about a word, with a new-line before it, or ""
	for i = 1 to length( WORDS ) do
		if find( word, WORDS[i][1] ) then
			return "\n" & sprintf( WORDS[i][2], {word} )
		end if
	end for
	return ""
end function

export function for_sign( sequence text, integer bp )
-- The same for a sign in a line of the program, of which bp is the place where the
-- compiler goes on: a sign of two characters may start one or two before that.
	sequence places = {{bp - 2, 2}, {bp - 1, 2}, {bp - 1, 1}}
	for i = 1 to length( places ) do
		integer from = places[i][1], to_place = from + places[i][2] - 1
		if from >= 1 and to_place <= length( text ) then
			for j = 1 to length( SIGNS ) do
				if equal( SIGNS[j][1], text[from .. to_place] ) then
					return "\n" & SIGNS[j][2]
				end if
			end for
		end if
	end for
	return ""
end function

export function for_line( sequence text, integer bp )
-- The same for a sign at the place, or else for the first word of the line
	sequence hint = for_sign( text, bp )
	integer from = 1, to_place
	if length( hint ) then
		return hint
	end if
	while from <= length( text ) and find( text[from], " \t" ) do
		from += 1
	end while
	to_place = from
	while to_place <= length( text ) and not find( text[to_place], " \t(:.\r\n" ) do
		to_place += 1
	end while
	return for_word( text[from .. to_place - 1] )
end function

export function for_argument( object text, sequence name )
-- The same for an unknown name in f(name = x), where a name of an argument was meant
	if atom( text ) then
		return ""
	end if
	integer place = match( name & " = ", text ), before
	if place = 0 then
		place = match( name & "=", text )
	end if
	before = place - 1
	while before > 0 and text[before] = ' ' do
		before -= 1
	end while
	if before > 0 and find( text[before], "(," ) then
		return "\n" & sprintf( "To give an argument by its name, write %s => ...", {name} )
	end if
	return ""
end function

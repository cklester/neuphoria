-- record person ... end record, and x.name
include std/cmdline.e
include std/filesys.e
include std/io.e
include std/unittest.e

-- the dot, on any map

map plain = {"age" => 1, "in" => {"x" => {5, 6, 7}, "type" => 9}}
test_equal( "a key", 1, plain.age )
plain.age += 4
plain.in.x[2] = 60
plain.in.type = "t"
test_equal( "changed", {5, {5, 60, 7}, "t"}, {plain.age, plain.in.x, plain.in.type} )
test_equal( "$ in a field", {7, {60, 7}}, {plain.in.x[$], plain.in.x[2..]} )
plain.in.x[$] = 8
plain.in.x &= 9
test_equal( "$ on the left", {5, 60, 8, 9}, plain.in.x )
test_equal( "in a text", "5 years", $"{plain.age} years" )
test_equal( "after a call and in brackets", {5, 5}, {same( plain ).age, (plain).age} )
test_equal( "slices and numbers still work", {{2, 3}, .5, 1.5}, {{1, 2, 3}[2..3], .5, 1.5} )
sequence list = {plain, plain}
list[1].age = 99
test_equal( "in a list", {99, 5, 5}, {list[1].age, list[2].age, plain.age} )

function same( object x )
	return x
end function
function with_default( map m = plain, integer n = m.age * 2 )
	return {m.age, n}
end function
test_equal( "in a default value", {5, 10}, with_default() )
function a_default( integer both = 1 and 0, integer either = 0 or 3 )
	return {both, either}
end function
test_equal( "and, or in a default value", {0, 1}, a_default() )
function uses_later()
	later_map.n += 1
	return later_map.n
end function
map later_map = {"n" => 1}
test_equal( "a variable that comes later", 2, uses_later() )

function message( sequence name, object x = 0 )
	try
		call_proc( routine_id( name ), {x} )
	catch e
		return e.message
	end try
	return "none"
end function

procedure read_missing( object x )
	? plain.agee
end procedure
procedure write_missing( object x )
	plain.agee = 1
end procedure
procedure write_missing_inside( object x )
	plain.in.agee = 1
end procedure
test_equal( "a missing key", `key "agee" is not in the map`, message( "read_missing" ) )
test_equal( "the dot adds no key", `key "agee" is not in the map`, message( "write_missing" ) )
test_equal( "nor inside", `key "agee" is not in the map`, message( "write_missing_inside" ) )
test_equal( "nothing was added", {"age", "in"}, keys_of( plain ) )
plain["agee"] = 1
test_equal( "[] adds one", {"age", "in", "agee"}, keys_of( plain ) )

function keys_of( map m )
	sequence found = {}
	for key => value in m do
		found = append( found, key )
	end for
	return found
end function

-- records

record person
	string name
	integer age = 0
end record

person ann = person( name => "Ann", age => 31 )
ann.age += 1
test_equal( "made", {"name" => "Ann", "age" => 32}, ann )
test_equal( "a default", 0, person( name => "Bo" ).age )
test_equal( "another order of the names", {"name", "age"}, keys_of( person( age => 1, name => "x" ) ) )
person other = ann
other.name = "Eve"
test_equal( "a copy is another one", {"Ann", "Eve"}, {ann.name, other.name} )

test_equal( "is it a person", {1, 0, 0, 0, 0, 1, 1}, {person( ann ), person( 5 ), person( "ann" ),
	person( {"name" => "x"} ), person( {"name" => "x", "age" => "4"} ),
	person( {"age" => 4, "name" => "tortoise"} ), person( {"age" => 4, "kind" => 1, "name" => "x"} )} )

record vec
	atom x = 0, y = x + 1
end record
public record ship
	string name = "ship"
	vec pos = vec()
	sequence items = {}
	object extra = 0
	map notes = {"a" => 1}
end record

function move( ship s, atom dx )
	s.pos.x += dx
	return s
end function
ship s = ship( items => {1, 2} )
test_equal( "records in records", {5, 1}, {move( s, 5 ).pos.x, move( s, 5 ).pos.y} )
test_equal( "a parameter is a copy", 0, s.pos.x )
s.items[1] = 7
s.items &= 8
s.items[2..3] = {0, 0}
s.pos.y = 9.5
s.pos = vec( x => 3 )
s.notes["b"] = 2
s.notes.b += 5
s.extra = s
test_equal( "changed inside", {{7, 0, 0}, 3, 4, 7, "ship"}, {s.items, s.pos.x, s.pos.y, s.notes.b, s.extra.name} )
s.name[1] = 'S'
s.name &= "!"
test_equal( "a text", "Ship!", s.name )

function made_later()
	comes_later one = comes_later( n => 5 ), two = comes_later()
	one.n += 1
	return {one.n, two.n, comes_later( one ), comes_later( 3 )}
end function
record comes_later
	integer n = 1
	person who = person( name => "z" )
end record
test_equal( "a record that comes later", {6, 1, 1, 0}, made_later() )

-- a variable with the name of a field is enough
record block
	atom x, y, size = 1
	string tag = "none"
end record
function new_block( atom x, atom y, string tag )
	return block( x, y, tag )
end function
test_equal( "short", {"x" => 3, "y" => 4, "size" => 1, "tag" => "b"}, new_block( 3, 4, "b" ) )
function mixed( atom y, atom size )
	return {block( y, size, x => 0 ), block( x => 1, y ), block( size, y => 9, x => 8, tag => "q" )}
end function
test_equal( "by name, in any order", {{0, 5, 7}, {1, 5, 1}, {8, 9, 7}}, places( mixed( 5, 7 ) ) )
function places( sequence blocks )
	for i = 1 to length( blocks ) do
		blocks[i] = {blocks[i].x, blocks[i].y, blocks[i].size}
	end for
	return blocks
end function
function in_a_default( atom x, atom y = x + 1, block made = block( x, y ) )
	return {made.x, made.y}
end function
test_equal( "short in a default value", {5, 6}, in_a_default( 5 ) )
integer some_number = 8
test_equal( "it goes by the name of the parameter", {8, 8}, in_a_default( some_number, some_number ) )
test_equal( "also for a list", {1, 8}, in_a_default( ({1, 2})[1], some_number ) )
function later_default( atom n = 4, person who = person( name => "D" ), comes_last made = comes_last( n, who ) )
	return {made.n, made.who.name}
end function
test_equal( "with a record that comes later", {{4, "D"}, {8, "D"}}, {later_default(), later_default( some_number )} )
for x = 2 to 2 do
	atom y = 3
	test_equal( "a loop variable", {2, 3}, {block( x, y ).x, block( x, y ).y} )
	test_equal( "one variable asks what it is", 0, block( x ) )
end for
function short_later( atom n, person who )
	return {comes_last( who, n ).n, comes_last( n => 1, who ).who.name, comes_last( who ), minus( n, who.age ),
		minus( b => n, a => 1 )}
end function
record comes_last
	integer n = 1
	person who
end record
function minus( atom a, atom b )
	return a - b
end function
test_equal( "short, of a record that comes later", {5, "Q", 0, 3, -4}, short_later( 5, person( name => "Q", age => 2 ) ) )

-- fields named with reserved words, and with those of other things
record odd
	string type = "t", label
	integer end = 1 and 1
	object length = 3
	person to = person( name => "to" )
end record
odd o = odd( label => "L", end => 5 )
o.type &= "u"
o.end += 1
o.to.age = 7
test_equal( "reserved words", {"tu", "L", 6, 3, 7}, {o.type, o.label, o.end, o.length, o.to.age} )
function default_odd( odd x = odd( label => "in a default", type => "y" ) )
	return x.type & x.label
end function
test_equal( "in a default value", "yin a default", default_odd() )

-- "record" itself is no reserved word
integer record = 3
record += 1
sequence end_record = {record}
test_equal( "a variable named record", {4}, end_record )

-- wrong values, for the types that translated programs check too
procedure wrong_atom( object x )
	s.pos.x = x
end procedure
procedure wrong_sum( object x )
	ann.age += x
end procedure
procedure wrong_list( object x )
	s.items = x
end procedure
procedure wrong_making( object x )
	ann = person( name => x )
end procedure
test_equal( "a wrong atom", `type_check failure, s.pos.x is "far"`, message( "wrong_atom", "far" ) )
test_equal( "it kept its value", 3, s.pos.x )
test_equal( "a wrong sum", "type_check failure, ann.age is 32.5", message( "wrong_sum", 0.5 ) )
test_equal( "it kept its value too", 32, ann.age )
test_equal( "a wrong list", "type_check failure, s.items is 5", message( "wrong_list", 5 ) )
test_true( "a wrong value for a new one", match( "type_check failure, name", message( "wrong_making", 5 ) ) )
test_equal( "nothing changed", "Ann", ann.name )

ifdef EUI then
	procedure wrong_record( object x )
		ship t = s
		t.pos = x
	end procedure
	procedure wrong_key( object x )
		ship t = s
		t["items"] = x
	end procedure
	procedure wrong_map( object x )
		person p = x
	end procedure
	procedure wrong_inside( object x )
		ship t = x
	end procedure
	test_equal( "a wrong record", "a vec is a map with fields: type_check failure, t.pos is 5",
		message( "wrong_record", 5 ) )
	test_true( "with []", match( "the field items of a ship is of type sequence, and here it is 5",
		message( "wrong_key", 5 ) ) )
	test_true( "a field is missing", match( "a person has a field age, and this map has none",
		message( "wrong_map", {"name" => "x"} ) ) )
	test_true( "no map", match( "a person is a map with fields", message( "wrong_map", 5 ) ) )
	map bad = s
	bad["pos"] = 5
	test_true( "a wrong record inside", match( "the field pos of a ship is not of its type",
		message( "wrong_inside", bad ) ) )

	-- mistakes that are found before the program runs
	constant cl = command_line(), PROGRAM = "record_test.ex", OUT = "record_test.out",
		SCRIPT = "record_test.bat"
	function mistake( sequence text )
		write_file( PROGRAM, "record person\n\tstring name\n\tinteger age = 0\nend record\n"
			& "person p = person( name => \"x\" )\nmap m = p\n" & text & "\n" )
		sequence cmd = sprintf( `"%s" -batch -i ../include %s > %s 2>&1`, {canonical_path( cl[1] ), PROGRAM, OUT} )
		ifdef WINDOWS then
			write_file( SCRIPT, "@" & cmd & "\r\n" )
			cmd = `cmd /c .\` & SCRIPT
		end ifdef
		system_exec( cmd, 2 )
		return read_file( OUT )
	end function
	procedure finds( sequence what, sequence text )
		sequence found = mistake( text )
		test_true( text & " -> " & found, match( what, found ) )
	end procedure
	finds( "a person has no field agee. It has: name, age", "? p.agee" )
	finds( "a person has no field agee. It has: name, age", "p.agee = 1" )
	finds( `write ["agee"] in place of .agee`, "p.agee = 1" )
	finds( "a person has no field nam. It has: name, age", `p = person( nam => "x" )` )
	finds( "Argument 1 was omitted", "p = person()" )
	finds( "a person has no field b. It has: name, age", "integer age = 1, b = 2\np = person( age, b )" )
	finds( "gets its argument age twice", "integer age = 1\np = person( age, age )" )
	finds( "needs a name too", "integer age = 1\np = person( age, \"x\" )" )
	finds( "a late has no field k", "integer k = 1, n = 2\n? late( k, n )\nrecord late\n\tatom n\nend record" )
	finds( "to make a late, name all the fields", "? late( 1, n => 2 )\nrecord late\n\tatom m, n\nend record" )
	finds( "needs a name too", "integer k = 1\n? late( n => 2, k )\nfunction late( atom n, atom m )\n\treturn n\nend function" )
	finds( "To make a person, name the fields: person(name => ..., age => ...)", `p = person( "x", 3 )` )
	finds( "cannot be called", "p.name(3)" )
	finds( "outside of routines", "procedure x()\n\trecord y\n\t\tatom z\n\tend record\nend procedure" )
	finds( "the name of a field is expected here", "record y\n\tatom 5\nend record" )
	finds( "at least one field", "record y\nend record" )
	finds( `"end record"`, "record y\n\tatom z\nend type" )
	finds( `type_check failure, p.age is "x"`, `p.age = "x"` )
	finds( "redefine", "record person\n\tatom z\nend record" )
	delete_file( PROGRAM )
	delete_file( OUT )
	delete_file( SCRIPT )
	delete_file( "ex.err" )
end ifdef

-- with more than eight fields, a map has an index
record large
	integer a1 = 1, a2 = 2, a3 = 3, a4 = 4, a5 = 5, a6 = 6, a7 = 7, a8 = 8, a9 = 9, a10 = 10
end record
large big = large(a9 => 90)
large twin = big
big.a1 += 100
big.a10 = 0
test_equal("a large record", {101, 90, 0}, {big.a1, big.a9, big.a10})
test_equal("its copy", {1, 90, 10}, {twin.a1, twin.a9, twin.a10})
sequence made = "a" & sprintf("%d", 9)
test_equal("a name made by the program", 90, big[made])
big[made] = 91
test_equal("changes the same field", {91, 10}, {big.a9, length(big)})
for i = 11 to 20 do
	big["a" & sprintf("%d", i)] = i
end for
test_equal("with many keys more", {101, 91, 20, 20}, {big.a1, big.a9, big["a20"], length(big)})

-- a list of characters becomes a string in a field for strings, however it gets there
type short_name(string x)
	return length(x) < 10
end type

record labels
	string name = "ab"
	short_name own = "cd"
end record

procedure test_string_fields()
	sequence z = {'z', 'z'}
	labels a = labels()
	sequence of labels many = {a, a}
	a.name &= z
	a.own &= z
	test_equal("string field &=", {"abzz", "cdzz", 1, 1}, {a.name, a.own, string(a.name), string(a.own)})
	a.name[1 .. 2] = z
	a.own[3 .. 4] = {'e', 'f'}
	test_equal("string field, a slice", {"zzzz", "cdef", 1, 1}, {a.name, a.own, string(a.name), string(a.own)})
	many[2].name &= z
	many[2].own[1 .. 2] = z
	test_equal("string field in a sequence of records", {"abzz", "zz", 1, 1},
		{many[2].name, many[2].own, string(many[2].name), string(many[2].own)})
	test_equal("string field, the other record", labels(), many[1])
	many[1] = many[2]
	test_equal("string field, the record is still right", "abzz", many[1].name)
end procedure
test_string_fields()

test_report()

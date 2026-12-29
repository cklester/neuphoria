-- sequence of person people: a sequence of records
include std/filesys.e
include std/io.e
include std/search.e
include std/unittest.e
include sequence_of_record.e

record address
	string street, city
end record

record person
	string name
	sequence of address homes = {}
	sequence of person children = {}
end record

function thing(object x) -- so that nothing is known of the value
	return x
end function

function names(sequence of person all)
	sequence result = ""
	for p in all do
		result &= p.name & " "
	end for
	return result
end function

sequence of person people = {}
test_equal("empty", {"", 0}, {names(people), length(people)})
person ann = person(name => "Ann")
ann.homes = append(ann.homes, address(street => "1 Main St", city => "Boston"))
ann.homes[1].city = "Denver"
ann.children = append(ann.children, person(name => "Bob"))
ann.children[1].children = {person(name => "Cy")}
test_equal("a record with sequences of records", {"Denver", "Bob", "Cy"},
	{ann.homes[1].city, ann.children[1].name, ann.children[1].children[1].name})

people = append(people, ann)
people = prepend(people, person(name => "Di"))
people &= {person(name => "Ed"), person(name => "Flo")}
people &= person(name => "Gus")
people = {person(name => "Hal")} & people & ann
test_equal("put together", "Hal Di Ann Ed Flo Gus Ann ", names(people))
people = remove(people, 1)
people = remove(people, length(people))
people = head(people, 4)
people = tail(people, 3)
test_equal("taken apart", "Ann Ed Flo ", names(people))
people = append(people, thing(person(name => "Ida")))
people = prepend(people, thing(person(name => "Jo")))
people &= thing({person(name => "Kay")})
people = thing(people)
test_equal("of values that are not known", "Jo Ann Ed Flo Ida Kay ", names(people))
people[2..3] = {person(name => "A"), person(name => "E")}
people = people[2..$]
people[$].name = "K"
people[1].homes &= address(street => "x", city => "y")
test_equal("parts of it", {"A E Flo Ida K ", "y", "E Flo "}, {names(people), people[1].homes[1].city, names(people[2..3])})
people = {}
test_equal("empty again", 0, length(people))

-- it is a sequence like any other
sequence plain = {person(name => "b"), person(name => "a")}
people = plain
plain[1] = 5
plain = people
plain = append(plain, 5)
test_equal("a plain one can hold anything", 3, length(plain))
people[1].name = "c"
test_equal("each has a value of its own", {"c a ", "b"}, {names(people), plain[1].name})
test_true("equal", people == {person(name => "c"), person(name => "a")})

-- in a routine, and with records of another file
function in_routine(sequence of dot given, sequence of shapes:dot other = {dot(x => 9)})
	sequence of dot mine = given, more
	more = mine & other
	for i = 1 to length(more) do
		more[i].x += i
	end for
	integer sum = 0
	for i, d in more do
		sum += d.x * i
	end for
	return {length(mine), length(more), sum}
end function
test_equal("in a routine", {2, 3, 46}, in_routine({dot(x => 1), dot(x => 2)}))
sequence of shapes:drawing drawings = {drawing(title => "one", dots => {dot(x => 3), dot(y => 4)}), drawing(title => "two")}
drawings[2].dots = append(drawings[2].dots, dot(x => 5))
test_equal("public ones", {dot(x => 3), dot(y => 4), dot(x => 5)}, all_dots(drawings))

-- before the record is declared
sequence of late first = {}
function count_late(sequence of late all)
	return length(all)
end function
record late
	integer n = 0
	sequence of later more = {}
end record
record later
	integer m = 0
end record
first = append(first, late(n => 1, more => {later(m => 2)}))
first[1].more[1].m += 1
test_equal("used before it is declared", {1, 3}, {count_late(first), first[1].more[1].m})

-- of is not a reserved word
sequence of
of = {1, 2}
function of_all(sequence of, integer n)
	return length(of) + n
end function
function own_of()
	sequence of = {1}, b
	b = of & 2
	return length(b)
end function
test_equal("a variable with the name of", {2, 5, 2}, {length(of), of_all({1, 2, 3}, 2), own_of()})

-- a wrong element is an error, which can be caught
function caught(sequence of person given, integer way)
	try
		switch way do
			case 1 then given = append(given, thing(5))
			case 2 then given[1] = thing(6)
			case 3 then given[1].name = thing(7)
			case 4 then given = thing({given[1], 8})
			case 5 then given[1].homes = append(given[1].homes, thing(9))
			case 6 then given &= thing({person(name => "x"), "text"})
			case 7 then given = thing("text")
		end switch
	catch e
		return e.message
	end try
	return ""
end function
sequence of person two = {person(name => "a"), person(name => "b")}
test_true("a field", match("given[1].name is 7", caught(two, 3)))
ifdef not EUC then
	-- (a translated program does not look at whole records)
	test_true("append", match("a person is a map with fields", caught(two, 1)))
	test_true("an element", match("given[1] is 6", caught(two, 2)))
	test_true("a sequence", match("element 2 is not a person", caught(two, 4)))
	test_true("in a field", match("an address is a map", caught(two, 5)))
	test_true("&=", match("element 4 is not a person", caught(two, 6)))
	test_true("text", match("element 1 is not a person", caught(two, 7)))
end ifdef

-- what is found before the program runs. A translated program has no interpreter at hand.
ifdef not EUC then
	constant PROGRAM = "t_seq_of_tmp.ex", OUT = "t_seq_of_tmp.txt", SCRIPT = "t_seq_of_tmp.bat"
	sequence cl = command_line()
	function mistake( sequence text )
		write_file( PROGRAM, "record person\n\tstring name\n\tsequence of person children = {}\nend record\n"
			& "sequence of person all = {}\n" & text & "\n" )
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
	constant NO_FIELD = "a person has no field nmae. It has: name, children"
	finds( NO_FIELD, "? all[1].nmae" )
	finds( NO_FIELD, `all[1].nmae = "x"` )
	finds( NO_FIELD, "? all[1..2][1].nmae" )
	finds( NO_FIELD, `all[1].children[1].nmae = "x"` )
	finds( NO_FIELD, "for one in all do\n\t? one.nmae\nend for" )
	finds( NO_FIELD, "for i, one in all[1].children do\n\t? one.nmae\nend for" )
	finds( "a sequence has no field name. Each person in it has: name, children. Say which one, as in x[i].name", "? all.name" )
	finds( "a sequence has no field name", `all.name = "x"` )
	finds( "integer is not one", "sequence of integer x" )
	finds( "'sequence of nothing' (", "sequence of nothing x" )
	delete_file( PROGRAM )
	delete_file( OUT )
	delete_file( SCRIPT )
	delete_file( "ex.err" )
end ifdef

test_report()

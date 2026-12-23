-- try, catch and throw

include std/unittest.e
include std/error.e
include std/sort.e
include std/task.e

function fails( object x )
	sequence s = {1, 2, 3}
	return s[x]
end function

function deep( integer n, sequence s )
	sequence mine = s & n
	map m = {"n" => n, "s" => mine}
	if n = 0 then
		return fails( 1000 )
	end if
	return deep( n - 1, mine ) & length( m )
end function

-- at the top level
sequence log = ""
try
	log &= "a"
	? fails( 9 )
	log &= "b"
catch e
	log &= "c"
	test_equal( "message", "subscript value 9 is out of bounds, reading from a sequence of length 3", e["message"] )
	test_equal( "value is the message", e["message"], e["value"] )
	test_equal( "routine", "fails", e["routine"] )
	ifdef EUC then
		test_equal( "line, not known in a translated program", 0, e["line"] )
	elsedef
		test_equal( "line", 10, e["line"] )
	end ifdef
	test_true( "file", match( "t_try.e", e["file"] ) )
	test_equal( "stack", 2, length( e["stack"] ) )
	test_equal( "stack, the caller", "<TopLevel>", e["stack"][2]["routine"] )
end try
test_equal( "what ran", "ac", log )

log = ""
try
	log &= "a"
catch e
	log &= "b"
end try
test_equal( "without an error", "a", log )

-- throw
function thrown( object x )
	try
		throw( x )
	catch problem
		return problem
	end try
	return 0
end function

object p = thrown( "no such order" )
test_equal( "throw text, message", "no such order", p["message"] )
test_equal( "throw text, value", "no such order", p["value"] )
test_equal( "throw text, routine", "thrown", p["routine"] )
p = thrown( {"code" => 7, "message" => "out of stock"} )
test_equal( "throw a map, message", "out of stock", p["message"] )
test_equal( "throw a map, value", 7, p["value"]["code"] )
p = thrown( 42 )
test_equal( "throw a number, message", "throw(42)", p["message"] )
test_equal( "throw a number, value", 42, p["value"] )
p = thrown( 1.5 )
test_equal( "throw a fraction", {"throw(1.5)", 1.5}, {p["message"], p["value"]} )
p = thrown( {} )
test_equal( "throw an empty sequence", {}, p["value"] )
p = thrown( {{1}, 2} )
test_equal( "throw a sequence", "throw() of a sequence without a message", p["message"] )
p = thrown( {"code" => 7} )
test_equal( "throw a map without a message", "throw() of a map without a message", p["message"] )
p = thrown( {"code" => 7, "message" => 3} )
test_equal( "throw a map with a message that is not text", 3, p["value"]["message"] )

-- crash()
function crashes()
	try
		crash( "%d%% of %s", {50, "it"} )
	catch problem
		return problem
	end try
	return 0
end function
p = crashes()
test_equal( "crash, message", "50% of it", p["message"] )
test_equal( "crash, the routine that called it", "crashes", p["routine"] )
test_equal( "crash, a long message", 5000, length( long_crash() ) )
function long_crash()
	try
		crash( repeat( 'x', 5000 ) )
	catch problem
		return problem["message"]
	end try
	return ""
end function

-- errors of the language
function message_of( integer which )
	object x = {1, 2}, y = 0
	map m = {"a" => 1}
	try
		switch which do
			case 1 then y = 1 / y
			case 2 then y = x + {1, 2, 3}
			case 3 then y = m["b"]
			case 4 then x[5] = 1
			case 5 then y = x[1..7]
			case 6 then y = call_func( -5, {} )
			case 7 then y = append( 1, 2 )
			case 8 then if x then y = 1 end if
			case 9 then x[2][1] = 5
			case 10 then y = remainder( 1, y )
			case 11 then y = eu:log( y )
			case 12 then y = repeat( 1, -1 )
			case 13 then close( 1000 )
			case 14 then x[1..2] = {1, 2, 3}
			case 15 then y = peek( {1, 2, 3} )
			case 16 then x[1][2][3] += 5
			case 17 then m[1][2] = 5
			case 18 then puts( 77, "x" )
			case 19 then y = task_create( -5, {} )
			case 20 then y = replace( x, 1, {}, 2 )
		end switch
	catch problem
		return problem["message"]
	end try
	return ""
end function
for i = 1 to 20 do
	test_true( sprintf( "language error %d", i ), length( message_of( i ) ) > 5 )
end for
test_equal( "division", "attempt to divide by 0", message_of( 1 ) )
test_true( "missing key", match( "\"b\"", message_of( 3 ) ) )

-- a long list of numbers is stored in another way
function of_numbers( integer which )
	sequence x = repeat( 1.25, 40 ) * 1.5
	atom y = 0
	integer i = 40
	try
		x[i] += 1.5
		for k = 1 to i do
			y += x[k]
		end for
		switch which do
			case 1 then y = x[i+1]
			case 2 then x[i+1] = 2.5
			case 3 then x[i+1] += 2.5
			case 4 then x[2..i+1] = 2.5
			case 5 then y = x[0]
		end switch
	catch problem
		return {problem["message"], y, length( x ), x[i]}
	end try
	return {"", y, length( x ), x[i]}
end function
test_equal( "a list of numbers", {"", 76.5, 40, 3.375}, of_numbers( 0 ) )
test_equal( "a list of numbers, reading", {"subscript value 41 is out of bounds, reading from a sequence of length 40", 76.5, 40, 3.375}, of_numbers( 1 ) )
test_equal( "a list of numbers, writing", {"subscript value 41 is out of bounds, assigning to a sequence of length 40", 76.5, 40, 3.375}, of_numbers( 2 ) )
for i = 3 to 5 do
	test_true( sprintf( "a list of numbers %d", i ), length( first( of_numbers( i ) ) ) > 5 )
end for

-- a variable without a value, in the second case of a switch
function no_value( integer which )
	object u
	try
		switch which do
			case 1 then return u
			case 2 then return {u, 1}
			case 3 then return length( u )
		end switch
	catch problem
		return problem["message"]
	end try
	return ""
end function
for i = 1 to 3 do
	test_equal( sprintf( "no value %d", i ), "variable u has not been assigned a value", no_value( i ) )
end for

-- the wrong things for call_func() and others
function calls( integer which )
	try
		switch which do
			case 1 then return call_func( routine_id( "fails" ), {1, 2} )
			case 2 then return call_func( routine_id( "fails" ), 1 )
			case 3 then call_proc( routine_id( "fails" ), {1} )
			case 4 then return delete_routine( {1}, -1 )
			case 5 then return head( {1, 2}, {1} )
			case 6 then return insert( 5, 1, 1 )
			case 7 then return floor( 5 / 0 )
			case 8 then return peek( {0, -1} )
		end switch
	catch problem
		return problem["message"]
	end try
	return ""
end function
for i = 1 to 8 do
	test_true( sprintf( "a wrong call %d", i ), length( calls( i ) ) > 5 )
end for

-- an error in the middle of sprintf() leaves nothing for the next one
function formats()
	try
		return sprintf( "%d and %s", {5, {{1}, 2}} )
	catch problem
		return sprintf( "%d", 7 )
	end try
end function
test_equal( "sprintf after an error in sprintf", "7", formats() )

-- the variables keep what they were given before the error
function kept()
	integer n = 1
	sequence s = "a"
	try
		n = 2
		s &= "b"
		s[10] = 'x'
		n = 3
	catch problem
		s &= "c"
	end try
	return {n, s}
end function
test_equal( "variables", {2, "abc"}, kept() )

-- through many calls, and again
function deep_error( integer n )
	try
		return deep( n, {1.5, "x"} )
	catch problem
		return length( problem["stack"] )
	end try
end function
test_equal( "deep", 7, deep_error( 4 ) )
test_equal( "deep, once more", 7, deep_error( 4 ) )
test_equal( "deep, the stack has an end", 100, deep_error( 5000 ) )

-- recursion with a try at each level
function levels( integer n, sequence s )
	sequence mine = s & {{n}}
	integer count = n * 2
	try
		if n = 0 then
			throw( {"message" => "end", "path" => mine} )
		end if
		return levels( n - 1, mine )
	catch problem
		if n < 5 then
			throw( problem )
		end if
		return {n, count, mine, problem["value"]["path"], problem["routine"], length( problem["stack"] )}
	end try
end function
test_equal( "a caught error that is thrown again is the same one",
	{5, 10, {{5}}, {{5}, {4}, {3}, {2}, {1}, {0}}, "levels", 7}, levels( 5, {} ) )

-- one in another, and an error in the catch part
function nested()
	sequence s = ""
	try
		try
			s &= "a"
			throw( "one" )
		catch problem
			s &= problem["message"]
			throw( "two" )
		end try
	catch problem
		s &= problem["message"]
		try
			throw( "three" )
		catch inner
			s &= inner["message"] & problem["message"]
		end try
	end try
	return s
end function
test_equal( "nested", "aonetwothreetwo", nested() )

-- leaving a try early
function early( integer how )
	sequence s = ""
	for i = 1 to 4 do
		if i then
			sequence local = {i, 1.5}
			try
				sequence inside = local & i
				if i = 2 then
					switch how do
						case 1 then return "return" & s
						case 2 then exit
						case 3 then continue
						case 4 then goto "out"
						case 5 then throw( "x" )
					end switch
				end if
				s &= '0' + i
			catch problem
				s &= "!"
			end try
			s &= '.'
		end if
	end for
	-- there is no try here any more
	return s
	label "out"
	return "goto" & s
end function
function early_outer( integer how )
	try
		sequence s = early( how )
		throw( s )
	catch problem
		return problem["value"]
	end try
	return 0
end function
test_equal( "return",   "return1.",   early_outer( 1 ) )
test_equal( "exit",     "1.",         early_outer( 2 ) )
test_equal( "continue", "1.3.4.",     early_outer( 3 ) )
test_equal( "goto",     "goto1.",     early_outer( 4 ) )
test_equal( "throw",    "1.!.3.4.",   early_outer( 5 ) )

function retried()
	integer attempts = 0
	while 1 do
		try
			attempts += 1
			if attempts < 4 then
				throw( "again" )
			end if
			exit
		catch problem
			continue
		end try
	end while
	return attempts
end function
test_equal( "try until it works", 4, retried() )

-- the bounds of a loop around the try are left alone
function in_loops()
	sequence s = {}
	for x = 1.5 to 3.5 * 1 by 0.5 * 1 do
		for k => v in {"a" => 1.5, "b" => {2}} do
			for j = 1.25 to 1.75 by 0.25 do
				try
					sequence t = repeat( x, 3 ) & {v}
					s &= t[j * 100]
				catch problem
					s = append( s, {x, k, v, j} )
				end try
			end for
		end for
	end for
	return s
end function
sequence loops = in_loops()
test_equal( "loops, count", 5 * 2 * 3, length( loops ) )
test_equal( "loops, first", {1.5, "a", 1.5, 1.25}, loops[1] )
test_equal( "loops, last", {3.5, "b", {2}, 1.75}, loops[$] )

-- in the middle of expressions that hold other values
function middle( object x )
	sequence s = {}
	for i = 1 to 3 do
		try
			s = append( s, {x & 1.5, {sprintf( "%d", i ), fails( i * 2 )}, "z" & x} & (x & fails( i * 2 )) )
		catch problem
			s = append( s, i )
		end try
	end for
	return s
end function
test_equal( "middle", {{{'q', 1.5}, {"1", 2}, "zq", 'q', 2}, 2, 3}, middle( "q" ) )

-- types
function first( sequence s )
	return s[1]
end function
type small( integer x )
	return x < 10
end type
function set_type( integer which, object value )
	integer i = 5
	atom a = 1.5
	sequence s = "abc"
	map m = {1 => 2}
	small t = 3
	object message = ""
	try
		switch which do
			case 1 then i = value
			case 2 then a = value
			case 3 then s = value
			case 4 then m = value
			case 5 then t = value
			case 6 then i = value + 1
			case 7 then i += value
		end switch
	catch problem
		message = problem["message"]
	end try
	-- each can be used as what it is
	i += 1
	a += 1
	s &= 1
	m[3] = 4
	return {message, i, a, s, m[3]}
end function
test_equal( "integer", {"type_check failure, i is \"text\"", 1, 2.5, "abc" & 1, 4}, set_type( 1, "text" ) )
test_equal( "integer, a sum", {"type_check failure, i is a sequence of length 2", 1, 2.5, "abc" & 1, 4}, set_type( 6, {1.5, 2} ) )
test_equal( "integer, added to", {"type_check failure, i is 6.5", 1, 2.5, "abc" & 1, 4}, set_type( 7, 1.5 ) )
test_equal( "integer, a fraction", {"type_check failure, i is 2.5", 1, 2.5, "abc" & 1, 4}, set_type( 1, 2.5 ) )
test_equal( "atom", {"type_check failure, a is a sequence of length 2", 6, 1, "abc" & 1, 4}, set_type( 2, {{}, 1} ) )
test_equal( "sequence", {"type_check failure, s is 5", 6, 2.5, {1}, 4}, set_type( 3, 5 ) )
test_equal( "map", {"type_check failure, m is a sequence of length 0", 6, 2.5, "abc" & 1, 4}, set_type( 4, {} ) )
ifdef not EUC then
	-- (translated programs do not call the types of the program)
	test_equal( "a type of the program", "type_check failure, t is 50", first( set_type( 5, 50 ) ) )
	test_equal( "a type of the program, not an integer", "type_check failure, t is a map", first( set_type( 5, {=>} ) ) )
end ifdef
test_equal( "no type error", "", first( set_type( 5, 9 ) ) )

function takes( integer x )
	return x
end function
function gives( object x )
	try
		return takes( x )
	catch problem
		return problem["message"]
	end try
end function
test_equal( "parameter", "type_check failure, x is \"abc\"", gives( "abc" ) )
test_equal( "parameter, after the error", 5, gives( 5 ) )

-- in a routine that is called by a library routine
function compare_badly( object a, object b )
	if equal( a, 3 ) then
		throw( "three" )
	end if
	return compare( a, b )
end function
function sorts()
	sequence s = {5, 3, 1, 9, 3.5}
	try
		s = custom_sort( routine_id( "compare_badly" ), s )
	catch problem
		return {problem["value"], s}
	end try
	return s
end function
test_equal( "custom_sort", {"three", {5, 3, 1, 9, 3.5}}, sorts() )

-- tasks: each has its own
sequence order = {}
procedure worker( integer n )
	for i = 1 to 3 do
		sequence mine = {n, i}
		try
			task_yield()
			wait_and_fail( n, i )
			order = append( order, mine )
		catch problem
			task_yield()
			order = append( order, mine & problem["value"] )
		end try
	end for
end procedure
procedure wait_and_fail( integer n, integer i )
	sequence mine = {n, i, 1.5}
	task_yield()
	if remainder( n + i, 2 ) then
		throw( mine )
	end if
end procedure
for n = 1 to 4 do
	task_schedule( task_create( routine_id( "worker" ), {n} ), 1 )
end for
while length( task_list() ) > 1 do
	task_yield()
end while
order = sort( order )
test_equal( "tasks, count", 12, length( order ) )
for i = 1 to length( order ) do
	sequence o = order[i]
	if remainder( o[1] + o[2], 2 ) then
		test_equal( sprintf( "tasks %d", i ), o[1..2] & o[1..2] & 1.5, o )
	else
		test_equal( sprintf( "tasks %d", i ), 2, length( o ) )
	end if
end for

-- cleanup routines of what the error throws away
integer cleaned = 0
procedure clean( object x )
	try
		throw( "in the cleanup" )
	catch problem
		cleaned += length( problem["value"] ) = 14
	end try
end procedure
function with_cleanup( integer n )
	object x = delete_routine( {n, n}, routine_id( "clean" ) )
	object y = delete_routine( {n}, routine_id( "clean" ) )
	if n = 0 then
		throw( "outer" )
	end if
	return with_cleanup( n - 1 )
end function
function cleans()
	try
		return with_cleanup( 3 )
	catch problem
		return problem["value"]
	end try
end function
test_equal( "the error while cleanup routines have errors of their own", "outer", cleans() )
test_equal( "cleanup routines", 8, cleaned )

-- the words are not reserved
function names()
	integer try = 1, catch = 2
	sequence throws = {}
	try = 3
	catch += try
	try
		try += 1
		catch = 7
		throw( "x" )
	catch problem
		throws &= problem["value"]
	end try
	throws &= try
	return throws & catch
end function
test_equal( "try and catch as names", {'x', 4, 7}, names() )

-- many errors
integer problem_count = 0
for i = 1 to 500 do
	try
		? deep( 5, repeat( 1.5, 1000 ) )
	catch problem
		problem_count += 1
	end try
end for
test_equal( "many errors", 500, problem_count )

-- without an error, a function with a try works like any other
function no_error( object x, object y )
	atom total = 1
	object z = x, w = x
	try
		x = x
		x = head( x, 9 )
		w = tail( w, 9 )
		z = remove( z, 0, 0 )
		total = y * total
		total = total + y / 4
		total = 3 * total
		y = y
	catch e
		return e["message"]
	end try
	return {x, y, z, w, total}
end function
test_equal( "without an error, values", {"text", 1.5, "text", "text", 5.625}, no_error( "text", 1.5 ) )
test_equal( "without an error, values 2", {{1.5, {}}, 4, {1.5, {}}, {1.5, {}}, 15}, no_error( {1.5, {}}, 4 ) )

test_report()

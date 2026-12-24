-- An error lets go of what the routines that it leaves had. A translated program
-- only prepares the routines for that which can run inside a try, so each way into
-- such a routine is here once. Each has a value with a delete routine, which counts.
--
-- (There is no routine_id() here of a name that is only known when the program runs:
-- with one, any routine can run inside a try, and nothing would be tested.)

include std/unittest.e
include std/dll.e
include std/error.e
include std/map.e
include std/sort.e
include std/task.e
include std/types.e

integer made = 0, gone = 0

procedure count( object x )
	gone += 1
end procedure

function counted( integer n )
	made += 1
	return delete_routine( {n, n + 1}, routine_id( "count" ) )
end function

procedure check( sequence name )
	test_true( name & ", something was made", made > 0 )
	test_equal( name, made, gone )
	made = 0
	gone = 0
end procedure

-- called in a try, one after the other
function last( integer n, sequence s )
	sequence mine = {counted( n ), s}
	return mine[n]
end function

function middle( integer n )
	sequence mine = {counted( n ), "text"}
	return last( n, mine ) & mine
end function

function first( integer n )
	object mine = counted( n )
	return middle( n ) & mine
end function

procedure direct( integer n )
	integer caught = 0
	try
		first( n )
	catch e
		caught = 1
	end try
	test_equal( "caught", n > 2, caught )
end procedure
direct( 9 )
check( "direct calls" )
direct( 1 )
check( "without an error" )

-- a routine that is also called outside of a try
object kept = first( 1 )
kept = 0
check( "outside of a try" )

-- itself
function again( integer n )
	sequence mine = {counted( n )}
	if n = 0 then
		return mine[2]
	end if
	return again( n - 1 ) & mine
end function

procedure recursion()
	try
		again( 20 )
	catch e
	end try
end procedure
recursion()
check( "a routine that calls itself" )

-- only from a catch, a finally, and a try in one of those
function in_catch( integer n )
	sequence mine = {counted( n )}
	return mine[n]
end function

function in_finally( integer n )
	sequence mine = {counted( n )}
	return mine[n]
end function

procedure from_catch()
	try
		throw( 1 )
	catch e
		in_catch( 5 )
	end try
end procedure

procedure from_finally()
	try
		made += 0
	finally
		in_finally( 5 )
	end try
end procedure

procedure guarded_catch()
	try
		throw( 1 )
	catch e
		in_catch( 5 )
	finally
		made += 0
	end try
end procedure

integer errors = 0
try
	from_catch()
catch e1
	errors += 1
end try
check( "from a catch" )
try
	from_finally()
catch e2
	errors += 1
end try
check( "from a finally" )
try
	guarded_catch()
catch e3
	errors += 1
end try
check( "from a catch with a finally" )
test_equal( "errors", 3, errors )

-- a type
type tried( object x )
	sequence mine = {counted( 1 )}
	if equal( x, 7 ) then
		mine = mine[2]
	end if
	return 1
end type

procedure typed( integer n )
	tried t = n
	made += 0 * t
end procedure

procedure by_type()
	try
		typed( 7 )
	catch e
	end try
end procedure
by_type()
check( "a type" )

-- a default parameter
function default_value( integer n = 6 )
	sequence mine = {counted( n )}
	return mine[n]
end function

function with_default( sequence before, integer n = default_value() )
	return n
end function

procedure defaults()
	try
		with_default( {counted( 1 )} )
	catch e
	end try
end procedure
defaults()
check( "a default parameter" )

-- by its routine_id
function by_id( integer n )
	return below_id( n, {counted( n )} )
end function

function below_id( integer n, sequence s )
	sequence mine = {counted( n )} & s
	return mine[n]
end function

procedure indirect()
	try
		call_func( routine_id( "by_id" ), {8} )
	catch e
	end try
end procedure
indirect()
check( "call_func" )

function compare_badly( object a, object b )
	sequence mine = {counted( 1 )}
	return mine[2]
end function

procedure sorting()
	try
		custom_sort( routine_id( "compare_badly" ), {3, 1, 2} )
	catch e
	end try
end procedure
sorting()
check( "custom_sort" )

-- in a task, which has a try of its own
-- (The interpreter can keep a temporary of these two until their next call, so
-- they have none.)
procedure in_task( integer n )
	object mine = counted( n )
	try
		first( n )
	catch e
		errors += 1
	end try
end procedure

procedure tasks()
	try
		atom t = task_create( routine_id( "in_task" ), {9} )
		task_schedule( t, 1 )
		task_yield()
	catch e
	end try
end procedure
errors = 0
tasks()
for i = 1 to 100 do
	if errors then
		exit
	end if
	task_yield()
end for
task_yield()
test_equal( "an error in a task", 1, errors )
check( "a task" )

-- called from C
function from_c( atom n )
	object mine = counted( 1 )
	try
		first( n )
	catch e
		return 5
	end try
	return 6
end function

procedure through_c()
	integer id = define_c_func( "", call_back( routine_id( "from_c" ) ), {C_POINTER}, C_POINTER )
	try
		test_equal( "a call from C", 5, c_func( id, {9} ) )
	catch e
		test_fail( "a call from C" )
	end try
end procedure
through_c()
check( "a call from C" )

-- when a value goes
procedure when_gone( object x )
	try
		first( 9 )
	catch e
	end try
end procedure

procedure releases()
	object mine = delete_routine( {1}, routine_id( "when_gone" ) )
	try
		mine = {counted( 1 )}
		throw( 1 )
	catch e
	end try
end procedure
releases()
check( "a delete routine" )

-- Numbers: some of them get memory only for a moment, where an error can come
function half( object x )
	return x / 2
end function

function numbers( atom a, sequence s, integer at )
	atom sum = 0.5, last_one = a * 1.5
	for i = 1 to length( s ) do
		atom part = s[i] * a
		sum += part + last_one
		last_one = part / 3
		s[i] += sum
	end for
	sum = half( sum ) + last_one
	sequence r = {sum, last_one}
	return r[at] + sum
end function

procedure with_numbers()
	atom good = numbers( 0.25, {1.5, 2.5}, 1 )
	integer caught = 0
	for i = 1 to 50 do
		try
			numbers( 0.25, {1.5, 2.5}, 3 )
		catch e
			caught += 1
		end try
		try
			numbers( 0.25, {1.5, {2.5, 1}}, 1 )
		catch e
			caught += 1
		end try
	end for
	test_equal( "errors between numbers", 100, caught )
	test_equal( "the same number after them", good, numbers( 0.25, {1.5, 2.5}, 1 ) )
end procedure
with_numbers()

function number_with_routine( integer at )
	atom n = delete_routine( 1.5, routine_id( "count" ) )
	made += 1
	atom twice = n
	twice = n * 2.5
	sequence s = {twice}
	return s[at] + n
end function

procedure kept_numbers()
	for i = 1 to 3 do
		try
			number_with_routine( i )
		catch e
		end try
	end for
end procedure
kept_numbers()
check( "a number with a delete routine" )

-- Small routines next to each other, with a try and nothing to let go of. The linker
-- for macOS can make one entry for them all in the table that an error goes by.
function next_one( integer n )
	try
		crash( "%d", n )
	catch e
		return e
	end try
	return 0
end function

function next_two( integer n )
	try
		crash( "%d", n )
	catch e
		return e
	end try
	return 0
end function

function next_three( integer n )
	try
		crash( "%d", n )
	catch e
		return e
	end try
	return 0
end function

function next_four( integer n )
	try
		crash( "%d", n )
	catch e
		return e
	end try
	return 0
end function

procedure neighbours()
	sequence mine = {counted( 1 ), "still here"}
	sequence names = {"next_one", "next_two", "next_three", "next_four"}
	for round = 1 to 5 do
		sequence errors = {next_one( 1 ), next_two( 2 ), next_three( 3 ), next_four( 4 )}
		for i = 1 to length( errors ) do
			test_equal( "a neighbour, the routine", names[i], errors[i]["routine"] )
			test_equal( "a neighbour, the message", sprintf( "%d", i ), errors[i]["message"] )
		end for
	end for
	test_equal( "what the caller has", {{1, 2}, "still here"}, mine )
	test_equal( "nothing has gone yet", 0, gone )
end procedure
neighbours()
check( "neighbours" )

test_report()

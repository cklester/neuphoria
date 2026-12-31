-- inlining tests
include std/unittest.e
integer c
integer d
sequence s

without inline
function short_wo(integer a, integer b)
   return a + b
end function

with inline
function short_wi(integer a, integer b)
   return a + b
end function

-- An inlined call should run faster than an ordinary one. The bodies are tiny
-- so that the call itself is most of the cost (about half). The timing must
-- survive a busy machine: time() can tick as coarsely as 10ms (it uses times()
-- on Unix), so each window starts on a tick, and the best of several windows,
-- taken in turn, drops the ones the scheduler interrupted.
without inline
integer sink

function count_wo( atom duration )
	atom t = time()
	while time() = t do
	end while
	atom e = time() + duration
	integer n = 0
	while time() < e do
		for i = 1 to 100 do
			sink = short_wo( i, 1 )
		end for
		n += 1
	end while
	return n
end function

function count_wi( atom duration )
	atom t = time()
	while time() = t do
	end while
	atom e = time() + duration
	integer n = 0
	while time() < e do
		for i = 1 to 100 do
			sink = short_wi( i, 1 )
		end for
		n += 1
	end while
	return n
end function

test_equal( "not inlined function result", 5, short_wo( 2, 3 ) )
test_equal( "inlined function result", 5, short_wi( 2, 3 ) )

ifdef EC then
	-- the compiler may inline on its own when translated
	test_pass( "inlined functions ran" )
elsedef
	c = 0
	d = 0
	for round = 1 to 5 do
		integer n = count_wo( 0.05 )
		if n > c then
			c = n
		end if
		n = count_wi( 0.05 )
		if n > d then
			d = n
		end if
	end for
	-- The number of executions of 'with out' should be less than 'with'.
	test_true(sprintf("inline %d < %d", {c,d}), c < d)
end ifdef

with inline

function set( sequence s, object v )
	s[1] = v
	return s
end function
s = {1}
s = set( s, 2 )
test_equal( "parameter assigned and return value", 2, s[1] )

with inline 50
function return_literal( object o )
	if sequence(o) then
		return 2
	end if
	if o > 3 then
		return 3
	end if
	return 1
end function

test_equal( "return literal {}", 2, return_literal( {} ) )
test_equal( "return literal 0", 1, return_literal( 0 ) )
test_equal( "return literal 4", 3, return_literal( 4 ) )

without inline

function baz( fwdtype b )
	return b
end function


procedure foo( integer bar )
	if bar = 1 then
	else
		fwdtype f = {123}
		f = baz( f )
	end if
	
end procedure

type fwdtype( sequence f )
	return sequence(f)
end type
foo(1)
test_pass( "shift when pc = addr" )

with inline
function int_switch( integer i )
	switch i with fallthru do
		case 1 then
			return 1
		case 2 then
			return 2
		case else
			return 0
	end switch
end function

procedure test_inline_switch_jumps()
	sequence s = {0,1,2}
	
	for i = 0 to 2 do
		test_equal( sprintf( "inlined int switch with known int #%d", i), i, int_switch( i ) )
		test_equal( sprintf( "inlined switch with unknown int #%d", i ), i, int_switch( s[i+1] ) )
	end for

end procedure
test_inline_switch_jumps()

function const_init( integer x )
	if x = 0 then
		return 0
	else
		return x * x
	end if
end function

constant
	ZERO_INIT = const_init( 0 ),
	ONE_INIT  = const_init( 1 ),
	TWO_INIT  = const_init( 2 )
test_equal( "inlined const init 0", 0, ZERO_INIT )
test_equal( "inlined const init 1", 1, ONE_INIT )
test_equal( "inlined const init 2", 4, TWO_INIT )

without inline
procedure test_it_here( object o, object control )
	test_equal( "RIGHT_BRACE_N with same temp at multiple places", control, o )
end procedure


with inline
procedure inline_this(object o, object control )
	test_it_here( {o, o, o}, control)
end procedure

procedure test( object o, object control )
	inline_this( o, control )
end procedure

object mult_temp = {1}
test( mult_temp[1], repeat( mult_temp[1], 3 ) )

-- short_one() and has_try() are inlined at the end, as they use names that come later. The
-- code of the first must not take the place of the second.
integer some_number = 5
function short_one(atom a)
	integer b = COMES_LATER
	return {b}
end function
function has_try(string text)
	object got = short_one(2)
	for each in {some_number, comes_later} do
		try
		catch e
		end try
	end for
	return text & "!"
end function
function calls_both()
	return has_try("hello")
end function
function comes_later(object x)
	return x
end function
constant COMES_LATER = 3
test_equal("inlined at the end, with a try", "hello!", calls_both())

test_report()

namespace defparams

include std/unittest.e

sequence s s={1,2,3}

function f(object x)
return x
end function

function incr(object x,integer n=f(9))
return x+n
end function

function incr2(object x,integer n=length(s))
return x+n
end function

integer n1
n1=3
integer n0
n0=n1

function mul2(integer x,integer y)
return x*y
end function

function mul3(integer p=n0,object x,object y=incr(s))
return x*y+p
end function

function foo( object a=10, object b=20, object c=30, object d = 40 )
	return a & b & c & d
end function

function foo2( object a=10, object b=0)
	return a & b 
end function

function foo3( object a=10, object b=20)
	return a & b 
end function

test_equal("2nd arg defaulted to function", 13, incr(4))
test_equal("No defaults", 7, incr(2,5))
test_equal("2nd arg defaulted to builtin", 1, incr2(-2))
test_equal("1st arg defaulted, but explicit",14,mul3(2,3,4))
test_equal("1st arg defaulted,functional defaulted arg explicit",9,mul3(,2,3))
test_equal("Recursive defaulting",{32,35,38},mul3(2,3))
test_equal("- - - -", {10,20,30,40}, foo() )
test_equal("1 - - -", {1,20,30,40}, foo(1) )
test_equal("1 - 1 -", {1,20,1,40}, foo(1,,1) )
test_equal("1 ? 1 -", {1,20,1,40}, foo(1,?,1) )
test_equal("1 ? 1 ?", {1,20,1,40}, foo(1,?,1,?) )
test_equal("- - - 1", {10,20,30,1}, foo(,,,1) )
test_equal("? ? ? 1", {10,20,30,1}, foo(?,?,?,1) )
test_equal("1 - - -21", {1,20,30,-21}, foo(1,,,-21) )
test_equal("1 1 1 1", {1,1,1,1}, foo(1,1,1,1) )
test_equal(", , , ,", {10,20,30,40}, foo(,,,) )
test_equal("? ? ? ?", {10,20,30,40}, foo(?,?,?,?) )
test_equal("1 , , ,", {1,20,30,40}, foo(1,,,) )
test_equal("1 ? ? ?", {1,20,30,40}, foo(1,?,?,?) )
test_equal("1 ? - ?", {1,20,30,40}, foo(1,?,,?) )

test_equal("foo2(, 1)", {10,1}, foo2(,1) )
test_equal("foo2(, -1)", {10,-1}, foo2(,-1) )
test_equal("foo2(1,)", {1,0}, foo2(1) )
test_equal("foo2(-1,)", {-1,0}, foo2(-1) )

test_equal("foo3(, 1)", {10,1}, foo3(,1) )
test_equal("foo3(, -1)", {10,-1}, foo3(,-1) )
test_equal("foo3(1,)", {1,20}, foo3(1) )
test_equal("foo3(-1,)", {-1,20}, foo3(-1) )


test_equal("default call as part of compound expression", 2, mul2(1,1) + mul2(1,1) )

include std/sequence.e
function find2(object x,sequence s,integer from=1,integer upto=length(s))
	s=head(s,upto)
	if from=1 then
		return find(x,s)
	else
		return upto
	end if
end function
test_equal("Use parameters of function to set default values #1",3,find2('h',"John Doe"))
test_equal("Use parameters of function to set default values #2",8,find2('h',"John Doe",2))

function f1(sequence s0=s)
	return length(s0)
end function

function f2(sequence s,integer n=f1())
	return n
end function
test_equal("Indirect reference to parameter",5,f2("abcde"))

include unknown_defparm.e
test_equal("Default parameter relays knwn symbols #1", 3, unk_foo())

function nested_functions_in_default_param( sequence a, sequence b = repeat(a,(length(a)))) 
	return { a, b }
end function
test_equal( "nested functions in default parameters",{"ab" ,{"ab","ab" }} , nested_functions_in_default_param("ab"))

s = "abc"
function t_563( sequence a = s )
	return a
end function

include defparam1.e
procedure test_563()
	sequence s = "def"
	test_equal( "resolve default parameter in its parsing context", defparams:s, t_563() )
	test_equal( "resolve default parameters as forward references from their parsing contexts",
				3, defparams() )
end procedure
test_563()

-- ticket 977: the defaults call routines that are public in defparam2.e,
-- which this file does not include, with constants local to defparam1.e
test_equal( "default calls a routine from another file with constant arguments #977",
			{ 2, 3 }, defparams_977() )

-- a default that uses another parameter, when the argument is an expression
function third_of(sequence a, atom p = a[3])
	return {length(a), p}
end function
function two_of(sequence a, atom p = a[3], object q = a[4])
	return {length(a), p, q}
end function
function nested_of(sequence a, object p = a[1][2], sequence q = a[2..3], atom r = a[$])
	return {length(a), p, q, r}
end function
function of_both(sequence a, sequence b = a & 9, atom p = a[1] + b[$])
	return {length(a), b, p}
end function
sequence dp = {1.5, 2.5, 3.5, 4.5}
for i = 1 to 3 do -- (the second time round finds values that the first left)
	test_equal("subscript of a variable", {4, 3.5}, third_of(dp))
	test_equal("subscript of an expression", {5, 3.5}, third_of(dp & i))
	test_equal("two subscripts of an expression", {5, 3.5, 4.5}, two_of(dp & i))
	test_equal("two subscripts of a literal", {4, 3, 4}, two_of({1, 2, 3, 4}))
	test_equal("two subscripts, one given", {5, 3.5, 7}, two_of(dp & i, , 7))
	test_equal("a slice and a nested subscript", {5, 8.5, {2.5, 3.5}, i}, nested_of({{i, 8.5}} & dp[2..4] & i))
	test_equal("a default of a default", {4, {i + 0.5, 1, 2, 3, 9}, i + 9.5}, of_both((i + 0.5) & {1, 2, 3}))
	test_equal("a call in a call", {7, 5, 1}, two_of(two_of(dp & i) & {1, 2, 3, 4}, 5, 1))
end for

test_report()


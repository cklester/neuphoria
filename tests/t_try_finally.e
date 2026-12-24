-- try ... finally

include std/unittest.e
include std/text.e
include std/task.e
include std/error.e

sequence log = ""
procedure l(sequence s) log &= s & ' ' end procedure
procedure t(sequence name, sequence want)
	test_equal( name, want, trim_tail( log ) )
	log = ""
end procedure
function sub(sequence s, integer i) return s[i] end function

function f1(integer k)
	sequence big = repeat({1.5, "x"}, 3)
	try
		l("a")
		if k = 1 then return big & k end if
		if k = 2 then ? sub(big, 9) end if
		l("b")
	catch e
		l("c")
		if k = 2 then return {e["value"], big} end if
	finally
		l("f")
	end try
	l("z")
	return 0
end function
function f2(integer k)  -- no catch
	try
		if k = 1 then return {k + 0.5} end if
		if k = 2 then throw({"boom", 2.5}) end if
	finally
		l("f" & '0' + k)
	end try
	return "end"
end function
function f3(integer k) -- error in the catch, and nested
	try
		try
			throw("one")
		catch e
			l(e["value"])
			if k then throw("two") end if
		finally
			l("in")
		end try
		l("after")
	catch e2
		l(e2["value"])
	finally
		l("out")
	end try
	return k
end function
function f4() -- return through several
	try
		try
			try
				return repeat("abc", 3)
			finally
				l("1")
			end try
		catch e
			l("no")
		end try
	finally
		l("3")
	end try
	return 0
end function
function f5() -- an error in the finally replaces the return
	try
		return "lost"
	finally
		l("f")
		throw("late")
	end try
end function
procedure p1(integer k)
	try
		if k then return end if
		l("p")
	finally
		l("f")
	end try
	l("q")
end procedure
procedure loops()
	for i = 1 to 5 do
		try
			if i = 2 then continue end if
			if i = 4 then exit end if
			l("t" & '0' + i)
		finally
			l("f" & '0' + i)
		end try
		l("e" & '0' + i)
	end for
	t("for", "t1 f1 e1 f2 t3 f3 e3 f4")
	integer w = 0
	while w < 4 do
		w += 1
		sequence q = repeat(w, 3)
		try
			if w = 1 then continue end if
			throw(q)
		catch e
			sequence u = e["value"] & 1.5
			if w = 2 then continue end if
			if w = 3 then exit end if
			l("x")
		finally
			l("w" & '0' + w)
		end try
		l("y")
	end while
	t("while", "w1 w2 w3")
	integer again = 0
	for i = 1 to 2 do
		try
			again += 1
			if again = 1 then retry end if
			l("r" & '0' + again)
		finally
			l("f")
		end try
	end for
	t("retry", "f r2 f r3 f")
	loop do
		again += 1
		try
			if again > 5 then exit end if
			if again = 5 then continue end if
			l("n")
		finally
			l("f")
		end try
		until 0
	end loop
	t("loop", "n f f f")
	for i = 1 to 2 label "outer" do
		for j = 1 to 3 do
			try
				try
					if j = 2 then continue "outer" end if
				finally
					l("i")
				end try
				l("j")
			finally
				l("o")
			end try
		end for
	end for
	t("outer", "i j o i o i j o i o")
	for i = 1 to 3 do
		switch i do
			case 1 then
				try
					break
				finally
					l("s1")
				end try
				l("no")
			case 2 then
				if 1 then
					try
						if i = 2 then break 2 end if
					finally
						l("s2")
					end try
					l("no")
				end if
				l("no")
			case else
				l("s3")
		end switch
	end for
	t("switch", "s1 s2 no s3")
	map m = {"a" => 1, "b" => {2.5}}
	for k => v in m do
		try
			if equal(k, "a") then continue end if
			l(k)
			exit
		finally
			l("m")
		end try
	end for
	t("map loop", "m b m")
end procedure
function thrown(integer id, sequence args)
	try
		object r = call_func(id, args)
		return {0, r}
	catch e
		return {1, e["value"]}
	end try
end function
function rec(integer d)
	try
		if d = 0 then throw("deep") end if
		return rec(d - 1) & d
	finally
		l("r" & '0' + d)
	end try
	return 0
end function
function var_in_finally(integer k)
	object kept = {k, 1.5}
	try
		sequence inner = {kept, kept}
		kept = {inner, k}
		if k then return kept end if
	finally
		sequence s = {}
		for i = 1 to 3 do
			if i = 2 then continue end if
			s &= i
			while 1 do exit end while
		end for
		try
			throw(s)
		catch e
			kept = e["value"]
		end try
	end try
	return kept
end function
for pass = 1 to 2 do
	object r = f1(0) t("f1 0", "a b f z")
	r = f1(1) t("f1 1", "a f") test_equal( "result", repeat({1.5, "x"}, 3) & 1, r )
	r = f1(2) t("f1 2", "a c f") test_equal( "result", repeat({1.5, "x"}, 3), r[2] )
	r = f2(0) t("f2 0", "f0") test_equal( "result", "end", r )
	r = f2(1) t("f2 1", "f1") test_equal( "result", {1.5}, r )
	r = thrown(routine_id("f2"), {2}) t("f2 2", "f2") test_equal( "result", {1, {"boom", 2.5}}, r )
	r = f3(0) t("f3 0", "one in after out")
	r = f3(1) t("f3 1", "one in two out")
	r = f4() t("f4", "1 3") test_equal( "result", repeat("abc", 3), r )
	r = thrown(routine_id("f5"), {}) t("f5", "f") test_equal( "result", {1, "late"}, r )
	p1(0) t("p1 0", "p f q")
	p1(1) t("p1 1", "f")
	loops()
	r = thrown(routine_id("rec"), {3}) t("rec", "r0 r1 r2 r3") test_equal( "result", {1, "deep"}, r )
	r = var_in_finally(1) test_equal( "result", {{{1,1.5},{1,1.5}},1}, r )
	r = var_in_finally(0) test_equal( "result", {1,3}, r )
	try
		sequence top = {pass, 2.5}
		if remainder(pass, 2) then throw(top) end if
		l("T")
	catch e
		l("C")
	finally
		l("F")
	end try
	if remainder(pass, 2) then t("top", "C F") else t("top", "T F") end if
end for

function in_loops( integer where )
	for i = 1.5 to 9.5 do
		sequence kept = {i, "abc"}
		try
			for j = i to 20 by 0.5 do
				sequence inner = {j, kept}
				for k => v in {"a" => inner, "b" => 2.5} do
					if where = 1 and j > 2 then
						return {i, j, k, v}
					elsif where = 2 and i > 2 and j > 3 then
						throw( {i, j, k} )
					end if
				end for
			end for
		catch e
			if i > 3 then
				return {e["value"], kept}
			end if
		finally
			kept = {}
			l( "f" )
		end try
	end for
	return 0
end function
test_equal( "return from loops", {1.5, 2.5, "a", {2.5, {1.5, "abc"}}}, in_loops( 1 ) )
t( "return from loops", "f" )
test_equal( "throw from loops", {{3.5, 3.5, "a"}, {3.5, "abc"}}, in_loops( 2 ) )
t( "throw from loops", "f f f" )
test_equal( "no return from loops", 0, in_loops( 3 ) )
t( "no return from loops", "f f f f f f f f f" )

-- other tasks run while a finally waits
procedure other( integer n )
	try
		task_yield()
		if n = 2 then
			throw( "task" )
		end if
	catch e
		l( e["value"] )
	finally
		task_yield()
		l( "t" & '0' + n )
	end try
end procedure
for n = 1 to 3 do
	task_schedule( task_create( routine_id( "other" ), {n} ), 1 )
end for
try
	throw( "main" )
catch e
	task_yield()
finally
	for n = 1 to 10 do
		task_yield()
	end for
	l( "end" )
end try
test_true( "tasks", match( "t1 ", log ) and match( "t2 ", log ) and match( "t3 ", log ) and match( "task ", log ) )
test_equal( "tasks, the end", "end ", log[$-3..$] )
log = ""

-- the error that goes on is the original one
function broken( sequence s, integer i )
	return s[i]
end function
procedure with_cleanup()
	try
		? broken( "abc", 7 )
	finally
		l( "cleanup" )
	end try
end procedure
try
	with_cleanup()
catch e
	test_equal( "message", "subscript value 7 is out of bounds, reading from a sequence of length 3", e["message"] )
	test_equal( "routine", "with_cleanup", e["stack"][length( e["stack"] ) - 1]["routine"] )
end try
t( "cleanup", "cleanup" )

-- a goto may stay inside
procedure jump()
	try
		goto "there"
		l( "no" )
		label "there"
		l( "yes" )
	finally
		l( "f" )
	end try
end procedure
jump()
t( "goto", "yes f" )

integer finally = 3 -- not reserved
finally += 1
test_equal( "finally is not reserved", 4, finally )

test_report()

include std/stack.e as s
include std/unittest.e

stack sk

--
-- FIFO testing
--

sk = s:new(s:FIFO)

test_true("FIFO new() #1", stack(sk))
test_true("FIFO is_empty() #1", s:is_empty(sk))

s:push(sk, 10)
s:push(sk, 20)
s:push(sk, 30)

test_equal("FIFO top()", 10, s:top(sk))
test_equal("FIFO size()", 3, s:size(sk))
test_equal("FIFO at() #1", 30, s:at(sk, 0))
test_equal("FIFO at() #2", 30, s:at(sk, 3))
test_equal("FIFO at() #3", 20, s:at(sk, -1))
test_equal("FIFO at() #4", 20, s:at(sk, 2))
test_equal("FIFO at() #5", 10, s:at(sk, -2))
test_equal("FIFO at() #6", 10, s:at(sk, 1))

s:swap(sk)
test_equal("FIFO swap() #1", 20, s:peek_top(sk, 1))
test_equal("FIFO swap() #2", 10, s:peek_top(sk, 2))

s:swap(sk)
test_equal("FIFO swap() #3", 10, s:peek_top(sk, 1))
test_equal("FIFO swap() #4", 20, s:peek_top(sk, 2))

s:dup(sk)
test_equal("FIFO dup() #1", 10, s:peek_top(sk, 1))
test_equal("FIFO dup() #2", 10, s:peek_top(sk, 2))

test_false("FIFO is_empty() #1", s:is_empty(sk))

s:set(sk, 90, 1)
s:set(sk, "", 2)

test_equal("FIFO pop() #1", 90, s:pop(sk))
test_equal("FIFO pop() #2", 3, s:size(sk))
test_equal("FIFO pop() #3", "", s:pop(sk))
test_equal("FIFO pop() #4", 2, s:size(sk))
test_equal("FIFO pop() #5", 20, s:pop(sk))
test_equal("FIFO pop() #6", 1, s:size(sk))
test_equal("FIFO pop() #7", 30, s:pop(sk))
test_equal("FIFO pop() #8", 0, s:size(sk))

s:clear(sk)
test_equal("FIFO clear()", 0, s:size(sk))
test_true("is_empty() #2", s:is_empty(sk))

delete(sk)
test_pass("FIFO delete")

--
-- FILO testing
--

sk = s:new(s:FILO)
test_true("FILO new()", stack(sk))
test_true("FILO is_empty() #1", s:is_empty(sk))

s:push(sk, 10)
s:push(sk, 20)
s:push(sk, 30)

test_false("FILO is_empty() #2", s:is_empty(sk))
test_equal("FILO size() #1", 3, s:size(sk))
test_equal("FILO at() #1", 30, s:peek_top(sk, 1))
test_equal("FILO at() #2", 20, s:peek_top(sk, 2))
test_equal("FILO at() #3", 10, s:peek_top(sk, 3))
test_equal("FILO top() #1", 30, s:top(sk))

test_equal("FILO pop() #1", 30, s:pop(sk))
test_equal("FILO size() after pop() #1", 2, s:size(sk))
test_equal("FILO top() after pop() #1", 20, s:top(sk))

test_equal("FILO pop() #2", 20, s:pop(sk))
test_equal("FILO size() after pop() #2", 1, s:size(sk))
test_equal("FILO top() after pop() #2", 10, s:top(sk))

s:clear(sk)
test_equal("FILO clear()", 0, s:size(sk))
test_true("FILO is_empty() #3", s:is_empty(sk))

s:push(sk, {10,20})
test_equal("FILO push sequence #1 size()", 1, s:size(sk))
test_equal("FILO push sequence #1 top()", {10,20}, s:top(sk))

s:push(sk, {30,40})
test_equal("FILO push sequence #2 size()", 2, s:size(sk))
test_equal("FILO push sequence #2 top()", {30,40}, s:top(sk))

s:dup(sk)
test_equal("FILO dup sequence #1 size()", 3, s:size(sk))
test_equal("FILO dup sequence #1 top()", {30,40}, s:peek_top(sk,1))
test_equal("FILO dup sequence #1 at(-1)", {30,40}, s:peek_top(sk, 2))

test_equal("FILO at #1", {30,40}, s:peek_top(sk, 1))
test_equal("FILO at #3", {30,40}, s:peek_top(sk, 2))
test_equal("FILO at #2", {10,20}, s:peek_top(sk, 3))

s:set(sk, 90, 1)
test_equal("FILO set #1", 90, s:peek_top(sk, 1))

s:set(sk, "", 2)
test_equal("FILO set #2", "", s:peek_top(sk, 2))

s:set( sk, "from the end", -1 )
test_equal("FILO set #3 -1 from the end", "from the end", s:peek_end(sk, 2 ) )

s:set( sk, "last", 0 )
test_equal("FILE set #4 0 frmo the end", "last", s:last(sk) )

delete(sk)
test_pass("FILO delete")

-- peek_end counts from the other end than peek_top
sk = s:new(s:FILO)
stack fifo = s:new(s:FIFO)
for i = 1 to 3 do
	s:push(sk, i)
	s:push(fifo, i)
end for
test_equal("FILO peek_end", {1, 2, 3}, {s:peek_end(sk), s:peek_end(sk, 2), s:peek_end(sk, 3)})
test_equal("FIFO peek_end", {3, 2, 1}, {s:peek_end(fifo), s:peek_end(fifo, 2), s:peek_end(fifo, 3)})
test_equal("pop from the middle", {2, 3, 1, 0}, {s:pop(sk, 2), s:pop(sk), s:pop(sk), s:size(sk)})

integer refused = 0
try object o = s:pop(fifo, 0) catch e refused += 1 end try
try object o = s:pop(fifo, 4) catch e refused += 1 end try
try object o = s:peek_top(fifo, 0) catch e refused += 1 end try
try object o = s:peek_end(fifo, 0) catch e refused += 1 end try
try object o = s:pop(sk) catch e refused += 1 end try
test_equal("places that are not there", 5, refused)
test_equal("nothing was taken", {3, 1}, {s:size(fifo), s:top(fifo)})

for i = 1 to 1000 do
	s:push(sk, {i})
	s:push(fifo, {i})
end for
integer in_order = 1
for i = 1 to 3 do
	in_order = in_order and s:pop(fifo) = i
end for
for i = 1 to 1000 do
	if not equal(s:pop(sk), {1001 - i}) or not equal(s:pop(fifo), {i}) then
		in_order = 0
	end if
end for
test_true("many in and out", in_order)

integer wrong_kind = 0
try
	stack:new(3)
catch problem
	wrong_kind = 1
end try
test_true("new() of no kind", wrong_kind)

test_report()

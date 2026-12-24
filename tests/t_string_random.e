include std/unittest.e
include std/rand.e
-- random operations on a text, against the same ones on a list of the same characters
set_rand(12345)
integer bad = 0
function letter(integer w)
	switch w do
		case 1 then return rand(255)
		case 2 then return rand(#D000)
		case 3 then return #1F600 + rand(50)
		case 4 then return -rand(5)
		case 5 then return rand(100) / 8
		case else return 96 + rand(26)
	end switch
end function
function some(integer n, integer kind)
	sequence r = ""
	if kind then r = {} end if
	for i = 1 to n do r &= 96 + rand(26) end for
	return r
end function
sequence a = "start", b = {'s','t','a','r','t'}, held = a, held2 = b
for step = 1 to 30000 do
	integer op = rand(16), n = length(a), i = rand(n + 1), j = rand(n + 1), w = rand(400)
	object c = letter(w)
	if n > 60 then a = a[1..20] b = b[1..20] n = 20 end if
	if i > n then i = n end if
	if j > n then j = n end if
	switch op do
		case 1 then a &= c b &= c
		case 2 then a = c & a b = c & b
		case 3 then if n then a[i] = c b[i] = c end if
		case 4 then if i <= j and i then a = a[i..j] b = b[i..j] end if
		case 5 then a = append(a, c) b = append(b, c)
		case 6 then sequence s = some(rand(5), rand(2) = 1) a &= s b &= s
		case 7 then if n then a = remove(a, i) b = remove(b, i) end if
		case 8 then a = insert(a, c, i + 1) b = insert(b, c, i + 1)
		case 9 then sequence s = some(rand(5), rand(2) = 1) a = splice(a, s, i) b = splice(b, s, i)
		case 10 then if i <= j and i then a[i..j] = c b[i..j] = c end if
		case 11 then a = head(a, i) b = head(b, i) a &= "xyz" b &= "xyz"
		case 12 then a = tail(a, j) b = tail(b, j)
		case 13 then if n then a[i] += 1 b[i] += 1 end if
		case 14 then held = a held2 = b
		case 15 then if rand(4) = 1 then a = held b = held2 end if
		case 16 then if i <= j and i then a = replace(a, "RS", i, j) b = replace(b, "RS", i, j) end if
	end switch
	if rand(300) = 1 then a = "again" b = {'a','g','a','i','n'} end if
	if not equal(a, b) or length(a) != length(b) or compare(b, a) or find(c, a) != find(c, b)
	or (length(a) and not equal(a[$], b[$])) then
		printf(1, "step %d op %d\n", {step, op}) ? a ? b bad += 1
		if bad > 5 then exit end if
	end if
	for k = 1 to length(a) do
		if not equal(a[k], b[k]) then printf(1, "element %d after op %d\n", {k, op}) bad += 1 exit end if
		if not integer(a[k]) and string(a) then puts(1, "a string with a fraction\n") bad += 1 exit end if
	end for
end for
test_equal( "a text always equals the list of its characters", 0, bad )

-- the same operations on ordinary lists: inserting after a slice once wrote past the end
sequence q = {'s','t','a','r','t'}, h = q
for step = 1 to 100000 do
	integer op = rand(8), n = length(q), i = rand(n + 1), j = rand(n + 1)
	if n > 60 then q = q[1..20] n = 20 end if
	if i > n then i = n end if
	if j > n then j = n end if
	switch op do
		case 1 then q = step & q
		case 2 then q &= step
		case 3 then if i and i <= j then q = q[i..j] end if
		case 4 then q = insert(q, step, i + 1)
		case 5 then q = splice(q, {3, 4}, i)
		case 6 then q = tail(q, j)
		case 7 then h = q
		case 8 then if rand(4) = 1 then q = h end if
	end switch
	if rand(300) = 1 then q = {1.5, 2} end if
end for
test_pass( "ordinary lists" )

test_report()

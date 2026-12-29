-- Records, and sequences of them, that are known to be right are not checked again by the
-- routine that gets them. All others still are.
include std/unittest.e
include std/text.e
include std/search.e

record person
	string name
	integer age = 0
end record

function thing(object x) -- so that nothing is known of the value
	return x
end function

sequence of person people = {person(name => "Ann", age => 5), person(name => "Bob")}
sequence bad = thing({person(name => "Ann"), 5})
person ann = person(name => "Ann", age => 7)
integer wrong = 0, dummy

-- called before they are there
function early(sequence of person all, object other)
	return later(all, 1) + later(people, 2)
end function
function early_bad(object x)
	return later(x, 1)
end function
function later(sequence of person all, integer i)
	integer result = all[i].age
	for k = 1 to 2 do
		result += k
	end for
	return result - 3
end function

function small(sequence of person all, integer i = 1)
	return all[i].age
end function
function age_of(person p)
	return p.age
end function
function two(integer a, sequence of person x, string t, person p = person(name => "Def", age => 9))
	return a + length(x) + length(t) + p.age
end function
function depth(sequence of person all, integer n)
	if n = 0 then
		return length(all)
	end if
	return depth(all, n - 1) + depth(all[1..1], 0)
end function
function change(sequence of person all)
	all[1].age = 99
	all = append(all, ann)
	return small(all) + length(all)
end function
procedure keep(sequence of person all, person p)
	dummy = all[1].age + p.age
end procedure

test_equal("known", {5, 5, 7}, {later(people, 1), small(people), age_of(ann)})
test_equal("a new one", {4, 3}, {small({person(name => "x", age => 4)}), age_of(person(name => "x", age => 3))})
test_equal("before the declaration", 5, early(people, 0))
test_equal("other arguments", {1 + 2 + 3 + 9, 1 + 0 + 3 + 7}, {two(1, people, "abc"), two(1, {}, "abc", ann)})
test_equal("with names", 1 + 2 + 3 + 7, two(p => ann, t => "abc", x => people, a => 1))
test_equal("itself", 5, depth(people, 3))
test_equal("a changed parameter", {99 + 3, 5, 2}, {change(people), people[1].age, length(people)})
keep(people, ann)
test_equal("a procedure", 12, dummy)
test_equal("elements", {5, 0}, {age_of(people[1]), age_of(people[$])})
integer total = 0
for p in people do
	total += age_of(p) + small(people)
end for
test_equal("in a loop", 15, total)
test_equal("a call in a call", 5 + 2, two(small(people), append(people, ann), "", person(name => "a", age => -1)))
test_equal("by number", {5, 7}, {call_func(routine_id("small"), {people, 1}), call_func(routine_id("age_of"), {ann})})

-- A field of this type counts how often a record is looked at
integer looks = 0
type counted(integer x)
	looks += 1
	return x >= 0
end type
record box
	counted size = 0
end record
function first_size(sequence of box all)
	integer result = all[1].size
	for i = 1 to 2 do
		result += i
	end for
	return result - 3
end function
function size_of(box b)
	return b.size
end function
function both(sequence of box all, box b)
	return all[1].size + b.size
end function
sequence of box boxes = {box(size => 1), box(size => 2), box(size => 3)}
box one = box(size => 4)
function looks_for(sequence name, object plain_boxes)
	looks = 0
	integer result
	switch name do
		case "known" then result = first_size(boxes)
		case "plain" then result = first_size(plain_boxes)
		case "one" then result = size_of(one)
		case "both" then result = both(boxes, one)
		case "half" then result = both(boxes, plain_boxes[1])
	end switch
	return {result, looks}
end function
ifdef not EUC then -- (a translated program looks at the records if the type of a field does more than look)
test_equal("known: no looks", {1, 0}, looks_for("known", 0))
test_equal("plain: each of them", {1, 3}, looks_for("plain", thing(boxes)))
test_equal("one record: no looks", {4, 0}, looks_for("one", 0))
test_equal("both known: no looks", {5, 0}, looks_for("both", 0))
test_equal("one of them is not known: all are looked at", {2, 4}, looks_for("half", thing(boxes)))
end ifdef

-- what is not known to be right is found, also between calls with what is
-- (a translated program does not look at whole records)
ifdef not EUC then
	function caught(integer which, object x)
		try
			switch which do
				case 1 then dummy = later(x, 1)
				case 2 then dummy = small(x)
				case 3 then dummy = age_of(x)
				case 4 then dummy = early_bad(x)
				case 5 then dummy = two(1, people, "", x)
				case 6 then dummy = two(1, x, "", ann)
				case 7 then dummy = two(small(people), thing(x), "", ann)
				case 8 then dummy = small(people) + small(x) + small(people)
				case 9 then keep(people, x)
				case 10 then keep(x, ann)
				case 11 then dummy = call_func(routine_id("small"), {x, 1})
				case 12 then dummy = small(append(people, x))
				case 13 then dummy = small(people & x)
				case 14 then dummy = two(p => ann, t => "abc", x => x, a => 1)
				case 15 then dummy = depth(x, 2)
				case 16 then dummy = two(x, people, "", ann)
				case 17 then dummy = age_of(people)
			end switch
		catch e
			return e.message
		end try
		return "nothing"
	end function
	for round = 1 to 2 do
		for i = 1 to 15 do
			object x = bad
			if find(i, {3, 5, 9, 12}) then
				x = 5
			end if
			test_true("not known: " & sprintf("%d", i), match("person", caught(i, x)) and match("type_check", caught(i, x)))
			test_equal("known after that", 5, small(people))
		end for
	end for
	test_true("the other arguments", match("type_check", caught(16, "a")))
	test_true("a sequence for a record", match("type_check", caught(17, 0)))

	-- an error that was caught leaves the wrong value in the variable
	sequence of person broken = {}
	person broken_one = ann
	function broken_call(integer which)
		try
			switch which do
				case 1 then return later(broken, 1)
				case 2 then return small(broken)
				case 3 then return age_of(broken_one)
			end switch
		catch e
			return e.message
		end try
		return "nothing"
	end function
	try
		broken = bad
	catch e
	end try
	try
		broken_one = thing(5)
	catch e
	end try
	for i = 1 to 3 do
		test_true("after an error " & sprintf("%d", i), match("type_check", broken_call(i)))
	end for
	test_equal("the right ones still work", {5, 5, 7}, {later(people, 1), small(people), age_of(ann)})
	broken = people
	broken_one = ann
	test_equal("and so do these again", {5, 5, 7}, {broken_call(1), broken_call(2), broken_call(3)})
end ifdef

-- tasks that are in the same routine
integer tasks_sum = 0
procedure work(sequence of person all, person p, integer n)
	for i = 1 to n do
		task_yield()
		tasks_sum += all[1].age + p.age
	end for
end procedure
procedure start(sequence of person all, integer n)
	work(all, all[1], n)
end procedure
atom t1 = task_create(routine_id("start"), {people, 3}),
	t2 = task_create(routine_id("start"), {{ann}, 2})
task_schedule(t1, 1)
task_schedule(t2, 1)
while length(task_list()) > 1 do
	task_yield()
end while
test_equal("tasks", 3 * 10 + 2 * 14, tasks_sum)

test_report()

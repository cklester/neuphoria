-- a run-time error says in which file, line and routine it is, and which calls
-- led to it. The program runs itself, once for each error.
include std/cmdline.e
include std/error.e
include std/filesys.e
include std/io.e
include std/machine.e
include std/os.e
include std/search.e
include std/sort.e
include std/text.e
include std/unittest.e

sequence cmd = command_line()

-- What is short here is meant to be short: the interpreter puts such routines in
-- the one that calls them, and the C compiler does that too.
function third(sequence s)
	return s[3] -- place: third
end function

procedure show(sequence s)
	puts(1, "it is " & sprint(third(s))) -- place: show
end procedure

function first_of(sequence s)
	return third(s) + 1 -- place: first_of
end function

function deep(integer n, sequence s)
	if n = 0 then
		return s[9] -- place: deep
	end if
	return deep(n - 1, s) + 1 -- place: deeper
end function

function part(atom a, atom b)
	return a / b -- place: part
end function

function get_key(map m, object key)
	return m[key] -- place: get_key
end function

procedure use_unset()
	sequence unset
	if length(cmd) > 1000 then
		unset = ""
	end if
	puts(1, unset) -- place: use_unset
end procedure

procedure wrong_type(object x)
	integer i
	i = x -- place: wrong_type
	? i
end procedure

type small(integer x)
	return x < 10
end type

procedure own_type(small a) -- place: own_type
	? a
end procedure

function compare_them(object a, object b)
	return compare(a[9], b) -- place: compare_them
end function

procedure own_error(integer n)
	crash("own error %d", n) -- place: own_error
end procedure

procedure in_task(sequence s)
	s[4] = 1 -- place: in_task
	? s
end procedure

procedure after_many_lines(object x)
	sequence s = "abc"
	for i = 1 to 3 do

		if i = 2 then
			s &= sprintf("%d", i)
			-- a comment, and a statement of more than one line
			s = repeat(s, x) &
				s
		end if

	end for -- place: after_many_lines -4
	? s
end procedure

procedure bad_address(atom where)
	poke(where, 1) -- place: bad_address
	puts(1, "still here")
end procedure

function without_end(integer n)
	integer x = without_end(n + 1) -- place: without_end
	return x + n
end function

function again(sequence s)
	object x = 0
	try
		x = third(s) -- place: again
	catch e
		return e
	end try
	return x
end function

switch cmd[$] do
	case "--subscript" then
		show({1, 2}) -- place: main subscript
	case "--two" then
		? first_of({1, 2}) -- place: main two
	case "--deep" then
		? deep(3, {1, 2}) -- place: main deep
	case "--divide" then
		? part(1, length(cmd[$]) - 8) -- place: main divide
	case "--key" then
		? get_key({"a" => 1}, "b") -- place: main key
	case "--unset" then
		use_unset() -- place: main unset
	case "--type" then
		wrong_type({1, 2}) -- place: main type
	case "--own-type" then
		own_type(30) -- place: main own-type
	case "--sort" then
		? custom_sort(routine_id("compare_them"), {"ab", "cd"}) -- place: main sort
	case "--crash" then
		own_error(5) -- place: main crash
	case "--task" then
		task_schedule(task_create(routine_id("in_task"), {{1, 2}}), 1)
		task_yield()
	case "--lines" then
		after_many_lines(-1) -- place: main lines
	case "--address" then
		bad_address(length(cmd[$]) - 9 + 1) -- place: main address
	case "--without-end" then
		? without_end(1) -- place: main without-end
	case "--top" then
		sequence at_top = {1, 2}
		at_top[length(cmd)+5] = 3 -- place: main top
		? at_top
end switch

if match("--", cmd[$]) = 1 then
	abort(99)
end if

object source_text = read_lines("t_error_places.e")

function line_of(sequence place)
-- the line with this place, or, with a number after it, one so many lines further
	for i = 1 to length(source_text) do
		sequence line = source_text[i]
		integer at = match("-- place: " & place, line)
		if at then
			sequence rest = line[at + 10 + length(place) .. $]
			if length(rest) = 0 then
				return i
			elsif match(" -", rest) = 1 then
				return i - (rest[3] - '0')
			end if
		end if
	end for
	return 0
end function

function run(sequence option)
	sequence command = build_commandline({cmd[1]} & option_switches() & {cmd[2], option})
	if equal(cmd[1], cmd[2]) then
		command = build_commandline({cmd[1], option})
	end if
	command &= " > error_places.out 2>&1"
	ifdef WINDOWS then
		-- system_exec does not use a shell here
		command = "cmd /c \"" & command & "\""
	end ifdef
	integer code = system_exec(command, 2)
	object text = read_file("error_places.out", TEXT_MODE)
	object ignored = delete_file("error_places.out")
	if atom(text) then
		text = ""
	end if
	return text
end function

procedure check(sequence option, sequence message, sequence places)
-- the message comes after the first place. A place is what comes after "place: ",
-- and the kind and name of its routine
	sequence text = run("--" & option)
	integer from = 1, all = 1
	for i = 1 to length(places) do
		sequence expected = sprintf("t_error_places.e:%d", line_of(places[i][1]))
		if length(places[i]) > 1 then
			expected &= " in " & places[i][2] & "()"
		end if
		integer at = match(expected, text, from)
		if at = 0 then
			all = 0
			printf(2, "%s: this is missing: %s\n%s\n", {option, expected, text})
			exit
		end if
		from = at + length(expected)
		if i = 1 then
			test_true(option & ": the message", match(message, text, from))
		end if
	end for
	test_true(option & ": the places", all)
end procedure

integer known = 1
ifdef EUC then
	-- a program that was linked in another way does not know its places
	known = match("t_error_places.e:", run("--top")) != 0
	test_true("this program knows its places", known)
end ifdef

if known then
	check("subscript", "subscript value 3 is out of bounds",
		{{"third", "function third"}, {"show", "procedure show"}, {"main subscript"}})
	check("two", "subscript value 3 is out of bounds",
		{{"third", "function third"}, {"first_of", "function first_of"}, {"main two"}})
	check("deep", "subscript value 9 is out of bounds",
		{{"deep", "function deep"}, {"deeper", "function deep"}, {"main deep"}})
	check("divide", "divide by 0", {{"part", "function part"}, {"main divide"}})
	check("key", "is not in the map", {{"get_key", "function get_key"}, {"main key"}})
	check("unset", "has not been", {{"use_unset", "procedure use_unset"}, {"main unset"}})
	check("type", "type_check failure, i is", {{"wrong_type", "procedure wrong_type"}, {"main type"}})
	ifdef not EUC then
		-- own_type is inlined, so its parameter is the number itself, without a name
		check("own-type", "type_check failure, the argument is 30", {{"own_type", "procedure own_type"}, {"main own-type"}})
	end ifdef
	check("sort", "subscript value 9 is out of bounds",
		{{"compare_them", "function compare_them"}, {"main sort"}})
	check("crash", "own error 5", {{"own_error", "procedure own_error"}, {"main crash"}})
	check("task", "subscript value 4 is out of bounds", {{"in_task", "procedure in_task"}})
	check("lines", "repetition count", {{"after_many_lines", "procedure after_many_lines"}, {"main lines"}})
	check("top", "is out of bounds", {{"main top"}})
	ifdef EUC then
		check("address", "machine-level exception",
			{{"bad_address", "procedure bad_address"}, {"main address"}})
		-- (it can be at the first line of the routine too, where that needs room)
		sequence text = run("--without-end")
		integer at = match("t_error_places.e:", text), next_at = match("too many calls are inside each other", text)
		test_true("without-end: the message", next_at > at and at)
		at = match("in function without_end()", text)
		test_true("without-end: the place", at and at < next_at)
		at = match("... called from t_error_places.e:" & sprint(line_of("without_end")) & " in function without_end() (", text)
		test_true("without-end: the calls", at > next_at)
		test_true("without-end: the first call",
			match("... called from t_error_places.e:" & sprint(line_of("main without-end")), text) > at)
	end ifdef
end if

object e = again({1, 2})
test_equal("caught: the line", line_of("third"), e["line"])
test_equal("caught: the routine", "third", e["routine"])
test_equal("caught: the calls", {line_of("third"), line_of("again")},
	{e["stack"][1]["line"], e["stack"][2]["line"]})

object ignored = delete_file("ex.err")
test_report()

-- The library with functions as values: a name in place of routine_id("name")

include std/unittest.e
include std/sequence.e
include std/sort.e as sorting
include std/map.e as maps
include std/data.e
include std/json.e
include std/serialize.e
include std/pretty.e
include std/text.e
include std/regex.e as re
include std/filesys.e
include std/io.e
include std/search.e
include std/cmdline.e
include std/async.e
include std/dll.e
include std/machine.e
include std/error.e

function double(object x)
	return x * 2
end function

function add(object x, object y)
	return x + y
end function

function is_big(object x)
	return x > 3
end function

function is_more(object x, object than)
	return x > than
end function

-- one and two parameters
test_equal("apply(), one parameter", {2, 4, 6}, apply({1, 2, 3}, double))
test_equal("apply(), two", {11, 12, 13}, apply({1, 2, 3}, add, 10))
test_equal("apply(), routine id", {11, 12, 13}, apply({1, 2, 3}, routine_id("add"), 10))
test_equal("apply(), nothing", {}, apply({}, double))
test_equal("filter(), one parameter", {4, 5}, filter({1, 4, 2, 5}, is_big))
test_equal("filter(), two", {4, 2, 5}, filter({1, 4, 2, 5}, is_more, 1))
test_equal("filter(), routine id", {4, 5}, filter({1, 4, 2, 5}, routine_id("is_big")))
test_equal("filter(), text", {1, 2}, filter({1, 4, 2, 5}, "<", 4))
test_equal("filter(), STDFLTR_ALPHA", "abc", filter("a1b2c", STDFLTR_ALPHA))

test_equal("transform()", "HELLO", transform(" hello  ", {{trim, " ", 0}, upper}))
test_equal("transform(), one", "HELLO", transform("hello", upper))
function if_positive(object x, sequence place, object u)
	if x < u then
		return {0}
	end if
	return {1, x}
end function
test_equal("build_list()", {0, 2}, build_list({-3, 0, -1, 2}, if_positive, , 0))
test_equal("build_list(), more", {-3, 0, -1, 2}, build_list({-3, 0, -1, 2}, {if_positive, -1}, , 0))

-- sorting
function down(object a, object b)
	return compare(b, a)
end function
function by_column(object a, object b, integer c)
	return compare(a[c], b[c])
end function
test_equal("custom_sort()", {5, 3, 1}, custom_sort(down, {3, 1, 5}))
test_equal("custom_sort(), data", {{2, 1}, {1, 2}}, custom_sort(by_column, {{1, 2}, {2, 1}}, {2}))
test_equal("custom_sort(), routine id", {5, 3, 1}, custom_sort(routine_id("down"), {3, 1, 5}))
function down3(object a, object b, object u)
	return compare(b, a)
end function
test_equal("merge()", {6, 5, 4, 1}, sorting:merge({5, 1}, {6, 4}, down3))
test_equal("merge(), default", {1, 4, 5, 6}, sorting:merge({1, 5}, {4, 6}))

-- maps and data
integer total = 0
function sum(object key, object value, object user, integer progress)
	total += value * user
	return 0
end function
maps:map m = maps:new_from_kvpairs({{"a", 1}, {"b", 2}})
test_equal("for_each()", 0, maps:for_each(m, sum, 10))
test_equal("for_each(), sum", 30, total)
test_equal("update_in()", {"a" => {1, 4}}, update_in({"a" => {1, 2}}, {"a", 2}, double))
function size(object x)
	return length(x)
end function
test_equal("group_by()", {2 => {"to", "be"}, 3 => {"the"}}, group_by({"to", "the", "be"}, size))

-- texts, files
function shout(sequence parts)
	return upper(parts[1])
end function
test_equal("find_replace_callback()", "aBCd", re:find_replace_callback(re:new("b."), "abcd", shout))
test_equal("find_nested()", {{2}, {3, 1}}, find_nested(3, {1, 4, {5}}, NESTED_ALL, is_same_or_more))
function is_same_or_more(object x, object needle)
	return atom(x) and x > needle
end function
constant FILE = "routine_library.tmp"
write_file(FILE, "one\ntwo\nthree\n")
sequence lines = {}
function keep(sequence line, integer n, object user)
	lines = append(lines, line & user)
	return n = 2
end function
test_equal("process_lines()", 1, process_lines(FILE, keep, "!"))
test_equal("process_lines(), lines", {"one!", "two!"}, lines)
integer seen = 0
function look(sequence path, sequence item)
	seen += equal(item[D_NAME], FILE)
	return 0
end function
function look_for(sequence path, sequence item, object name)
	seen += equal(item[D_NAME], name) * 10
	return 0
end function
function my_order(sequence path)
	return dir(path)
end function
test_equal("walk_dir()", 0, walk_dir(".", look))
test_equal("walk_dir(), found", 1, seen)
walk_dir(".", {look_for, FILE}, 0, my_order)
test_equal("walk_dir(), user data", 11, seen)
delete_file(FILE)

-- command line
sequence got = {}
function on_option(sequence value)
	got = append(got, value[3])
	return 1
end function
cmd_parse({{"v", "verbose", "", {NO_PARAMETER}, on_option}, {"o", 0, "", {HAS_PARAMETER, "name"}, routine_id("on_option")}},
	{}, {"exe", "prog", "-v", "-o", "file"})
test_equal("cmd_parse()", {1, "file"}, got)

-- jobs and tasks
function slowly(object x)
	wait_for(after(0.01))
	return x + 1
end function
test_equal("async()", {2, 3}, wait_all({async(slowly, {1}), async(routine_id("slowly"), {2})}))
object told = 0
procedure tell(object problem)
	told = problem
end procedure
test_equal("on_job_error()", -1, on_job_error(tell))
procedure fail()
	throw("too bad")
end procedure
async(fail)
wait_for(after(0.05))
test_equal("the error", "too bad", told["message"])
test_equal("on_job_error(), before", tell, on_job_error(-1))
function message_of_async(object f, sequence args)
	try
		async(f, args)
	catch e
		return e["message"]
	end try
	return ""
end function
test_equal("async(), no function", "async: tell is not a function or a procedure", message_of_async("tell", {}))
test_equal("async(), too few", "async: tell() takes 1 arguments, but 0 were given", message_of_async(tell, {}))
integer ran = 0
procedure task(integer n)
	ran = n
end procedure
task_schedule(task_create(task, {7}), 1)
wait_for(after(0.02))
test_equal("task_create()", 7, ran)

-- C and cleaning up
atom address = call_back(add)
test_true("call_back()", address != 0)
test_equal("call_back(), the same", address, call_back(routine_id("add")))
test_true("call_back(), cdecl", call_back({'+', add}) != 0)
constant CALL_IT = define_c_func("", address, {C_POINTER, C_POINTER}, C_POINTER)
test_equal("call_back(), called", 12, c_func(CALL_IT, {5, 7}))
object cleaned = 0
procedure clean(object x)
	cleaned = x[1]
end procedure
object thing = delete_routine({"thing"}, clean)
delete(thing)
test_equal("delete_routine()", "thing", cleaned)

-- as a text
test_equal("pretty_sprint()", "{1,double}", pretty_sprint({1, double}, {2}))
test_equal("sprint()", "{1,double}", sprint({1, double}))
test_equal("format()", "it is double", format("it is []", {double}))

-- what cannot be written
function message_of(integer which)
	object x
	try
		if which = 1 then
			x = json_text(json_from_data({1, double}))
		elsif which = 2 then
			x = serialize({1, double})
		elsif which = 3 then
			x = serialize(double)
		else
			x = json_text({"f" => double})
		end if
	catch e
		return e["message"]
	end try
	return x
end function
test_true("json_text()", match("routine", message_of(1)))
test_true("serialize()", match("routine", message_of(2)))
test_true("serialize(), alone", match("routine", message_of(3)))
test_true("json_text(), map", match("routine", message_of(4)))
test_report()

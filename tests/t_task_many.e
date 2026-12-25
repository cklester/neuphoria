-- Many tasks at once: the order in which they run, and that each keeps its own variables
include std/unittest.e
include std/task.e

ifdef FEW_ROUNDS then
	constant TASKS = 60
elsedef
	constant TASKS = 600
end ifdef

sequence order = {}
integer live = 0

procedure turns(integer n, integer count)
	for i = 1 to count do
		order &= n
		task_yield()
	end for
	live -= 1
end procedure

procedure wait_for_all()
	while live > 0 do
		task_yield()
	end while
end procedure

-- the newest first, then in turn
live = 4
for i = 1 to 4 do
	task_schedule(task_create(routine_id("turns"), {i, 3}), 1)
end for
wait_for_all()
test_equal("time-share tasks take turns", {4, 3, 2, 1, 4, 3, 2, 1, 4, 3, 2, 1}, order)

-- some with more than one run for each turn
order = {}
live = 3
for i = 1 to 3 do
	task_schedule(task_create(routine_id("turns"), {i, 6}), i)
end for
wait_for_all()
test_equal("several runs for each turn", {3, 2, 1, 3, 3, 3, 2, 2, 1, 3, 3, 2, 2, 1, 2, 1, 1, 1}, order)

-- a task that is suspended leaves its place, and comes back as the newest
order = {}
live = 4
sequence ids = {}
for i = 1 to 4 do
	ids &= task_create(routine_id("turns"), {i, 3})
	task_schedule(ids[i], 1)
end for
task_yield()
task_suspend(ids[2])
test_equal("suspended", 0, task_status(ids[2]))
for i = 1 to 2 do
	task_yield()
end for
test_equal("not run while suspended", 0, find(2, order[5..$]))
task_schedule(ids[2], 1)
test_equal("active again", 1, task_status(ids[2]))
wait_for_all()
for i = 1 to 4 do
	integer runs = 0
	for j = 1 to length(order) do
		runs += order[j] = i
	end for
	test_equal(sprintf("all runs of %d", i), 3, runs)
end for
test_equal("ended", -1, task_status(ids[2]))

-- real-time tasks: the one that must run first goes first
procedure once(integer n)
	order &= n
	live -= 1
end procedure

order = {}
sequence latest = {500, 200, 900, 100, 700, 300, 800, 400, 600}
live = length(latest)
ids = {}
for i = 1 to length(latest) do
	ids &= task_create(routine_id("once"), {latest[i]})
	task_schedule(ids[i], {0, latest[i]})
end for
task_schedule(ids[3], {0, 50})      -- 900 goes first now
task_suspend(ids[5])                -- 700
live -= 1
wait_for_all()
test_equal("real-time tasks", {900, 100, 200, 300, 400, 500, 600, 800}, order)
live = 1
task_schedule(ids[5], 1)            -- changes into a time-share task
wait_for_all()
test_equal("from real-time to time-share", 700, order[$])

-- all in the same routines, which call themselves
integer wrong = 0

function down(integer id, integer depth, sequence name)
	atom half = id + depth / 2
	if depth = 0 then
		task_yield()
		return 0
	end if
	integer total = 0
	for i = 1 to 2 do
		if remainder(id + depth, 3) = 0 then
			task_yield()
		end if
		total += i
	end for
	total += down(id, depth - 1, name & depth)
	if remainder(id + depth, 4) = 0 then
		task_yield()
	end if
	if half != id + depth / 2 or length(name) != 1 + remainder(id, 7) - depth or name[1] != id
	or total != 3 * depth then
		wrong += 1
	end if
	return total
end function

procedure go_down(integer id)
	integer depth = remainder(id, 7)
	for round = 1 to 3 do
		if down(id, depth, {id}) != 3 * depth then
			wrong += 1
		end if
	end for
	live -= 1
end procedure

live = TASKS
for i = 1 to TASKS do
	task_schedule(task_create(routine_id("go_down"), {i}), 1 + remainder(i, 3))
end for
test_equal("the tasks are listed", TASKS + 1, length(task_list()))
wait_for_all()
test_equal("each task keeps its own variables", 0, wrong)
test_equal("only the first task is left", {0}, task_list())

test_report()

-- Cooperative tasks: many tasks yielding to one another.
include common.e

integer switches = 0

procedure worker(integer n)
	for i = 1 to n do
		switches += 1
		task_yield()
	end for
end procedure

constant WORKER = routine_id("worker")

procedure run(integer tasks, integer yields)
	for t = 1 to tasks do
		task_schedule(task_create(WORKER, {yields}), 1)
	end for
	while length(task_list()) > 1 do
		task_yield()
	end while
end procedure

constant ITERATIONS = 4
run(10, 10) -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	run(1000, 100)
end for
bench:report("tasks", ITERATIONS, bench:now() - t0, sprintf("%d", switches))

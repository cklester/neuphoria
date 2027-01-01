-- time(), and the turns of tasks that depend on it
include std/os.e
include std/task.e
include std/unittest.e

-- in small steps, and never back
atom smallest = 1, last = time(), began = last
integer back = 0, steps = 0
while steps < 30 and last - began < 5 do
	atom now = time()
	if now < last then
		back += 1
	elsif now > last then
		steps += 1
		if now - last < smallest then
			smallest = now - last
		end if
	end if
	last = now
end while
test_equal("never back", 0, back)
test_true("steps of 2 ms or less", smallest <= 0.002)

began = time()
sleep(0.2)
atom slept = time() - began
test_true("it counts while the program sleeps", slept > 0.18 and slept < 5)

-- a task that is due in 2 ms does not have to wait for 10
integer turns = 0
procedure often()
	while 1 do
		turns += 1
		task_yield()
	end while
end procedure
atom t = task_create(routine_id("often"), {})
task_schedule(t, {0.002, 0.002})
began = time()
while time() < began + 1 do
	task_yield()
end while
task_suspend(t)
test_true("many turns in a second", turns > 150)
test_true("but not too many", turns <= 510 * (time() - began))

test_report()

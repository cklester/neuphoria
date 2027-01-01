-- time(), and the turns of tasks that depend on it
include std/async.e
include std/os.e
include std/socket.e as sock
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

-- Short waits are short: Windows' clock ticks every 16 ms, and they must not last
-- until then. The best of some attempts counts, as the computer may be busy.
object server = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
sock:bind(server, "127.0.0.1:0")
sock:listen(server, 1)

procedure short_sleep()
	sleep(0.001)
end procedure

procedure short_delay()
	task_delay(0.001)
end procedure

procedure short_after()
	wait_for(after(0.001))
end procedure

procedure short_poll()
	sock:poll({server}, {sock:POLL_READ}, 0.001)
end procedure

procedure short_poll_of_none()
	sock:poll({}, {}, 0.001)
end procedure

function five(integer what, integer attempts = 20)
	atom best = 1000
	for i = 1 to attempts do
		atom start = time()
		for j = 1 to 5 do
			call_proc(what, {})
		end for
		atom took = time() - start
		if took < best then
			best = took
		end if
	end for
	return best
end function

test_true("five short sleeps", five(routine_id("short_sleep")) < 0.04)
test_true("five short delays", five(routine_id("short_delay")) < 0.04)
test_true("five short waits of a task", five(routine_id("short_after")) < 0.04)
test_true("five short polls", five(routine_id("short_poll")) < 0.04)
test_true("five short polls of nothing", five(routine_id("short_poll_of_none")) < 0.04)

-- macOS let longer ones last three times as long
procedure longer_sleep()
	sleep(0.02)
end procedure
test_true("five longer sleeps", five(routine_id("longer_sleep"), 5) < 0.15)

began = time()
sock:poll({server}, {sock:POLL_READ}, 0.1)
test_true("a poll lasts as long as asked", time() - began > 0.08)
sock:close(server)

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

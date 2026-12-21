-- uptime.ex: checks whether Web sites are up, in a window that never stops for
-- it. Each check is a job of std/async.e: it waits for its site in http_get()
-- while the window goes on being drawn. "Cancel" ends the checks at once, the
-- one that hangs too.
--
-- It needs raygui for its buttons, and libcurl: see README.md.
--
--   eui uptime.ex [frames]

include std/async.e
include std/convert.e
include std/machine.e
include std/net/webclient.e
include raylib/raylib.e
include raylib/raygui.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if

-- a site
enum URL, STATE, DETAIL, SECONDS
enum UNKNOWN, CHECKING, UP, DOWN, STOPPED
constant STATE_NAMES = {"not checked", "checking", "up", "DOWN", "cancelled"}
constant STATE_COLORS = {GRAY, BLUE, DARKGREEN, RED, GRAY}

function new_site(sequence url)
	return {url, UNKNOWN, "", 0}
end function

sequence sites = {
	new_site("https://www.wikipedia.org/"),
	new_site("https://github.com/"),
	new_site("https://openeuphoria.org/"),
	new_site("https://www.b4x.com/"),
	new_site("https://no-such-site.example/"),
	new_site("http://10.255.255.1/")     -- nobody answers there: it hangs
}
constant MAX_SITES = 9, TIME_LIMIT = 10

-- Jobs ---------------------------------------------------------------------

-- counts the times all were checked, so that a job of an earlier time does not
-- write over what a later one found
integer round = 0

-- check one site. Only this job waits for http_get().
procedure check(integer i, integer my_round)
	sites[i][STATE] = CHECKING
	sites[i][DETAIL] = ""
	atom started = time()
	sequence r = http_get(sites[i][URL], {}, TIME_LIMIT)
	if my_round != round then
		return
	end if
	sites[i][SECONDS] = time() - started
	if was_cancelled(r) then
		sites[i][STATE] = STOPPED
	elsif is_error(r) then
		sites[i][STATE] = DOWN
		sites[i][DETAIL] = r[2]
	else
		sites[i][DETAIL] = sprintf("status %d", r[HTTP_STATUS])
		if r[HTTP_STATUS] < 400 then
			sites[i][STATE] = UP
		else
			sites[i][STATE] = DOWN
		end if
	end if
end procedure

sequence jobs = {}

procedure cancel_all()
	for i = 1 to length(jobs) do
		cancel(jobs[i])
	end for
end procedure

procedure check_all()
	cancel_all()
	round += 1
	jobs = {}
	for i = 1 to length(sites) do
		jobs = append(jobs, async(routine_id("check"), {i, round}))
	end for
end procedure

function busy()
	for i = 1 to length(jobs) do
		if not is_done(jobs[i]) then
			return 1
		end if
	end for
	return 0
end function

-- check again and again
atom repeater = 0
constant PAUSE = 30
procedure keep_checking()
	while not cancelled() do
		check_all()
		wait_all(jobs)
		wait_for(after(PAUSE))
	end while
end procedure

-- The window ---------------------------------------------------------------

constant W = 800, H = 480, TOP = 120, ROW = 34

InitWindow(W, H, "Neuphoria: uptime")
if not IsWindowReady() then
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(60)
GuiSetStyle(DEFAULT, TEXT_SIZE, 20)

constant TEXT_LENGTH = 100
atom new_url = allocate(TEXT_LENGTH, 1), automatic = allocate(1, 1)
poke(new_url, "https://" & 0)
poke(automatic, 0)
integer editing = 0, frames = 0
atom longest = 0

procedure draw_sites()
	for i = 1 to length(sites) do
		sequence site = sites[i]
		integer y = TOP + (i - 1) * ROW, state = site[STATE]
		DrawCircle(34, y + 10, 8, STATE_COLORS[state])
		DrawText(site[URL], 56, y, 20, DARKGRAY)
		sequence line = STATE_NAMES[state]
		if state = CHECKING then
			line &= repeat('.', remainder(floor(GetTime() * 4), 4))
		elsif state = UP then
			line &= sprintf(", %d ms", site[SECONDS] * 1000)
		end if
		if length(site[DETAIL]) then
			line &= ", " & site[DETAIL]
		end if
		if MeasureText(line, 20) > W - 420 then
			while MeasureText(line & "...", 20) > W - 420 do
				line = line[1 .. $ - 1]
			end while
			line &= "..."
		end if
		DrawText(line, 400, y, 20, STATE_COLORS[state])
	end for
end procedure

procedure draw_controls()
	integer checking = busy()
	if GuiButton({20, 20, 130, 32}, "Check now") then
		check_all()
	end if
	if not checking then
		GuiDisable()
	end if
	if GuiButton({160, 20, 110, 32}, "Cancel") then
		cancel_all()
	end if
	GuiEnable()

	GuiCheckBox({290, 24, 24, 24}, sprintf("every %d seconds", PAUSE), automatic)
	if peek(automatic) and repeater = 0 then
		repeater = async(routine_id("keep_checking"))
	elsif not peek(automatic) and repeater then
		cancel(repeater)
		repeater = 0
	end if

	if GuiTextBox({20, 66, 380, 32}, new_url, TEXT_LENGTH, editing) then
		editing = not editing
	end if
	if length(sites) < MAX_SITES then
		if GuiButton({410, 66, 100, 32}, "Add") then
			sites = append(sites, new_site(peek_string(new_url)))
			jobs = append(jobs, async(routine_id("check"), {length(sites), round}))
			poke(new_url, "https://" & 0)
		end if
	end if

	sequence status = sprintf("%d frames a second, the longest took %d ms",
		{GetFPS(), longest * 1000})
	if checking then
		status &= ", while checking"
	end if
	GuiStatusBar({0, H - 30, W, 30}, status)
end procedure

while not WindowShouldClose() do
	frames += 1
	if shot_at and frames = 10 then
		check_all()
	elsif shot_at and frames = shot_at - 10 then
		cancel_all() -- what still hangs
	end if
	if frames > 20 and GetFrameTime() > longest then
		longest = GetFrameTime() -- since the window has settled
	end if

	BeginDrawing()
	ClearBackground(RAYWHITE)
	draw_controls()
	draw_sites()
	EndDrawing()
	task_yield() -- the jobs' turn

	if shot_at and frames = shot_at then
		TakeScreenshot("uptime.png")
		exit
	end if
end while

if shot_at then
	printf(1, "longest frame %d ms\n", longest * 1000)
	for i = 1 to length(sites) do
		printf(1, "%-32s %-12s %5d ms  %s\n", {sites[i][URL], STATE_NAMES[sites[i][STATE]],
			sites[i][SECONDS] * 1000, sites[i][DETAIL]})
	end for
end if
CloseWindow()

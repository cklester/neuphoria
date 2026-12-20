-- plot.ex: a line chart with a legend and a readout that follows the
-- mouse. 1 to 3 show or hide a series; the wheel zooms the x axis.
--
--   eui plot.ex [frames]
--
-- With a number of frames, the readout moves by itself, and the demo saves
-- plot.png after that many frames and stops.
include std/convert.e
include std/math.e
include raylib/raylib.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if

constant W = 800, H = 450
constant PL = 70, PR = W - 30, PT = 50, PB = H - 50   -- the plot's edges
InitWindow(W, H, "Neuphoria + raylib: plot")
if not IsWindowReady() then
	-- raylib could not open a window (it needs OpenGL 3.3), and would crash
	-- in CloseWindow(): stop here instead
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(60)

constant NAMES = {"sin x", "cos x / 2", "e^(-x/6) sin 2x"},
	COLORS = {{0, 114, 178, 255}, {230, 159, 0, 255}, {0, 158, 115, 255}}

function f(integer series, atom x)
	switch series do
		case 1 then return sin(x)
		case 2 then return cos(x) / 2
		case else return exp(-x / 6) * sin(2 * x)
	end switch
end function

sequence shown = {1, 1, 1}
atom x_max = 4 * PI
constant Y_MIN = -1.2, Y_MAX = 1.2

function to_screen(atom x, atom y)
	return {PL + (PR - PL) * x / x_max, PB - (PB - PT) * (y - Y_MIN) / (Y_MAX - Y_MIN)}
end function

integer frames = 0
while not WindowShouldClose() do
	for k = 1 to 3 do
		if IsKeyPressed(KEY_ONE + k - 1) then
			shown[k] = not shown[k]
		end if
	end for
	x_max = max({PI, min({12 * PI, x_max * power(0.9, GetMouseWheelMove())})})

	BeginDrawing()
	ClearBackground(RAYWHITE)
	DrawText("Three functions", PL, 15, 24, DARKGRAY)

	-- the grid and the axes' labels
	for i = 0 to 6 do
		atom y = Y_MIN + i * (Y_MAX - Y_MIN) / 6
		sequence p = to_screen(0, y)
		DrawLine(PL, p[2], PR, p[2], Fade(LIGHTGRAY, 0.6))
		DrawText(TextFormat("%.1f", {y}, {C_DOUBLE}), PL - 40, p[2] - 8, 16, GRAY)
	end for
	integer ticks = floor(x_max / (PI / 2))
	for i = 0 to ticks do
		atom x = i * PI / 2
		sequence p = to_screen(x, Y_MIN)
		DrawLine(p[1], PT, p[1], PB, Fade(LIGHTGRAY, 0.6))
		DrawText(TextFormat("%.1f", {x}, {C_DOUBLE}), p[1] - 12, PB + 8, 16, GRAY)
	end for
	DrawRectangleLines(PL, PT, PR - PL, PB - PT, GRAY)
	sequence zero = to_screen(0, 0)
	DrawLine(PL, zero[2], PR, zero[2], GRAY)

	-- the series, one segment per pixel column
	for s = 1 to 3 do
		if shown[s] then
			sequence last = to_screen(0, f(s, 0))
			for px = PL + 1 to PR do
				atom x = (px - PL) * x_max / (PR - PL)
				sequence p = to_screen(x, f(s, x))
				DrawLineEx(last, p, 2.5, COLORS[s])
				last = p
			end for
		end if
	end for

	-- the legend
	for s = 1 to 3 do
		integer y = PT + 10 + (s - 1) * 22
		sequence c = COLORS[s]
		if not shown[s] then
			c = Fade(c, 0.25)
		end if
		DrawRectangle(PR - 170, y + 6, 18, 4, c)
		DrawText(TextFormat("%d  %s", {s, NAMES[s]}), PR - 145, y, 16, c)
	end for

	-- the readout under the mouse
	sequence m = GetMousePosition()
	if shot_at then
		m = {PL + 40 + remainder(frames * 3, PR - PL - 80), PT + 100}
	end if
	if m[1] > PL and m[1] < PR and m[2] > PT and m[2] < PB then
		atom x = (m[1] - PL) * x_max / (PR - PL)
		DrawLine(m[1], PT, m[1], PB, DARKGRAY)
		sequence lines = {TextFormat("x = %.2f", {x}, {C_DOUBLE})}
		for s = 1 to 3 do
			if shown[s] then
				sequence p = to_screen(x, f(s, x))
				DrawCircleV(p, 5, COLORS[s])
				lines = append(lines, TextFormat("%s = %.3f", {NAMES[s], f(s, x)}, {C_STRING, C_DOUBLE}))
			end if
		end for
		integer bx = m[1] + 12
		if bx > PR - 200 then
			bx = m[1] - 212
		end if
		DrawRectangle(bx, PB - 20 - 22 * length(lines), 200, 22 * length(lines) + 10, Fade(WHITE, 0.9))
		DrawRectangleLines(bx, PB - 20 - 22 * length(lines), 200, 22 * length(lines) + 10, LIGHTGRAY)
		for i = 1 to length(lines) do
			DrawText(lines[i], bx + 8, PB - 15 - 22 * (length(lines) - i + 1), 16, DARKGRAY)
		end for
	end if
	EndDrawing()

	frames += 1
	if frames = shot_at then
		TakeScreenshot("plot.png")
		exit
	end if
end while
CloseWindow()

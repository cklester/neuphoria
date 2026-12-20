-- bounce.ex: a raylib window from Neuphoria, with a bouncing ball and text.
-- Structs (Vector2, Rectangle, Color) are passed as plain sequences.
--
--   eui bounce.ex [frames]
--
-- With a number of frames, it saves bounce.png after that many and stops.
include std/convert.e
include raylib/raylib.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if

constant W = 800, H = 450, R = 30
InitWindow(W, H, "Neuphoria + raylib: bounce")
if not IsWindowReady() then
	-- raylib could not open a window (it needs OpenGL 3.3), and would crash
	-- in CloseWindow(): stop here instead
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(60)

sequence pos = {W / 2, H / 2}, vel = {5, 4}
integer frames = 0
while not WindowShouldClose() do
	pos += vel
	if pos[1] < 10 + R or pos[1] > W - 10 - R then
		vel[1] = -vel[1]
	end if
	if pos[2] < 40 + R or pos[2] > H - 10 - R then
		vel[2] = -vel[2]
	end if

	BeginDrawing()
	ClearBackground(RAYWHITE)
	DrawRectangleLinesEx({10, 40, W - 20, H - 50}, 2, LIGHTGRAY)
	DrawCircleV(pos, R, MAROON)
	DrawText("Hello from Neuphoria", 190, 200, 40, DARKGRAY)
	DrawText(TextFormat("frame %d, ball at %d, %d", {frames, floor(pos[1]), floor(pos[2])}),
		10, 10, 20, GRAY)
	DrawFPS(W - 100, 10)
	EndDrawing()

	frames += 1
	if frames = shot_at then
		TakeScreenshot("bounce.png")
		exit
	end if
end while
CloseWindow()

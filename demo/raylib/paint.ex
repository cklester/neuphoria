-- paint.ex: paint with the mouse. Left button paints, right button
-- erases, the wheel changes the brush, 1 to 6 pick a colour, C clears.
-- The picture is kept in a RenderTexture2D, a struct holding two Texture
-- structs, passed by value like any other.
--
--   eui paint.ex [frames]
--
-- With a number of frames, it paints a test pattern itself, saves
-- paint.png after that many frames and stops.
include std/convert.e
include std/math.e
include raylib/raylib.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if

constant W = 800, H = 450, BAR = 50
constant COLORS = {BLACK, MAROON, ORANGE, GOLD, DARKGREEN, DARKBLUE}
InitWindow(W, H, "Neuphoria + raylib: paint")
if not IsWindowReady() then
	-- raylib could not open a window (it needs OpenGL 3.3), and would crash
	-- in CloseWindow(): stop here instead
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(60)

-- the canvas; its texture is upside down, as OpenGL keeps it
sequence canvas = LoadRenderTexture(W, H - BAR)
BeginTextureMode(canvas)
ClearBackground(RAYWHITE)
EndTextureMode()

integer color = 2, frames = 0
atom brush = 12
sequence last = {}
while not WindowShouldClose() do
	brush = max({2, min({60, brush + GetMouseWheelMove() * 2})})
	for k = 1 to length(COLORS) do
		if IsKeyPressed(KEY_ONE + k - 1) then
			color = k
		end if
	end for
	if IsKeyPressed(KEY_C) then
		BeginTextureMode(canvas)
		ClearBackground(RAYWHITE)
		EndTextureMode()
	end if

	sequence at = GetMousePosition()
	integer painting = IsMouseButtonDown(MOUSE_BUTTON_LEFT)
	integer erasing = IsMouseButtonDown(MOUSE_BUTTON_RIGHT)
	if shot_at then
		-- the test pattern: a wave across the canvas
		at = {40 + frames * 6, BAR + 200 + 120 * sin(frames / 12)}
		painting = 1
		color = 1 + remainder(floor(frames / 20), length(COLORS))
	end if
	at[2] -= BAR
	if (painting or erasing) and at[2] >= 0 then
		sequence ink = COLORS[color]
		if erasing then
			ink = RAYWHITE
		end if
		BeginTextureMode(canvas)
		if length(last) then
			DrawLineEx(last, at, brush * 2, ink)
		end if
		DrawCircleV(at, brush, ink)
		EndTextureMode()
		last = at
	else
		last = {}
	end if

	BeginDrawing()
	ClearBackground(LIGHTGRAY)
	-- canvas[2] is its colour texture: {id, width, height, mipmaps, format}
	DrawTextureRec(canvas[2], {0, 0, W, -(H - BAR)}, {0, BAR}, WHITE)
	for k = 1 to length(COLORS) do
		DrawRectangle(10 + (k - 1) * 40, 10, 30, 30, COLORS[k])
		if k = color then
			DrawRectangleLines(8 + (k - 1) * 40, 8, 34, 34, WHITE)
		end if
	end for
	DrawCircleLines(290, 25, brush, DARKGRAY)
	DrawText("1-6 colour   wheel brush   right erase   C clear", 360, 18, 16, DARKGRAY)
	EndDrawing()

	frames += 1
	if frames = shot_at then
		TakeScreenshot("paint.png")
		exit
	end if
end while
UnloadRenderTexture(canvas)
CloseWindow()

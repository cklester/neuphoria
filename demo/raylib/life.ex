-- life.ex: Conway's Game of Life on a 200 x 110 grid. Each generation is
-- computed for the whole grid at once with sequence arithmetic, and the
-- cells are poked into a texture in one go. Left button draws cells,
-- space pauses, R fills the grid at random, C clears it.
--
--   eui life.ex [frames]
--
-- With a number of frames, it saves life.png after that many and stops.
include std/convert.e
include std/machine.e
include std/rand.e
include raylib/raylib.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if

constant GW = 200, GH = 110, CELL = 4, N = GW * GH
constant W = GW * CELL, H = GH * CELL + 30
InitWindow(W, H, "Neuphoria + raylib: life")
if not IsWindowReady() then
	-- raylib could not open a window (it needs OpenGL 3.3), and would crash
	-- in CloseWindow(): stop here instead
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(30)

-- the grid is one flat sequence of 0s and 1s, row by row
sequence grid

procedure randomize()
	grid = repeat(0, N)
	for i = 1 to N do
		grid[i] = rand(100) <= 30
	end for
end procedure

-- the grid moved by dx columns and dy rows, wrapping at the edges
function shifted(sequence g, integer dx, integer dy)
	sequence r = g
	if dy then
		-- whole rows: rotate the flat sequence by GW cells a row
		integer k = remainder(dy * GW + N, N)
		r = r[N - k + 1 .. N] & r[1 .. N - k]
	end if
	if dx then
		sequence out = r
		for row = 0 to GH - 1 do
			sequence line = r[row * GW + 1 .. row * GW + GW]
			if dx > 0 then
				line = line[GW] & line[1 .. GW - 1]
			else
				line = line[2 .. GW] & line[1]
			end if
			out[row * GW + 1 .. row * GW + GW] = line
		end for
		r = out
	end if
	return r
end function

function step(sequence g)
	-- the left and right neighbours first, then those rows moved up and down
	sequence across = g + shifted(g, 1, 0) + shifted(g, -1, 0)
	sequence count = across + shifted(across, 0, 1) + shifted(across, 0, -1) - g
	-- born with 3 neighbours, survives with 2 or 3
	return (count = 3) or (g and (count = 2))
end function

-- the texture, and memory for its pixels (RGBA, one 32-bit word each)
sequence img = GenImageColor(GW, GH, BLACK)
sequence tex = LoadTextureFromImage(img)
UnloadImage(img)
atom pixels = allocate(N * 4)
constant ALIVE = #FF66E0A0, DEAD = #FF201A14   -- ABGR in memory: a b g r

randomize()
integer frames = 0, generation = 0, paused = 0
while not WindowShouldClose() do
	if IsKeyPressed(KEY_SPACE) then
		paused = not paused
	end if
	if IsKeyPressed(KEY_R) then
		randomize()
		generation = 0
	end if
	if IsKeyPressed(KEY_C) then
		grid = repeat(0, N)
		generation = 0
	end if
	if IsMouseButtonDown(MOUSE_BUTTON_LEFT) then
		sequence m = GetMousePosition()
		integer cx = floor(m[1] / CELL), cy = floor((m[2] - 30) / CELL)
		if cx >= 0 and cx < GW and cy >= 0 and cy < GH then
			grid[cy * GW + cx + 1] = 1
		end if
	end if

	if not paused then
		grid = step(grid)
		generation += 1
	end if
	poke4(pixels, grid * (ALIVE - DEAD) + DEAD)
	UpdateTexture(tex, pixels)

	BeginDrawing()
	ClearBackground(BLACK)
	DrawTextureEx(tex, {0, 30}, 0, CELL, WHITE)
	integer alive = 0
	for i = 1 to N do
		alive += grid[i]
	end for
	DrawText(TextFormat("generation %d   %d alive   space pause   R random   C clear",
		{generation, alive}), 10, 6, 20, RAYWHITE)
	DrawFPS(W - 90, 6)
	EndDrawing()

	frames += 1
	if frames = shot_at then
		TakeScreenshot("life.png")
		exit
	end if
end while
free(pixels)
UnloadTexture(tex)
CloseWindow()

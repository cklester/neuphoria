-- terrain.ex: a landscape made from Perlin noise. raylib makes the noise
-- image and the mesh; the colours (water, sand, grass, rock, snow) are
-- worked out here, poked into memory and wrapped in an Image struct built
-- as a sequence. The Model, a struct of more than 100 bytes, is passed to
-- DrawModel() by value each frame. Space makes a new landscape.
--
--   eui terrain.ex [frames]
--
-- With a number of frames, it saves terrain.png after that many and stops.
include std/convert.e
include std/machine.e
include std/rand.e
include raylib/raylib.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if

constant W = 800, H = 450, SIZE = 128
InitWindow(W, H, "Neuphoria + raylib: terrain")
if not IsWindowReady() then
	-- raylib could not open a window (it needs OpenGL 3.3), and would crash
	-- in CloseWindow(): stop here instead
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(60)

-- height bands and their colours
constant BANDS = {
	{70, {30, 90, 170, 255}},     -- water
	{85, {210, 195, 140, 255}},   -- sand
	{150, {70, 140, 60, 255}},    -- grass
	{200, {110, 100, 90, 255}},   -- rock
	{256, {245, 245, 250, 255}}   -- snow
}

function band_color(integer h)
	for i = 1 to length(BANDS) do
		if h < BANDS[i][1] then
			return BANDS[i][2]
		end if
	end for
	return BANDS[$][2]
end function

atom pixels = allocate(SIZE * SIZE * 4)
sequence model = {}, texture = {}

procedure make_land(integer seed)
	if length(model) then
		UnloadModel(model)
		UnloadTexture(texture)
	end if
	sequence noise = GenImagePerlinNoise(SIZE, SIZE, seed * 100, seed * 37, 4)
	-- its pixels are RGBA, grey: the red byte is the height
	atom heights = LoadImageColors(noise)
	sequence grey = peek({heights, SIZE * SIZE * 4})
	UnloadImageColors(heights)
	sequence colors = repeat(0, SIZE * SIZE * 4)
	for i = 0 to SIZE * SIZE - 1 do
		colors[i * 4 + 1 .. i * 4 + 4] = band_color(grey[i * 4 + 1])
	end for
	poke(pixels, colors)
	-- an Image is {data, width, height, mipmaps, format}
	texture = LoadTextureFromImage({pixels, SIZE, SIZE, 1, PIXELFORMAT_UNCOMPRESSED_R8G8B8A8})
	model = LoadModelFromMesh(GenMeshHeightmap(noise, {16, 4, 16}))
	UnloadImage(noise)
	-- model.materials[0].maps[MATERIAL_MAP_DIFFUSE].texture = texture:
	-- materials is the Model's 5th member, maps the Material's 2nd, and
	-- texture the first member of a MaterialMap
	atom maps = c_struct_get(model[5], Material, "maps")
	poke_c(maps + MATERIAL_MAP_DIFFUSE * sizeof(MaterialMap), Texture, texture)
end procedure

make_land(1)
integer seed = 1, frames = 0
atom angle = 0.6
while not WindowShouldClose() do
	if IsKeyPressed(KEY_SPACE) then
		seed += 1
		make_land(seed)
	end if
	angle += 0.004
	sequence camera = {{8 + 14 * cos(angle), 10, 8 + 14 * sin(angle)}, {8, 0, 8}, {0, 1, 0},
		45, CAMERA_PERSPECTIVE}

	BeginDrawing()
	ClearBackground({150, 200, 235, 255})
	BeginMode3D(camera)
	DrawModel(model, {0, 0, 0}, 1, WHITE)
	EndMode3D()
	DrawText("space: a new landscape", 10, 10, 20, DARKGRAY)
	DrawFPS(W - 90, 10)
	EndDrawing()

	frames += 1
	if frames = shot_at then
		TakeScreenshot("terrain.png")
		exit
	end if
end while
UnloadModel(model)
UnloadTexture(texture)
free(pixels)
CloseWindow()

-- orbit3d.ex: a 3D scene with a camera that orbits it. UpdateCamera()
-- takes a pointer to the camera, so the Camera3D lives in memory that
-- poke_c() and peek_c() move to and from a sequence.
--
--   eui orbit3d.ex [frames]
--
-- With a number of frames, it saves orbit3d.png after that many and stops.
include std/convert.e
include std/math.e
include std/machine.e
include raylib/raylib.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if

constant W = 800, H = 450
InitWindow(W, H, "Neuphoria + raylib: orbit3d")
if not IsWindowReady() then
	-- raylib could not open a window (it needs OpenGL 3.3), and would crash
	-- in CloseWindow(): stop here instead
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(60)

-- {position, target, up, fovy, projection}
atom camera = allocate(sizeof(Camera3D))
poke_c(camera, Camera3D, {{10, 8, 10}, {0, 1, 0}, {0, 1, 0}, 45, CAMERA_PERSPECTIVE})

-- a ring of cubes, coloured round the colour wheel
constant N = 12
sequence cubes = {}
for i = 0 to N - 1 do
	atom a = i * 2 * PI / N
	cubes = append(cubes, {{5 * cos(a), 0.5, 5 * sin(a)}, ColorFromHSV(i * 360 / N, 0.7, 0.9)})
end for

integer frames = 0
while not WindowShouldClose() do
	UpdateCamera(camera, CAMERA_ORBITAL)
	sequence cam = peek_c(camera, Camera3D)
	atom t = GetTime()

	BeginDrawing()
	ClearBackground(RAYWHITE)
	BeginMode3D(cam)
	DrawGrid(20, 1)
	for i = 1 to N do
		sequence p = cubes[i][1]
		p[2] = 0.5 + 0.5 * sin(t * 2 + i)
		DrawCube(p, 1, 1, 1, cubes[i][2])
		DrawCubeWires(p, 1, 1, 1, DARKGRAY)
	end for
	DrawSphere({0, 1.5, 0}, 1, MAROON)
	DrawSphereWires({0, 1.5, 0}, 1.02, 16, 16, Fade(BLACK, 0.2))
	EndMode3D()
	-- a whole number would go as an int, so name the types for %f
	DrawText(TextFormat("camera at %.1f, %.1f, %.1f", cam[1], repeat(C_DOUBLE, 3)),
		10, 10, 20, DARKGRAY)
	DrawFPS(W - 100, 10)
	EndDrawing()

	frames += 1
	if frames = shot_at then
		TakeScreenshot("orbit3d.png")
		exit
	end if
end while
free(camera)
CloseWindow()

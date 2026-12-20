-- particles.ex: a fountain of particles that follows the mouse. Each
-- step moves every particle at once with sequence arithmetic (x += vx);
-- only the drawing is one call per particle.
--
--   eui particles.ex [frames]
--
-- With a number of frames, it saves particles.png after that many and
-- stops. Hold the left button to spray more.
include std/convert.e
include std/math.e
include std/rand.e
include raylib/raylib.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if

constant W = 800, H = 450, MAX = 6000, GRAVITY = 0.15
InitWindow(W, H, "Neuphoria + raylib: particles")
if not IsWindowReady() then
	-- raylib could not open a window (it needs OpenGL 3.3), and would crash
	-- in CloseWindow(): stop here instead
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(60)

-- one sequence per property, so whole steps are sequence arithmetic
sequence x = {}, y = {}, vx = {}, vy = {}, life = {}, hue = {}
integer frames = 0

procedure spray(sequence at, integer n)
	for i = 1 to n do
		atom a = rnd() * 2 * PI, s = 1 + rnd() * 4
		x &= at[1]
		y &= at[2]
		vx &= s * cos(a)
		vy &= s * sin(a) - 3
		life &= 1
		hue &= remainder(frames * 2 + rnd() * 40, 360)
	end for
end procedure

while not WindowShouldClose() do
	sequence at = GetMousePosition()
	integer n = 30
	if shot_at then
		at = {W / 2 + 250 * sin(frames / 25), H / 3}
	end if
	if IsMouseButtonDown(MOUSE_BUTTON_LEFT) or shot_at then
		n = 120
	end if
	spray(at, n)

	-- move them all, then drop the dead and the oldest past MAX
	vy += GRAVITY
	x += vx
	y += vy
	life -= 0.008
	integer keep = 0
	for i = 1 to length(life) do
		if life[i] > 0 and y[i] < H + 10 then
			keep += 1
			x[keep] = x[i]
			y[keep] = y[i]
			vx[keep] = vx[i]
			vy[keep] = vy[i]
			life[keep] = life[i]
			hue[keep] = hue[i]
		end if
	end for
	integer first = max({1, keep - MAX + 1})
	x = x[first .. keep]
	y = y[first .. keep]
	vx = vx[first .. keep]
	vy = vy[first .. keep]
	life = life[first .. keep]
	hue = hue[first .. keep]

	BeginDrawing()
	ClearBackground(BLACK)
	for i = 1 to length(x) do
		DrawCircleV({x[i], y[i]}, 2 + 2 * life[i], ColorFromHSV(hue[i], 0.8, life[i]))
	end for
	DrawText(TextFormat("%d particles", {length(x)}), 10, 10, 20, RAYWHITE)
	DrawFPS(W - 100, 10)
	EndDrawing()

	frames += 1
	if frames = shot_at then
		TakeScreenshot("particles.png")
		exit
	end if
end while
CloseWindow()

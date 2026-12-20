-- fractal.ex: the Mandelbrot set, drawn by a fragment shader on the GPU.
-- The wheel zooms where the mouse points, dragging pans, + and - change
-- the detail, R resets.
--
-- Shader values go through memory: SetShaderValue() takes a pointer, so
-- each value is poked first.
--
--   eui fractal.ex [frames]
--
-- With a number of frames, it zooms into a spiral by itself, saves
-- fractal.png after that many frames and stops.
include std/convert.e
include std/machine.e
include std/math.e
include raylib/raylib.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if

constant W = 800, H = 450
InitWindow(W, H, "Neuphoria + raylib: fractal")
if not IsWindowReady() then
	-- raylib could not open a window (it needs OpenGL 3.3), and would crash
	-- in CloseWindow(): stop here instead
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(60)

constant FRAGMENT = `
#version 330
out vec4 finalColor;
uniform vec2 resolution;
uniform vec2 center;
uniform float scale;
uniform int maxIter;

void main()
{
    vec2 c = center + (gl_FragCoord.xy - 0.5 * resolution) * scale;
    vec2 z = vec2(0.0);
    int i;
    for (i = 0; i < maxIter; i++) {
        z = vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + c;
        if (dot(z, z) > 16.0) break;
    }
    if (i == maxIter) {
        finalColor = vec4(0.0, 0.0, 0.0, 1.0);
    } else {
        // a smooth count, so the bands blend
        float t = float(i) + 1.0 - log2(log2(dot(z, z)) / 2.0);
        t = t / 40.0;
        finalColor = vec4(0.5 + 0.5 * cos(6.2832 * (t + vec3(0.0, 0.15, 0.3))), 1.0);
    }
}
`
-- 0: no vertex shader of our own; raylib's default does
sequence shader = LoadShaderFromMemory(0, FRAGMENT)
constant LOC_RES = GetShaderLocation(shader, "resolution"),
	LOC_CENTER = GetShaderLocation(shader, "center"),
	LOC_SCALE = GetShaderLocation(shader, "scale"),
	LOC_ITER = GetShaderLocation(shader, "maxIter")

-- one buffer, big enough for any of the values
atom value = allocate(16)

procedure set_vec2(integer loc, sequence v)
	poke_c(value, Vector2, v)
	SetShaderValue(shader, loc, value, SHADER_UNIFORM_VEC2)
end procedure

procedure set_float(integer loc, atom f)
	poke_c(value, C_FLOAT, f)
	SetShaderValue(shader, loc, value, SHADER_UNIFORM_FLOAT)
end procedure

procedure set_int(integer loc, integer i)
	poke_c(value, C_INT, i)
	SetShaderValue(shader, loc, value, SHADER_UNIFORM_INT)
end procedure

constant HOME = {-0.6, 0}, HOME_SCALE = 3.2 / H
constant SPIRAL = {-0.743643887, 0.131825904}
sequence center = HOME
atom scale = HOME_SCALE
integer max_iter = 200, frames = 0

set_vec2(LOC_RES, {W, H})
while not WindowShouldClose() do
	-- the screen's y runs down, gl_FragCoord's up
	sequence m = GetMousePosition()
	sequence under = center + {m[1] - W / 2, H / 2 - m[2]} * scale
	atom wheel = GetMouseWheelMove()
	if shot_at then
		center += (SPIRAL - center) * 0.08
		scale *= 0.97
	elsif wheel != 0 then
		-- keep the point under the mouse where it is
		atom f = power(0.85, wheel)
		scale *= f
		center = under + (center - under) * f
	end if
	if IsMouseButtonDown(MOUSE_BUTTON_LEFT) then
		sequence d = GetMouseDelta()
		center -= {d[1], -d[2]} * scale
	end if
	if IsKeyPressed(KEY_EQUAL) or IsKeyPressed(KEY_KP_ADD) then
		max_iter = min({5000, max_iter * 2})
	elsif IsKeyPressed(KEY_MINUS) or IsKeyPressed(KEY_KP_SUBTRACT) then
		max_iter = max({50, floor(max_iter / 2)})
	elsif IsKeyPressed(KEY_R) then
		center = HOME
		scale = HOME_SCALE
	end if

	set_vec2(LOC_CENTER, center)
	set_float(LOC_SCALE, scale)
	set_int(LOC_ITER, max_iter)

	BeginDrawing()
	BeginShaderMode(shader)
	DrawRectangle(0, 0, W, H, WHITE)
	EndShaderMode()
	DrawRectangle(0, 0, W, 32, Fade(BLACK, 0.5))
	DrawText(TextFormat("zoom %.0fx   detail %d   wheel zoom   drag pan   +/- detail   R reset",
		{HOME_SCALE / scale, max_iter}, {C_DOUBLE, C_INT}), 10, 8, 18, RAYWHITE)
	DrawFPS(W - 90, 8)
	EndDrawing()

	frames += 1
	if frames = shot_at then
		TakeScreenshot("fractal.png")
		exit
	end if
end while
free(value)
UnloadShader(shader)
CloseWindow()

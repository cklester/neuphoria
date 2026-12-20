-- bricks.ex: a brick-breaker. Move the paddle with the mouse or the arrow
-- keys; space launches the ball. Clear the wall for the next level, which
-- is faster. P pauses.
--
--   eui bricks.ex [frames]
--
-- With a number of frames, the paddle plays itself, and the demo saves
-- bricks.png after that many frames and stops.
include std/convert.e
include std/math.e
include raylib/raylib.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if

constant W = 800, H = 450
constant COLS = 12, ROWS = 6, BW = 60, BH = 20, GAP = 4, TOP = 60
constant LEFT = (W - (COLS * (BW + GAP) - GAP)) / 2
constant ROW_COLORS = {RED, ORANGE, GOLD, GREEN, SKYBLUE, VIOLET}
constant PADDLE_W = 100, PADDLE_H = 14, PADDLE_Y = H - 40, R = 7

InitWindow(W, H, "Neuphoria + raylib: bricks")
if not IsWindowReady() then
	-- raylib could not open a window (it needs OpenGL 3.3), and would crash
	-- in CloseWindow(): stop here instead
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(60)

-- bricks[row][col] is 1 while the brick stands
sequence bricks
integer standing, score = 0, lives = 3, level = 1, paused = 0, frames = 0
atom paddle_x = W / 2
sequence ball, vel
integer stuck = 1  -- the ball sits on the paddle until launched

procedure new_wall()
	bricks = repeat(repeat(1, COLS), ROWS)
	standing = ROWS * COLS
end procedure

procedure serve()
	stuck = 1
	ball = {paddle_x, PADDLE_Y - R - 1}
	vel = {0, 0}
end procedure

procedure launch()
	atom speed = 4 + level
	atom a = (-60 + rand_range(0, 120)) * PI / 180   -- up, within 60 degrees
	vel = {speed * sin(a), -speed * cos(a)}
	stuck = 0
end procedure

function brick_rect(integer row, integer col)
	return {LEFT + (col - 1) * (BW + GAP), TOP + (row - 1) * (BH + GAP), BW, BH}
end function

new_wall()
serve()
while not WindowShouldClose() do
	if IsKeyPressed(KEY_P) then
		paused = not paused
	end if

	if not paused and lives > 0 then
		-- the paddle
		if shot_at then
			paddle_x += max({-8, min({8, ball[1] - paddle_x})})
		elsif IsKeyDown(KEY_LEFT) then
			paddle_x -= 8
		elsif IsKeyDown(KEY_RIGHT) then
			paddle_x += 8
		else
			sequence d = GetMouseDelta()
			if d[1] != 0 then
				paddle_x = GetMouseX()
			end if
		end if
		paddle_x = max({PADDLE_W / 2, min({W - PADDLE_W / 2, paddle_x})})

		if stuck then
			ball = {paddle_x, PADDLE_Y - R - 1}
			if IsKeyPressed(KEY_SPACE) or IsMouseButtonPressed(MOUSE_BUTTON_LEFT)
					or (shot_at and frames > 20) then
				launch()
			end if
		else
			ball += vel
			-- walls
			if ball[1] < R or ball[1] > W - R then
				vel[1] = -vel[1]
				ball[1] = max({R, min({W - R, ball[1]})})
			end if
			if ball[2] < R then
				vel[2] = -vel[2]
				ball[2] = R
			end if
			-- the paddle: where it hits sets the angle
			sequence pr = {paddle_x - PADDLE_W / 2, PADDLE_Y, PADDLE_W, PADDLE_H}
			if vel[2] > 0 and CheckCollisionCircleRec(ball, R, pr) then
				atom hit = (ball[1] - paddle_x) / (PADDLE_W / 2)    -- -1 to 1
				atom speed = sqrt(vel[1] * vel[1] + vel[2] * vel[2])
				atom a = hit * 60 * PI / 180
				vel = {speed * sin(a), -speed * cos(a)}
			end if
			-- bricks: bounce off the first one hit
			for row = 1 to ROWS do
				for col = 1 to COLS do
					if bricks[row][col] then
						sequence br = brick_rect(row, col)
						if CheckCollisionCircleRec(ball, R, br) then
							bricks[row][col] = 0
							standing -= 1
							score += (ROWS - row + 1) * 10
							-- side or top/bottom, by how deep the ball is in
							atom dx = min({abs(ball[1] - br[1]), abs(ball[1] - br[1] - BW)})
							atom dy = min({abs(ball[2] - br[2]), abs(ball[2] - br[2] - BH)})
							if dx < dy then
								vel[1] = -vel[1]
							else
								vel[2] = -vel[2]
							end if
							exit
						end if
					end if
				end for
			end for
			if standing = 0 then
				level += 1
				new_wall()
				serve()
			elsif ball[2] > H + R then
				lives -= 1
				serve()
			end if
		end if
	end if

	BeginDrawing()
	ClearBackground({20, 24, 36, 255})
	for row = 1 to ROWS do
		for col = 1 to COLS do
			if bricks[row][col] then
				sequence br = brick_rect(row, col)
				DrawRectangleRec(br, ROW_COLORS[row])
				DrawRectangleLinesEx(br, 1, Fade(BLACK, 0.3))
			end if
		end for
	end for
	DrawRectangleRounded({paddle_x - PADDLE_W / 2, PADDLE_Y, PADDLE_W, PADDLE_H}, 0.5, 6, RAYWHITE)
	DrawCircleV(ball, R, WHITE)
	DrawText(TextFormat("score %d", {score}), 10, 10, 20, RAYWHITE)
	DrawText(TextFormat("level %d", {level}), W / 2 - 40, 10, 20, RAYWHITE)
	for i = 1 to lives do
		DrawCircle(W - 20 * i, 20, 6, RED)
	end for
	if lives = 0 then
		DrawText("GAME OVER", W / 2 - MeasureText("GAME OVER", 40) / 2, H / 2, 40, RED)
	elsif paused then
		DrawText("PAUSED", W / 2 - MeasureText("PAUSED", 40) / 2, H / 2, 40, RAYWHITE)
	elsif stuck and not shot_at then
		DrawText("space to launch", W / 2 - MeasureText("space to launch", 20) / 2, H / 2 + 40, 20, GRAY)
	end if
	EndDrawing()

	frames += 1
	if frames = shot_at then
		TakeScreenshot("bricks.png")
		exit
	end if
end while
CloseWindow()

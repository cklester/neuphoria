-- crypto.ex: a live candle chart of Bitcoin, Ethereum or Solana, with the
-- trades as they are made. crypto_feed.e gets them from Bitstamp's public feed
-- while the window goes on being drawn, and connects again when it must. It
-- only shows prices: there is no account and no trading.
--
-- The mouse shows a candle's details; the wheel zooms.
--
-- It needs raygui for its buttons, and libcurl: see README.md. Without
-- WebSockets in libcurl, new trades come every two seconds.
--
--   eui crypto.ex [frames]

include std/async.e
include std/convert.e
include std/datetime.e as dt
include std/machine.e
include std/math.e
include std/net/webclient.e
include std/os.e
include raylib/raylib.e
include raylib/raygui.e
include crypto_feed.e

sequence cmd = command_line()
integer shot_at = 0
if length(cmd) >= 3 then
	shot_at = to_number(cmd[3])
end if
-- run-all.sh has an exchange of its own, so that CI needs no internet
object test_server = getenv("CRYPTO_TEST_SERVER")
if sequence(test_server) then
	feed_test_server(test_server)
end if

constant COINS = {"btcusd", "ethusd", "solusd"}, COIN_NAMES = {"Bitcoin", "Ethereum", "Solana"},
	STEPS = {60, 300, 900, 3600}

constant W = 1280, H = 720, FONT = 20
constant LEFT = 20, RIGHT = 810, TOP = 130, BOTTOM = 520 -- the candles
constant VOLUME_TOP = 550, VOLUME_BOTTOM = 630           -- the volume bars
constant TAPE = 930                                      -- the trades

-- The two colours were checked to be told apart by colour-blind people too
constant BACKGROUND = {20, 24, 31, 255}, GRID = {38, 44, 54, 255}, FAINT = {139, 148, 161, 255},
	TEXT = {226, 230, 236, 255}, UP = {38, 166, 154, 255}, DOWN = {239, 83, 80, 255},
	WAITING = {230, 180, 80, 255}

SetConfigFlags(FLAG_MSAA_4X_HINT)
InitWindow(W, H, "Neuphoria: live prices")
if not IsWindowReady() then
	puts(2, "could not open a window: raylib needs OpenGL 3.3\n")
	abort(1)
end if
SetTargetFPS(60)

procedure style(integer property, atom color)
	GuiSetStyle(DEFAULT, property, color)
end procedure
GuiSetStyle(DEFAULT, TEXT_SIZE, FONT)
style(BORDER_COLOR_NORMAL, #2E3541FF)
style(BASE_COLOR_NORMAL, #1C212AFF)
style(TEXT_COLOR_NORMAL, #8B94A1FF)
style(BORDER_COLOR_FOCUSED, #5B677AFF)
style(BASE_COLOR_FOCUSED, #262D38FF)
style(TEXT_COLOR_FOCUSED, #E2E6ECFF)
style(BORDER_COLOR_PRESSED, #8B94A1FF)
style(BASE_COLOR_PRESSED, #3A4454FF)
style(TEXT_COLOR_PRESSED, #FFFFFFFF)

-- raygui keeps which button of a group is down in memory, counted from 0
atom coin_down = allocate(4, 1), step_down = allocate(4, 1)
poke4(coin_down, 0)
poke4(step_down, 0)
integer coin = 1, step = 1
atom shown = 90 -- how many candles; the wheel changes it
integer frames = 0

-- times are shown as this computer's clock would
constant TIME_ZONE = floor((dt:to_unix(dt:now()) - dt:to_unix(dt:now_gmt())) / 900 + 0.5) * 900

-- Text ---------------------------------------------------------------------

procedure text_right(sequence s, atom right, atom y, sequence color, integer size = FONT)
	DrawText(s, right - MeasureText(s, size), y, size, color)
end procedure

-- 45180.5 as "45,180.50"; a price below 1000 gets a digit more
function price_text(atom p)
	if p < 1000 then
		return sprintf("%.3f", p)
	end if
	sequence s = sprintf("%.2f", p)
	integer at = length(s) - 5
	while at > 1 do
		s = s[1 .. at - 1] & ',' & s[at .. $]
		at -= 3
	end while
	return s
end function

function amount_text(atom amount)
	if amount >= 100 then
		return sprintf("%.1f", amount)
	elsif amount >= 1 then
		return sprintf("%.2f", amount)
	end if
	return sprintf("%.4f", amount)
end function

function time_text(atom t, sequence pattern = "%H:%M")
	return dt:format(dt:from_unix(t + TIME_ZONE), pattern)
end function

-- when a candle begins; an hour's candles go back for days
function time_of(sequence candle)
	if STEPS[step] = 3600 then
		return time_text(candle[CANDLE_TIME], "%d %b %H:%M")
	end if
	return time_text(candle[CANDLE_TIME])
end function

function color_of(sequence candle)
	if candle[CANDLE_CLOSE] < candle[CANDLE_OPEN] then
		return DOWN
	end if
	return UP
end function

-- a round distance between grid lines: 1, 2 or 5 and noughts
function round_step(atom range, integer lines)
	atom rough = range / lines
	atom unit = power(10, floor(log10(rough)))
	if rough > 5 * unit then
		return 10 * unit
	elsif rough > 2 * unit then
		return 5 * unit
	elsif rough > unit then
		return 2 * unit
	end if
	return unit
end function

-- The chart ----------------------------------------------------------------

procedure draw_chart()
	sequence all = feed_candles()
	if length(all) = 0 then
		DrawText("Loading the prices...", LEFT + 20, TOP + 20, FONT, FAINT)
		return
	end if
	integer n = min({floor(shown), length(all)})
	sequence list = all[$ - n + 1 .. $]

	atom low = list[1][CANDLE_LOW], high = list[1][CANDLE_HIGH], most = 0
	for i = 1 to n do
		sequence candle = list[i]
		if candle[CANDLE_LOW] < low then
			low = candle[CANDLE_LOW]
		end if
		if candle[CANDLE_HIGH] > high then
			high = candle[CANDLE_HIGH]
		end if
		if candle[CANDLE_VOLUME] > most then
			most = candle[CANDLE_VOLUME]
		end if
	end for
	atom room = (high - low) * 0.06
	if room = 0 then
		room = high * 0.001 -- the price has not moved at all
	end if
	low -= room
	high += room
	atom scale = (BOTTOM - TOP) / (high - low), wide = (RIGHT - LEFT) / n

	-- the grid, with its prices and times
	atom gap = round_step(high - low, 6)
	atom line = ceil(low / gap) * gap
	while line < high do
		atom y = BOTTOM - (line - low) * scale
		DrawLineV({LEFT, y}, {RIGHT, y}, GRID)
		DrawText(price_text(line), RIGHT + 10, y - 9, FONT, FAINT)
		line += gap
	end while
	DrawText("Volume", LEFT, VOLUME_TOP - 20, FONT, FAINT)
	DrawLineV({LEFT, VOLUME_BOTTOM}, {RIGHT, VOLUME_BOTTOM}, GRID)
	integer every = ceil((40 + MeasureText(time_of(list[1]), FONT)) / wide)
	for i = every to n by every do
		atom x = LEFT + (i - 0.5) * wide
		sequence s = time_of(list[i])
		atom half = MeasureText(s, FONT) / 2
		if x + half < RIGHT then
			DrawText(s, x - half, VOLUME_BOTTOM + 8, FONT, FAINT)
		end if
	end for

	-- the candles
	atom body = max({1, wide - 2})
	for i = 1 to n do
		sequence candle = list[i], color = color_of(candle)
		atom x = LEFT + (i - 0.5) * wide,
			upper = BOTTOM - (max({candle[CANDLE_OPEN], candle[CANDLE_CLOSE]}) - low) * scale,
			lower = BOTTOM - (min({candle[CANDLE_OPEN], candle[CANDLE_CLOSE]}) - low) * scale
		DrawLineV({x, BOTTOM - (candle[CANDLE_HIGH] - low) * scale},
			{x, BOTTOM - (candle[CANDLE_LOW] - low) * scale}, color)
		DrawRectangleRec({x - body / 2, upper, body, max({1, lower - upper})}, color)
		if most > 0 then
			atom tall = (VOLUME_BOTTOM - VOLUME_TOP) * candle[CANDLE_VOLUME] / most
			DrawRectangleRec({x - body / 2, VOLUME_BOTTOM - tall, body, tall}, color)
		end if
	end for

	-- the price now
	sequence last = list[$]
	atom now_y = BOTTOM - (last[CANDLE_CLOSE] - low) * scale
	DrawLineV({LEFT, now_y}, {RIGHT, now_y}, FAINT)
	DrawRectangleRec({RIGHT, now_y - 13, 112, 26}, TEXT)
	DrawText(price_text(last[CANDLE_CLOSE]), RIGHT + 10, now_y - 9, FONT, BACKGROUND)

	-- the candle under the mouse, or the last one, in words
	sequence mouse = GetMousePosition()
	integer chosen = n
	if shot_at then
		mouse = {LEFT + (RIGHT - LEFT) * 0.7, TOP + 100}
	end if
	if mouse[1] >= LEFT and mouse[1] < RIGHT and mouse[2] >= TOP and mouse[2] <= VOLUME_BOTTOM then
		chosen = min({n, floor((mouse[1] - LEFT) / wide) + 1})
		atom x = LEFT + (chosen - 0.5) * wide
		DrawLineV({x, TOP}, {x, VOLUME_BOTTOM}, FAINT)
	end if
	sequence candle = list[chosen], words = {
		"", time_of(candle),
		"open", price_text(candle[CANDLE_OPEN]), "high", price_text(candle[CANDLE_HIGH]),
		"low", price_text(candle[CANDLE_LOW]), "close", price_text(candle[CANDLE_CLOSE]),
		"volume", sprintf("%.4g", candle[CANDLE_VOLUME])}
	atom at = LEFT
	for i = 1 to length(words) by 2 do
		if length(words[i]) then
			DrawText(words[i], at, TOP - 50, FONT, FAINT)
			at += MeasureText(words[i], FONT) + 6
		end if
		DrawText(words[i + 1], at, TOP - 50, FONT, TEXT)
		at += MeasureText(words[i + 1], FONT) + 14
	end for
end procedure

procedure draw_trades()
	DrawText("Trades", TAPE, TOP - 50, FONT, TEXT)
	DrawText("time", TAPE, TOP - 18, FONT, FAINT)
	text_right("price", TAPE + 180, TOP - 18, FAINT)
	text_right("amount", W - 20, TOP - 18, FAINT)
	sequence list = feed_trades()
	for i = 1 to min({22, length(list)}) do
		sequence trade = list[i], word = "buy", color = UP
		if trade[TRADE_IS_SELL] then
			word = "sell"
			color = DOWN
		end if
		atom y = TOP - 14 + i * 24
		DrawText(time_text(trade[TRADE_TIME], "%H:%M:%S"), TAPE, y, FONT, FAINT)
		text_right(price_text(trade[TRADE_PRICE]), TAPE + 180, y, TEXT)
		DrawRectangleRec({TAPE + 192, y + 4, 10, 10}, color)
		DrawText(word, TAPE + 206, y, FONT, FAINT)
		text_right(amount_text(trade[TRADE_AMOUNT]), W - 20, y, TEXT)
	end for
end procedure

procedure draw_status()
	sequence status = feed_status(), color = WAITING, line = "connecting to " & feed_source()
	if status[1] = FEED_LIVE then
		color = UP
		line = "live from " & feed_source()
		if not feed_is_streaming() then
			line &= ", every 2 seconds"
		end if
	elsif status[1] = FEED_WAITING then
		color = DOWN
		line = sprintf("not connected: %s. Trying again in %d s", {status[2], ceil(status[3])})
	end if
	DrawCircle(LEFT + 6, H - 24, 6, color)
	DrawText(line, LEFT + 22, H - 33, FONT, FAINT)
	text_right(sprintf("%d frames a second", GetFPS()), W - 20, H - 33, FAINT)
end procedure

procedure draw_controls()
	integer ignored = GuiToggleGroup({LEFT, 20, 110, 32}, "Bitcoin;Ethereum;Solana", coin_down)
	ignored = GuiToggleGroup({LEFT + 360, 20, 70, 32}, "1 m;5 m;15 m;1 h", step_down)
	integer new_coin = peek4s(coin_down) + 1, new_step = peek4s(step_down) + 1
	if new_coin != coin or new_step != step then
		coin = new_coin
		step = new_step
		feed_start(COINS[coin], STEPS[step])
	end if
	sequence list = feed_candles()
	if length(list) then
		sequence p = price_text(list[$][CANDLE_CLOSE])
		text_right(p, W - 20, 16, TEXT, 40)
		text_right(COIN_NAMES[coin] & " in US dollars", W - 240, 26, FAINT)
	end if
end procedure

feed_start(COINS[coin], STEPS[step])

integer failed = 0
while not WindowShouldClose() do
	frames += 1
	shown = max({20, min({300, shown * power(0.9, GetMouseWheelMove())})})

	BeginDrawing()
	ClearBackground(BACKGROUND)
	draw_controls()
	draw_chart()
	draw_trades()
	draw_status()
	EndDrawing()
	task_yield() -- the feed's turn

	if shot_at and frames >= shot_at then
		sequence status = feed_status()
		if status[1] = FEED_LIVE and length(feed_trades()) then
			TakeScreenshot("crypto.png")
			exit
		elsif GetTime() > 30 then
			printf(2, "no prices after 30 seconds: %s\n", {status[2]})
			failed = 1
			exit
		end if
	end if
end while

feed_stop()
CloseWindow()
abort(failed)

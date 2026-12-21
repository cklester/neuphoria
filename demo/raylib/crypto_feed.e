-- crypto_feed.e: candles and trades of a cryptocurrency, live from Bitstamp's
-- public feed, for crypto.ex. No window here, and no account or key: it only
-- reads prices.
--
-- feed_start() starts a job of std/async.e that connects, loads the past
-- candles, and then adds each trade as it comes. It connects again when the
-- connection is lost. The program calls the feed_...() functions whenever it
-- draws, and gives the job its turn with task_yield().

include std/async.e
include std/convert.e
include std/json.e
include std/net/webclient.e as web

-- Everything that belongs to this exchange is in these four and in
-- parse_history() and handle(). Before you show an exchange's data to others
-- or earn money with it, read its terms: Bitstamp's ask for a licence for
-- commercial use.
sequence source = "Bitstamp"
sequence http_server = "https://www.bitstamp.net", ws_server = "wss://ws.bitstamp.net"
constant HISTORY = "/api/v2/ohlc/%s/?step=%d&limit=%d"
constant SUBSCRIBE = `{"event":"bts:subscribe","data":{"channel":"live_trades_%s"}}`,
	HEARTBEAT = `{"event":"bts:heartbeat"}`

constant HISTORY_LENGTH = 300, MAX_CANDLES = 1000, MAX_TRADES = 50

-- a candle: what the price did in one step of time, which begins at
-- CANDLE_TIME, in seconds since 1970
public enum CANDLE_TIME, CANDLE_OPEN, CANDLE_HIGH, CANDLE_LOW, CANDLE_CLOSE, CANDLE_VOLUME
public enum TRADE_TIME, TRADE_PRICE, TRADE_AMOUNT, TRADE_IS_SELL
public enum FEED_STOPPED, FEED_LOADING, FEED_LIVE, FEED_WAITING

sequence candles = {}, trades = {}, problem = ""
integer state = FEED_STOPPED, tries = 0, connections = 0
atom job = 0, retry_at = 0
atom quiet_limit = 30, first_delay = 1

-- What the program reads ---------------------------------------------------

-- the candles, the oldest first
public function feed_candles()
	return candles
end function

-- the last trades, the newest first
public function feed_trades()
	return trades
end function

-- {FEED_..., what went wrong, seconds until the next try}
public function feed_status()
	atom left = 0
	if state = FEED_WAITING and retry_at > time() then
		left = retry_at - time()
	end if
	return {state, problem, left}
end function

-- the name of the exchange
public function feed_source()
	return source
end function

-- how many times it has connected since feed_start()
public function feed_connections()
	return connections
end function

-- What comes in ------------------------------------------------------------

function number(object x)
	if atom(x) then
		return x
	elsif not json_valid(x) or length(x) = 0 or x[1] < 0 then
		return 0 -- not a string of digits
	end if
	return to_number(x)
end function

-- returns the candles, or a message about what is wrong
function parse_history(sequence text)
	object rows = json_get(json_parse(text), {"data", "ohlc"})
	if atom(rows) then
		return "the exchange sent no candles"
	end if
	rows = json_values(rows)
	sequence list = {}
	for i = 1 to length(rows) do
		sequence candle = {
			number(json_get(rows[i], "timestamp")), number(json_get(rows[i], "open")),
			number(json_get(rows[i], "high")), number(json_get(rows[i], "low")),
			number(json_get(rows[i], "close")), number(json_get(rows[i], "volume"))}
		if find(0, candle[CANDLE_TIME .. CANDLE_CLOSE]) = 0 then
			list = append(list, candle)
		end if
	end for
	if length(list) = 0 then
		return "the exchange sent no candles"
	end if
	return {list}
end function

-- counted: 0 if the volume of this trade may be in the candles already
procedure add_trade(sequence trade, integer step, integer counted)
	trades = prepend(trades, trade)
	if length(trades) > MAX_TRADES then
		trades = trades[1 .. MAX_TRADES]
	end if

	atom price = trade[TRADE_PRICE],
		start = floor(trade[TRADE_TIME] / step) * step,
		last = candles[$][CANDLE_TIME]
	if start < last or start > last + MAX_CANDLES * step then
		return -- too late for the last candle, or a time that makes no sense
	end if
	while last < start do
		-- a step without a trade gets a flat candle
		last += step
		atom before = candles[$][CANDLE_CLOSE]
		if last = start then
			before = price
		end if
		candles = append(candles, {last, before, before, before, before, 0})
	end while
	if length(candles) > MAX_CANDLES then
		candles = candles[$ - MAX_CANDLES + 1 .. $]
	end if

	sequence candle = candles[$]
	if price > candle[CANDLE_HIGH] then
		candle[CANDLE_HIGH] = price
	end if
	if price < candle[CANDLE_LOW] then
		candle[CANDLE_LOW] = price
	end if
	candle[CANDLE_CLOSE] = price
	if counted then
		candle[CANDLE_VOLUME] += trade[TRADE_AMOUNT]
	end if
	candles[$] = candle
end procedure

-- a message from the exchange. Returns 0 if it wants us to connect again.
function handle(sequence text, integer step, integer counted)
	object message = json_parse(text)
	object event = json_get(message, "event")
	if equal(event, "bts:request_reconnect") then
		return 0
	elsif equal(event, "trade") then
		object data = json_get(message, "data")
		sequence trade = {number(json_get(data, "timestamp")), number(json_get(data, "price")),
			number(json_get(data, "amount")), equal(json_get(data, "type"), 1)}
		if trade[TRADE_TIME] > 0 and trade[TRADE_PRICE] > 0 then
			add_trade(trade, step, counted)
		end if
	end if
	return 1
end function

-- The job ------------------------------------------------------------------

-- Every wait here ends early when the job is cancelled. After one, look at
-- cancelled() before writing to the variables above: they may belong to the
-- next feed_start() by then.

-- follow the feed until something goes wrong, and return what
function follow(integer ws, sequence coin, integer step)
	-- Subscribe first, so that no trade is missed between the candles and the
	-- feed. The trades wait in the WebSocket meanwhile.
	object r = ws_send(ws, sprintf(SUBSCRIBE, {coin}))
	if web:is_error(r) then
		return r[2]
	end if
	r = web:http_get(http_server & sprintf(HISTORY, {coin, step, HISTORY_LENGTH}), {}, 10)
	if cancelled() then
		return ""
	elsif web:is_error(r) then
		return r[2]
	elsif r[HTTP_STATUS] != 200 then
		return sprintf("the exchange answered with status %d", r[HTTP_STATUS])
	end if
	r = parse_history(r[HTTP_BODY])
	if length(r) != 1 then
		return r
	end if
	candles = r[1]
	state = FEED_LIVE
	problem = ""
	connections += 1

	atom began = time(), heard = began, asked = began
	integer counted = 0
	while not cancelled() do
		object m = ws_recv(ws)
		if atom(m) then
			counted = 1 -- what comes from now on is new
			if time() - heard > quiet_limit then
				-- A lost connection can look like a quiet one, so the exchange
				-- is asked for a sign of life now and then
				return "the exchange went quiet"
			elsif time() - asked > quiet_limit / 3 then
				asked = time()
				r = ws_send(ws, HEARTBEAT)
				if web:is_error(r) then
					return r[2]
				end if
			end if
			wait_for(after(0.02))
		elsif web:is_error(m) then
			return m[2]
		elsif m[1] = WS_CLOSE then
			return "the exchange closed the connection"
		else
			heard = time()
			if heard - began > quiet_limit / 3 then
				tries = 0 -- it works: the next try, if any, comes soon
			end if
			if not handle(m[2], step, counted) then
				return "the exchange asked us to connect again"
			end if
		end if
	end while
	return ""
end function

procedure run(sequence coin, integer step)
	while not cancelled() do
		state = FEED_LOADING
		object ws = ws_connect(ws_server, {}, 10)
		sequence why
		if web:is_error(ws) then
			why = ws[2]
		else
			why = follow(ws, coin, step)
			if not cancelled() then
				state = FEED_LOADING
			end if
			ws_close(ws)
		end if
		if cancelled() then
			return
		end if
		-- wait 1, 2, 4, 8, 16 and then always 30 seconds
		tries += 1
		atom delay = 30
		if tries <= 5 then
			delay = power(2, tries - 1)
		end if
		delay *= first_delay
		problem = why
		state = FEED_WAITING
		retry_at = time() + delay
		wait_for(after(delay))
	end while
end procedure

-- What the program calls ---------------------------------------------------

public procedure feed_stop()
	if job then
		cancel(job)
		job = 0
	end if
	state = FEED_STOPPED
	problem = ""
end procedure

-- coin: such as "btcusd"; step: the length of a candle in seconds
public procedure feed_start(sequence coin, integer step)
	feed_stop()
	candles = {}
	trades = {}
	tries = 0
	connections = 0
	state = FEED_LOADING
	job = async(routine_id("run"), {coin, step})
end procedure

-- For tests: another server ("127.0.0.1:8080"), how long it may be quiet, and
-- the wait before the first new try
public procedure feed_test_server(sequence address, atom quiet = 30, atom delay = 1)
	source = "a test exchange"
	http_server = "http://" & address
	ws_server = "ws://" & address
	quiet_limit = quiet
	first_delay = delay
end procedure

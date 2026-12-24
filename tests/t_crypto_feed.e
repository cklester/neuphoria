-- demo/raylib/crypto_feed.neu, against an exchange that is made up here, on
-- 127.0.0.1: this program starts itself again to run it. Nothing goes to the
-- internet. run-all.sh in demo/raylib uses the exchange too, with "auto", which
-- makes trades by itself.
include std/async.e
include std/cmdline.e
include std/convert.e
include std/datetime.e as dt
include std/net/webclient.e as web
include std/os.e
include std/pipeio.e as pipe
include std/rand.e
include std/search.e
include std/sequence.e
include std/text.e
include std/unittest.e
include curl_server.e
include ../demo/raylib/crypto_feed.neu

ifdef not BITS64 then
	test_report()
	abort(0)
end ifdef

constant cmd = command_line()

-- The exchange -------------------------------------------------------------

integer automatic = 0, muted = 0, broken = 0
atom clock_at_start = 0, price = 129.9, next_trade = 0

function server_time()
	if automatic then
		return dt:to_unix(dt:now_gmt())
	end if
	return clock_at_start -- stands still, so that a test knows the last candle
end function

-- the trades that /api/v2/transactions/ gives, the newest first
integer trade_number = 0, dull = 0
sequence made = {}

procedure trade(sequence coin, atom p, atom amount, integer kind, atom at)
	trade_number += 1
	made = prepend(made, {coin, sprintf(
		`{"amount":"%g","date":"%d","price":"%.2f","tid":"%d","type":"%d"}`,
		{amount, at, p, trade_number, kind})})
	if length(made) > 200 then
		made = made[1 .. 200]
	end if
	send_tagged("live_trades_" & coin, sprintf(
		`{"data":{"id":1,"timestamp":"%d","amount":%g,"price":%.2f,"type":%d},"channel":"live_trades_%s","event":"trade"}`,
		{at, amount, p, kind, coin}))
end procedure

function exchange_request(sequence path)
	sequence part = split(path, '/')
	if match("/api/v2/ohlc/", path) = 1 then
		if broken then
			broken -= 1
			return `{"code":"no luck"}`
		end if
		integer step = to_number(part[6][match("step=", part[6]) + 5 .. find('&', part[6]) - 1]),
			count = 300
		atom last = floor(server_time() / step) * step
		sequence rows = ""
		for i = 1 to count do
			atom open = 100 + i / 10
			rows &= sprintf(`{"timestamp":"%d","open":"%.2f","high":"%.2f","low":"%.2f","close":"%.2f","volume":"%d"}`,
				{last - (count - i) * step, open - 0.1 * remainder(i, 3), open + 0.2, open - 0.4, open - 0.1, remainder(i, 7)})
			if i < count then
				rows &= ", "
			end if
		end for
		return `{"data": {"pair": "X", "ohlc": [` & rows & "]}}"
	elsif match("/api/v2/transactions/", path) = 1 then
		if dull then
			dull -= 1
			return `{"code":"no luck"}`
		end if
		sequence rows = {}
		for i = 1 to length(made) do
			if equal(made[i][1], part[5]) then
				rows = append(rows, made[i][2])
			end if
		end for
		return '[' & join(rows, ", ") & ']'
	elsif equal(part[2], "dull") then
		dull = to_number(part[3])
	elsif equal(part[2], "trade") then
		-- /trade/coin/price/amount/type/time
		trade(part[3], to_number(part[4]), to_number(part[5]), to_number(part[6]), to_number(part[7]))
	elsif equal(path, "/hang-up") then
		hang_up()
	elsif equal(path, "/ask-again") then
		send_tagged("live_trades_btcusd", `{"event":"bts:request_reconnect","channel":"","data":""}`)
	elsif equal(path, "/nonsense") then
		send_tagged("live_trades_btcusd", `{"event":"trade","data":{"price":"x"}}`)
		send_tagged("live_trades_btcusd", `{"event":"trade","data":[]}`)
		send_tagged("live_trades_btcusd", `{"event":`)
		send_tagged("live_trades_btcusd", `[1, 2]`)
	elsif equal(part[2], "mute") then
		muted = to_number(part[3])
	elsif equal(part[2], "broken") then
		broken = to_number(part[3])
	else
		return 0
	end if
	return "{}"
end function

function exchange_message(integer c, sequence text)
	if match("bts:subscribe", text) then
		integer at = match("live_trades_", text)
		set_tag(c, text[at .. find_from('"', text, at) - 1])
		send_text(c, `{"event":"bts:subscription_succeeded","data":{}}`)
	elsif not muted then
		send_text(c, `{"event":"bts:heartbeat","channel":"","data":{"status":"success"}}`)
	end if
	return 1
end function

procedure exchange_tick()
	if automatic and time() >= next_trade then
		next_trade = time() + 0.05
		price += (rand(101) - 51) / 200
		sequence coins = {"btcusd", "ethusd", "solusd"}
		for i = 1 to length(coins) do
			trade(coins[i], price, rand(200) / 100, rand(2) - 1, server_time())
		end for
	end if
end procedure

if length(cmd) >= 4 and equal(cmd[3], "--fake-exchange") then
	automatic = length(cmd) = 5
	clock_at_start = dt:to_unix(dt:now_gmt())
	on_request = routine_id("exchange_request")
	on_message = routine_id("exchange_message")
	on_tick = routine_id("exchange_tick")
	run_server(cmd[4])
	abort(0)
end if

-- The tests ----------------------------------------------------------------

if not web_available() then
	puts(1, "no libcurl: skipping these tests\n")
	test_report()
	abort(0)
end if

-- start the exchange
constant port = free_port(), address = "127.0.0.1:" & port
sequence start_server
ifdef EUC then
	start_server = {cmd[1]}
elsedef
	start_server = {cmd[1]} & option_switches() & {cmd[2]}
end ifdef
setenv("no_proxy", "127.0.0.1", 1)
object child = pipe:exec(build_commandline(start_server & {"--fake-exchange", port}), pipe:create())
test_true("the exchange starts", sequence(child))
object r = 0
for i = 1 to 100 do
	r = web:http_get("http://" & address & "/hello", {}, 5)
	if not web:is_error(r) then
		exit
	end if
	wait_for(after(0.1))
end for
if web:is_error(r) then
	test_fail("no answer from the exchange: " & r[2])
	test_report()
	abort(0)
end if

procedure tell(sequence path)
	object r = web:http_get("http://" & address & path, {}, 5)
	if web:is_error(r) then
		test_equal("tell the exchange " & path, "", r[2])
	end if
end procedure

-- wait until the feed is in a state, and has connected so many times
function reaches(integer state, integer connected = 0)
	atom stop_at = time() + 10
	while time() < stop_at do
		sequence s = feed_status()
		if s[1] = state and feed_connections() >= connected then
			return 1
		end if
		wait_for(after(0.01))
	end while
	-- say why, for a failure that comes only now and then
	puts(1, "the feed is not in state " & sprint(state) & " with " & sprint(connected) &
		" connections, but: " & sprint(feed_status()) & ", " & sprint(feed_connections()) & "\n")
	return 0
end function

function trades_reach(integer n)
	atom stop_at = time() + 10
	while length(feed_trades()) < n and time() < stop_at do
		wait_for(after(0.01))
	end while
	return length(feed_trades())
end function

function vslot(sequence s)
	return s[1]
end function

-- without WebSockets
feed_test_server(address, 30, 0.1, 0)
test_equal("it does without WebSockets", 0, feed_is_streaming())
tell("/trade/solusd/131/1/0/99") -- long ago
feed_start("solusd", 60)
test_true("live by asking", reaches(FEED_LIVE, 1))
test_equal("the trades so far", 1, trades_reach(1))
sequence asked = feed_candles()
atom last_minute = asked[$][CANDLE_TIME]
test_equal("all candles by asking", 300, length(asked))
tell(sprintf("/trade/solusd/140.5/2/0/%d", last_minute + 5))
tell(sprintf("/trade/btcusd/7/2/0/%d", last_minute + 5))
tell(sprintf("/trade/solusd/90/0.5/1/%d", last_minute + 59))
test_equal("new trades by asking", 3, trades_reach(3))
wait_for(after(0.5))
test_equal("each trade once", 3, length(feed_trades()))
test_equal("the newest first", {last_minute + 59, 90, 0.5, 1}, vslot(feed_trades()))
asked = feed_candles()
test_equal("they change the last candle", {130.0, 140.5, 90, 90, 8.5}, asked[$][CANDLE_OPEN .. $])
tell("/dull/2")
test_true("after a bad answer it goes on", reaches(FEED_LIVE, 2))
feed_start("ethusd", 300)
test_true("another coin by asking", reaches(FEED_LIVE, 1))
wait_for(after(0.3))
test_equal("which has no trades", {}, feed_trades())
feed_stop()
wait_for(after(0.3))
test_true("no job is left", is_alone())

if ws_available(0) then
feed_test_server(address, 30, 0.1)
test_equal("stopped at first", {FEED_STOPPED, "", 0}, feed_status())
feed_start("btcusd", 60)
sequence status = feed_status()
test_equal("loading", FEED_LOADING, status[1])
test_true("live", reaches(FEED_LIVE, 1))
sequence c = feed_candles()
test_equal("all candles", 300, length(c))
test_equal("the first one", {100.0, 100.3, 99.7, 100.0, 1}, c[1][CANDLE_OPEN .. $])
atom t = c[$][CANDLE_TIME]
test_equal("a minute apart", 299 * 60, t - c[1][CANDLE_TIME])
test_equal("no trades yet", {}, feed_trades())
wait_for(after(0.2)) -- so that the feed has nothing more to read

tell(sprintf("/trade/btcusd/140.5/2/0/%d", t + 5))
test_equal("a trade", 1, trades_reach(1))
test_equal("as it was", {{t + 5, 140.5, 2, 0}}, feed_trades())
c = feed_candles()
test_equal("it raises the last candle", {130.0, 140.5, 129.6, 140.5, 8}, c[$][CANDLE_OPEN .. $])
tell(sprintf("/trade/btcusd/90/0.5/1/%d", t + 59))
test_equal("another trade", 2, trades_reach(2))
c = feed_candles()
test_equal("it lowers the last candle", {130.0, 140.5, 90, 90, 8.5}, c[$][CANDLE_OPEN .. $])
test_equal("still 300", 300, length(c))
test_equal("the newest is first", {t + 59, 90, 0.5, 1}, vslot(feed_trades()))

tell(sprintf("/trade/btcusd/95/1/0/%d", t + 185))
test_equal("a trade after a quiet time", 3, trades_reach(3))
c = feed_candles()
test_equal("three more candles", 303, length(c))
test_equal("flat ones between", {{t + 60, 90, 90, 90, 90, 0}, {t + 120, 90, 90, 90, 90, 0}}, c[301 .. 302])
test_equal("a new one", {t + 180, 95, 95, 95, 95, 1}, c[$])
tell(sprintf("/trade/btcusd/1/1/0/%d", t + 10))
test_equal("a late trade", 4, trades_reach(4))
test_equal("it changes no candle", c, feed_candles())
tell("/trade/btcusd/1/1/0/99999999999")
test_equal("a trade in the far future", 5, trades_reach(5))
test_equal("it changes no candle either", c, feed_candles())
tell("/nonsense")
tell(sprintf("/trade/btcusd/96/1/0/%d", t + 186))
test_equal("nonsense is left out", 6, trades_reach(6))
test_equal("and the feed goes on", 1, feed_connections())

-- lost connections
tell("/hang-up")
test_true("it connects again", reaches(FEED_LIVE, 2))
test_equal("with candles from the exchange", 300, length(feed_candles()))
tell(sprintf("/trade/btcusd/97/1/0/%d", t + 6))
test_equal("and trades", 7, trades_reach(7))
tell("/ask-again")
test_true("it does as it is asked", reaches(FEED_LIVE, 3))

-- answers without candles
tell("/broken/2")
tell("/hang-up")
test_true("it keeps trying", reaches(FEED_LIVE, 4))
test_equal("with nothing left to say", {FEED_LIVE, "", 0}, feed_status())

-- another coin: nothing of the old one stays
feed_start("ethusd", 3600)
test_equal("empty at once", {{}, {}}, {feed_candles(), feed_trades()})
test_true("the other coin", reaches(FEED_LIVE, 1))
c = feed_candles()
test_equal("an hour apart", 3600, c[2][CANDLE_TIME] - c[1][CANDLE_TIME])
tell(sprintf("/trade/btcusd/97/1/0/%d", t))
tell(sprintf("/trade/ethusd/98/1/0/%d", t))
test_equal("only its trades", 1, trades_reach(1))
wait_for(after(0.1))
test_equal("still only its trades", 1, length(feed_trades()))

-- changes in quick succession: the last one counts
for i = 1 to 5 do
	feed_start("btcusd", 60)
	wait_for(after(0.01))
	feed_start("solusd", 300)
	wait_for(after(0.01))
end for
test_true("the last one is live", reaches(FEED_LIVE, 1))
wait_for(after(0.3))
c = feed_candles()
test_equal("five minutes apart", 300, c[2][CANDLE_TIME] - c[1][CANDLE_TIME])
test_equal("it connected once", 1, feed_connections())

-- an exchange that goes quiet
tell("/mute/1")
feed_test_server(address, 0.6, 0.1)
test_true("it notices the quiet", reaches(FEED_LIVE, 2))
tell("/mute/0")
wait_for(after(0.1))
integer before = feed_connections()
wait_for(after(1.5))
test_true("a sign of life is enough", feed_connections() <= before + 1)

-- no exchange at all
feed_stop()
status = feed_status()
test_equal("stopped", FEED_STOPPED, status[1])
feed_test_server("127.0.0.1:1", 30, 0.1)
feed_start("btcusd", 60)
test_true("it waits for the next try", reaches(FEED_WAITING))
status = feed_status()
test_true("and says why", length(status[2]) > 0)
feed_stop()
wait_for(after(0.3))
test_true("nothing is left running", is_alone())
else
	puts(1, "no WebSockets in libcurl: skipping their tests\n")
end if

object ignored = web:http_get("http://" & address & "/quit", {}, 2)
if sequence(child) then
	pipe:kill(child)
end if
test_report()

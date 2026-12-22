-- demo/raylib/dashboard_feed.neu, against weather, earthquakes and prices that
-- are made up here, on 127.0.0.1: this program starts itself again to serve
-- them. Nothing goes to the internet. run-all.sh in demo/raylib uses the same
-- server for dashboard.neu's picture.
include std/async.e
include std/cmdline.e
include std/convert.e
include std/datetime.e as dt
include std/math.e
include std/net/webclient.e as web
include std/os.e
include std/pipeio.e as pipe
include std/rand.e
include std/search.e
include std/sequence.e
include std/unittest.e
include std/utils.e
include curl_server.e
include ../demo/raylib/dashboard_feed.neu

ifdef not BITS64 then
	test_report()
	abort(0)
end ifdef

constant cmd = command_line()

-- The made-up sources ----------------------------------------------------------

integer no_quakes = 0

function numbers(sequence list, sequence format)
	sequence s = ""
	for i = 1 to length(list) do
		s &= sprintf(format, list[i])
		if i < length(list) then
			s &= ','
		end if
	end for
	return "[" & s & "]"
end function

function forecast()
	atom now = dt:to_unix(dt:now_gmt())
	atom hour = now - remainder(now, 3600) - 3600
	sequence times = {}, temps = {}, rain = {}
	for i = 0 to 47 do
		times &= hour + i * 3600
		temps &= round(10 * (2 + 6 * sin(i / 24 * 2 * PI))) / 10
		rain &= remainder(i * 7, 60)
	end for
	return sprintf(`{"utc_offset_seconds":-21600,"current":{"time":%d,"temperature_2m":%g,` &
		`"weather_code":71,"wind_speed_10m":12.5},"hourly":{"time":%s,` &
		`"temperature_2m":%s,"precipitation_probability":%s}}`,
		{now, temps[2], numbers(times, "%d"), numbers(temps, "%g"), numbers(rain, "%d")})
end function

function earthquakes()
	atom ms = dt:to_unix(dt:now_gmt()) * 1000
	-- one in Japan with a long O (U+014C), one with no magnitude, and the
	-- largest neither first nor last
	sequence list = {
		{2.1, `"10 km N of Somewhere, CA"`, -118.2, 34.1},
		{6.2, `"20 km E of \u014Carai, Japan"`, 140.6, 36.3},
		{-1, `null`, 0, 0},
		{4.4, `"Off the coast"`, -71.5, -33}
	}
	sequence features = {}
	for i = 1 to length(list) do
		sequence q = list[i], mag = sprintf("%g", q[1])
		if q[1] < 0 then
			mag = "null"
		end if
		features = append(features, sprintf(`{"type":"Feature","properties":{"mag":%s,` &
			`"place":%s,"time":%d},"geometry":{"type":"Point","coordinates":[%g,%g,10]}}`,
			{mag, q[2], ms - i * 3600000, q[3], q[4]}))
	end for
	return `{"type":"FeatureCollection","features":[` & join(features, ",") & "]}"
end function

constant PRICES = {44890.12, 1478.5, 57.25}

function source(sequence path)
	if match("/v1/forecast?", path) = 1 then
		return forecast()
	elsif match("/v1/search?name=Nowhere", path) = 1 then
		return `{"generationtime_ms":0.1}`
	elsif match("/v1/search?name=", path) = 1 then
		return `{"results":[{"name":"S\u00E3o Testo","country":"Testland",` &
			`"country_code":"BR","latitude":-23.5,"longitude":-46.6}]}`
	elsif match("/earthquakes/", path) = 1 then
		if no_quakes then
			return 0 -- a 400 from curl_server.e
		end if
		return earthquakes()
	elsif match("/api/v2/ticker/", path) = 1 then
		integer c = find(path[16 .. 21], COINS)
		return sprintf(`{"last":"%.2f","percent_change_24":"%s"}`,
			{PRICES[c], iff(c = 2, "1.25", "-2.10")})
	elsif match("/api/v2/ohlc/", path) = 1 then
		integer c = find(path[14 .. 19], COINS)
		sequence list = {}
		atom now = dt:to_unix(dt:now_gmt())
		-- the newest first, which the feed must put right
		for i = 59 to 0 by -1 do
			list = append(list, sprintf(`{"timestamp":"%d","close":"%.2f"}`,
				{now - i * 60, PRICES[c] * (1 + i / 1000)}))
		end for
		return `{"data":{"pair":"X","ohlc":[` & join(reverse(list), ",") & "]}}"
	end if
	return 0
end function

if length(cmd) >= 4 and equal(cmd[3], "--fake-sources") then
	if length(cmd) = 5 then
		no_quakes = equal(cmd[5], "no-quakes")
	end if
	on_request = routine_id("source")
	run_server(cmd[4])
	abort(0)
end if

-- Reading the answers, with no server ---------------------------------------------

function ok(sequence result)
	return result[1]
end function


test_equal("for_font keeps Latin-1", "S\xC3\xA3o Paulo", for_font("S\xC3\xA3o Paulo"))
test_equal("for_font folds Latin Extended-A", "Ercis, Oarai, L\xC3\xB3dz",
	for_font("Erci\xC5\x9F, \xC5\x8Carai, \xC5\x81\xC3\xB3d\xC5\xBA"))
test_equal("for_font marks what it cannot show", "Tokyo ??", for_font("Tokyo \xE6\x9D\xB1\xE4\xBA\xAC"))
test_equal("url_encode", "S%C3%A3o%20Paulo%2C%20BR", url_encode("S\xC3\xA3o Paulo, BR"))
test_equal("describe a code", "Snow", describe(73))
test_equal("describe an unknown code", "Weather code 42", describe(42))

sequence r = parse_weather(forecast())
test_true("a forecast is read", r[1])
if r[1] then
	test_equal("25 hours of it", 25, length(r[2][W_HOURS]))
	test_equal("with a temperature for each", 25, length(r[2][W_TEMPERATURES]))
	test_equal("the weather code", 71, r[2][W_CODE])
	test_equal("the offset from UTC", -21600, r[2][W_OFFSET])
end if
test_false("garbled weather is a problem", ok(parse_weather("{nope")))
test_false("weather without hours is a problem", ok(parse_weather(`{"current":{}}`)))

r = parse_quakes(earthquakes())
test_true("earthquakes are read", r[1])
if r[1] then
	test_equal("those with a magnitude", 3, length(r[2]))
	test_equal("the largest first", 6.2, r[2][1][Q_MAGNITUDE])
	test_equal("its place, for the font", "20 km E of Oarai, Japan", r[2][1][Q_PLACE])
	test_equal("where it was", {140.6, 36.3}, r[2][1][Q_LON .. Q_LAT])
end if

r = parse_ticker(`{"last":"57.25","percent_change_24":"-1.5"}`)
test_equal("a ticker", {1, {57.25, -1.5}}, r)
test_false("a ticker with no price is a problem", ok(parse_ticker(`{"code":"no"}`)))
r = parse_history(`{"data":{"ohlc":[{"timestamp":"20","close":"2"},{"timestamp":"10","close":"1"}]}}`)
test_equal("a price history, the oldest first", {1, {1, 2}}, r)

-- The jobs, against the made-up sources -------------------------------------------

if not web_available() then
	puts(1, "no libcurl: skipping the rest\n")
	test_report()
	abort(0)
end if

sequence start_server
ifdef EUC then
	start_server = {cmd[1]}
elsedef
	start_server = {cmd[1]} & option_switches() & {cmd[2]}
end ifdef
setenv("no_proxy", "127.0.0.1", 1)

-- starts a server; returns {its address, the child process}
function serve(sequence how = {})
	sequence port = sprintf("%d", 20000 + rand(20000))
	object child = pipe:exec(build_commandline(start_server & {"--fake-sources", port} & how),
		pipe:create())
	object answer = 0
	for i = 1 to 100 do
		answer = web:http_get("http://127.0.0.1:" & port & "/hello", {}, 5)
		if not web:is_error(answer) then
			exit
		end if
		wait_for(after(0.1))
	end for
	test_false("the sources start", web:is_error(answer))
	return {"127.0.0.1:" & port, child}
end function

procedure stop(sequence server)
	object ignored = web:http_get("http://" & server[1] & "/quit", {}, 2)
	if sequence(server[2]) then
		pipe:kill(server[2])
	end if
end procedure

-- wait until each panel has come to a state
function reach(sequence states)
	atom stop_at = time() + 15
	while time() < stop_at do
		if equal({weather[P_STATE], quakes[P_STATE], coins[P_STATE]}, states) then
			return 1
		end if
		wait_for(after(0.02))
	end while
	return 0
end function

sequence server = serve()
board_test_server(server[1], 0.5)

r = find_place("S\xC3\xA3o Testo")
test_true("a place is found", r[1])
sequence place = {}
if r[1] then
	place = r[2][1]
	test_equal("its name", "S\xC3\xA3o Testo", place[PLACE_NAME])
	test_equal("where it is", {-23.5, -46.6}, place[PLACE_LAT .. PLACE_LON])
end if
r = find_place("Nowhere")
test_equal("a place that is not there", {0, "no place called Nowhere was found"}, r)

board_start(place)
test_true("every panel fills", reach({READY, READY, READY}))
test_equal("the weather is for the place", place, weather[P_DATA][W_PLACE])
test_equal("three earthquakes", 3, length(quakes[P_DATA]))
test_equal("three coins", 3, length(coins[P_DATA]))
test_equal("Ethereum's price", 1478.5, coins[P_DATA][2][C_PRICE])
test_equal("an hour of history", 60, length(coins[P_DATA][1][C_HISTORY]))
test_true("the oldest first", coins[P_DATA][1][C_HISTORY][1] > coins[P_DATA][1][C_HISTORY][$])

-- they go on: each comes again
atom first = coins[P_UPDATED]
wait_for(after(1.2))
test_true("prices come again", coins[P_UPDATED] > first)

-- another place
set_place({"Elsewhere", "Testland", "US", 10, 10, 0})
test_equal("the weather starts again for it", LOADING, weather[P_STATE])
test_true("and fills", reach({READY, READY, READY}))
test_equal("for the new place", "Elsewhere", weather[P_DATA][W_PLACE][PLACE_NAME])
board_stop()

-- earthquakes that cannot be had hold up nothing else
sequence broken = serve({"no-quakes"})
board_test_server(broken[1], 0.5)
board_start(place)
test_true("the others fill without them", reach({READY, FAILED, READY}))
test_equal("and the earthquakes say why", "the server answered with status 400", quakes[P_PROBLEM])
board_stop()
stop(broken)

-- no server at all
board_test_server("127.0.0.1:1", 0.5)
board_start(place)
test_true("every panel says it failed", reach({FAILED, FAILED, FAILED}))
board_stop()
wait_for(after(0.3))
test_true("nothing is left running", is_alone())

stop(server)
test_report()

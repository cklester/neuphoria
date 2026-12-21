-- JSON: parsing an array of market records into Neuphoria objects, reading
-- every record, and writing the whole array back as text.
include common.e
include std/json.e
include std/sequence.e
include std/utils.e

constant RECORDS = 2000

function make_text()
	sequence rows = repeat(0, RECORDS)
	for i = 1 to RECORDS do
		-- no price is a whole number, which Python would write as "5.0"
		rows[i] = sprintf(
			`{"symbol":"COIN%d","price":%d.25,"change":-0.%d5,"volume":%d,"active":%s,"note":null,"tags":["spot","caf\u00e9 \"%d\""],"book":{"bid":%d.125,"ask":%d.375}}`,
			{i, i * 37, remainder(i, 90) + 10, i * 1000003, iff(remainder(i, 3), "true", "false"), i, i * 37, i * 37})
	end for
	return "[" & join(rows, ",") & "]"
end function

constant TEXT = make_text()

function work()
	sequence rows = json_values(json_parse(TEXT))
	atom total = 0
	for i = 1 to length(rows) do
		object row = rows[i]
		if equal(json_get(row, "active"), JSON_TRUE) then
			total += json_get(row, "price") + json_get(row, {"book", "ask"})
		end if
	end for
	return total + length(json_text(json_array(rows)))
end function

constant ITERATIONS = 100
atom chk = work() -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	chk = work()
end for
bench:report("json", ITERATIONS, bench:now() - t0, sprintf("%.3f", chk))

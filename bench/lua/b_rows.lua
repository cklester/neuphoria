-- The rows of demo/billion.neu, as b_rows.ex.
package.path = "lua/?.lua;" .. package.path
local common = require "common"

local TMP, ROWS = "bench_rows_lua.tmp", 500000

local function make_rows(name, rows)
  local known = {} -- the same list, from the program itself
  for place, tenths in assert(io.open("../demo/rows.neu")):read("*a"):gmatch('{"([^"]+)", (%-?%d+)}') do
    known[#known + 1] = {place, tonumber(tenths)}
  end
  local number = 2026
  local file = assert(io.open(name, "wb"))
  for _ = 1, rows do
    number = number * 16807 % 2147483647
    local place = known[number % #known + 1]
    number = number * 16807 % 2147483647
    file:write(string.format("%s;%.1f\n", place[1], (place[2] + number % 301 - 150) / 10))
  end
  file:close()
end

local function add_up(name)
  local found, names = {}, {}
  for line in io.lines(name) do
    local split = line:find(";", 1, true)
    local place, degrees = line:sub(1, split - 1), tonumber(line:sub(split + 1))
    local row = found[place]
    if not row then
      found[place] = {degrees, degrees, degrees, 1}
      names[#names + 1] = place
    else
      if degrees < row[1] then
        row[1] = degrees
      end
      if degrees > row[3] then
        row[3] = degrees
      end
      row[2] = row[2] + degrees
      row[4] = row[4] + 1
    end
  end
  table.sort(names)
  return found, names
end

local function round(number)
  return math.floor(number + 0.5)
end

make_rows(TMP, ROWS)
add_up(TMP) -- warm-up
local t0 = common.now()
local found, names = add_up(TMP)
local seconds = common.now() - t0
os.remove(TMP)
local check = 0
for i, name in ipairs(names) do
  local low, total, high, count = unpack(found[name])
  local average = math.floor((2 * round(total * 10) + count) / (2 * count))
  check = check + i * (round(low * 10) + average + round(high * 10)) + count
end
common.report("rows", ROWS, seconds, check)

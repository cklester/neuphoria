-- Spectral norm, as b_spectral.ex.
package.path = "lua/?.lua;" .. package.path
local common = require "common"

local SIZE = 300

local function cell(row, column)
  return 1 / ((row + column) * (row + column + 1) / 2 + row + 1)
end

local function times(v)
  local result = {}
  for row = 0, SIZE - 1 do
    local total = 0
    for column = 0, SIZE - 1 do
      total = total + cell(row, column) * v[column + 1]
    end
    result[row + 1] = total
  end
  return result
end

local function times_swapped(v)
  local result = {}
  for row = 0, SIZE - 1 do
    local total = 0
    for column = 0, SIZE - 1 do
      total = total + cell(column, row) * v[column + 1]
    end
    result[row + 1] = total
  end
  return result
end

local function spectral_norm(rounds)
  local u, v = {}, nil
  for i = 1, SIZE do
    u[i] = 1
  end
  for _ = 1, rounds do
    v = times_swapped(times(u))
    u = times_swapped(times(v))
  end
  local uv, vv = 0, 0
  for i = 1, SIZE do
    uv = uv + u[i] * v[i]
    vv = vv + v[i] * v[i]
  end
  return math.sqrt(uv / vv)
end

spectral_norm(1) -- warm-up
local t0 = common.now()
local norm = spectral_norm(10)
common.report("spectral", SIZE, common.now() - t0, norm)

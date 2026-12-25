-- The machine of demo/raylib/chip8.neu, as b_chip8.ex.
package.path = "lua/?.lua;" .. package.path
local common = require "common"
local bit = require "bit"
local band, bor, bxor, floor = bit.band, bit.bor, bit.bxor, math.floor

local FIRST, FONT, WIDE, HIGH = 0x200, 0x50, 64, 32
local DIGITS = "F0909090F02060202070F010F080F0F010F010F09090F01010F080F010F0F080F090F0" ..
  "F010204040F090F090F0F090F010F0F090F09090E090E090E0F0808080F0E0909090E0F080F080F0F080F08080"

-- Memory, picture, v and keys are numbered from 0.
local memory, picture, v, keys, stack = {}, {}, {}, {}, {}
local pc, address_i, delay, sound, waiting, chance = FIRST, 0, 0, 0, nil, 0

local function put_hex(text, at)
  for two in text:gmatch("%x%x") do
    memory[at] = tonumber(two, 16)
    at = at + 1
  end
end

local function clear()
  for i = 0, WIDE * HIGH - 1 do
    picture[i] = 0
  end
end

local function start(program, seed)
  for i = 0, 4095 do
    memory[i] = 0
  end
  put_hex(DIGITS, FONT)
  put_hex(program, FIRST)
  clear()
  for i = 0, 15 do
    v[i], keys[i] = 0, 0
  end
  chance = seed
end

local function draw(left, top, rows)
  left, top = band(left, WIDE - 1), band(top, HIGH - 1)
  local hit = 0
  for row = 0, rows - 1 do
    if top + row >= HIGH then
      break
    end
    local bits = memory[band(address_i + row, 4095)]
    local at = (top + row) * WIDE + left
    for column = left, left + 7 do
      if column >= WIDE or bits == 0 then
        break
      end
      if bits >= 128 then
        bits = bits - 128
        if picture[at] ~= 0 then
          picture[at] = 0
          hit = 1
        else
          picture[at] = 1
        end
      end
      bits = bits + bits
      at = at + 1
    end
  end
  v[15] = hit
end

local function calculate(what, x, y)
  local a, b, flag = v[x], v[y], -1
  if what == 0 then
    a = b
  elseif what == 1 then
    a = bor(a, b)
  elseif what == 2 then
    a = band(a, b)
  elseif what == 3 then
    a = bxor(a, b)
  elseif what == 4 then
    a = a + b
    flag = a > 255 and 1 or 0
  elseif what == 5 then
    flag = a >= b and 1 or 0
    a = a - b
  elseif what == 7 then
    flag = b >= a and 1 or 0
    a = b - a
  elseif what == 6 then
    flag = band(a, 1)
    a = floor(a / 2)
  elseif what == 14 then
    flag = a > 127 and 1 or 0
    a = a + a
  else
    error("no such instruction")
  end
  v[x] = band(a, 255)
  if flag >= 0 then
    v[15] = flag
  end
end

local function other(what, x)
  if what == 0x07 then
    v[x] = delay
  elseif what == 0x0A then
    if waiting and keys[waiting] == 0 then
      v[x] = waiting
      waiting = nil
    else
      for key = 0, 15 do
        if not waiting and keys[key] == 1 then
          waiting = key
        end
      end
      pc = pc - 2
    end
  elseif what == 0x15 then
    delay = v[x]
  elseif what == 0x18 then
    sound = v[x]
  elseif what == 0x1E then
    address_i = band(address_i + v[x], 0xFFFF)
  elseif what == 0x29 then
    address_i = FONT + 5 * band(v[x], 15)
  elseif what == 0x33 then
    memory[band(address_i, 4095)] = floor(v[x] / 100)
    memory[band(address_i + 1, 4095)] = floor(v[x] / 10) % 10
    memory[band(address_i + 2, 4095)] = v[x] % 10
  elseif what == 0x55 then
    for k = 0, x do
      memory[band(address_i + k, 4095)] = v[k]
    end
  elseif what == 0x65 then
    for k = 0, x do
      v[k] = memory[band(address_i + k, 4095)]
    end
  else
    error("no such instruction")
  end
end

local function step()
  local high, low = memory[pc], memory[pc + 1]
  local x, y = band(high, 15), floor(low / 16)
  local address, kind = x * 256 + low, floor(high / 16)
  pc = pc + 2
  if kind == 0 then
    if address == 0x0E0 then
      clear()
    elseif address == 0x0EE then
      pc = table.remove(stack)
    else
      error("no such instruction")
    end
  elseif kind == 1 then
    pc = address
  elseif kind == 2 then
    stack[#stack + 1] = pc
    pc = address
  elseif kind == 3 then
    if v[x] == low then
      pc = pc + 2
    end
  elseif kind == 4 then
    if v[x] ~= low then
      pc = pc + 2
    end
  elseif kind == 5 then
    if v[x] == v[y] then
      pc = pc + 2
    end
  elseif kind == 6 then
    v[x] = low
  elseif kind == 7 then
    v[x] = band(v[x] + low, 255)
  elseif kind == 8 then
    calculate(band(low, 15), x, y)
  elseif kind == 9 then
    if v[x] ~= v[y] then
      pc = pc + 2
    end
  elseif kind == 10 then
    address_i = address
  elseif kind == 11 then
    pc = address + v[x]
  elseif kind == 12 then
    chance = (chance * 75 + 74) % 65537
    v[x] = band(chance, 255, low)
  elseif kind == 13 then
    draw(v[x], v[y], band(low, 15))
  elseif kind == 14 then
    if (keys[band(v[x], 15)] == 1) == (low == 0x9E) then
      pc = pc + 2
    end
  else
    other(low, x)
  end
end

local function tick()
  if delay > 0 then
    delay = delay - 1
  end
  if sound > 0 then
    sound = sound - 1
  end
end

local TICKS, STEPS = 120000, 50
local program = assert(io.open("chip8_bricks.txt")):read("*a")
local t0 = common.now()
local total = 0
start(program, 1)
for _ = 1, TICKS do
  tick()
  for _ = 1, STEPS do
    step()
  end
  total = (total * 31 + pc + v[3] + v[8]) % 1000003
end
common.report("chip8", TICKS * STEPS, common.now() - t0, total)

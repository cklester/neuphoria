-- The small Lisp of demo/lisp.neu, as b_lisp.ex: the parts that its program needs.
-- A symbol is a string here, a list is a table.
package.path = "lua/?.lua;" .. package.path
local common = require "common"

local Procedure, evaluate = {}, nil

local function new_frame(outer)
  return setmetatable({}, {__index = outer, outer = outer})
end

local function call(called, values)
  if getmetatable(called) ~= Procedure then
    return called(unpack(values))
  end
  assert(#values == #called.names, "the wrong number of values")
  local frame, result = new_frame(called.frame), nil
  for i, name in ipairs(called.names) do
    frame[name] = values[i]
  end
  for _, x in ipairs(called.body) do
    result = evaluate(x, frame)
  end
  return result
end

local function part(x, first)
  local rest = {}
  for i = first, #x do
    rest[#rest + 1] = x[i]
  end
  return rest
end

function evaluate(x, frame)
  while true do
    if type(x) == "string" then
      local value = frame[x]
      if value == nil then
        error(x .. " has no value")
      end
      return value
    elseif type(x) ~= "table" then
      return x
    end
    local form = x[1]
    if form == "quote" then
      return x[2]
    elseif form == "if" then
      if evaluate(x[2], frame) ~= false then
        x = x[3]
      else
        x = x[4]
      end
    elseif form == "define" then
      if type(x[2]) == "table" then
        frame[x[2][1]] = setmetatable({names = part(x[2], 2), body = part(x, 3), frame = frame}, Procedure)
      else
        frame[x[2]] = evaluate(x[3], frame)
      end
      return nil
    elseif form == "lambda" then
      return setmetatable({names = x[2], body = part(x, 3), frame = frame}, Procedure)
    elseif form == "and" or form == "or" then
      for i = 2, #x - 1 do
        local result = evaluate(x[i], frame)
        if (result ~= false) == (form == "or") then
          return result
        end
      end
      x = x[#x]
    else
      local called, values = evaluate(form, frame), {}
      for i = 2, #x do
        values[i - 1] = evaluate(x[i], frame)
      end
      if getmetatable(called) ~= Procedure then
        return called(unpack(values))
      end
      assert(#values == #called.names, "the wrong number of values")
      frame = new_frame(called.frame)
      for i, name in ipairs(called.names) do
        frame[name] = values[i]
      end
      for i = 1, #called.body - 1 do
        evaluate(called.body[i], frame)
      end
      x = called.body[#called.body]
    end
  end
end

local globals = {
  ["+"] = function(...)
    local total = 0
    for i = 1, select("#", ...) do
      total = total + (select(i, ...))
    end
    return total
  end,
  ["*"] = function(...)
    local total = 1
    for i = 1, select("#", ...) do
      total = total * (select(i, ...))
    end
    return total
  end,
  ["-"] = function(a, b) return a - b end,
  ["="] = function(a, b) return a == b end,
  ["<"] = function(a, b) return a < b end,
  [">"] = function(a, b) return a > b end,
  ["not"] = function(x) return x == false end,
  ["null?"] = function(x) return type(x) == "table" and #x == 0 end,
  abs = math.abs,
  car = function(x) return x[1] end,
  cdr = function(x) return part(x, 2) end,
  cons = function(first, rest)
    local list = {first}
    for i = 1, #rest do
      list[i + 1] = rest[i]
    end
    return list
  end,
  map = function(f, list)
    local result = {}
    for i, value in ipairs(list) do
      result[i] = call(f, {value})
    end
    return result
  end,
  apply = call
}

local function read(tokens)
  local token = tokens()
  if token == "(" then
    local items = {}
    while true do
      local item = read(tokens)
      if item == nil then
        return items
      end
      items[#items + 1] = item
    end
  elseif token == ")" or token == nil then
    return nil
  elseif token == "'" then
    return {"quote", read(tokens)}
  end
  return tonumber(token) or token
end

local function run(text)
  local result
  local tokens = text:gsub("[()']", " %0 "):gmatch("%S+")
  while true do
    local x = read(tokens)
    if x == nil then
      return result
    end
    result = evaluate(x, globals)
  end
end

local program = io.open("b_lisp.ex"):read("*a"):match('"""(.-)"""') -- the same one
run(program)
run("(fib 10)")
local t0 = common.now()
local check = run("(+ (fib 20) (count 6 1 '()) (loop 20000 0))")
common.report("lisp", 1, common.now() - t0, check)

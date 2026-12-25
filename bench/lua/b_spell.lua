-- The spelling corrector of demo/spell.neu, as b_spell.ex.
package.path = "lua/?.lua;" .. package.path
local common = require "common"

local LETTERS = "abcdefghijklmnopqrstuvwxyz'"
local counts, known = {}, 0

local function learn(text)
  for word in text:lower():gmatch("%a[%a']*") do
    word = word:gsub("'+$", "")
    for part in (word:gsub("''+", " ")):gmatch("%S+") do -- two in a row end a word
      if not counts[part] then
        known = known + 1
      end
      counts[part] = (counts[part] or 0) + 1
    end
  end
end

local function slips(word)
  local found = {}
  for i = 0, #word do
    local left, right = word:sub(1, i), word:sub(i + 1)
    for k = 1, #LETTERS do
      local with = left .. LETTERS:sub(k, k)
      found[#found + 1] = with .. right
      if right ~= "" then
        found[#found + 1] = with .. right:sub(2)
      end
    end
    if right ~= "" then
      found[#found + 1] = left .. right:sub(2)
    end
    if #right > 1 then
      found[#found + 1] = left .. right:sub(2, 2) .. right:sub(1, 1) .. right:sub(3)
    end
  end
  return found
end

local function best_of(tries, best, most)
  for _, word in ipairs(tries) do
    local count = counts[word]
    if count and (count > most or (count == most and word < best)) then
      best, most = word, count
    end
  end
  return best, most
end

local function correct(word)
  if counts[word] then
    return word
  end
  local near = slips(word)
  local best, most = best_of(near, word, 0)
  if most == 0 then
    for _, other in ipairs(near) do
      best, most = best_of(slips(other), best, most)
    end
  end
  return best
end

local mistakes = {} -- the same list, from b_spell.ex
for wrong, meant in assert(io.open("b_spell.ex")):read("*a"):gmatch('{"([^"]+)", "([^"]+)"}') do
  mistakes[#mistakes + 1] = {wrong, meant}
end
local book = assert(io.open("../demo/alice.txt")):read("*a")
local t0 = common.now()
learn(book)
local right = 0
for _, pair in ipairs(mistakes) do
  if correct(pair[1]) == pair[2] then
    right = right + 1
  end
end
common.report("spell", #mistakes, common.now() - t0, known + right / 1000)

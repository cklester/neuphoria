-- Binary trees, as b_trees.ex.
package.path = "lua/?.lua;" .. package.path
local common = require "common"

local DEEPEST = 14

local function make(depth)
  if depth == 0 then
    return {}
  end
  return {make(depth - 1), make(depth - 1)}
end

local function count(tree)
  if not tree[1] then
    return 1
  end
  return 1 + count(tree[1]) + count(tree[2])
end

local function work(deepest)
  local total = count(make(deepest + 1))
  local stays = make(deepest)
  for depth = 4, deepest, 2 do
    for _ = 1, 2 ^ (deepest - depth + 4) do
      total = total + count(make(depth))
    end
  end
  return total + count(stays)
end

work(8) -- warm-up
local t0 = common.now()
local total = work(DEEPEST)
common.report("trees", DEEPEST, common.now() - t0, total)

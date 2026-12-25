-- Shared by the Lua versions of the benchmarks: the same as python/common.py. They are
-- written for LuaJIT, and run in the folder bench: luajit lua/b_trees.lua results.csv
local common = {now = os.clock}

function common.report(name, iterations, seconds, check)
  local line = string.format("%s,lua,%d,%.4f,%.9f\n", name, iterations, seconds, check)
  local out = assert(io.open(arg[1] or "bench_results.csv", "a"))
  out:write(line)
  out:close()
  io.write(line)
end

return common

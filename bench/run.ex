-- Benchmark driver for the Neuphoria benchmark suite.
--
-- Usage:
--   eui run.ex [-eui PATH] [-euc PATH [-euc-opts S]] [-runs N] [-only NAME] [-label TEXT] [-out FILE]
--
--   -eui PATH   interpreter to benchmark (default: "eui" on the PATH)
--   -euc PATH   translator; when given, each benchmark is also translated,
--               compiled and timed as an executable
--   -euc-opts S extra translator options, e.g. "-zig -lib path/to/eu.a"
--   -python PATH Python to time python/b_*.py with (the same work in Python), for
--               comparison; their rows have the mode "python"
--   -md FILE    with -python, also write the comparison as a Markdown table
--   -runs N     timed runs per benchmark and mode (default 5); the median is kept
--   -only NAME  run only b_NAME.ex
--   -label TEXT free-form tag stored with each result (e.g. "zig -O3 baseline")
--   -out FILE   summary CSV to append to (default: results.csv next to this file)
--
-- Each benchmark appends raw lines to a scratch CSV; this driver reduces them to
-- one median row per benchmark and mode, tagged with the date, git commit,
-- platform and label, and prints a table.

include std/cmdline.e
include std/datetime.e
include std/filesys.e
include std/io.e
include std/map.e
include std/search.e
include std/sequence.e
include std/sort.e
include std/text.e
include std/convert.e

constant CMD = command_line()
constant HERE = dirname(canonical_path(CMD[2]))

function opt(sequence args, sequence name, object default)
	integer i = find(name, args)
	if i and i < length(args) then
		return args[i + 1]
	end if
	return default
end function

function shell_quote(sequence s)
	if find(' ', s) then
		return '"' & s & '"'
	end if
	return s
end function

function git_commit()
	sequence tmp = (HERE & SLASH & "commit.tmp")
	system("git -C " & shell_quote(HERE) & " describe --always --dirty --abbrev=8 > " & shell_quote(tmp), 2)
	if not file_exists(tmp) then
		return "unknown"
	end if
	object lines = read_lines(tmp)
	delete_file(tmp)
	if atom(lines) or length(lines) = 0 then
		return "unknown"
	end if
	return trim(lines[1])
end function

function platform_name()
	sequence arch = "x86"
	ifdef BITS64 then
		arch = "x64"
	end ifdef
	-- 64-bit ARM defines ARM64 only, not ARM
	ifdef ARM64 then
		arch = "arm64"
	elsifdef ARM then
		arch = "arm"
	end ifdef
	ifdef WINDOWS then
		return "windows-" & arch
	elsifdef OSX then
		return "macos-" & arch
	elsifdef LINUX then
		return "linux-" & arch
	elsedef
		return "other-" & arch
	end ifdef
end function

function median(sequence xs)
	xs = sort(xs)
	integer n = length(xs)
	if remainder(n, 2) then
		return xs[(n + 1) / 2]
	end if
	return (xs[n / 2] + xs[n / 2 + 1]) / 2
end function

sequence args = command_line()
args = args[3 .. $]
sequence eui = opt(args, "-eui", "eui")
object euc = opt(args, "-euc", 0)
integer runs = to_integer(opt(args, "-runs", "5"))
sequence euc_opts = opt(args, "-euc-opts", "")
object python = opt(args, "-python", 0)
object only = opt(args, "-only", 0)
sequence run_label = search:find_replace(',', opt(args, "-label", ""), ';')
sequence out = opt(args, "-out", (HERE & SLASH & "results.csv"))
sequence raw = (HERE & SLASH & "raw.tmp")
if file_exists(raw) then
	delete_file(raw)
end if

sequence benches = {}
object entries = dir((HERE & SLASH & "b_*.ex"))
if atom(entries) then
	puts(1, "run.ex: no benchmarks found in " & HERE & "\n")
	abort(1)
end if
for i = 1 to length(entries) do
	sequence name = entries[i][D_NAME]
	if sequence(only) and not equal(name, "b_" & only & ".ex") then
		continue
	end if
	benches = append(benches, name)
end for
benches = sort(benches)

for b = 1 to length(benches) do
	sequence src = (HERE & SLASH & benches[b])
	for r = 1 to runs do
		if system_exec(shell_quote(eui) & " -batch " & shell_quote(src) & " " & shell_quote(raw), 2) != 0 then
			printf(1, "run.ex: %s failed (interpreted)\n", {benches[b]})
		end if
	end for
	if sequence(euc) then
		sequence exe = (HERE & SLASH & filebase(benches[b]))
		ifdef WINDOWS then
			exe &= ".exe"
		end ifdef
		sequence build = (HERE & SLASH & "build-" & filebase(benches[b]))
		if system_exec(shell_quote(euc) & " " & euc_opts & " -con -silent -build-dir " & shell_quote(build) &
				" -o " & shell_quote(exe) & " " & shell_quote(src), 2) != 0 then
			printf(1, "run.ex: %s failed to translate\n", {benches[b]})
			continue
		end if
		for r = 1 to runs do
			if system_exec(shell_quote(exe) & " " & shell_quote(raw), 2) != 0 then
				printf(1, "run.ex: %s failed (translated)\n", {benches[b]})
			end if
		end for
		delete_file(exe)
		delete_file(HERE & SLASH & filebase(benches[b]) & ".pdb")
		remove_directory(build, 1)
	end if
	if sequence(python) then
		sequence py = (HERE & SLASH & "python" & SLASH & filebase(benches[b]) & ".py")
		if file_exists(py) then
			for r = 1 to runs do
				if system_exec(shell_quote(python) & " " & shell_quote(py) & " " & shell_quote(raw), 2) != 0 then
					printf(1, "run.ex: %s failed (python)\n", {benches[b]})
				end if
			end for
		end if
	end if
end for

-- Reduce: key "name,mode" -> {iterations, {seconds...}, check}
map:map results = map:new()
sequence order = {}
object lines = read_lines(raw)
if atom(lines) then
	puts(1, "run.ex: no results were recorded\n")
	abort(1)
end if
for i = 1 to length(lines) do
	sequence f = split(lines[i], ',')
	if length(f) < 5 then
		continue
	end if
	sequence key = f[1] & "," & f[2]
	object rec = map:get(results, key, 0)
	if atom(rec) then
		rec = {to_integer(f[3]), {}, f[5]}
		order = append(order, key)
	end if
	rec[2] = append(rec[2], to_number(f[4]))
	if not equal(rec[3], f[5]) then
		rec[3] = "MISMATCH"
	end if
	map:put(results, key, rec)
end for
delete_file(raw)

sequence stamp = datetime:format(datetime:now(), "%Y-%m-%d %H:%M")
sequence commit = git_commit()
sequence plat = platform_name()
integer new_file = not file_exists(out)
integer fn = open(out, "a")
if new_file then
	puts(fn, "date,commit,platform,label,name,mode,iterations,runs,median_seconds,check\n")
end if
puts(1, "\nbenchmark     mode          median s   runs  check\n")
for i = 1 to length(order) do
	sequence key = order[i]
	sequence rec = map:get(results, key)
	sequence f = split(key, ',')
	atom med = median(rec[2])
	printf(fn, "%s,%s,%s,%s,%s,%s,%d,%d,%.4f,%s\n",
		{stamp, commit, plat, run_label, f[1], f[2], rec[1], length(rec[2]), med, rec[3]})
	printf(1, "%-13s %-12s %9.3f  %5d  %s\n", {f[1], f[2], med, length(rec[2]), rec[3]})
end for
close(fn)
printf(1, "\nAppended %d rows to %s\n", {length(order), out})

-- With -python: each benchmark's modes side by side, and how many times as
-- long Python took, on the terminal and, with -md, as a Markdown table.
-- Python's check value must match the interpreter's, or the two did not do
-- the same work.
if sequence(python) then
	sequence modes = {"interpreted", "translated", "python"}
	sequence names = {}
	for i = 1 to length(order) do
		sequence f = split(order[i], ',')
		if not find(f[1], names) then
			names = append(names, f[1])
		end if
	end for
	-- one row per benchmark: {name, 3 seconds cells, 2 ratio cells, note}
	sequence rows = {}
	for i = 1 to length(names) do
		sequence secs = repeat(0, 3)
		sequence checks = repeat(0, 3)
		for m = 1 to 3 do
			object rec = map:get(results, names[i] & "," & modes[m], 0)
			if sequence(rec) then
				secs[m] = median(rec[2])
				checks[m] = rec[3]
			end if
		end for
		sequence row = {names[i]}
		for m = 1 to 3 do
			if secs[m] > 0 then
				row = append(row, sprintf("%.3f", secs[m]))
			else
				row = append(row, "-")
			end if
		end for
		for m = 1 to 2 do
			if secs[m] > 0 and secs[3] > 0 then
				row = append(row, sprintf("%.1fx", secs[3] / secs[m]))
			else
				row = append(row, "-")
			end if
		end for
		sequence note = ""
		if sequence(checks[3]) and sequence(checks[1]) and not equal(checks[1], checks[3]) then
			note = "check differs: " & checks[1] & " vs " & checks[3]
		end if
		rows = append(rows, append(row, note))
	end for

	puts(1, "\nbenchmark      interpreted  translated     python  python/interp  python/transl\n")
	for i = 1 to length(rows) do
		printf(1, "%-13s %12s %11s %10s %14s %14s  %s\n", rows[i])
	end for
	puts(1, "\nA ratio above 1 means Python took that many times as long.\n")

	object md = opt(args, "-md", 0)
	if sequence(md) then
		integer mf = open(md, "w")
		if mf = -1 then
			puts(1, "run.ex: cannot write " & md & "\n")
		else
			printf(mf, "## Neuphoria and Python, %s\n\n", {plat})
			puts(mf, "Median seconds for the same work (`bench/b_*.ex` and `bench/python/b_*.py`). ")
			puts(mf, "A ratio above 1 means Python took that many times as long.\n\n")
			puts(mf, "| Benchmark | Interpreted | Translated | Python | Python / interpreted | Python / translated | Note |\n")
			puts(mf, "|---|---:|---:|---:|---:|---:|---|\n")
			for i = 1 to length(rows) do
				printf(mf, "| %s | %s | %s | %s | %s | %s | %s |\n", rows[i])
			end for
			puts(mf, "\n")
			close(mf)
		end if
	end if
end if

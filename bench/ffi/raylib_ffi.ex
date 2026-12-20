-- raylib_ffi.ex: the cost of one call into raylib from Neuphoria, and, given
-- a Python, from Python's raylib binding (raylib_ffi.py), side by side.
--
--   eui -i ../../include raylib_ffi.ex [PYTHON]
--
-- No window opens: every function here runs on the CPU, so this measures
-- the foreign-function interface, not drawing. Each case calls one function
-- through its public wrapper in include/raylib/raylib.e, the way a program
-- would. Python needs the raylib package (pip install raylib), which brings
-- its own raylib; it is timed through pyray, the binding's Python-style
-- layer, and through its raw cffi layer. Prints a Markdown table.
include std/io.e
include std/sequence.e
include std/convert.e
include std/filesys.e
include raylib/raylib.e

constant N = 300000
constant CASES = {
	{"bool CheckCollisionRecs(Rectangle, Rectangle)", "recs"},
	{"Color ColorFromHSV(float, float, float)", "hsv"},
	{"Vector2 GetSplinePointLinear(Vector2, Vector2, float)", "spline"},
	{"int ColorToInt(Color)", "colorint"},
	{"int GetRandomValue(int, int)", "random"}
}

function run(sequence name, integer n)
	atom acc = 0
	switch name do
		case "recs" then
			for i = 1 to n do
				acc += CheckCollisionRecs({0, 0, 10, 10}, {5, 5, 10, 10})
			end for
		case "hsv" then
			for i = 1 to n do
				sequence c = ColorFromHSV(120, 1, 1)
				acc += c[2]
			end for
		case "spline" then
			for i = 1 to n do
				sequence v = GetSplinePointLinear({0, 0}, {4, 8}, 0.5)
				acc += v[2]
			end for
		case "colorint" then
			for i = 1 to n do
				acc += ColorToInt({1, 2, 3, 4})
			end for
		case "random" then
			for i = 1 to n do
				acc += GetRandomValue(1, 1)
			end for
	end switch
	return acc
end function

-- name -> {neuphoria ns, pyray ns, cffi ns}
sequence ns = repeat({0, 0, 0}, length(CASES))
sequence checks = repeat({0, 0, 0}, length(CASES))
for c = 1 to length(CASES) do
	atom chk = run(CASES[c][2], 1000)   -- warm-up
	atom t0 = time()
	chk = run(CASES[c][2], N)
	ns[c][1] = (time() - t0) * 1e9 / N
	checks[c][1] = sprintf("%d", chk)
end for

sequence cmd = command_line()
integer have_python = 0
if length(cmd) >= 3 then
	sequence here = dirname(canonical_path(cmd[2]))
	sequence out = here & SLASH & "python_ffi.tmp"
	if file_exists(out) then
		delete_file(out)
	end if
	sequence py = cmd[3]
	if find(' ', py) then py = '"' & py & '"' end if
	if system_exec(py & " \"" & here & SLASH & "raylib_ffi.py\" " & sprintf("%d", N) & " \"" & out & "\"", 2) != 0 then
		puts(1, "raylib_ffi: the Python side failed (is the raylib package installed?)\n")
	end if
	object lines = read_lines(out)
	if sequence(lines) then
		have_python = 1
		for i = 1 to length(lines) do
			-- name,layer,ns,check
			sequence f = split(lines[i], ',')
			if length(f) = 4 then
				integer c = find(f[1], vslice(CASES, 2))
				integer col = find(f[2], {"pyray", "cffi"}) + 1
				if c and col > 1 then
					ns[c][col] = to_number(f[3])
					checks[c][col] = f[4]
				end if
			end if
		end for
		delete_file(out)
	end if
end if

if have_python then
	puts(1, "| Call | Neuphoria ns | pyray ns | cffi ns | pyray / Neuphoria | cffi / Neuphoria |\n")
	puts(1, "|---|---:|---:|---:|---:|---:|\n")
else
	puts(1, "| Call | Neuphoria ns |\n|---|---:|\n")
end if
integer bad = 0
for c = 1 to length(CASES) do
	printf(1, "| `%s` | %.0f", {CASES[c][1], ns[c][1]})
	if have_python then
		for col = 2 to 3 do
			if ns[c][col] > 0 then
				printf(1, " | %.0f", ns[c][col])
			else
				puts(1, " | -")
			end if
		end for
		for col = 2 to 3 do
			if ns[c][col] > 0 then
				printf(1, " | %.1fx", ns[c][col] / ns[c][1])
			else
				puts(1, " | -")
			end if
		end for
		for col = 2 to 3 do
			if sequence(checks[c][col]) and not equal(checks[c][col], checks[c][1]) then
				bad = 1
				printf(1, " (check %s differs from %s)", {checks[c][col], checks[c][1]})
			end if
		end for
	end if
	puts(1, " |\n")
end for
printf(1, "\nNanoseconds per call, %d calls each, Neuphoria interpreted.", N)
if have_python then
	puts(1, " A ratio above 1 means Python took that many times as long.")
end if
puts(1, "\n")
abort(bad)

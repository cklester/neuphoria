-- Shared helpers for the Euphorick benchmark suite.
--
-- Each benchmark times its own work with time() after a warm-up, so
-- process startup and compilation are not counted, then calls report().
-- report() appends one CSV line:
--     name,mode,iterations,seconds,check
-- to the file named by the first command-line argument, or to
-- bench_results.csv when no argument is given.

namespace bench

include std/io.e

public function now()
	return time()
end function

public function mode_name()
	ifdef EUC then
		return "translated"
	elsifdef EUB then
		return "bound"
	elsedef
		return "interpreted"
	end ifdef
end function

public procedure report(sequence name, integer iterations, atom seconds, object check = "")
	sequence cmd = command_line()
	sequence out = "bench_results.csv"
	if length(cmd) >= 3 then
		out = cmd[3]
	end if
	if atom(check) then
		check = sprintf("%.9f", check)
	end if
	sequence line = sprintf("%s,%s,%d,%.4f,%s\n", {name, mode_name(), iterations, seconds, check})
	integer fn = open(out, "a")
	if fn = -1 then
		puts(1, "bench: cannot open " & out & "\n")
		abort(1)
	end if
	puts(fn, line)
	close(fn)
	puts(1, line)
end procedure

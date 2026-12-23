#!/usr/bin/env bash
# Record benchmark results and compare them with earlier ones.
#
# Usage: history.sh HISTORY.csv REPORT.md NEW.csv...
#
# Each NEW.csv is a summary written by run.ex. Every row is compared with the
# median of the last $BENCH_WINDOW results (default 5) recorded in HISTORY.csv
# for the same platform, benchmark and mode, and then appended to HISTORY.csv,
# which is created if missing. REPORT.md gets a Markdown summary.
#
# CI machines differ in speed by more than a factor of two, so times are
# compared after allowing for that. The Python rows (run.ex -python) do the same
# work with nothing of ours in them: a run's speed is the median, over them, of
# its time divided by the usual time. Rows under 0.2 seconds are too coarse to
# count, and with fewer than three left the speed is taken as 1. HISTORY.csv
# keeps the times as they were measured.
#
# A result more than $BENCH_SLOWER (default 1.3, i.e. 30%) times what is
# expected on that machine, and above the usual time as measured (a machine that
# is fast at Python is not always as fast at everything else), or one whose check value differs from the last
# recorded one, is printed as a GitHub Actions ::warning:: line. GitHub shows
# only ten of those for a step, so changed checks come first, then the largest
# slowdowns, and the tenth counts the rest. They are hints to look closer, never
# failures: the script exits 0 unless its input is unreadable.
set -euo pipefail

if [ $# -lt 3 ]; then
	echo "usage: history.sh HISTORY.csv REPORT.md NEW.csv..." >&2
	exit 2
fi
hist=$1 report=$2
shift 2

header='date,commit,platform,label,name,mode,iterations,runs,median_seconds,check'
[ -s "$hist" ] || echo "$header" > "$hist"

# History is read first (marked by FNR==NR), then every new file; the comparing
# is done at the end, when the speed of every run is known.
awk -F, -v OFS=, \
	-v window="${BENCH_WINDOW:-5}" -v slower="${BENCH_SLOWER:-1.3}" \
	-v report="$report" -v newrows="$hist.new" '
function median(a, n,    i, j, t) {     # sorts a[1..n]
	for (i = 2; i <= n; i++) {
		t = a[i]
		for (j = i - 1; j >= 1 && a[j] > t; j--) a[j + 1] = a[j]
		a[j + 1] = t
	}
	if (n % 2) return a[(n + 1) / 2]
	return (a[n / 2] + a[n / 2 + 1]) / 2
}
# The median of the last results for key; adjusted: as on a machine of speed 1.
function usual(key, adjusted,    n, i, k, a) {
	n = count[key]
	if (n > window) n = window
	for (i = 1; i <= n; i++) {
		k = count[key] - n + i
		a[i] = times[key, k] / (adjusted ? speed(from[key, k]) : 1)
	}
	return median(a, n)
}
# How long a run took over its Python rows, compared with usual: 2 is half as fast.
function speed(run,    n, i, key, base, a) {
	if (run in speeds) return speeds[run]
	for (i = 1; i <= pycount[run]; i++) {
		key = pykey[run, i]
		if (!(key in count) || pytime[run, i] < 0.2) continue
		base = usual(key, 0)
		if (base > 0) a[++n] = pytime[run, i] / base
	}
	speeds[run] = n >= 3 ? median(a, n) : 1
	return speeds[run]
}
function python_row(run, key) {
	if ($6 != "python") return
	pykey[run, ++pycount[run]] = key
	pytime[run, pycount[run]] = $9
}
FNR == 1 { next }                       # every file starts with the header
{
	key = $3 SUBSEP $5 SUBSEP $6
	run = $3 SUBSEP $1 SUBSEP $2        # one platform of one CI run
}
FNR == NR {                             # HISTORY.csv
	times[key, ++count[key]] = $9
	from[key, count[key]] = run
	check[key] = $10
	python_row(run, key)
	next
}
{                                       # a NEW.csv row
	print > newrows
	row[++rows] = $0
	python_row(run, key)
	if (!(run in seen)) { seen[run]; newrun[++nruns] = run }
}
END {
	for (r = 1; r <= rows; r++) {
		split(row[r], f, ",")
		key = f[3] SUBSEP f[5] SUBSEP f[6]
		what = f[3] " " f[5] " (" f[6] ")"
		commit = f[2]
		status = base = change = ""
		if (!(key in count)) {
			status = "new"
			news++
		} else {
			base = usual(key, 1) * speed(f[3] SUBSEP f[1] SUBSEP f[2])
			ratio = base > 0 ? f[9] / base : 1
			change = sprintf("%+.0f%%", (ratio - 1) * 100)
			if (f[10] != check[key]) {
				status = "check changed"
				printf "::warning title=Benchmark result changed::%s: check %s, was %s\n", \
					what, f[10], check[key]
				warned++
			}
			# Python is not what changes here: its rows only give the speed
			if (f[6] != "python" && ratio > slower && f[9] > usual(key, 0)) {
				status = (status ? status "; " : "") "slower"
				for (i = ++nslow; i > 1 && slowratio[i - 1] < ratio; i--) {
					slowratio[i] = slowratio[i - 1]
					slow[i] = slow[i - 1]
				}
				slowratio[i] = ratio
				slow[i] = sprintf("%s: %.2fs, expected %.2fs on this machine, %s", \
					what, f[9], base, change)
			} else if (f[6] != "python" && ratio < 1 / slower) {
				status = (status ? status "; " : "") "faster"
			}
		}
		line = sprintf("| %s | %s | %s | %.2f | %s | %s | %s |", f[3], f[5], f[6], f[9], \
			base == "" ? "" : sprintf("%.2f", base), change, status)
		all[r] = line
		if (status != "") flagged[++nflagged] = line
	}
	room = 10 - warned
	for (i = 1; i <= nslow; i++) {
		if (i >= room && nslow > room) {
			printf "::warning title=Benchmark slower::%d more: see the summary page of this run\n", nslow - i + 1
			break
		}
		printf "::warning title=Benchmark slower::%s\n", slow[i]
	}

	th = "| Platform | Benchmark | Mode | Seconds | Expected | Change | Note |\n|---|---|---|---:|---:|---:|---|"
	printf "## Benchmarks for %s\n\n", commit > report
	if (rows == 0) {
		print "No benchmark results were found." > report
		exit
	}
	if (news == rows) {
		printf "First results for these benchmarks: %d rows recorded as the baseline.\n\n", rows > report
	} else {
		printf "The expected time is the median of the last %d main runs on the same platform, ", window > report
		print "allowing for how fast this machine ran the Python versions." > report
		printf "Treat changes under about %.0f%% as noise.\n", (slower - 1) * 100 > report
		print "\n| Platform | Time Python took, against usual |\n|---|---:|" > report
		for (i = 1; i <= nruns; i++) {
			split(newrun[i], f, SUBSEP)
			printf "| %s | %.2fx |\n", f[1], speed(newrun[i]) > report
		}
		print "" > report
		if (nflagged) {
			print th > report
			for (i = 1; i <= nflagged; i++) print flagged[i] > report
			print "" > report
		} else {
			print "No result moved more than the threshold.\n" > report
		}
	}
	print "<details><summary>All results</summary>\n" > report
	print th > report
	for (i = 1; i <= rows; i++) print all[i] > report
	print "\n</details>" > report
}
' "$hist" "$@"

if [ -s "$hist.new" ]; then
	cat "$hist.new" >> "$hist"
fi
rm -f "$hist.new"

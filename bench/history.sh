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
# A result more than $BENCH_SLOWER (default 1.15, i.e. 15%) times its baseline,
# or one whose check value differs from the last recorded one, is printed as a
# GitHub Actions ::warning:: line. Shared CI runners are noisy, so these are
# hints to look closer, never failures: the script exits 0 unless its input is
# unreadable. Python rows (run.ex -python) get no "slower" warning: Python is
# not what changes here, so their times only say how fast the runner was.
set -euo pipefail

if [ $# -lt 3 ]; then
	echo "usage: history.sh HISTORY.csv REPORT.md NEW.csv..." >&2
	exit 2
fi
hist=$1 report=$2
shift 2

header='date,commit,platform,label,name,mode,iterations,runs,median_seconds,check'
[ -s "$hist" ] || echo "$header" > "$hist"

# One pass: history first (marked by FNR==NR), then every new file.
awk -F, -v OFS=, \
	-v window="${BENCH_WINDOW:-5}" -v slower="${BENCH_SLOWER:-1.15}" \
	-v report="$report" -v newrows="$hist.new" '
function median(key,    n, i, j, t, a) {
	n = count[key]
	if (n > window) n = window
	for (i = 1; i <= n; i++) a[i] = times[key, count[key] - n + i]
	for (i = 2; i <= n; i++) {          # insertion sort; n <= window
		t = a[i]
		for (j = i - 1; j >= 1 && a[j] > t; j--) a[j + 1] = a[j]
		a[j + 1] = t
	}
	if (n % 2) return a[(n + 1) / 2]
	return (a[n / 2] + a[n / 2 + 1]) / 2
}
FNR == 1 { next }                       # every file starts with the header
FNR == NR {                             # HISTORY.csv
	key = $3 SUBSEP $5 SUBSEP $6
	times[key, ++count[key]] = $9
	check[key] = $10
	next
}
{                                       # a NEW.csv row
	key = $3 SUBSEP $5 SUBSEP $6
	print > newrows
	rows++
	if (!(key in count)) {
		status = "new"
		base = ""
		change = ""
		news++
	} else {
		base = median(key)
		ratio = base > 0 ? $9 / base : 1
		change = sprintf("%+.0f%%", (ratio - 1) * 100)
		status = ""
		if ($10 != check[key]) {
			status = "check changed"
			printf "::warning title=Benchmark result changed::%s %s (%s): check %s, was %s\n", \
				$3, $5, $6, $10, check[key]
		}
		if (ratio > slower) {
			status = (status ? status "; " : "") "slower"
			if ($6 != "python") \
				printf "::warning title=Benchmark slower::%s %s (%s): %.2fs vs %.2fs median, %s\n", \
					$3, $5, $6, $9, base, change
		} else if (ratio < 1 / slower) {
			status = (status ? status "; " : "") "faster"
		}
	}
	line = sprintf("| %s | %s | %s | %.2f | %s | %s | %s |", $3, $5, $6, $9, \
		base == "" ? "" : sprintf("%.2f", base), change, status)
	all[rows] = line
	if (status != "") flagged[++nflagged] = line
	# new results join the history only after all comparisons, so two rows
	# for the same key in one run are both compared with the old baseline
	commit = $2
}
END {
	th = "| Platform | Benchmark | Mode | Seconds | Baseline | Change | Note |\n|---|---|---|---:|---:|---:|---|"
	printf "## Benchmarks for %s\n\n", commit > report
	if (rows == 0) {
		print "No benchmark results were found." > report
		exit
	}
	if (news == rows) {
		printf "First results for these benchmarks: %d rows recorded as the baseline.\n\n", rows > report
	} else {
		printf "Each result is compared with the median of the last %d main runs on the same platform. ", window > report
		printf "Runners are shared, so treat changes under about %.0f%% as noise.\n\n", (slower - 1) * 100 > report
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

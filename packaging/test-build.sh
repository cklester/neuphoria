#!/usr/bin/env bash
# Run the whole test suite, interpreted and translated, with a finished build.
#
#   packaging/test-build.sh [BUILD]     (source/build)
#
# It fails if a test fails twice in a row: a few depend on timing or chance.
# zig must be on PATH, and the testaux target built (some tests call it).
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
build=$(cd "${1:-$root/source/build}" && pwd)
exe=
if command -v cygpath > /dev/null; then
	exe=.exe root=$(cygpath -m "$root") build=$(cygpath -m "$build")
fi
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
export EUDIR=$root
cd "$root/tests"

eutest() { # LOG FILES...
	local log=$1; shift
	rm -f unittest.log unittest.dat
	# eutest exits with 1 when a test fails, which fails() finds out instead
	"$build/neu$exe" -batch -i "$root/include" "$root/source/eutest.ex" -i "$root/include" \
		-exe "$build/neu$exe" -ec "$build/neuc$exe" -log -d NOINET_TESTS "$@" | tee "$log" || true
}
finished() { # LOG LEAST: eutest got to its summary, the last "Files (run: N)"
	local n
	n=$(grep -aEo 'Files \(run: [0-9]+\)' "$1" | tail -1 | tr -dc '0-9') || true
	[ "${n:-0}" -ge "$2" ] || { echo "eutest stopped before its summary"; exit 1; }
}
# These four are not failures: t_eutest.e runs eutest on files that must fail.
fails() {
	grep -a 'FAIL:' "$1" | grep -Ev 't_c_bad_err_file|t_c_no_err_file|t_got_different_string|t_test_false' |
		sed -E 's/.*FAIL: *//' | sort -u || true
}

eutest "$logs/all"
finished "$logs/all" 100
failed=$(fails "$logs/all")
if [ -n "$failed" ]; then
	echo "Trying again:"; echo "$failed"
	# "translated t_x-translated.exe" and "translating t_x.e" are both t_x.e
	files=$(echo "$failed" | sed -E 's/^translat(ed|ing) //; s/-translated(\.exe)?$//; s/\.e$//; s/$/.e/' | sort -u)
	eutest "$logs/again" $files
	finished "$logs/again" "$(echo $files | wc -w)"
	failed=$(fails "$logs/again")
fi
[ -z "$failed" ] || { echo "Failed:"; echo "$failed"; exit 1; }
echo "All tests passed."

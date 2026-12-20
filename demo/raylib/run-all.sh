#!/usr/bin/env bash
# Run every raylib demo for a number of frames. Each must stop cleanly and
# save its screenshot; the screenshots and logs go to OUT_DIR.
#
#   run-all.sh EUI INCLUDE_DIR OUT_DIR [FRAMES]
#
# CI runs this on each platform (.github/workflows/raylib-demos.yml).
set -u
eui=$1
inc=$2
out=$3
frames=${4:-150}
mkdir -p "$out"
out=$(cd "$out" && pwd)
cd "$(dirname "$0")"
failed=0
for demo in *.ex; do
	case $demo in check_*) continue ;; esac   # checks, not demos
	name=${demo%.ex}
	rm -f "$name.png" ex.err
	if "$eui" -batch -i "$inc" "$demo" "$frames" > "$out/$name.log" 2>&1 && [ -s "$name.png" ]; then
		mv "$name.png" "$out/"
		echo "ok      $name"
	else
		echo "FAILED  $name"
		tail -n 30 "$out/$name.log"
		[ -f ex.err ] && cat ex.err && mv ex.err "$out/$name.ex.err"
		rm -f "$name.png"
		failed=1
	fi
done
exit $failed

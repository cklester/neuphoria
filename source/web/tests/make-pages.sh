#!/usr/bin/env bash
# Makes the pages that check.mjs opens: the tests in this folder, and the raylib
# demos that need no network and no library besides raylib and raygui.
#
#   make-pages.sh path/to/neu site [name...]
#
# "make web-library" comes first; EMSDK says where Emscripten is. With names,
# only those are made. JOBS is how many at a time; else as many as processors.
set -u
native() { if command -v cygpath > /dev/null; then cygpath -m "$1"; else echo "$1"; fi; }
here=$(cd "$(dirname "$0")" && pwd)
root=$(native "$(dirname "$(dirname "$(dirname "$here")")")")
export NEU ROOT SITE
NEU=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
ROOT=$root
mkdir -p "$2"
SITE=$(native "$(cd "$2" && pwd)")
shift 2
names=${*:-language error touch saved birds bounce bricks chip8 flight fractal galaxy life mandelbrot
	maze meteors music orbit3d paint particles plants plot quarry raytrace terrain
	filters sand sudoku}

make_page() {
	local program=$ROOT/demo/raylib/$1.neu pack=()
	case $1 in
		language) program=$ROOT/source/web/tests/$1.neu; pack=(-pack "$ROOT/source/web/tests/words.txt") ;;
		error|touch|saved) program=$ROOT/source/web/tests/$1.neu ;;
		chip8)    pack=(-pack "$ROOT/demo/raylib/chip8") ;;
	esac
	cd "$SITE" || exit 1
	if "$NEU" -batch -i "$ROOT/include" "$ROOT/source/euc.ex" -eudir "$ROOT" -i "$ROOT/include" \
			-lib "$ROOT/source/build/web" -web -o "$SITE/$1" "${pack[@]}" "$program" > "$SITE/$1.log" 2>&1 &&
			! grep 'signature mismatch' "$SITE/$1.log"; then
		echo "made    $1"
	else
		echo "FAILED  $1"
		tail -n 30 "$SITE/$1.log"
		return 1
	fi
}
export -f make_page
# shellcheck disable=SC2086
printf '%s\n' $names | xargs -P "${JOBS:-$(nproc 2> /dev/null || echo 2)}" -I{} bash -c 'make_page {}'

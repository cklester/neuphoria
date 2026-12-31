#!/usr/bin/env bash
# Builds what "neuc -web" links into a program for the browser: the runtime
# library, raylib and raygui, compiled to WebAssembly. "make web-library" runs it.
#
#   EMSDK=~/emsdk RAYLIB=~/raylib RAYGUI=~/raygui.h bash build-library.sh build/web
#
#   EMSDK   Emscripten's SDK, installed and activated; or emcc is on PATH
#   RAYLIB  the folder with raylib's source code, version 6.2
#   RAYGUI  raygui.h, version 5.0; without it programs cannot use raygui
#
# The argument is the folder for the library. ../include/be_ver.h, beside it,
# has to exist: every build makes that. A second run compiles only what changed.
set -euo pipefail
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
src=$(dirname "$here")
native() { if command -v cygpath >/dev/null; then cygpath -m "$1"; else echo "$1"; fi; }
out=$1
mkdir -p "$out/obj"
out=$(cd "$out" && pwd)
BUILD=$out/obj
: "${RAYLIB:?the folder with the source code of raylib}"
S=$(native "$src")
R=$(native "$RAYLIB")
B=$(native "$BUILD")
[ -z "${EMSDK:-}" ] || export PATH="$EMSDK/upstream/emscripten:$PATH"
command -v emcc >/dev/null || { echo "emcc is not on PATH, and EMSDK is not set" >&2; exit 1; }
jobs=$(nproc 2>/dev/null || sysctl -n hw.ncpu)

# (as zig/zig-cc has it)
# MEMORY64=2: the C code has pointers, and so integers, of 64 bits, as on a
# computer. Emscripten makes 32 bits of the pointers at the end, for all browsers.
common="-c -O2 -sMEMORY64=2 -fsigned-char -Wno-error=implicit-function-declaration -Wno-error=implicit-int
	-Wno-error=int-conversion -Wno-error=incompatible-pointer-types -Wno-error=return-type"
common=$(tr -s '\n\t' '  ' <<< "$common")
# Wrap: raylib has a routine of that name too
runtime="$common -DWrap=neu_wrap -DERUNTIME -DELINUX -DESIMPLE_MALLOC -DEUFFI -DFFI_STATIC_BUILD -DNDEBUG -DARCH=WASM64
	-ffp-contract=off -I$S -I$B/include
	-I$S/third_party/libffi/neuphoria -I$S/third_party/libffi/include
	-DJSON_MAX_DEPTH=1024 -DYYJSON_READER_DEPTH_LIMIT=1024 -DYYJSON_DISABLE_INCR_READER=1
	-DYYJSON_DISABLE_FILE=1 -DYYJSON_DISABLE_UTILS=1 -DYYJSON_DISABLE_NON_STANDARD=1
	-I$S/third_party/yyjson/src
	-DMINIZ_NO_STDIO -DMINIZ_NO_TIME -DMINIZ_NO_DEFLATE_APIS -DMINIZ_NO_ARCHIVE_APIS
	-DMINIZ_NO_ZLIB_APIS -DMINIZ_NO_ZLIB_COMPATIBLE_NAMES -DMINIZ_NO_MALLOC
	-I$S/third_party/miniz/src -I$S/third_party/monocypher/src"
graphics="$common -I$B/made -I$S/web -DPLATFORM_WEB -DGRAPHICS_API_OPENGL_ES3 -D_GNU_SOURCE -w -I$R/src"

# compile <objects' folder> <flags>: compiles the C files named on stdin, in parallel
compile() {
	local dir=$1 flags=$2 file obj
	mkdir -p "$BUILD/$dir"
	if [ "$flags" != "$(cat "$BUILD/$dir.flags" 2>/dev/null)" ]; then
		rm -f "$BUILD/$dir"/*.o
		printf '%s' "$flags" > "$BUILD/$dir.flags"
	fi
	while read -r file; do
		obj=$BUILD/$dir/$(basename "$file" .c).o
		if [ ! -e "$obj" ] || [ "$file" -nt "$obj" ] || [ -n "${headers_changed:-}" ]; then
			printf '%s\n' "$flags $(native "$file") -o $(native "$obj")"
		fi
	done | tr -s '\n\t' '\n ' > "$BUILD/$dir.jobs"
	[ ! -s "$BUILD/$dir.jobs" ] || xargs -P "$jobs" -L 1 emcc < "$BUILD/$dir.jobs"
}
one_line() { tr -s '\n\t' '  ' <<< "$1"; }

# --- the runtime
mkdir -p "$BUILD/include"
cmp -s "$out/../include/be_ver.h" "$BUILD/include/be_ver.h" || cp "$out/../include/be_ver.h" "$BUILD/include/"
headers_changed=$(find "$src" -name '*.h' -newer "$BUILD/runtime.done" 2>/dev/null | head -1 || true)
units="unwind places decompress machine map routine seqops coverage w alloc inline bytes json pcre socket syncolor
	runtime secret argon2 try manifest task ffi debug symtab letters text unicode utf8 execute rterror main"
{
	for u in $units; do echo "$src/be_$u.c"; done
	echo "$here/linked.c"
	for u in prep_cif types raw_api java_raw_api closures tramp debug; do echo "$src/third_party/libffi/src/$u.c"; done
	echo "$src/third_party/libffi/neuphoria/ffi_arch_a.c"
	echo "$src/third_party/yyjson/src/yyjson.c"
	echo "$src/third_party/miniz/src/miniz.c"
	echo "$src/third_party/monocypher/src/monocypher.c"
} | compile runtime "$(one_line "$runtime")"
objects=$(grep -oE 'pcre[a-z0-9_]*\.o' "$src/pcre/objects.mak" | sed 's/\.o$//' | sort -u)
for u in $objects; do echo "$src/pcre/$u.c"; done |
	compile pcre "$common -DHAVE_CONFIG_H -DNO_RECURSE -w -I$S/pcre"
headers_changed=
# A library, as eu.a is: only what a program needs is linked
rm -f "$out/eu.a"
# The order matters, as in Makefile.gnu: the interpreter's own parts come last.
(
	cd "$BUILD/runtime"
	for u in $units; do echo "be_$u.o"; done > "$BUILD/eu.order"
	ls -- *.o | grep -v '^be_' >> "$BUILD/eu.order"
	emar -rcs "$(native "$out")/eu.a" $(cat "$BUILD/eu.order") ../pcre/*.o
)
touch "$BUILD/runtime.done"

# --- raylib, and raygui: a header with the code in it
mkdir -p "$BUILD/made"
headers="$R/src/raylib.h"
if [ -n "${RAYGUI:-}" ]; then
	headers="$headers $(native "$RAYGUI")"
	{ echo '#define RAYGUI_IMPLEMENTATION'; cat "$RAYGUI"; } > "$BUILD/made/raygui.new"
	printf '#include "raygui.h"\n' > "$BUILD/made/include.new"
	cp "$RAYGUI" "$BUILD/made/raygui.h"
else
	: > "$BUILD/made/raygui.new"; : > "$BUILD/made/include.new"
fi
{
	echo '#include "raylib.h"'
	cat "$BUILD/made/include.new"
	echo '#include "linked.h"'
	# shellcheck disable=SC2086
	awk -f "$here/thunks.awk" $headers
} > "$BUILD/made/thunks.new"
# raylib's own JavaScript takes an address for a Number, and it is a BigInt here.
# raylib takes a finger for the mouse. One that lands is not a movement from where
# the last one was, though: without "finger", GetMouseDelta() has that leap in it.
finger='static int finger = -1; if (eventType == EMSCRIPTEN_EVENT_TOUCHSTART || CORE.Input.Touch.pointId[0] != finger) CORE.Input.Mouse.previousPosition = CORE.Input.Mouse.currentPosition; finger = CORE.Input.Touch.pointId[0];'
mkdir -p "$BUILD/made/platforms"
cp -u "$RAYLIB/src/rcore.c" "$BUILD/made/"
sed -e 's/stringToUTF8(canvasId, out, outSize)/stringToUTF8(canvasId, Number(out), outSize)/' \
	-e 's/setValue(width, /setValue(Number(width), /; s/setValue(height, /setValue(Number(height), /' \
	-e '/^EM_JS(.*GetLastPasted/,/^});/ { s/return ptr;/return BigInt(ptr);/; s/return 0;/return BigInt(0);/; }' \
	-e "s/^ *CORE\.Input\.Mouse\.currentPosition\.y = CORE\.Input\.Touch\.position\[0\]\.y;/& $finger/" \
	"$RAYLIB/src/platforms/rcore_web.c" > "$BUILD/made/rcore_web.new"
if ! cmp -s "$BUILD/made/rcore_web.new" "$BUILD/made/platforms/rcore_web.c"; then
	cp "$BUILD/made/rcore_web.new" "$BUILD/made/platforms/rcore_web.c"
	rm -f "$BUILD/raylib/raylib_core.o" # it includes that file
fi
for f in raygui thunks; do
	cmp -s "$BUILD/made/$f.new" "$BUILD/made/$f.c" || cp "$BUILD/made/$f.new" "$BUILD/made/$f.c"
done
{
	echo "$here/raylib_core.c"
	for u in rshapes rtextures rtext rmodels raudio; do echo "$RAYLIB/src/$u.c"; done
	echo "$BUILD/made/raygui.c"
	echo "$BUILD/made/thunks.c"
} | compile raylib "$graphics -ffunction-sections -fdata-sections -I$S/third_party/libffi/neuphoria -I$S/third_party/libffi/include"
rm -f "$out/raylib.a"
emar -rcs "$(native "$out")/raylib.a" "$BUILD"/raylib/*.o

# neuc reads these
grep -oE 'neu_linked neu_c_[A-Za-z0-9_]+ = .*' "$BUILD/made/thunks.c" |
	sed -E 's/^neu_linked neu_c_([A-Za-z0-9_]+) = .*, 0\};$/\1 .../; s/^neu_linked neu_c_([A-Za-z0-9_]+) = .*/\1/' > "$out/routines.txt"
cp "$here/shell.html" "$here/saved.js" "$out/"
echo "made $out"

#!/usr/bin/env bash
# A prototype: builds a raylib program in Neuphoria for the browser.
#
#   NEU=neu EMSDK=~/emsdk RAYLIB=~/raylib BUILD=/tmp/web bash build.sh prog.neu
#
#   NEU     a Neuphoria interpreter, which runs this checkout's translator
#   EMSDK   Emscripten's SDK, installed and activated
#   RAYLIB  raylib's source code, version 6.2
#   BUILD   where everything is made: the page is $BUILD/site/prog.html
#
# The runtime and raylib are compiled once, and again when this checkout's C
# files change. LINK_FLAGS adds to the flags of the link.
set -euo pipefail
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
src=$(dirname "$here")
native() { if command -v cygpath >/dev/null; then cygpath -m "$1"; else echo "$1"; fi; }
program=$1
name=$(basename "${program%.*}")
mkdir -p "$BUILD"
BUILD=$(cd "$BUILD" && pwd)
S=$(native "$src")
R=$(native "$RAYLIB")
B=$(native "$BUILD")
export PATH="$EMSDK/upstream/emscripten:$PATH"
jobs=$(nproc 2>/dev/null || sysctl -n hw.ncpu)

# (as zig/zig-cc has it)
common="-c -O2 -fsigned-char -Wno-error=implicit-function-declaration -Wno-error=implicit-int
	-Wno-error=int-conversion -Wno-error=incompatible-pointer-types -Wno-error=return-type"
common=$(tr -s '\n\t' '  ' <<< "$common")
# Wrap: raylib has a routine of that name too
runtime="$common -DWrap=neu_wrap -DERUNTIME -DELINUX -DESIMPLE_MALLOC -DEUFFI -DFFI_STATIC_BUILD -DNDEBUG -DARCH=WASM32
	-ffp-contract=off -I$S -I$B/include
	-I$S/third_party/libffi/neuphoria -I$S/third_party/libffi/include
	-DJSON_MAX_DEPTH=1024 -DYYJSON_READER_DEPTH_LIMIT=1024 -DYYJSON_DISABLE_INCR_READER=1
	-DYYJSON_DISABLE_FILE=1 -DYYJSON_DISABLE_UTILS=1 -DYYJSON_DISABLE_NON_STANDARD=1
	-I$S/third_party/yyjson/src
	-DMINIZ_NO_STDIO -DMINIZ_NO_TIME -DMINIZ_NO_DEFLATE_APIS -DMINIZ_NO_ARCHIVE_APIS
	-DMINIZ_NO_ZLIB_APIS -DMINIZ_NO_ZLIB_COMPATIBLE_NAMES -DMINIZ_NO_MALLOC
	-I$S/third_party/miniz/src"
graphics="$common -I$S/web -DPLATFORM_WEB -DGRAPHICS_API_OPENGL_ES2 -D_GNU_SOURCE -w -I$R/src"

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
[ -e "$BUILD/include/be_ver.h" ] || cp "${BE_VER_H:?be_ver.h of a normal build}" "$BUILD/include/"
headers_changed=$(find "$src" -name '*.h' -newer "$BUILD/runtime.done" 2>/dev/null | head -1 || true)
units="decompress machine map seqops coverage w alloc inline bytes json pcre socket syncolor
	runtime try manifest task ffi debug symtab letters text unicode utf8 execute rterror main"
{
	for u in $units; do echo "$src/be_$u.c"; done
	echo "$here/linked.c"
	echo "$here/tasks.c"
	for u in prep_cif types raw_api java_raw_api closures tramp debug; do echo "$src/third_party/libffi/src/$u.c"; done
	echo "$src/third_party/libffi/neuphoria/ffi_arch_a.c"
	echo "$src/third_party/yyjson/src/yyjson.c"
	echo "$src/third_party/miniz/src/miniz.c"
} | compile runtime "$(one_line "$runtime")"
objects=$(grep -oE 'pcre[a-z0-9_]*\.o' "$src/pcre/objects.mak" | sed 's/\.o$//' | sort -u)
for u in $objects; do echo "$src/pcre/$u.c"; done |
	compile pcre "$common -DHAVE_CONFIG_H -DNO_RECURSE -w -I$S/pcre"
headers_changed=
# A library, as eu.a is: only what a program needs is linked
rm -f "$BUILD/eu.a"
# The order matters, as in Makefile.gnu: the interpreter's own parts come last.
(
	cd "$BUILD/runtime"
	for u in $units; do echo "be_$u.o"; done > "$BUILD/eu.order"
	ls -- *.o | grep -v '^be_' >> "$BUILD/eu.order"
	emar -rcs "$B/eu.a" $(cat "$BUILD/eu.order") ../pcre/*.o
)
touch "$BUILD/runtime.done"

# --- raylib
{
	echo "$here/raylib_core.c"
	for u in rshapes rtextures rtext rmodels raudio; do echo "$RAYLIB/src/$u.c"; done
} |
	compile raylib "$graphics"

# --- the program: C for a system with 32-bit pointers
out=$BUILD/$name
rm -rf "$out"
mkdir -p "$out" "$BUILD/site"
program=$(native "$(cd "$(dirname "$program")" && pwd)/$(basename "$program")")
(
	cd "$out"
	printf '[all]\n-eudir %s\n-i %s/include\n' "$(dirname "$S")" "$(dirname "$S")" > eu.cfg
	"$NEU" -batch -i "$(dirname "$S")/include" "$S/euc.ex" -c "$B/$name/eu.cfg" \
		-plat LINUX -arch ARM -gcc -nobuild -silent "$program"
)
# neuc leaves out the wrappers of raylib.e that the program does not use. The
# routines that the others call are in the comments of the C code.
{
	echo '#include "raylib.h"'
	echo '#include "linked.h"'
	cat "$out"/*.c | sed 's/variadic_("/\n&/g' |
		grep -oE '(c_func|c_proc|variadic_)\("?[A-Za-z0-9]+' | sed -E 's/.*\("?//' | sort -u > "$out/called"
	awk -f "$here/thunks.awk" "$out/called" "$RAYLIB/src/raylib.h"
} > "$out/linked_table.c"
# Asyncify lets a program wait in the middle of its loop, but makes the routines
# that may be waiting slower. So it only gets those that lead to a wait. It
# cannot see through a call by routine id: these have to be named.
for f in "$out"/*.c; do
	awk -v names="$out/by_id" '
		/^([a-z]| +int main\().*\)$/ { head = NR; line[NR] = $0; next }
		{ line[NR] = $0 }
		/\)\)_0\)\($/ && head { by_id[head] = 1 }
		END {
			for (i = 1; i <= NR; i++) {
				if (i in by_id) {
					name = line[i]; sub(/\(.*/, "", name); sub(/.*[ *]/, "", name)
					print name >> names
					line[i] = "__attribute__((noinline)) " line[i]
				}
				print line[i]
			}
		}' "$f" > "$f.new"
	mv "$f.new" "$f"
done
touch "$out/by_id"
{ echo neu_linked_call; cat "$out/by_id"; } | sort -u > "$out/waits"
for f in "$out"/*.c; do echo "$f"; done |
	compile "$name.obj" "$(one_line "$common -w -ffp-contract=off -I$(dirname "$S") -I$S/web -I$R/src
	-I$S/third_party/libffi/neuphoria -I$S/third_party/libffi/include")"

# shellcheck disable=SC2086
emcc -O2 -o "$B/site/$name.html" "$BUILD/$name.obj"/*.o "$B/eu.a" "$BUILD"/raylib/*.o --shell-file "$S/web/shell.html" \
	-sUSE_GLFW=3 -sASYNCIFY -sASYNCIFY_IGNORE_INDIRECT -sASYNCIFY_ADD=@"$B/$name/waits" -sALLOW_MEMORY_GROWTH -sSTACK_SIZE=1MB -sEXIT_RUNTIME=0 ${LINK_FLAGS:-}
ls -l "$BUILD/site/$name".*

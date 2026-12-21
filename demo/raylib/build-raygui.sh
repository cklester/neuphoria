#!/bin/bash
# Build raygui, raylib's library of buttons, lists and text boxes, as a shared
# library that include/raylib/raygui.e can open. raygui is published as one
# header, https://github.com/raysan5/raygui/blob/5.0/src/raygui.h, so there is
# no ready-made library to download. It needs zig on PATH.
#
#   build-raygui.sh path/to/raylib path/to/raygui.h [output folder]
#
# path/to/raylib is raylib's unpacked archive, with include and lib in it.
set -e
if [ $# -lt 2 ]; then
	echo "usage: build-raygui.sh path/to/raylib path/to/raygui.h [output folder]" >&2
	exit 1
fi
raylib=$1
header=$2
out=${3:-.}
flags="-O2 -shared -DRAYGUI_IMPLEMENTATION -DBUILD_LIBTYPE_SHARED"
case $(uname -s) in
	Linux)  name=libraygui.so; flags="$flags -fPIC -lm" ;;
	Darwin) name=libraygui.dylib ;;
	*)      name=raygui.dll ;;
esac
if [ "$name" = raygui.dll ]; then
	library="$raylib/lib/libraylibdll.a"
else
	library="-L$raylib/lib -lraylib"
fi
# shellcheck disable=SC2086
zig cc -x c "$header" -x none -I "$raylib/include" $library $flags -o "$out/$name"
echo "made $out/$name"

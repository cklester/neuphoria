#!/bin/bash
# Build Box2D, a library of 2D physics, as a shared library that
# include/box2d/box2d.e can open. Box2D is published as source only,
# https://github.com/erincatto/box2d/releases/tag/v3.2.0, so there is no
# ready-made library to download. It needs zig on PATH.
#
#   build-box2d.sh path/to/box2d-3.2.0 [output folder]
#
# zig would build for the CPU it runs on, and the library could then crash on an
# older one. ZIG_MCPU=native asks for that; without it any CPU of this kind will do.
set -e
if [ $# -lt 1 ] || [ ! -f "$1/include/box2d/box2d.h" ]; then
	echo "usage: build-box2d.sh path/to/box2d-3.2.0 [output folder]" >&2
	exit 1
fi
box2d=$1
out=${2:-.}
flags="-std=gnu17 -D_GNU_SOURCE -O2 -s -DNDEBUG -Dbox2d_EXPORTS -fvisibility=hidden -ffp-contract=off -shared"
case $(uname -s) in
	Linux)  name=libbox2d.so; flags="$flags -fPIC -lm -lpthread" ;;
	Darwin) name=libbox2d.dylib ;;
	*)      name=box2d.dll ;;
esac
# zig leaves other files beside the library, so it is made in a folder of its own.
# -ffp-contract=off is Box2D's own choice: every platform gets the same results.
made=$(mktemp -d)
trap 'rm -rf "$made"' EXIT
# shellcheck disable=SC2086
zig cc -mcpu="${ZIG_MCPU:-baseline}" -I "$box2d/include" "$box2d"/src/*.c $flags -o "$made/$name"
cp "$made/$name" "$out/$name"
echo "made $out/$name"

#!/bin/bash
# Build Box2D or Box3D, libraries of physics, as a shared library that
# include/box2d/box2d.e or include/box3d/box3d.e can open. They are published as
# source only, so there is no ready-made library to download: README.md says which
# source to get. It needs zig on PATH.
#
#   build-box.sh path/to/source [output folder]
#
# zig would build for the CPU it runs on, and the library could then crash on an
# older one. ZIG_MCPU=native asks for that; without it any CPU of this kind will do.
set -e
source=$1
out=${2:-.}
if [ -f "$source/include/box2d/box2d.h" ]; then
	lib=box2d
elif [ -f "$source/include/box3d/box3d.h" ]; then
	lib=box3d
else
	echo "usage: build-box.sh path/to/source [output folder]" >&2
	echo "The source is the unpacked folder of Box2D or Box3D, with include and src in it." >&2
	exit 1
fi
flags="-std=gnu17 -D_GNU_SOURCE -O2 -s -DNDEBUG -D${lib}_EXPORTS -fvisibility=hidden -ffp-contract=off -shared"
case $(uname -s) in
	Linux)  name=lib$lib.so; flags="$flags -fPIC -lm -lpthread" ;;
	Darwin) name=lib$lib.dylib ;;
	*)      name=$lib.dll ;;
esac
# zig leaves other files beside the library, so it is made in a folder of its own.
# -ffp-contract=off is their author's choice: every platform gets the same results.
made=$(mktemp -d)
trap 'rm -rf "$made"' EXIT
# shellcheck disable=SC2086
zig cc -mcpu="${ZIG_MCPU:-baseline}" -I "$source/include" "$source"/src/*.c $flags -o "$made/$name"
cp "$made/$name" "$out/$name"
echo "made $out/$name"

# For both release.sh scripts, which read this file with ".": put the zig on PATH
# into a release, whole, as Zig's own download has it. neuc looks for it there.
# The caller has die().
zig=$(command -v zig) || die "zig is not on PATH: it goes into the release"
zig_folder=$(zig env | sed -n 's/^ *"\{0,1\}\.\{0,1\}lib_dir"\{0,1\} *[=:] *"\(.*\)",\{0,1\}.*$/\1/p' | sed 's/\\\\/\//g')
zig_folder=${zig_folder%/lib}
[ -d "$zig_folder/lib" ] && [ -s "$zig_folder/LICENSE" ] ||
	die "the zig on PATH is not in a folder from https://ziglang.org/download/, with its lib and LICENSE"

add_zig() { # STAGE: the folder that becomes the release
	local f exe=zig
	[ -f "$zig_folder/zig.exe" ] && exe=zig.exe
	mkdir "$1/zig"
	for f in $exe lib doc LICENSE README.md; do
		cp -R "$zig_folder/$f" "$1/zig/" || die "could not copy $f of zig"
	done
	echo "added zig $("$1/zig/$exe" version)"
}

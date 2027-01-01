#!/usr/bin/env bash
# Make the Windows release: a zip that runs from any folder, with the C
# libraries in libraries.txt beside neu.exe.
#
#   packaging/win32/release.sh [options]      (from Git Bash)
#
#   --build DIR     the finished build to package     (source/build)
#   --out DIR       where the zip goes                (source/build/release)
#   --cache DIR     keeps downloaded libraries        (source/build/downloads)
#   --version V     the version in the zip's name     (dev-DATE-COMMIT)
#
# Build interpreter, translator and library first, as README.md shows. The
# files come from the working tree, but only those that git tracks. The zip is
# then unpacked into a folder with a space in its name and tried out there.
# It needs zig on PATH, from Zig's own download: it goes into the zip, whole, and
# builds raygui, Box2D and Box3D.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
here=$root/packaging/win32
build=$root/source/build
out= cache= version=
die() { echo "release.sh: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
	[ $# -ge 2 ] || die "$1 needs a value (or is not an option)"
	case $1 in
		--build)   build=$2 ;;
		--out)     out=$2 ;;
		--cache)   cache=$2 ;;
		--version) version=$2 ;;
		*) die "unknown option $1" ;;
	esac
	shift 2
done
mkdir -p "${out:=$root/source/build/release}" "${cache:=$root/source/build/downloads}"
build=$(cd "$build" && pwd) out=$(cd "$out" && pwd) cache=$(cd "$cache" && pwd)
[ -n "$version" ] || version=dev-$(date +%Y%m%d)-$(git -C "$root" describe --always --dirty --exclude '*')
case $version in *[!A-Za-z0-9._-]*) die "--version: use only letters, digits, . _ and -" ;; esac
for f in neu.exe neuw.exe neuc.exe neupkg.exe eu.a; do
	[ -f "$build/$f" ] || die "$build/$f is missing: build interpreter, translator, library and neupkg first"
done
. "$root/packaging/zig.sh"
# Windows' own tar writes and reads zip files; Git's does not.
ziptar=$(cygpath -u "${SYSTEMROOT:-C:/Windows}")/System32/tar.exe
[ -x "$ziptar" ] || die "$ziptar is missing (it comes with Windows 10 and later)"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
name=neuphoria-$version-windows-x64
stage=$work/$name
mkdir -p "$stage/bin"

# --- Neuphoria itself ---
(cd "$root" && git ls-files -z bin demo include manual tutorial LICENSE | tar --null -T - -cf -) | tar -xf - -C "$stage"
cp "$build"/{neu.exe,neuw.exe,neuc.exe,neupkg.exe,eu.a} "$stage/bin/"
# eutest runs tests, and eudist gathers the files of a program
cp "$root"/source/{eutest.ex,lcssp.e,eudist.ex} "$stage/bin/"
cp "$here/README.txt" "$here/file-types.cmd" "$stage/"
cp "$here/file-types.ps1" "$stage/bin/"
cat > "$stage/bin/eu.cfg" <<'CFG'
-- $CFGDIR is the folder this file is in, so the release works from any folder.
[all]
-eudir $CFGDIR/..
-i $CFGDIR/../include
[translate]
-plat WINDOWS
-lib $CFGDIR/eu.a
CFG
bash "$root/packaging/licences.sh" "$stage"
add_zig "$stage"

# --- the libraries ---
lib= lib_version= sha256= source= urls=() dlls=() licences=()

matches=()
match() { # PATTERN: files in the unpacked zip; there must be at least one
	matches=()
	while IFS= read -r f; do matches+=("$f"); done < <(cd "$work/$lib" && compgen -G "$1" || true)
	[ ${#matches[@]} -gt 0 ] || die "$lib: nothing in the zip matches $1"
}

add_library() {
	[ -n "$lib" ] || return 0
	[ -n "$lib_version" ] && [ -n "$sha256" ] && [ ${#urls[@]} -gt 0 ] && [ $((${#dlls[@]} + ${#source})) -gt 0 ] && [ ${#licences[@]} -gt 0 ] ||
		die "libraries.txt: [$lib] needs version, url, sha256, dll or build, and licence"
	local zip=$cache/${urls[0]##*/} url p f
	if [ ! -f "$zip" ]; then
		for url in "${urls[@]}"; do
			echo "downloading $url"
			if curl -sSfL --retry 3 --retry-delay 5 --retry-all-errors -o "$zip.part" "$url"; then
				if echo "$sha256 *$zip.part" | sha256sum -c --status -; then
					mv "$zip.part" "$zip"
					break
				fi
				echo "that is not the file libraries.txt describes"
			fi
			rm -f "$zip.part"
		done
		[ -f "$zip" ] || die "$lib $lib_version could not be downloaded from any url in libraries.txt. If a newer version replaced it, update libraries.txt; if a url gave another file, find out why before changing the sha256"
	fi
	echo "$sha256 *$zip" | sha256sum -c --quiet - ||
		die "$zip is not the file libraries.txt describes. Delete it to download it again; if it still differs, find out why before changing the sha256"
	mkdir -p "$work/$lib"
	"$ziptar" -xf "$(cygpath -w "$zip")" -C "$(cygpath -w "$work/$lib")"
	for p in "${dlls[@]}"; do
		match "$p"
		for f in "${matches[@]}"; do cp "$work/$lib/$f" "$stage/bin/"; done
	done
	if [ -n "$source" ]; then
		match "$source"
		local args=("$(cygpath -m "$work/$lib/${matches[0]}")") raylib
		if [ "$lib" = raygui ]; then
			raylib=$(compgen -G "$work/raylib/*/include") || die "libraries.txt: [$lib] must come after [raylib]"
			args=("$(cygpath -m "${raylib%/include}")" "${args[@]}")
		fi
		mkdir -p "$work/built"
		ZIG_MCPU=baseline bash "$root/demo/raylib/build-${lib%[23]d}.sh" "${args[@]}" \
			"$(cygpath -m "$work/built")" > /dev/null || die "$lib could not be built"
		cp "$work/built/$lib.dll" "$stage/bin/"
	fi
	for p in "${licences[@]}"; do
		match "$p"
		for f in "${matches[@]}"; do
			mkdir -p "$(dirname "$stage/licenses/$lib/${f#*/}")"
			cp "$work/$lib/$f" "$stage/licenses/$lib/${f#*/}"
		done
	done
	echo "added $lib $lib_version"
}

while IFS= read -r line || [ -n "$line" ]; do
	line=${line%$'\r'}
	case $line in
		''|'#'*) continue ;;
		'['*']')
			add_library
			lib=${line#[}; lib=${lib%]}
			lib_version= sha256= source= urls=() dlls=() licences=()
			continue ;;
	esac
	read -r key eq value <<< "$line"
	[ "$eq" = = ] && [ -n "$value" ] || die "libraries.txt: cannot read: $line"
	case $key in
		version) lib_version=$value ;;
		sha256)  sha256=$value ;;
		url)     urls+=("$value") ;;
		dll)     dlls+=("$value") ;;
		build)   source=$value ;;
		licence) licences+=("$value") ;;
		*) die "libraries.txt: unknown word: $key" ;;
	esac
done < "$here/libraries.txt"
add_library

# --- the zip ---
# A zip has dates without a time zone: made at 22:55 UTC, its files are of 22:55
# in New York too, hours in the future. A cache check in zig 0.17 then waits for
# itself, and the first neuc never ends. Two days are more than any two zones differ.
find "$stage" -exec touch -d '2 days ago' {} +
zip=$out/$name.zip
rm -f "$zip"
"$ziptar" -a -cf "$(cygpath -w "$zip")" -C "$(cygpath -w "$work")" "$name"

# --- try it, as someone who just unpacked it ---
try="$work/try it"
mkdir -p "$try/elsewhere"
"$ziptar" -xf "$(cygpath -w "$zip")" -C "$(cygpath -w "$try")"
[ -z "$(find "$try/$name" -type f -newermt '27 hours ago' -print -quit)" ] ||
	{ rm -f "$zip"; die "the zip has files that are in the future in some time zones, so there is no release"; }
bin=$try/$name/bin
cat > "$try/elsewhere/check.ex" <<'EX'
include std/net/webclient.e
include std/filesys.e
include raylib/raylib.e
include raylib/raygui.e
include box2d/helpers.e
include box3d/helpers.e
if not web_available() or not ws_available() then
	puts(1, "libcurl is missing or has no WebSockets\n")
	abort(1)
end if
if not equal(ColorToInt({0, 0, 0, 255}), 255) then
	puts(1, "raylib gave a wrong answer\n")
	abort(1)
end if
GuiLock()
if not GuiIsLocked() then
	puts(1, "raygui gave a wrong answer\n")
	abort(1)
end if
if not equal(b2GetVersion(), {B2_VERSION_MAJOR, B2_VERSION_MINOR, B2_VERSION_REVISION}) then
	puts(1, "Box2D gave a wrong answer\n")
	abort(1)
end if
atom hull = create_box_hull({1, 1, 1})
if hull = 0 then
	puts(1, "Box3D gave a wrong answer\n")
	abort(1)
end if
b3DestroyHull(hull)
-- the first line of the output is compared by release.sh
puts(1, "ok\n")
EX
windows=$(cygpath -u "${SYSTEMROOT:-C:/Windows}")
run() { # a command, with none of this machine's Euphoria, zig or library folders
	(cd "$try/elsewhere" && env -u EUINC -u EUCOMPILEDIR EUDIR='C:\no\such\folder' \
		PATH="$windows/System32:$windows" "$@")
}
expect_ok() { # WHAT COMMAND...
	local what=$1 answer; shift
	answer=$(run "$@" 2>&1 | tr -d '\r') || true
	[ "$answer" = ok ] || { rm -f "$zip"; die "$what failed, so there is no release: $answer"; }
	echo "tried $what: ok"
}
case $version in
	[0-9]*)
		for p in neu neuc neupkg; do
			run "$bin/$p.exe" --version 2>&1 | grep -qF " v$version " ||
				{ rm -f "$zip"; die "$p --version does not say $version, so there is no release"; }
		done ;;
esac
run "$bin/neupkg.exe" new ok > "$try/neupkg.log" 2>&1 || { cat "$try/neupkg.log"; rm -f "$zip"; die "neupkg new failed, so there is no release"; }
answer=$(run "$bin/neu.exe" -batch ok/ok.neu 2>&1 | tr -d '\r') || true
[ "$answer" = "Hello from ok!" ] || { rm -f "$zip"; die "the project that neupkg made failed, so there is no release: $answer"; }
echo "tried neupkg: ok"
expect_ok "neu with libcurl, raylib, raygui, Box2D and Box3D" "$bin/neu.exe" -batch check.ex
run "$bin/neuc.exe" -batch -con check.ex > "$try/neuc.log" 2>&1 || { cat "$try/neuc.log"; rm -f "$zip"; die "neuc failed, so there is no release"; }
cp "$bin"/*.dll "$try/elsewhere/"
expect_ok "a program made by neuc" "$try/elsewhere/check.exe"
echo '#define FIVE 5' > "$try/elsewhere/small.h"
run "$bin/neu.exe" -batch "$bin/neubind.neu" -o small.e small.h > "$try/neubind.log" 2>&1 < /dev/null && grep -q 'FIVE = 5' "$try/elsewhere/small.e" ||
	{ cat "$try/neubind.log"; rm -f "$zip"; die "neubind failed, so there is no release"; }
echo "tried neubind: ok"
# -l: the temporary folder may be named in short form (RUNNER~1), which
# PowerShell writes out in full
expect_ok "file-types" "$windows/System32/WindowsPowerShell/v1.0/powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$here/test-file-types.ps1")" "$(cygpath -w -l "$bin")"

echo "made $(cygpath -m "$zip") ($(( $(stat -c %s "$zip") / 1024 )) KB)"
(cd "$out" && sha256sum "$name.zip")

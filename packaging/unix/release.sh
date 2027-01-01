#!/usr/bin/env bash
# Make the Linux or macOS release: a .tar.gz that runs from any folder.
#
#   packaging/unix/release.sh [options]
#
#   --build DIR     the finished build to package     (source/build)
#   --out DIR       where the .tar.gz goes            (source/build/release)
#   --version V     the version in its name           (dev-DATE-COMMIT)
#
# Build interpreter, translator, library and shared-library first. For others to
# use, build with ZIG_TARGET set as .github/workflows/release.yml does: without
# it, the programs need a system as new as this one. The files come from the
# working tree, but only those that git tracks. The result is then unpacked into
# a folder with a space in its name and tried out there. It needs zig on PATH,
# from Zig's own download: it goes into the .tar.gz, whole.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
build=$root/source/build
out= version=
die() { echo "release.sh: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
	[ $# -ge 2 ] || die "$1 needs a value (or is not an option)"
	case $1 in
		--build)   build=$2 ;;
		--out)     out=$2 ;;
		--version) version=$2 ;;
		*) die "unknown option $1" ;;
	esac
	shift 2
done
case $(uname -s) in
	Linux)  system=linux ;;
	Darwin) system=macos ;;
	*) die "this makes Linux and macOS releases; packaging/win32/release.sh makes the Windows one" ;;
esac
case $(uname -m) in
	x86_64)        cpu=x64 ;;
	arm64|aarch64) cpu=arm64 ;;
	*) die "no release for $(uname -m)" ;;
esac
mkdir -p "${out:=$root/source/build/release}"
build=$(cd "$build" && pwd) out=$(cd "$out" && pwd)
[ -n "$version" ] || version=dev-$(date +%Y%m%d)-$(git -C "$root" describe --always --dirty --exclude '*')
case $version in *[!A-Za-z0-9._-]*) die "--version: use only letters, digits, . _ and -" ;; esac
for f in neu neuc neupkg eu.a euso.a; do
	[ -f "$build/$f" ] || die "$build/$f is missing: build interpreter, translator, library, shared-library and neupkg first"
done
. "$root/packaging/zig.sh"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
name=neuphoria-$version-$system-$cpu
stage=$work/$name
package=$out/$name.tar.gz
mkdir -p "$stage/bin"
export COPYFILE_DISABLE=1   # or macOS tar adds a ._ file for each file

(cd "$root" && git ls-files -z bin demo include manual tutorial LICENSE | tar --null -T - -cf -) | tar -xf - -C "$stage"
cp "$build"/{neu,neuc,neupkg,eu.a,euso.a} "$stage/bin/"
# eutest runs tests
cp "$root"/source/{eutest.ex,lcssp.e} "$stage/bin/"
cp "$root/packaging/unix/README.txt" "$stage/"
bash "$root/packaging/licences.sh" "$stage"
add_zig "$stage"
cat > "$stage/bin/eu.cfg" <<'CFG'
-- $CFGDIR is the folder this file is in, so the release works from any folder.
[all]
-eudir $CFGDIR/..
-i $CFGDIR/../include
[translate]
-lib $CFGDIR/eu.a
-lib-pic $CFGDIR/euso.a
CFG
owner=(--owner=0 --group=0)
[ $system = macos ] && owner=(--uid 0 --gid 0)
rm -f "$package"
tar "${owner[@]}" -czf "$package" -C "$work" "$name"

# --- try it, as someone who just unpacked it ---
try="$work/try it"
mkdir -p "$try/elsewhere"
tar -xzf "$package" -C "$try"
bin=$try/$name/bin
fail() { rm -f "$package"; die "$*, so there is no release"; }
run() { # a command, with none of this machine's Euphoria settings, and no zig
	(cd "$try/elsewhere" && env -i HOME="$HOME" PATH=/usr/bin:/bin EUDIR=/no/such/folder "$@")
}
expect_ok() { # WHAT COMMAND...
	local what=$1 answer; shift
	answer=$(run "$@" 2>&1) || true
	[ "$answer" = ok ] || fail "$what failed: $answer"
	echo "tried $what: ok"
}
translate() { # neuc's arguments
	run "$bin/neuc" -batch "$@" > "$try/neuc.log" 2>&1 || { cat "$try/neuc.log"; fail "neuc $* failed"; }
}
cat > "$try/elsewhere/check.ex" <<'EX'
include std/net/webclient.e
include std/map.e
if not web_available() then
	puts(1, "libcurl is missing\n")
	abort(1)
end if
puts(1, "ok\n")
EX
cat > "$try/elsewhere/lib.ex" <<'EX'
export function add_one(integer x)
	return x + 1
end function
EX
cat > "$try/elsewhere/use.ex" <<'EX'
include std/dll.e
integer add_one = define_c_func(open_dll("./lib.so"), "add_one", {C_LONGLONG}, C_LONGLONG)
if c_func(add_one, {41}) = 42 then
	puts(1, "ok\n")
end if
EX
case $version in
	[0-9]*)
		for p in neu neuc neupkg; do
			run "$bin/$p" --version 2>&1 | grep -qF " v$version " || fail "$p --version does not say $version"
		done ;;
esac
run "$bin/neupkg" new ok > "$try/neupkg.log" 2>&1 || { cat "$try/neupkg.log"; fail "neupkg new failed"; }
answer=$(run "$bin/neu" -batch ok/ok.neu 2>&1) || true
[ "$answer" = "Hello from ok!" ] || fail "the project that neupkg made failed: $answer"
echo "tried neupkg: ok"
expect_ok "neu with libcurl" "$bin/neu" -batch check.ex
translate check.ex
expect_ok "a program made by neuc" ./check
translate -dll -o lib.so lib.ex
expect_ok "a shared library made by neuc" "$bin/neu" -batch use.ex

# By name, as with bin in PATH, and through links, as Homebrew has them: each has to
# find the eu.cfg next to the real file.
mkdir "$try/links"
ln -s "$bin/neu" "$bin/neuc" "$bin/neupkg" "$try/links/"
by_name=(/bin/sh -c 'PATH=$1:$PATH; shift; exec "$@"' sh)   # FOLDER COMMAND...
for folder in "$bin" "$try/links"; do
	how="by name"
	[ "$folder" = "$bin" ] || how="by name, through a link"
	expect_ok "neu $how" "${by_name[@]}" "$folder" neu -batch check.ex
	rm -rf "$try/elsewhere/check" "$try/elsewhere/ok"
	run "${by_name[@]}" "$folder" neuc -batch check.ex > "$try/neuc.log" 2>&1 || { cat "$try/neuc.log"; fail "neuc $how failed"; }
	expect_ok "a program made by neuc $how" ./check
	run "${by_name[@]}" "$folder" neupkg new ok > "$try/neupkg.log" 2>&1 || { cat "$try/neupkg.log"; fail "neupkg $how failed"; }
	echo "tried neupkg $how: ok"
done

echo '#define FIVE 5' > "$try/elsewhere/small.h"
run "$bin/neu" -batch "$bin/neubind.neu" -o small.e small.h > "$try/neubind.log" 2>&1 < /dev/null && grep -q 'FIVE = 5' "$try/elsewhere/small.e" ||
	{ cat "$try/neubind.log"; fail "neubind failed"; }
echo "tried neubind: ok"

echo "made $package ($(( $(wc -c < "$package") / 1024 )) KB)"

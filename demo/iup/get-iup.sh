#!/bin/sh
# Gets IUP 4.2.0, ready made, for this computer and puts it in the folder DIR
# (default: this folder). On Linux and macOS, /usr/local/lib is a good DIR:
#
#   sudo sh get-iup.sh /usr/local/lib
#
# On Windows use get-iup.ps1. The files are those of https://github.com/gen2brain/iup-go,
# checked against the SHA-256 below.
set -e
dir=${1:-$(dirname "$0")}
case "$(uname -s) $(uname -m)" in
  "Linux x86_64")  from=linux_amd64/libiup.so;  to=libiup.so.4
    sha=2615f7e174c4046d237c93dee6a92c20a0b0a476281e6c147771b09ee3d0ce17 ;;
  "Linux aarch64") from=linux_arm64/libiup.so;  to=libiup.so.4
    sha=049fbb295d11a3c62632f9ea0bd39e94404b1ce5deca2bee6ad9f3f5a90b7bd4 ;;
  "Darwin arm64")  from=darwin_arm64/libiup.dylib; to=libiup.dylib
    sha=443c62b8cf3962ed08e59ce9561fe260b8f6f7d3264cd0fe01bc53ce76eee1d0 ;;
  "Darwin x86_64") from=darwin_amd64/libiup.dylib; to=libiup.dylib
    sha=39fc0244f0abe329634f760f9fd951dd9c534aab2d9b47441266371364d29a9c ;;
  MINGW*x86_64|MSYS*x86_64) from=windows_amd64/libiup.dll; to=libiup.dll
    sha=b4e7cc490cc4ed656bd4a97d5b446c212843e0e19565a8cb95c12d47cb1ab006 ;;
  *) echo "There is no ready-made IUP for $(uname -s) $(uname -m)" >&2; exit 1 ;;
esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -sSfL --retry 3 --retry-delay 5 -o "$tmp/iup.gz" \
  "https://raw.githubusercontent.com/gen2brain/iup-go/iup/v0.42.0/iup/libs/$from.gz"
if command -v sha256sum > /dev/null; then sum=sha256sum; else sum="shasum -a 256"; fi
if [ "$($sum < "$tmp/iup.gz" | cut -c1-64)" != "$sha" ]; then
  echo "The download is not the file that was expected" >&2; exit 1
fi
mkdir -p "$dir"
gunzip -c "$tmp/iup.gz" > "$dir/$to"
if [ "$(uname -s)" = Linux ] && [ "$(id -u)" = 0 ]; then ldconfig; fi
echo "$dir/$to"

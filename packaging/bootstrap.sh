#!/bin/bash
# Downloads the Neuphoria release that CI builds Neuphoria with, and prints its
# bin folder, for configure's --eubin.
#
#   bash packaging/bootstrap.sh FOLDER
#
# The front end (source/*.e, and what it includes from include/std) may use only
# what this release has. To use something newer there, move to a newer release:
# change VERSION, and copy the five sums from its SHA256SUMS.
set -e

VERSION=1.0.0-alpha.2
SUMS='
0921bdc0de6cb912b89e09be817ef56e59b8e126cb9b80e3982ac938ced935b7  neuphoria-1.0.0-alpha.2-linux-arm64.tar.gz
b615bfc026f8c0e077f9e5a3b8da85a89b6a963ecab0eefb04e12b757eb69b4e  neuphoria-1.0.0-alpha.2-linux-x64.tar.gz
dae7780fec9b085bc564898e25bf7eb73ba509e7151bd1d5207794708c53e7d2  neuphoria-1.0.0-alpha.2-macos-arm64.tar.gz
e6930c9af4dd2909c055f36df9273b5c5e4c67b0505fab834e0427881c2024b4  neuphoria-1.0.0-alpha.2-macos-x64.tar.gz
c637c04814b2c72abb0c0478c88793d010e38041aadc37afe17b82b0c8437c6f  neuphoria-1.0.0-alpha.2-windows-x64.zip
'

case $(uname -s) in
  Linux)  os=linux;   ext=tar.gz ;;
  Darwin) os=macos;   ext=tar.gz ;;
  *)      os=windows; ext=zip ;;
esac
case $(uname -m) in
  arm64|aarch64) arch=arm64 ;;
  *)             arch=x64 ;;
esac
name=neuphoria-$VERSION-$os-$arch
file=$name.$ext

mkdir -p "$1"; cd "$1"
# A runner's DNS or network can drop out briefly ("Could not resolve host"
# failed a macOS job once). Plain --retry skips that error, so retry them all.
curl -sSfLO --retry 3 --retry-delay 5 --retry-all-errors \
  "https://github.com/cklester/neuphoria/releases/download/v$VERSION/$file"

want=$(echo "$SUMS" | awk -v f="$file" '$2 == f { print $1 }')
got=$({ sha256sum "$file" 2>/dev/null || shasum -a 256 "$file"; } | awk '{ print $1 }')
if [ -z "$want" ] || [ "$want" != "$got" ]; then
  echo "$file is not the file that was released: its SHA-256 is $got" >&2
  exit 1
fi

case $ext in
  zip) 7z x -bd -y "$file" > /dev/null ;;
  *)   tar -xzf "$file" ;;
esac
bin=$PWD/$name/bin
[ $os = windows ] && bin=$(cygpath -m "$bin")
"$bin/neu" --version >&2
echo "$bin"

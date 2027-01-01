#!/usr/bin/env bash
# Copy the licences of what is built into neu and neuc, and into the programs
# that neuc makes, to a release's licenses folder. Both release.sh scripts run it.
#
#   packaging/licences.sh STAGE     (STAGE: the folder that becomes the release)
#
# Something new built into them needs a line here, and one in manual/licensing.md.
set -euo pipefail
source=$(cd "$(dirname "$0")/../source" && pwd)
stage=${1:?the release folder is missing}
while read -r name file; do
	[ -s "$source/$file" ] || { echo "licences.sh: source/$file is missing" >&2; exit 1; }
	mkdir -p "$stage/licenses/$name"
	cp "$source/$file" "$stage/licenses/$name/LICENSE"
done <<'LIST'
libffi   third_party/libffi/LICENSE
miniz    third_party/miniz/LICENSE
monocypher third_party/monocypher/LICENSE
pcre     pcre/LICENSE
sqlite   third_party/sqlite/LICENSE
unicode  unicode/LICENSE
yyjson   third_party/yyjson/LICENSE
LIST

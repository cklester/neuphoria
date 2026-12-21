#!/bin/sh
# Runs instrumented eui and euc on typical work and merges their profiles.
#   pgo-train.sh TRUNKDIR BUILDDIR LLVM_PROFDATA
# The benchmarks in bench/ are left out on purpose: training on them would
# make their results look better than other programs can expect.
set -e
R=$1
B=$2
PROFDATA=$3
W=$B/train
rm -rf "$W"
mkdir -p "$W/eui" "$W/euc"
export EUDIR="$R"

# %4m: up to four processes at a time share and merge into the same files
eui() {
	LLVM_PROFILE_FILE="$W/eui/%4m.profraw" "$B/eui" -batch -i "$R/include" "$@"
}
euc() {
	d=$W/c-$1
	mkdir -p "$d"
	(cd "$d" && LLVM_PROFILE_FILE="$W/euc/%4m.profraw" "$B/euc" -i "$R/include" \
		-silent -nobuild -gcc "$R/$2") > /dev/null
}

# Interpreted: the translator translating the interpreter (parsing, maps,
# sequences, text), then library tests for what that does not reach.
# t_map reads its data files from the current directory.
mkdir -p "$W/self" "$W/tests"
cp "$R"/tests/test_* "$R/tests/gimlet.map" "$W/tests/"
(cd "$W/self" && eui "$R/source/euc.ex" -i "$R/include" -silent -nobuild -gcc \
	"$R/source/eui.ex") > /dev/null &
p1=$!
(cd "$W/tests" && for t in map sequence search sort text math regex convert \
	primes stats datetime serialize; do
	eui "$R/tests/t_$t.e"
done) > /dev/null &
p2=$!
# Translated: euc on the largest programs here.
euc eui source/eui.ex & p3=$!
euc eutest source/eutest.ex & p4=$!
for p in $p1 $p2 $p3 $p4; do wait $p; done

"$PROFDATA" merge -o "$B/intobj.profdata" "$W"/eui/*.profraw
"$PROFDATA" merge -o "$B/transobj.profdata" "$W"/euc/*.profraw
rm -rf "$W"

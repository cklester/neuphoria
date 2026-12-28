#!/bin/bash
# Prints the number of a run of neuphoria.yml in which COMMIT passed the full
# test on all five platforms, or nothing if there is none. A push gets only the
# quick test, and a run can succeed because it skipped the tests, so this looks
# at the jobs.
#
#   bash packaging/full-run.sh COMMIT [BRANCH]
#
# With BRANCH, only that branch's runs count. It needs gh, with GH_TOKEN, and
# GITHUB_REPOSITORY.
set -e
api=repos/$GITHUB_REPOSITORY/actions
# Not status=success in the address: that search misses a run that has only
# just finished.
runs=$(gh api "$api/workflows/neuphoria.yml/runs?head_sha=$1&per_page=50${2:+&branch=$2}" \
  -q '.workflow_runs[] | select(.conclusion == "success") | .id')
for r in $runs; do
  passed=$(gh api "$api/runs/$r/jobs?per_page=100" -q '.jobs[] | select(.conclusion == "success") | .name')
  all=yes
  for p in linux-x64 windows-x64 macos-x64 macos-arm64 linux-arm64; do
    grep -qx "$p" <<< "$passed" || all=no
  done
  if [ $all = yes ]; then echo "$r"; exit; fi
done

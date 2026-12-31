#!/bin/bash
# Prints the number of a trial run of release.yml, one started by hand, that made
# and tested the release's files of COMMIT on all five platforms, or nothing if
# there is none. The release then uses those files and does not make them again.
#
#   bash packaging/trial-run.sh COMMIT
#
# COMMIT is the full hash. It needs gh, with GH_TOKEN, and GITHUB_REPOSITORY.
set -e
api=repos/$GITHUB_REPOSITORY/actions
runs=$(gh api "$api/workflows/release.yml/runs?head_sha=$1&event=workflow_dispatch&per_page=50" \
  -q '.workflow_runs[] | select(.conclusion == "success") | .id')
for r in $runs; do
  passed=$(gh api "$api/runs/$r/jobs?per_page=100" -q '.jobs[] | select(.conclusion == "success") | .name')
  all=yes
  for p in linux-x64 windows-x64 macos-x64 macos-arm64 linux-arm64 checksums; do
    grep -qx "$p" <<< "$passed" || all=no
  done
  # GitHub deletes the files after some months.
  files=$(gh api "$api/runs/$r/artifacts?name=release-files" -q '.artifacts[] | select(.expired | not) | .id')
  if [ $all = yes ] && [ -n "$files" ]; then echo "$r"; exit; fi
done

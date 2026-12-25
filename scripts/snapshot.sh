#!/bin/bash
set -euo pipefail
tree=$1
shift
snapshot=$(mktemp -d)
trap 'rm -rf "$snapshot"' EXIT
git archive "$tree" | tar -xf - -C "$snapshot"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
make -C "$snapshot" "$@"

#!/bin/bash
# Unpacks the files that shards wrote over a rattle/ folder. Usage: merge-deltas.sh RATTLE_FOLDER DELTA...
#
# Each shard added a line `pub mod NAME` to the work folder's src/Lib.antt for each module that
# it made, so that file gets the lines of all of them.
set -euo pipefail

cd "$1"
shift
lib=build/stage1/bootstrap.work/src/Lib.antt
lines=$(mktemp)
cat "$lib" > "$lines"
for delta; do
  zstd -d -c "$delta" | tar -x
  cat "$lib" >> "$lines"
done
grep -v '^$' "$lines" | sort -u > "$lib"
echo "merged $# deltas; src/Lib.antt names $(wc -l < "$lib") modules"

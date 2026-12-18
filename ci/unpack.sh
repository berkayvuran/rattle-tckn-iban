#!/bin/bash
# unpack.sh FOLDER...: unpacks every .tar.zst in the folders here, in rattle/.
set -euo pipefail
for folder; do
  for tarball in "$folder"/*.tar.zst; do zstd -d -c "$tarball" | tar -x; done
done
cat build/done/timeline.txt 2> /dev/null || true

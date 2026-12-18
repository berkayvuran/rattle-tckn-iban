#!/bin/bash
# pack.sh FOLDER: packs rattle/build for the next job into FOLDER, leaving out Cargo's build of
# AnTT, which only stage 2's last step needs, but keeping the two programs made from it.
set -euo pipefail
mkdir -p "$1"
rm -f build/stage1/bootstrap.work/STOP
tar -c --exclude=build/cargo build | zstd -T0 -3 > "$1/build.tar.zst"
programs=(build/cargo/release/antt)
[ ! -e build/cargo/x86_64-unknown-linux-musl/release/image ] || programs+=(build/cargo/x86_64-unknown-linux-musl/release/image)
tar -c "${programs[@]}" | zstd -T0 -3 > "$1/programs.tar.zst"
ls -la "$1"

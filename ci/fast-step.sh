#!/bin/bash
# One segment of the bootstrap's stage 1, cut so that its two longest phases run on many machines.
# Run it in rattle/. Usage: fast-step.sh SEGMENT, with SHARD_INDEX and SHARD_COUNT for a shard.
#
#   s0         builds AnTT and the generated sources, and lists stage 1's work
#   theorem    checks the backend's theorem, which stage 1 would check first
#   parse      one shard of the parsing phase
#   names      the names phase, once the parse shards are merged
#   translate  one shard of the MIR phase
#   finish     the rest of stage 1, once the translate shards are merged
set -euo pipefail

here=$(dirname "$(realpath "$0")")
python3 "$here/patch-stage0.py" .
source bootstrap/steps.sh
export ANTT_CACHE_DIR=$PWD/build/stage1/antt-cache
# The theorem job checks the backend's theorem, unless it failed: then `finish` checks it, as
# stage 1 would on one machine.
[ -n "${CHECK_THEOREM:-}" ] || export SKIP_THEOREM=1
mkdir -p build/stage1 build/done

case $1 in
  s0)
    build_antt
    generate_sources
    bootstrap/mounts/generate.sh
    touch build/done/stage0
    export STOP_BEFORE=parse
    compile_with_antt build/stage1/bootstrap
    ;;
  theorem)
    root=$PWD
    cd build/stage1/bootstrap.work
    antt check --step-limit 400000000000 --memory-limit 256GiB "$root/bootstrap/proof/src/Theorem.antt"
    ;;
  parse | translate)
    export SHARD_FN=$1
    compile_with_antt build/stage1/bootstrap
    ;;
  names)
    export STOP_BEFORE=translate
    compile_with_antt build/stage1/bootstrap
    [ -e build/stage1/bootstrap.work/STOP ] || { echo "names did not reach the MIR phase" >&2; exit 1; }
    ;;
  finish)
    compile_with_antt build/stage1/bootstrap
    touch build/done/stage0 build/done/stage1
    ;;
  *)
    echo "unknown segment $1" >&2
    exit 2
    ;;
esac

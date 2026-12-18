#!/bin/bash
# Stages 2 to 4 of the bootstrap on many runners. Run it in rattle/.
# Usage: fast-stage.sh SEGMENT STAGE, with SHARD_INDEX and SHARD_COUNT for a shard.
#
#   chain  every crate's interfaces (and in stages 3 and 4 its bodies), each crate as soon as its
#          dependencies' are there
#   shard  this shard's crates' objects, the slow part
#   link   the rest of the stage once the shards are merged, and any object that a shard left
#
# It runs the same steps as rattle/bootstrap.sh, with the same compilers and options.
set -euo pipefail
here_ci=$(dirname "$(realpath "$0")")
source bootstrap/steps.sh
source "$here_ci/resumable.sh"
export ANTT_CACHE_DIR=$PWD/build/stage1/antt-cache

stage=$2 folder=build/stage$2
case $stage in
  2) compiler=build/stage1/bootstrap with="" options=() ;;
  3) compiler=build/stage2/rattle with=bodies options=() ;;
  4) compiler=build/stage3/rattle with=bodies options=(-O3 --profile compiler/cli/rattle/profile.txt) ;;
  # Stage 5 is stage 4 again, built by stage 4. The two have to be equal, byte for byte.
  5) compiler=build/stage4/rattle with=bodies options=(-O3 --profile compiler/cli/rattle/profile.txt) ;;
  *) echo "no stage $stage" >&2; exit 2 ;;
esac
mkdir -p "$folder" build/done
[ -x "$compiler" ] || { echo "there is no compiler $compiler yet" >&2; exit 1; }

case $1 in
  chain)
    chain_all "$compiler" "$folder" $with
    ;;
  shard)
    shard_objects "$compiler" "$folder" "${options[@]}"
    ;;
  link)
    if [ "$stage" = 2 ]; then
      compile_resumable "$compiler" "$folder" compiler/cli/rattle
      run_once "$folder/antt.shims" source_step "$compiler" "$folder" compiler/antt shims
      run_once "$folder/rattle.imports" step "$compiler" "$folder" rattle imports "$folder"/*.object
      build_image
    else
      optimize_resumable "$compiler" "$folder" "${options[@]}"
    fi
    link "$compiler" "$folder" rattle --image "$image"
    touch "build/done/stage$stage"
    echo "build/stage$stage/rattle: $(sha256sum "$folder/rattle")"
    ;;
  *)
    echo "unknown segment $1" >&2
    exit 2
    ;;
esac

#!/bin/bash
# Runs the next unfinished stages of Rattle's bootstrap within a time budget, so that a chain of
# six-hour CI jobs can build the compiler on a free runner.
#
# It follows rattle/bootstrap.sh stage by stage, but it never deletes finished work, and each step
# that finishes leaves a marker, so the next job goes on where this one stopped. It stops after
# stage 4: stage 5 only rebuilds stage 4 to compare the two byte for byte.
#
# Usage: bootstrap-step.sh RATTLE_FOLDER BUDGET_SECONDS
set -euo pipefail

here=$(dirname "$(realpath "$0")")
cd "$1"
deadline=$(($(date +%s) + $2))
mkdir -p build/done build/stage{1..4}

log() { echo "[$(date -u +%FT%TZ)] $*" | tee -a build/done/timeline.txt; }

# stage NAME COMMANDS: runs COMMANDS with the bootstrap's own steps in scope, unless NAME is done.
stage() {
  local name=$1 left started status=0
  shift
  [ ! -e "build/done/$name" ] || return 0
  left=$((deadline - $(date +%s)))
  if ((left < 300)); then
    log "no time left to start $name"
    exit 0
  fi
  log "start $name with ${left}s left"
  started=$(date +%s)
  timeout --kill-after=120 "$left" bash -euo pipefail -c "
    source bootstrap/steps.sh
    source '$here/resumable.sh'
    export ANTT_CACHE_DIR=\$PWD/build/stage1/antt-cache
    $*" || status=$?
  if ((status == 0)); then
    touch "build/done/$name"
    log "done $name in $(($(date +%s) - started))s"
  elif ((status == 124 || status == 137)); then
    log "time ran out in $name after $(($(date +%s) - started))s, the next job goes on"
    exit 0
  else
    log "$name failed with status $status"
    exit "$status"
  fi
}

stage stage0 'build_antt; generate_sources; bootstrap/mounts/generate.sh'
stage stage1 'compile_with_antt build/stage1/bootstrap'
stage stage2 'compile_resumable build/stage1/bootstrap build/stage2 compiler/cli/rattle
  run_once build/stage2/antt.shims source_step build/stage1/bootstrap build/stage2 compiler/antt shims
  run_once build/stage2/rattle.imports step build/stage1/bootstrap build/stage2 rattle imports build/stage2/*.object
  build_image
  link build/stage1/bootstrap build/stage2 rattle --image $image'
stage stage3 'optimize_resumable build/stage2/rattle build/stage3
  link build/stage2/rattle build/stage3 rattle --image $image'
stage stage4 'optimize_resumable build/stage3/rattle build/stage4 -O3 --profile compiler/cli/rattle/profile.txt
  link build/stage3/rattle build/stage4 rattle --image $image'

install build/stage4/rattle build/rattle
log "the compiler is build/rattle, from stage 4"
sha256sum build/rattle | tee -a build/done/timeline.txt

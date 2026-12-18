# Adapted from compile() and optimize() in rattle/bootstrap/steps.sh of
# https://github.com/anthropics/rattle, Copyright 2026 Anthropic PBC, under the Apache License 2.0.
# Changed: each step leaves a marker so a later job can resume, and the crates' chain and objects
# can run on many machines.
# Versions of compile() and optimize() from rattle/bootstrap/steps.sh that a later job can resume,
# and that many runners can share. Each step leaves OUTPUT.ok when it finishes, and a step whose
# marker exists does not run again. A step that a timeout killed leaves no marker, so it runs
# again from the start.

here_ci=${here_ci:-$(dirname "${BASH_SOURCE[0]}")}

# run_once OUTPUT COMMAND...
run_once() {
  local output=$1
  shift
  [ -e "$output.ok" ] || { "$@" && touch "$output.ok"; }
}

# compile_resumable COMPILER FOLDER CRATE [STEP], as compile().
compile_resumable() {
  local crate job jobs=() own
  for crate in $(crates "$3"); do
    own=$2/$(name "$crate")
    echo "  $(name "$crate")"
    run_once "$own.${4:-object}" source_step "$1" "$2" "$crate" "${4:-object}" &
    jobs+=($!)
    run_once "$own.interface" source_step "$1" "$2" "$crate" interface &
    run_once "$own.codegen-interface" source_step "$1" "$2" "$crate" codegen-interface
    wait $!
  done
  for job in "${jobs[@]}"; do wait "$job"; done
}

# optimize_resumable COMPILER FOLDER [-O3 ...], as optimize().
optimize_resumable() {
  local crate job jobs=()
  compile_resumable "$1" "$2" compiler/cli/rattle bodies

  for crate in $(crates compiler/cli/rattle); do
    [ ${#jobs[@]} -lt "$(nproc)" ] || { wait "${jobs[0]}"; jobs=("${jobs[@]:1}"); }
    run_once "$2/$(name "$crate").object" optimize_crate "$1" "$2" "$crate" "${@:3}" &
    jobs+=($!)
  done
  for job in "${jobs[@]}"; do wait "$job"; done
}

# ---- For many runners

# chain_crate COMPILER FOLDER CRATE [STEP]: a crate's interface and codegen-interface, and STEP
# (bodies) beside them if it is given. These are what the crates above it wait for.
chain_crate() {
  local own pid pids=()
  own=$2/$(name "$3")
  if [ -n "${4:-}" ]; then
    run_once "$own.$4" source_step "$1" "$2" "$3" "$4" &
    pids+=($!)
  fi
  run_once "$own.interface" source_step "$1" "$2" "$3" interface &
  pids+=($!)
  run_once "$own.codegen-interface" source_step "$1" "$2" "$3" codegen-interface &
  pids+=($!)
  for pid in "${pids[@]}"; do wait "$pid"; done
}

# chain_all COMPILER FOLDER [STEP]: chain_crate for each crate of the compiler. compile() does
# them in one line, but a crate needs only its own dependencies' interfaces, so make runs each
# as soon as those are there, as many at once as there are cores.
chain_all() {
  local makefile=$2/chain.mk crate dependency
  {
    printf '.PHONY: all'
    for crate in $(crates compiler/cli/rattle); do printf ' %s' "$(name "$crate")"; done
    printf '\nall:'
    for crate in $(crates compiler/cli/rattle); do printf ' %s' "$(name "$crate")"; done
    echo
    for crate in $(crates compiler/cli/rattle); do
      printf '%s:' "$(name "$crate")"
      for dependency in $(dependencies "$crate"); do printf ' %s' "$(name "$dependency")"; done
      printf '\n\t@echo "  %s" && %s chain_crate %s %s %s %s\n' "$(name "$crate")" "$here_ci/in-steps.sh" "$1" "$2" "$crate" "${3:-}"
    done
  } > "$makefile"
  make -f "$makefile" -j "$(nproc)" ${DRY_RUN:+-n} all
}

# my_crates: the crates of the compiler that are this shard's, SHARD_INDEX of SHARD_COUNT. Each
# crate goes to the shard with the least source so far, largest first, so the shards end together.
my_crates() {
  local crate folder size
  for crate in $(crates compiler/cli/rattle); do
    folder=$(dirname "$(root "$crate" | head -1)")
    size=0
    [ ! -d "$folder" ] || size=$(find "$folder" -name '*.rt' -exec cat {} + | wc -c)
    echo "$size $crate"
  done | sort -k1,1nr -k2 | awk -v i="$SHARD_INDEX" -v n="$SHARD_COUNT" '
    { best = 0; for (s = 1; s < n; s++) if (load[s] < load[best]) best = s; load[best] += $1 + 1; if (best == i) print $2 }'
}

# shard_objects COMPILER FOLDER [OPTION...]: this shard's crates' objects. With options, or for a
# compiler other than stage 1's, it optimizes them as optimize() does; else it compiles them as
# compile() does.
shard_objects() {
  local crate job jobs=()
  for crate in $(my_crates); do
    [ ${#jobs[@]} -lt "$(nproc)" ] || { wait "${jobs[0]}"; jobs=("${jobs[@]:1}"); }
    echo "  $(name "$crate")"
    if [ "$1" = build/stage1/bootstrap ]; then
      run_once "$2/$(name "$crate").object" source_step "$1" "$2" "$crate" object &
    else
      run_once "$2/$(name "$crate").object" optimize_crate "$1" "$2" "$crate" "${@:3}" &
    fi
    jobs+=($!)
  done
  for job in "${jobs[@]}"; do wait "$job"; done
}

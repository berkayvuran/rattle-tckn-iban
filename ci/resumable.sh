# Versions of compile() and optimize() from rattle/bootstrap/steps.sh that a later job can resume.
# Each step leaves OUTPUT.ok when it finishes, and a step whose marker exists does not run again.
# A step that a timeout killed leaves no marker, so it runs again from the start.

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

#!/bin/bash
# Breaks the validators on purpose, one way at a time, and checks that each broken copy fails to
# build. A contract that a wrong body could still meet would say too little.
#
# Usage: mutants.sh RATTLE_FOLDER [NAME] (with this repository's crates already under tr/). With a
# NAME it tries only that one.
set -uo pipefail
cd "$1"
only=${2:-}

# Each line: a name, then a sed expression for checks/src/lib.rt.
mutants=(
  "subtraction|s/(odd \* 7 + even \* 9) % 10 == tenth/(odd * 7 - even) % 10 == tenth/"
  "weight|s/even \* 9) % 10/even * 8) % 10/"
  "leading-zero|s/ || id\[0\] == b'0'//"
  "last-digit|s/% 10 == digit(id, 10)/% 10 == digit(id, 9)/"
  "tr-order|s/body \* 10000 + 2927/body * 10000 + 2729/"
  "remainder|s/Some(remainder) => remainder == 1/Some(remainder) => remainder == 0/"
  "check-digits|s/\&iban\[2..4\]/\&iban[2..3]/"
)

status=0
for mutant in "${mutants[@]}"; do
  name=${mutant%%|*} edit=${mutant#*|}
  [ -z "$only" ] || [ "$only" = "$name" ] || continue
  rm -rf "tr/mutant"
  cp -r tr/checks tr/mutant
  sed -i "$edit" tr/mutant/src/lib.rt
  if cmp -s tr/checks/src/lib.rt tr/mutant/src/lib.rt; then
    echo "MUTANT $name: the edit changed nothing, fix this script"
    status=1
    continue
  fi
  diff tr/checks/src/lib.rt tr/mutant/src/lib.rt | sed 's/^/    /'
  if bazel --output_user_root=/mnt/bazel build --disk_cache=/mnt/bazel-disk //tr/mutant:checks > "mutant-$name.log" 2>&1; then
    echo "MUTANT $name: BUILT, so the proofs did not catch it"
    status=1
  else
    echo "MUTANT $name: refused, as it should be. First errors:"
    grep -m3 -E 'error|goal' "mutant-$name.log" | cut -c1-200 | sed 's/^/    /'
  fi
done
rm -rf tr/mutant
exit $status

#!/usr/bin/env python3
"""Lets the stage 1 bootstrap run in shards on many machines. Usage: patch-stage0.py RATTLE_FOLDER

Edits to a checkout of rattle/, each of which changes nothing unless its variable is set:

- `each FUNCTION` in bootstrap/modules.sh runs a phase's calls. With STOP_BEFORE=FUNCTION it runs
  none and stops the script there. With SHARD_FN=FUNCTION it runs only the calls of shard
  SHARD_INDEX of SHARD_COUNT, and then stops the script.
- stage0.sh checks the backend's theorem first. With SKIP_THEOREM set, a job of its own does it.
- assemble.sh, the backend's run at the end of stage 1, deletes what an earlier run of it wrote.
  With KEEP_ASSEMBLY set it keeps it, so it goes on as the rest of stage 1 does. With
  SKIP_COMPILED set it leaves the check of its theorem to the run that assembles the executable.

The calls write files, and the step that runs a call skips it if its file is there, so the job
that merges the shards' files goes on as if one machine had run them all.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])


def edit(path, old, new):
    file = root / path
    text = file.read_text()
    if new in text:
        return
    if text.count(old) != 1:
        sys.exit(f"{path}: expected one {old!r}")
    file.write_text(text.replace(old, new))


edit("bootstrap/modules.sh",
     "  cat > calls\n",
     "  cat > calls\n"
     "  if [ \"${STOP_BEFORE:-}\" = \"$1\" ]; then touch STOP; return 0; fi\n"
     "  if [ \"${SHARD_FN:-}\" = \"$1\" ]; then\n"
     "    awk -v i=\"$SHARD_INDEX\" -v n=\"$SHARD_COUNT\" '(NR - 1) % n == i' calls > calls.shard\n"
     "    mv calls.shard calls\n"
     "    touch STOP\n"
     "  fi\n")

edit("reference/stage0/stage0.sh",
     'mkdir -p "${WORK:=$(mktemp -d)}/src" && cd "$WORK"\n',
     'mkdir -p "${WORK:=$(mktemp -d)}/src" && cd "$WORK"\nrm -f STOP\n')

edit("reference/stage0/stage0.sh",
     '"$ANTT" check --step-limit 400000000000 --memory-limit 256GiB "$here/../../bootstrap/proof/src/Theorem.antt"',
     '[ -n "${SKIP_THEOREM:-}" ] || "$ANTT" check --step-limit 400000000000 --memory-limit 256GiB '
     '"$here/../../bootstrap/proof/src/Theorem.antt"')

for line in ["ls Syntax*.list | sed 's/\\.list$//' | each parse\n", "done | each translate\n"]:
    edit("reference/stage0/stage0.sh", line, line + "[ ! -e STOP ] || exit 0\n")

edit("reference/stage0/stage0.sh",
     '"$here/../../bootstrap/assemble.sh" made\n',
     '"$here/../../bootstrap/assemble.sh" made\n[ ! -e STOP ] || exit 0\n')

edit("bootstrap/assemble.sh",
     "rm -f _* Survey* Entries* Piece* Count src/{StepSurvey,StepPiece,Entries}*\n",
     '[ -n "${KEEP_ASSEMBLY:-}" ] || rm -f _* Survey* Entries* Piece* Count src/{StepSurvey,StepPiece,Entries}*\n')

edit("bootstrap/assemble.sh",
     '"$ANTT" check --step-limit 400000000000 --memory-limit 256GiB src/Compiled.antt',
     '[ -n "${SKIP_COMPILED:-}" ] || "$ANTT" check --step-limit 400000000000 --memory-limit 256GiB src/Compiled.antt')

edit("bootstrap/assemble.sh",
     "seq 0 $(($(cat Count) - 1)) | each piece\n",
     "seq 0 $(($(cat Count) - 1)) | each piece\n[ ! -e STOP ] || exit 0\n")

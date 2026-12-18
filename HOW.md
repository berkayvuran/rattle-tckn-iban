# How this experiment was done

The idea: take two checks that Turkish software runs millions of times a day, the national ID
number (TC Kimlik No) and the IBAN, and see whether a model can write them in Rattle with
machine-checked proofs that each one returns exactly what its rule says. Rattle was published on
2026-12-17. This work started the next day.

Who did what: a person asked for it and set the constraints. Claude (Anthropic's model) planned
the work, wrote every file in this repository, ran the builds on GitHub Actions and logged each
attempt in [`JOURNEY.md`](JOURNEY.md). It used the two skills that ship with Rattle, `rattle` and
`antt`, the way their README suggests.

## The constraints

- **No Linux machine, no budget.** Rattle runs only on x86-64 Linux with AVX2. The work was done
  from a Mac (arm64), and paying for a cloud machine was ruled out.
- **No prebuilt compiler.** Rattle's compiler is written in Rattle and has to be bootstrapped from
  its proof checker, AnTT. Its README says this takes "four to six hours on 12 cores with 32 GiB
  of memory".
- **Free runners are small.** A GitHub-hosted runner on a public repository has 4 cores and 16 GB,
  and a job may run for at most six hours. A free account may run about 20 jobs at once.

## The strategy

### 1. Free compute, made resumable

The repository is public, so GitHub Actions costs nothing. To get past the six-hour limit, the
bootstrap runs as a chain of jobs, and each saves its build folder for the next
([`bootstrap.yml`](.github/workflows/bootstrap.yml), [`ci/bootstrap-step.sh`](ci/bootstrap-step.sh)).
Rattle's own script deletes earlier stages when it starts, so it runs the same steps one at a
time and leaves a marker after each one that finishes ([`ci/resumable.sh`](ci/resumable.sh)).
Stage 1 already resumes by design: each of its steps writes a file, and a step whose file exists
is skipped.

### 2. Many machines at once

That same property makes the slowest part parallel. In stage 1, AnTT runs a small Rattle
compiler written in AnTT over the real compiler's source: 76 crates and 16.5 MB, cut into about
560 parsing batches and about 2,800 translation batches, each a process of its own. On one
4-core runner that is many hours.

So the two big phases are cut into 16 shards that run on 16 runners at once
([`fast-bootstrap.yml`](.github/workflows/fast-bootstrap.yml)). Each shard runs its share of the
calls and uploads the files it wrote. A merge job unpacks them all, and Rattle's script then goes
on as if one machine had done the work, since every call it would repeat finds its output there.
The change to Rattle's scripts is a few small edits that do nothing unless a variable is set
([`ci/patch-stage0.py`](ci/patch-stage0.py)). The backend's theorem, which stage 1 checks first,
is checked on a runner of its own at the same time. The end of stage 1, where the backend turns
the program into machine code piece by piece, is cut into 16 shards the same way
([`fast-finish.yml`](.github/workflows/fast-finish.yml)).

Stages 2 to 4 then rebuild the whole compiler (209 crates, 34 MB of source) three times, each
time with the compiler of the stage before. Rattle's script builds each crate's interface in one
long line, but a crate only needs its own dependencies' interfaces, so `make -j` runs them in
dependency order on all cores. The slow part, each crate's machine code, is cut into 16 shards
balanced by source size ([`fast-stages.yml`](.github/workflows/fast-stages.yml),
[`ci/fast-stage.sh`](ci/fast-stage.sh)). A dry run on a free runner checks the scripts before a
real stage reaches them ([`dry-run.yml`](.github/workflows/dry-run.yml)).

The one-machine chain ran beside it at first, as a fallback, and was cancelled at 19:03 once the
sharded run was well under way.

### 3. Don't wait for the compiler

The proofs need lemmas about the specs, such as "reading digits one at a time and keeping the
remainder by 97 gives the remainder of the whole number". Those are plain AnTT and need no Rattle
compiler, so [`lemmas/`](lemmas) holds them, and a third workflow builds AnTT alone (about ten
minutes) and checks them while the compiler is still being built.

### 4. Specs written to be read

A proof only says that the code matches the spec, so the spec has to be obviously right. Both are
in [`checks/specs/Lib.antt`](checks/specs/Lib.antt).

- **TC Kimlik No.** The published rule is `d₁₀ = (7 × (d₁ + d₃ + d₅ + d₇ + d₉) − (d₂ + d₄ + d₆ + d₈)) mod 10`.
  The difference can be negative, as in 19090909018 (`7 × 1 − 36 = −29`). In C, Java and
  JavaScript the remainder keeps the sign (`−29 % 10` is `−9`), so code written straight from the
  rule rejects such valid numbers. AnTT's subtraction on naturals stops at 0, so the spec states
  the congruence the rule means, `7 × odd ≡ even + d₁₀ (mod 10)`, and the code computes
  `(7 × odd + 9 × even) mod 10`, which never goes negative.
- **IBAN.** ISO 7064 MOD 97-10: move "TR" and the check digits to the end, read T as 29 and R as
  27, and the remainder by 97 must be 1. The code never builds the 28-digit number; it keeps the
  remainder as it reads each digit, and the proof shows that this is the same thing.

### 5. Checking the checks

A contract can be too weak and still be proved. [`ci/mutants.sh`](ci/mutants.sh) breaks the code
in seven ways, one at a time: the signed subtraction above, a wrong weight, a missing leading-zero
check, the wrong last digit, T and R swapped, the wrong remainder, a missing check digit. Each
broken copy has to fail to build. The tests in [`checks/src/tests.rt`](checks/src/tests.rt) use
numbers computed from the rules for this purpose, not anyone's real number.

### 6. Claims only from a passing build

Only a full `bazel build` that exits with 0 counts as proof. `rattle build --unproved` and the
`.dev` targets give no verdict. The README says what was proved and what was not, and nothing
is called proved before that build has passed.

## What happened

All times are UTC, on 2026-12-18. [`JOURNEY.md`](JOURNEY.md) has every step.

| When | What |
|---|---|
| 18:26 | Empty repository; the one-machine bootstrap chain starts |
| 18:48 | AnTT builds in 11 minutes; 12 of 13 lemmas pass on the first check |
| 19:02 | The sharded bootstrap's first job is done (14 min); 16 parsing shards start |
| 19:04 | Parsing done: 509 batches in under 2 minutes on 16 runners |
| 19:38 | The names phase, one crate at a time, took 33 minutes |
| 19:49 | 2,679 translation batches done in 11 minutes on 16 runners |
| 20:54 | Stage 1 done: the backend's survey (27 min), 418 code pieces on 16 runners, the executable |
| 21:26 | Stage 2 done: the whole compiler, built by stage 1 |
| 21:55 | First proof build: Rattle's logic and library check (27 min, once); two goals open in `digit` |
| 21:59 | Second proof build passes, with no axioms; the tests pass |
| 22:03 | All seven broken copies refused, each for the right reason |
| 22:15 | Stages 3 and 4 done, 9 and 7 minutes, from stage 2's build |
| 22:23 | The proofs pass again from scratch with stage 3's compiler, library included, in 9.5 minutes |
| 22:24 | Stage 5, built by stage 4, equals stage 4 byte for byte: the bootstrap is complete |
| 22:32 | The proofs pass again with stage 4's compiler, the final one; all seven broken copies refused |

What made it fast:

- **Shards that merge.** Stage 1's steps skip work whose output exists, and AnTT's cache carried
  over between machines: after merging 16 shards, re-checking all 509 parsed modules took a
  minute.
- **Proving before the compiler was final.** The part of the compiler that checks proofs is AnTT,
  which Cargo builds with full optimization in every stage, so the stage 2 compiler was fast
  enough to check the proofs while stages 3 and 4 were still building: 27 minutes with
  Rattle's library, where stage 3's later took 9.5 and stage 4's took 13.
- **Lemmas first.** 16 lemmas about the specs were checked with AnTT alone while the compiler
  built, so when the compiler arrived only the code's own goals were left. The default tactic
  proved all but two of those, and a 17th lemma closed them.

What went wrong:

- One runner timed out fetching Rattle's source from GitHub. The setup now retries.
- That failed shard made GitHub skip stage 3, since by default a job is skipped once any job
  before it has failed, even when a later job has redone its work. Every job now says when it
  runs.
- `/mnt/bazel` needed `sudo`, which cost one proof run of two seconds.
- The re-check with stage 3's compiler proved the crates, but its seven mutant jobs looked for a
  compiler again, found stage 4's, which had appeared meanwhile, and stopped at the hash check.
  They now take exactly the proof job's compiler.

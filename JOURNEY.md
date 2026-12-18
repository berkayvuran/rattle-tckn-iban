# Journey log

Each entry is written when it happens: what ran, how long it took, and what broke.

## 2026-12-18

- Rattle was published on 2026-12-17. It needs x86-64 Linux with AVX2, and building the
  compiler from source takes "four to six hours on 12 cores with 32 GiB of memory". There is no
  prebuilt binary.
- The free option: GitHub Actions on a public repository (4 cores, 16 GB). A job may run for at
  most six hours, so `ci/bootstrap-step.sh` runs the bootstrap stage by stage, saves the build
  folder at the end of each job, and the next job resumes. Stage 1 already resumes by design
  (`reference/stage0/stage0.sh`); stages 2 to 4 resume through markers in `ci/resumable.sh`.
- 18:26 UTC: bootstrap run 50360368333 started
  (part 1 of up to 8, each at most five hours of work).
- 18:33 UTC: a second workflow builds AnTT alone (about half an hour) to check the lemmas in
  `lemmas/` while the compiler is still being built. A lemma about the specs needs no compiler.
- First draft of the crate, written before any compiler output:
  - The TC Kimlik No rule subtracts (`7 × odd − even`), and ℕ subtraction in AnTT stops at 0, so
    the spec states the congruence `7 × odd ≡ even + d₁₀ (mod 10)` instead. The code computes
    `(7 × odd + 9 × even) mod 10`, since `9 × even ≡ −even (mod 10)`. Writing `odd * 7 - even` on a
    `u32` would be an overflow goal that can't be proved, since it is false for valid numbers
    such as 19090909018 (`7 × 1 − 36`).
  - The IBAN check never builds the 28-digit number: it keeps the remainder by 97 as it reads
    each digit, and the proof shows that this gives the remainder of the whole number.
- 18:40 UTC: asked to parallelize as much as possible. Stage 1 is 76 crates and 16.5 MB of
  source, in about 560 parsing batches and about 2,800 translation batches, each its own AnTT
  process. Its steps skip work whose output file exists, so the two big phases can be cut into
  shards on many runners and merged. `ci/patch-stage0.py` makes three edits to Rattle's
  scripts, each inert unless a variable is set.
- 18:47 UTC: fast bootstrap run 50364296562 started: AnTT and the work list on one runner, then
  16 parsing shards, a merge with the names phase, 16 translation shards, and the rest. The
  backend's theorem is checked on a runner of its own in parallel. The one-machine chain
  (50360368333) keeps running as a fallback.
- 18:48 UTC: AnTT built in 11 minutes on a free runner. First check of `lemmas/`: 12 of 13
  declarations admitted on the first try. `iban-number` was refused: `++` is left-associative,
  so `body ++ [ 2, 9, 2, 7 ] ++ check` is `(body ++ [ 2, 9, 2, 7 ]) ++ check`, and the proof had
  assumed the other grouping. The fix splits it with the append lemma twice.
- 18:51 UTC: found that `bootstrap/assemble.sh`, the backend's run at the end of stage 1, deletes
  what an earlier run of it wrote. If it took longer than one job, the one-machine chain would
  start it over in every job and never finish. The patch now lets it keep its work
  (`KEEP_ASSEMBLY`), and its code pieces run in 16 shards too (`fast-finish.yml`).
- 19:01 UTC: second lemma check: all 13 declarations admitted, none rejected. Three more lemmas,
  in the forms that the arithmetic tactics read, are in the next check.
- 19:02 UTC: s0 done in 14 minutes (AnTT's release build with LTO took 12 min 49 s). Stage 1 has
  509 parsing batches. The theorem job and all 16 parsing shards started at once.
- 19:03 UTC: the end of stage 1 (`fast-finish.yml`, run 50367095019) now waits for the translate
  shards by itself, so the pipeline needs no one to start its next part. The one-machine chain
  was cancelled to free its runner: the fast pipeline is past the point where it could fail by
  design, and the chain could not have finished in useful time.
- 19:03 UTC: the 16 parsing shards each ran their 32 batches in under a minute (about 5 s a
  batch), and the backend's theorem checked in 74 s. Parsing turned out cheap; the cost is
  further on. The names phase, which goes one crate at a time, started at 19:03:42.
- 19:06 UTC: README rewritten for readers, and the experiment announced on LinkedIn as in
  progress, with no claim about proofs that haven't been checked.
- 19:15 UTC: third lemma check: all 16 declarations admitted. The three new ones (digit bounds in
  a form `omega` reads, and what a `Some` or `None` from the remainder helper says) passed on
  their first try.
- 19:38 UTC: the names phase took 33 minutes, one crate after another (`core` alone took four).
  The sharding works: after merging the 16 parsing shards, re-checking all 509 parsed modules
  took one minute, so AnTT's cache carries over between machines. Stage 1 has 2,679 translation
  batches, and the 16 translate shards started at 19:38.
- 19:49 UTC: the 16 translate shards each took 7 to 11 minutes, about 2.4 runner-hours in all,
  which one runner would have needed in a row. The end of stage 1 (`assemble`, then the
  backend's code pieces in 16 shards) took over from here by itself. The first run's own
  one-machine `finish` job keeps going as a backup.
- 20:18 UTC: `assemble` took 27 minutes: 34 rounds of the backend's survey, one after another,
  then 418 code pieces to compute, which 16 shards now share.
- 20:50 UTC: the 16 code-piece shards took 20 to 32 minutes each. `finish`, which checks the
  backend's theorem for these pieces and assembles the stage 1 executable, started at 20:49.
- 20:54 UTC: **stage 1 is done.** `finish` took 2 min 40 s: the backend's theorem for the pieces,
  then the executable. As Rattle's README warns, it notes 11 functions that aren't compiled, all
  floating-point ones such as `core::num::_::sqrt`, which the compiler doesn't call. Stage 1 took
  2 h 7 min of wall time from the first job, where one runner would have needed many hours.
  Stage 2's chain of interfaces started at once. The first run's backup `finish` job was
  cancelled, since the sharded path got there first.
- 21:07 UTC: stage 2's chain of interfaces, all 209 crates in dependency order with `make -j4`,
  took 10 minutes. Its critical path is a third of all the source, so four cores are as many as
  it can use. The objects, the slow part, now run as 16 shards balanced by source size.
- 21:12 UTC: stage 2's objects took 1 to 3 minutes a shard, far less than feared. One shard failed
  before it began: its runner timed out fetching Rattle's source from GitHub. `link2` builds that
  shard's crates itself, as designed. The setup now retries the fetch.
- 21:26 UTC: **stage 2 is done**: `build/stage2/rattle`, sha256 `3afba12b…`. `link2` took 12
  minutes, 11 of them for Cargo to build the part of the compiler that is AnTT. That part checks
  the proofs, and Cargo builds it with full optimization in every stage, so proofs check about as
  fast with this compiler as with a later one. The proof run (50391730041) started with it at
  once, while stage 3 builds beside it.
- 21:55 UTC: **first proof run with a real compiler** (stage 2's), run 50391973390. Checking
  Rattle's own logic and standard library took 27 minutes, once; Bazel's cache keeps them. In
  our crate, one function had goals left: `digit`, whose `text[k] - b'0'` needs `48 ≤ text[k]`,
  and whose result must be below 10. Everything else, `tckn_is_valid`, `tr_iban_is_valid`,
  both loops and the tests, the default tactic proved with the lemmas from `lemmas/`. The
  missing link was that a slice's element (`get_elem? text k ≡ Some v`) is the `get_or` that the
  lemma speaks of. One more lemma, `digit-at-bounds`, and two written answers.
- 21:58 UTC: found that stage 3 had never started. GitHub skips a job by default once any job
  before it in the chain has failed, and the stage 2 shard that couldn't fetch its source counted,
  although `link2` had redone its work. `fast-stage34.yml` starts stages 3 and 4 from stage 2's
  build folder, with every job saying when it runs (run 50397028342). About 30 minutes lost, on
  a path that the proofs no longer wait for.
- 21:59 UTC: **the second proof run passes** (run 50396792407): `bazel build //tr/checks
  //tr/validate` exits with 0 in 55 seconds with the library's proofs cached, and prints no
  axioms. `checks_test` passes, and the tool says 19090909018 is a valid TC Kimlik No.
- 22:03 UTC: all seven broken copies refused, each on its own runner, each for the right reason.
  The C-style subtraction left the open goal `even ≤ odd * 7`; the other three TCKN copies and
  the three IBAN copies could not prove `result ≡ spec`.
- 22:06 UTC: from the empty repository to here, 3 h 33 min of wall time and about 15
  runner-hours, at no cost. Stages 3 and 4 still build, and later workflows will use them; the
  verdict above doesn't depend on them.
- 22:15 UTC: stages 3 and 4 done in 9 and 7 minutes (run 50397028342), from stage 2's build.
- 22:23 UTC: the proofs pass again from scratch with stage 3's compiler, Rattle's library
  included, in 9.5 minutes (run 50399376160). Its mutant jobs stopped before building: they
  searched for a compiler again and found stage 4's, which had just appeared. Fixed: they now
  take the proof job's compiler.
- 22:24 UTC: stage 5, which stage 4 builds, equals stage 4 byte for byte (sha256 `f33002fb…`),
  as `rattle/bootstrap.sh` requires (run 50400045737). The bootstrap is complete.
- 22:32 UTC: the proofs pass again from scratch with stage 4's compiler, the final one, in 13
  minutes (run 50399828902). The tests pass, and all seven broken copies are refused again.

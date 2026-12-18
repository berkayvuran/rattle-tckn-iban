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

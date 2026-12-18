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

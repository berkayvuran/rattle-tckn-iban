# rattle-tckn-iban

Turkish national ID number (TC Kimlik No) and Turkish IBAN validators written in
[Rattle](https://github.com/anthropics/rattle), Anthropic's new verified programming language,
with the goal of machine-checked proofs that each validator returns exactly what its
mathematical specification says.

**Status: work in progress. No proof has been checked yet.**

Rattle only runs on x86-64 Linux and has no prebuilt compiler, and this was written on a Mac
without a paid machine. So the compiler is built from source on free GitHub Actions runners,
as a chain of jobs that each resume where the last one stopped
([`ci/bootstrap-step.sh`](ci/bootstrap-step.sh)). This README will say what was proved, and
what was not, once a full `bazel build` has passed.

The code and proofs are written by Claude (Anthropic's model) with the Rattle and AnTT skills
that ship with the language. [`HOW.md`](HOW.md) explains the strategy: free runners, a
bootstrap cut into shards on sixteen machines, lemmas checked before the compiler exists, and
deliberately broken copies that must fail. [`JOURNEY.md`](JOURNEY.md) logs every attempt.

# Evidence

Copies of what the runs printed, kept here because GitHub deletes artifacts after a while and
run logs after 90 days.

| | |
|---|---|
| Proved commit | [`5f118e3`](https://github.com/berkayvuran/rattle-tckn-iban/commit/5f118e3a85e1358e8d6b358567f72f1f126446eb) (`5f118e3a85e1358e8d6b358567f72f1f126446eb`) |
| Rattle commit | [`3237c14`](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56) |
| Compiler | `build/stage2/rattle` of the bootstrap's stage 2 of 5, sha256 `3afba12bb911d5190573d1c0f68495464d0339aaf7f8f4f2093ca90cd20c286c`, built in [run 50367095019](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50367095019) |
| Passing build | [run 50396792407](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50396792407), 2026-12-18 21:59 UTC |

- [`prove-run-50391973390.log`](prove-run-50391973390.log): the first build with a compiler. It
  checks Rattle's logic and library (27 minutes), and refuses our crate with two goals open in
  `digit`.
- [`prove-run-50396792407.log`](prove-run-50396792407.log): the passing build, with the library's
  results from Bazel's cache, then the tests and the tool.
- [`mutants-run-50396792407.log`](mutants-run-50396792407.log): the seven broken copies, each
  with its change and the goal that the build could not prove.

A Bazel build that reuses its disk cache runs only the steps whose inputs changed. The second
build's inputs differ from the first's only in this repository's crates, so the library's
results that it reused are those of the first build, with the same compiler.

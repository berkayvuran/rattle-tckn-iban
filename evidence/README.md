# Evidence

Copies of what the runs printed, kept here because GitHub deletes artifacts after a while and
run logs after 90 days.

| | |
|---|---|
| Proved commit | [`5f118e3`](https://github.com/berkayvuran/rattle-tckn-iban/commit/5f118e3a85e1358e8d6b358567f72f1f126446eb) (`5f118e3a85e1358e8d6b358567f72f1f126446eb`) |
| Rattle commit | [`3237c14`](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56) |
| Compiler | `build/stage2/rattle` of the bootstrap's stage 2 of 5, sha256 `3afba12bb911d5190573d1c0f68495464d0339aaf7f8f4f2093ca90cd20c286c`, built in [run 50367095019](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50367095019) |
| Passing build | [run 50396792407](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50396792407), 2026-12-18 21:59 UTC |
| Stage 3 compiler | sha256 `3766975e477db29a75ae4b765d91fe4ec3094f4bcc62986fa131cce1e2accda5`, built in [run 50397028342](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50397028342) |
| Stage 4 compiler, the final one | sha256 `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`, built in the same run |
| Stage 5 | built by stage 4 in [run 50400045737](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50400045737): equal to stage 4 byte for byte, the same sha256 |
| Re-check with stage 3 | [run 50399376160](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50399376160): the build, Rattle's library included, passed in 9.5 minutes, and the tests passed. Its mutant jobs stopped before building: they searched for a compiler again, found stage 4's, and its hash didn't match. Fixed since |
| Re-check with stage 4 | [run 50399828902](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50399828902), 2026-12-18 22:32 UTC: the build, Rattle's library included, passed in 13 minutes; the tests passed; all seven broken copies refused |

- [`prove-run-50391973390.log`](prove-run-50391973390.log): the first build with a compiler. It
  checks Rattle's logic and library (27 minutes), and refuses our crate with two goals open in
  `digit`.
- [`prove-run-50396792407.log`](prove-run-50396792407.log): the passing build, with the library's
  results from Bazel's cache, then the tests and the tool.
- [`mutants-run-50396792407.log`](mutants-run-50396792407.log): the seven broken copies, each
  with its change and the goal that the build could not prove.
- [`prove-run-50399828902.log`](prove-run-50399828902.log) and
  [`mutants-run-50399828902.log`](mutants-run-50399828902.log): the same with the final
  compiler, from scratch.

A Bazel build that reuses its disk cache runs only the steps whose inputs changed. The second
build's inputs differ from the first's only in this repository's crates, so the library's
results that it reused are those of the first build, with the same compiler.

# rattle-tckn-iban

Validators for the Turkish national ID number (TC Kimlik No) and for Turkish IBANs, written in
[Rattle](https://github.com/anthropics/rattle), the verified programming language that Anthropic
published on 2026-12-17. The goal: machine-checked proofs that each validator returns exactly
what its published rule says, for every possible input.

Claude (Anthropic's model) wrote the code, the specs and the proofs, and built Rattle's compiler
from source on free GitHub runners, without a Linux machine and without paying for compute.
Every attempt is logged with its time in [`JOURNEY.md`](JOURNEY.md), and [`HOW.md`](HOW.md)
explains the strategy.

## Result

**Both validators are proved: the full `bazel build` of both crates passes, and it fails unless
every proof checks** ([run 50396792407](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50396792407),
2026-12-18 21:59 UTC). It printed no axioms, so the proofs assume none. The same build passed
again from scratch, Rattle's own library included, with the final compiler of the bootstrap
([run 50399828902](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50399828902)).

- [x] The rules, written as specs in AnTT: [`checks/specs/Lib.antt`](checks/specs/Lib.antt)
- [x] The code and its contracts: [`checks/src/lib.rt`](checks/src/lib.rt)
- [x] The lemmas that the proofs rest on, 17 of them ([`lemmas/`](lemmas)): 16 checked with AnTT
      alone before the compiler existed (one needed a second try), and one written after the
      first proof build
- [x] All five stages of Rattle's bootstrap, built from source on free runners: stage 1 in
      2 h 7 min, stage 2 in 32 min, stages 3 and 4 in under ten minutes each, with the slowest
      phases split across 16 machines at once. Stage 5, which stage 4 builds, came out equal to
      stage 4 byte for byte, as Rattle's bootstrap requires
- [x] The full proof check. The first build with a compiler left two goals open, both in the
      helper `digit`; one lemma and two short answers closed them, and the second build passed
- [x] Seven deliberately broken copies of the code, each refused by the build for the right
      reason (below)
- [x] The tests (`bazel test //tr/checks:checks_test`) and the command line tool

From an empty repository to a passing build took 3 hours 33 minutes of wall time, about 15
runner-hours on up to 20 free runners at once, and no money. The whole bootstrap, stage 5
included, was done 25 minutes later.

The first passing build used the compiler of stage 2 of the bootstrap's five
(`build/stage2/rattle`, sha256 `3afba12b…`): the whole compiler, built by stage 1, while the later
stages were still building. Its proof checker, the AnTT part, is built with full optimization in
every stage, so even stage 2 was fast enough to use: its first build, with Rattle's library,
took 27 minutes, against 9.5 with stage 3's compiler and 13 with stage 4's. The proofs were then
checked again from scratch with both of those, and passed each time; stage 4's is the final
compiler (sha256 `f33002fb…`), which stage 5 reproduced exactly. [`evidence/`](evidence) keeps
the logs, the compilers' hashes and the proved commit.

### The broken copies

[`ci/mutants.sh`](ci/mutants.sh) changes one line at a time and runs the build again. A build
that passed would mean the contract says too little. All seven were refused:

| Broken copy | What the build said |
|---|---|
| `(odd * 7 - even) % 10`, as C, Java or JavaScript code would do it | `tckn_is_valid` has an open goal `even ≤ odd * 7`: the subtraction may go below zero |
| `even * 8` for `even * 9` | `tckn_is_valid` can't prove `result ≡ specs.tckn_ok id` |
| no check that the first digit isn't 0 | the same |
| the last digit compared with d₁₀ | the same |
| `2729` for `2927`, so T and R swapped | `tr_iban_is_valid` can't prove `result ≡ specs.tr_iban_ok iban` |
| `remainder == 0` for `remainder == 1` | the same |
| one check digit, `&iban[2..3]` | the same |

### The tool

```
$ bazel run //tr/validate -- 19090909018 10000000147 TR391234501234567890123456 TR391234501234567890123465
19090909018: valid TC Kimlik No
10000000147: neither
TR391234501234567890123456: valid Turkish IBAN
TR391234501234567890123465: neither
```

## What the validators promise

Each public function's contract is `result ≡ spec input`: it returns `true` exactly when the
input meets the rule below, and `false` for anything else, including the wrong length, a
non-digit, lower case or spaces. The crate is `#![total]`, so neither can panic or loop.

**TC Kimlik No.** Eleven digits d₁ … d₁₁, d₁ is not 0, and

```
d₁₀ = (7 × (d₁ + d₃ + d₅ + d₇ + d₉) − (d₂ + d₄ + d₆ + d₈)) mod 10
d₁₁ = (d₁ + d₂ + … + d₁₀) mod 10
```

The difference in the first line can be negative. For 19090909018 it is 7 × 1 − 36 = −29, whose
remainder is 1. In C, Java and JavaScript, `-29 % 10` is `-9`, so code written straight from the
rule rejects this valid number. In Rattle, an unsigned subtraction that may go below zero is a
proof obligation, so that version cannot pass the build. The code computes
`(7 × odd + 9 × even) mod 10`, which says the same thing and never goes negative.

**Turkish IBAN.** `TR`, two check digits and 22 more digits, 26 characters in all, with the
ISO 7064 MOD 97-10 check: move the first four characters to the end, read T as 29 and R as 27,
and the remainder of that number by 97 must be 1. The code never builds the 28-digit number. It
keeps the remainder as it reads each digit, and the proof shows that this gives the same answer.
The ISO registry allows letters in the last 16 characters of a Turkish IBAN; this validator
accepts digits only, as Turkish banks issue them.

The numbers in the tests were computed from these rules for this repository. None is anyone's
real number, as far as anyone can tell.

## How it is done

The short version, from [`HOW.md`](HOW.md):

1. **Free compute, made resumable.** GitHub Actions is free for public repositories, but a
   runner has 4 cores and 16 GB, and a job stops at six hours. The bootstrap, which Rattle's
   README puts at "four to six hours on 12 cores with 32 GiB", runs as jobs that save their
   state and resume.
2. **Many machines at once.** The compiler's first stage runs about 500 parsing batches and a
   few thousand translation batches, each a process of its own. They run as 16 shards on 16
   runners, and a merge job continues as if one machine had done them all. The three
   self-rebuilds of the compiler (209 crates) build in dependency order with `make -j`, with
   the machine code split across 16 runners too.
3. **No waiting for the compiler.** The lemmas about the specs need only AnTT, Rattle's proof
   checker, which builds in about ten minutes, so they were checked while the compiler builds.
4. **Specs written to be read.** A proof shows that the code matches its spec, so the spec is
   the part a person has to read and trust.
5. **Checking the checks.** Seven copies of the code are broken on purpose, in seven different
   ways, and each must fail to build.

## What the proofs mean, and what they don't

- For every input, `tckn_is_valid` returns exactly `specs.tckn_ok` of it and `tr_iban_is_valid`
  exactly `specs.tr_iban_ok`, and neither can panic or loop. So the question left for a reader
  is whether the specs in [`checks/specs/Lib.antt`](checks/specs/Lib.antt) state the rules
  right. They are about 60 lines, written to be read.
- Rattle is a research preview. It is not security audited, and its authors say not to use it
  for production. The same goes for this code.
- Rattle trusts its front end, which turns source into MIR, and its proofs end at a model of x86
  and Linux. The compiler that checked the proofs is not verified either, as Rattle's README
  says of every `rattle` executable. See Rattle's
  [threat model](https://github.com/anthropics/rattle/blob/main/rattle/docs/THREAT_MODEL.md).
- The command line tool in [`validate/`](validate) is only proved safe: what it prints is not
  part of any contract.

## Check it yourself

This is the path that ran, all on free GitHub runners:

1. **Fast bootstrap** (`fast-bootstrap.yml`, [run 50364296562](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50364296562)):
   AnTT, then stage 1's parsing, names and translation phases.
2. **Fast bootstrap, end of stage 1** (`fast-finish.yml`, [run 50367095019](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50367095019)),
   started with `from_run` set to the first run: the backend's code pieces, the stage 1
   executable, and stage 2.
3. **Prove** (`prove.yml`, [run 50396792407](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50396792407)),
   started with `bootstrap_run` set to the second run and `compiler_artifact` set to `stage2`:
   the proof build, the tests, the tool, and the seven broken copies.

Then, for the rest of the bootstrap and the re-check:

4. **Fast bootstrap, stages 3 and 4** (`fast-stage34.yml`, [run 50397028342](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50397028342)),
   with `from_run` set to the second run.
5. **Fast bootstrap, stage 5 and the fixed point** (`fast-stage5.yml`, [run 50400045737](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50400045737)),
   with `from_run` set to the fourth: stage 5 must equal stage 4 byte for byte.
6. **Prove** with no inputs ([run 50399828902](https://github.com/berkayvuran/rattle-tckn-iban/actions/runs/50399828902)),
   which takes the fastest compiler that a run has made, here stage 4's.

On a fork, start the same runs in the same order with the same inputs. With your own x86-64
Linux machine, build Rattle's compiler as its README says, copy `checks/` and `validate/` into
`rattle/tr/`, and run `bazel build //tr/checks //tr/validate` there.

## Layout

| Path | What it holds |
|---|---|
| [`checks/`](checks) | The validators: `src/` (code and contracts), `specs/`, `proofs/` |
| [`validate/`](validate) | A command line tool that calls them |
| [`lemmas/`](lemmas) | The proofs' lemmas as a plain AnTT project, checked before the compiler existed |
| [`ci/`](ci) | The scripts that build the compiler on free runners, and the broken copies |
| [`evidence/`](evidence) | The proof runs' and the broken copies' logs, the compiler's hash, the proved commit |
| [`.github/workflows/`](.github/workflows) | The pipelines: bootstrap, proof check, lemma check |

## Credits

Written by Claude (Anthropic) with the `rattle` and `antt` skills that ship with Rattle, in an
experiment run by Berkay Vuran. Rattle and AnTT are Anthropic's, under the Apache License 2.0.

# rattle-tckn-iban

Validators for the Turkish national ID number (TC Kimlik No) and for Turkish IBANs, written in
[Rattle](https://github.com/anthropics/rattle), the verified programming language that Anthropic
published on 2026-12-17. The goal: machine-checked proofs that each validator returns exactly
what its published rule says, for every possible input.

This is a live experiment. Claude (Anthropic's model) writes the code, the specs and the proofs,
and builds Rattle's compiler from source on free GitHub runners, without a Linux machine of our
own and without paying for compute. Every attempt is logged with its time in
[`JOURNEY.md`](JOURNEY.md), and [`HOW.md`](HOW.md) explains the strategy.

## Status

**In progress. No proof has been checked by the Rattle compiler yet.**

- [x] The rules, written as specs in AnTT: [`checks/specs/Lib.antt`](checks/specs/Lib.antt)
- [x] The code and its contracts: [`checks/src/lib.rt`](checks/src/lib.rt)
- [x] The lemmas that the proofs rest on, checked with AnTT alone: 13 of 13 admitted
      ([`lemmas/`](lemmas), 12 of 13 on the first try)
- [ ] Rattle's compiler, bootstrapped on free runners: running, with its slowest phases split
      across 16 machines at once
- [ ] The full proof check: `bazel build` of both crates, which fails unless every proof checks
- [ ] Seven deliberately broken copies of the code, each of which must fail to build
- [ ] The tests and the command line tool

This page will say what was proved, and what was not, once a full build has passed.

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

## What a proof here will and won't mean

- Rattle is a research preview. It is not security audited, and its authors say not to use it
  for production. The same goes for this code.
- Rattle trusts its front end, which turns source into MIR, and its proofs end at a model of x86
  and Linux. See Rattle's [threat model](https://github.com/anthropics/rattle/blob/main/rattle/docs/THREAT_MODEL.md).
- The contracts cover the two validator functions. The command line tool in
  [`validate/`](validate) is only proved safe: what it prints is not part of any contract.

## Layout

| Path | What it holds |
|---|---|
| [`checks/`](checks) | The validators: `src/` (code and contracts), `specs/`, `proofs/` |
| [`validate/`](validate) | A command line tool that calls them |
| [`lemmas/`](lemmas) | The proofs' lemmas as a plain AnTT project, checked before the compiler existed |
| [`ci/`](ci) | The scripts that build the compiler on free runners, and the broken copies |
| [`.github/workflows/`](.github/workflows) | The pipelines: bootstrap, proof check, lemma check |

## Credits

Written by Claude (Anthropic) with the `rattle` and `antt` skills that ship with Rattle, in an
experiment run by Berkay Vuran. Rattle and AnTT are Anthropic's, under the Apache License 2.0.

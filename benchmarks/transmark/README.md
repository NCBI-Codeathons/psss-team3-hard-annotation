# Benchmark 1: protein domains planted in DNA

This benchmark was built in December 2026, after the codeathon. It is the
benchmark called `transmark00` in the PSSS codeathon paper.

## What it contains

- 1,500 Pfam families. For each family, up to 30 sequences form the query
  alignment, and up to 20 others are planted as DNA in the target, on either
  strand. The 28,431 planted sequences are the positives.
- Ten simulated target sequences of about 100 Mb each (1.03 Gb in total).
- 50,000 decoy open reading frames, made by shuffling Pfam sequences.
- No frameshifts and no introns in the planted sequences.

## How to build it

    ./build.sh [WORKDIR]

`build.sh` downloads every input, builds the generator, runs it with a fixed
seed, and compares the checksums of the output with the checksums of the files
used in the paper. We ran it from an empty directory on 2026-12-22 and all
five checksums matched. It needs git, gcc, make, curl, unzip, awk and
sha256sum, and about 4 GB of disk. The generator itself runs for one minute.

The target file is 1.05 GB, which is over GitHub's limit for one file, so the
benchmark is not stored here.

## Inputs

All of the inputs are public.

| Input | Source |
|---|---|
| Generator, `transmark-create` | https://github.com/TravisWheelerLab/BATH-paper, commit `1603c12` |
| Train/test split of the Pfam families | `transmark/seed-files` in the same repository |
| Decoy sequences | Pfam 39.0 seed alignments, from the EBI FTP site |
| HMMER and Easel libraries | HMMER 3.4 |

Two details matter to anyone who changes the recipe:

- Commit `1603c12` corrects the second Tyr codon in the table the generator
  uses for decoy open reading frames. On 2026-12-22 that commit was on the
  branch `fix-tyr-codon` and had not been merged.
- `transmark-create` stops when the decoy file holds more than 50,000
  alignments. Pfam 39.0 has 53,275, so `build.sh` keeps the first 49,000.

## Output files

`build.sh` writes `transmark00.*` to `WORKDIR/benchmark`. The benchmark
harness reads five of them:

| File | Contents |
|---|---|
| `transmark00.fa` | target DNA |
| `transmark00.pos` | positions of the planted sequences |
| `transmark00.tbl` | one line per family |
| `transmark00.AA.msa` | protein query alignments |
| `transmark00.DNA.msa` | DNA query alignments |

## Running tools on it

The harness, the scoring program and the wrappers for the tools are in
https://github.com/TravisWheelerLab/bagel.

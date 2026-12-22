#!/usr/bin/env bash
#
# Build benchmark 1 (protein domains planted in DNA), the benchmark called
# transmark00 in the PSSS codeathon paper.
#
#   ./build.sh [WORKDIR]        WORKDIR defaults to ./transmark-build
#
# The script downloads every input from a public address, builds the
# generator, runs it with a fixed seed, and compares the checksums of the
# output with the ones recorded below. The benchmark is written to
# WORKDIR/benchmark/transmark00.*
#
# Needs: bash, git, gcc, make, curl, unzip, awk, sha256sum. About 4 GB of disk.
# On our server the downloads and the HMMER build took a few minutes and the
# generator took one minute.
#
# Inputs, all public:
#   - HMMER 3.4 source (the generator links against HMMER and Easel)
#   - the generator, transmark-create, from the BATH paper's repository, at
#     the commit that corrects the second Tyr codon used for decoy ORFs
#   - the train/test split of Pfam families shipped in that repository
#     (train-test.DNA.tfile and train-test.AA.tfile)
#   - the Pfam 39.0 seed alignments, which the generator shuffles to make
#     decoy ORFs
set -euo pipefail

work=$(mkdir -p "${1:-transmark-build}" && cd "${1:-transmark-build}" && pwd)
cd "$work"

HMMER_URL=http://eddylab.org/software/hmmer/hmmer-3.4.tar.gz
BATH_PAPER_URL=https://github.com/TravisWheelerLab/BATH-paper.git
BATH_PAPER_COMMIT=1603c12f818ee9e9e19996ae8e248e71e1205fc4
PFAM_URL=https://ftp.ebi.ac.uk/pub/databases/Pfam/releases/Pfam39.0/Pfam-A.seed.gz
PFAM_SHA256=0b8404dccb85098f53f114e229374c1b6242e67d72557b60caf05e0ac88ebb4a

# 1. HMMER 3.4 and the Easel miniapps.
if [ ! -x hmmer-3.4/easel/miniapps/esl-reformat ]; then
    curl -fsSL --retry 5 "$HMMER_URL" | tar xz
    (cd hmmer-3.4 && ./configure --quiet && make -j 8 >/dev/null)
fi

# 2. The generator.
if [ ! -d BATH-paper ]; then
    git clone --quiet "$BATH_PAPER_URL" BATH-paper
fi
git -C BATH-paper fetch --quiet origin "$BATH_PAPER_COMMIT"
git -C BATH-paper checkout --quiet "$BATH_PAPER_COMMIT"
make -C BATH-paper/transmark ESLDIR="$work/hmmer-3.4/easel" \
    HMMERDIR="$work/hmmer-3.4" transmark-create >/dev/null 2>&1

# 3. The train/test split of the Pfam families.
mkdir -p seed-files
for kind in DNA AA; do
    [ -s "seed-files/train-test.$kind.tfile" ] ||
        unzip -q -o "BATH-paper/transmark/seed-files/train-test.$kind.tfile.zip" -d seed-files
done

# 4. Pfam 39.0 seed alignments for the decoys. transmark-create stops when the
#    decoy file has more than 50,000 alignments and Pfam 39.0 has 53,275, so we
#    keep the first 49,000.
if [ ! -s Pfam-A.39.0.first49000.seed ]; then
    curl -fsSL --retry 5 --retry-all-errors -o Pfam-A.seed.gz "$PFAM_URL"
    echo "$PFAM_SHA256  Pfam-A.seed.gz" | sha256sum --check --quiet
    gzip -dc Pfam-A.seed.gz |
        awk 'n < 49000 { print } /^\/\// { n++ }' > Pfam-A.39.0.first49000.seed
fi

# 5. Generate. --pre says the two seed files already hold the train/test
#    split. The fourth argument is the directory of BLAST programs, which the
#    generator does not use with --pre. The last argument is the frameshift
#    rate.
mkdir -p benchmark
cd benchmark
"$work/BATH-paper/transmark/transmark-create" --pre --seed 1 \
    -N 10 -L 100000000 -R 10 -E 10 --maxtrain 30 --maxtest 20 --maxfams 1500 \
    -D "$work/Pfam-A.39.0.first49000.seed" \
    transmark00 \
    "$work/seed-files/train-test.DNA.tfile" "$work/seed-files/train-test.AA.tfile" \
    "$work/hmmer-3.4/src" "$work/hmmer-3.4/easel/miniapps" \
    "$work/BATH-paper/transmark/transmark3-bg.hmm" 0.0 > create.log

# 6. Compare with the benchmark used in the paper.
sha256sum --check - <<'SUMS'
ffdcaec055e572002dbb49145f8c49f7f3f8493c404e6ddb2281e460a8bce6c9  transmark00.fa
86bd0252b405f55da2ceb051ec3defdc985d6836e92c0738806dc9c616e86bf1  transmark00.pos
23844ec30bc0db1c336fe063a86afec94646f60349ebd13361e253f1f65e029b  transmark00.tbl
4871dd568c5d96287e231be4364f8e029cd958096cf2617c07dc492971fdff19  transmark00.AA.msa
f6093138f223ac518eb77e65498ff1c53d3afdc539d2f938b63999681bdbfc1f  transmark00.DNA.msa
SUMS
echo "benchmark written to $work/benchmark/transmark00.*"

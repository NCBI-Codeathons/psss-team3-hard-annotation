#!/usr/bin/env bash
#
# Build benchmark 2 (incomplete protein domains) from benchmark 1, as used in
# the PSSS codeathon paper.
#
#   ./cut.sh BENCHMARK1_PREFIX [OUTDIR]
#
# BENCHMARK1_PREFIX is the benchmark written by ../transmark/build.sh, without
# a suffix (for example transmark-build/benchmark/transmark00). OUTDIR
# defaults to ./subsequences-build.
#
# The script cuts every target sequence of benchmark 1 into consecutive pieces
# of 150, 300, 600 and 1,200 nt, which makes four benchmarks named
# transmark00-cut150, -cut300, -cut600 and -cut1200. A cut inside a planted
# sequence splits it into fragments, and each fragment of 30 nt or more is a
# positive. The script then compares the checksums of the output with the
# ones recorded below.
#
# Needs: bash, git, python3, sha256sum. About 5 GB of disk.
set -euo pipefail

in_prefix=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
out=$(mkdir -p "${2:-subsequences-build}" && cd "${2:-subsequences-build}" && pwd)
cd "$out"

BAGEL_URL=https://github.com/TravisWheelerLab/bagel.git
BAGEL_COMMIT=9ecb3570c4b4e1179fb68aa3e445afded7fb0ff7

if [ ! -d bagel ]; then
    git clone --quiet "$BAGEL_URL" bagel
fi
git -C bagel fetch --quiet origin "$BAGEL_COMMIT"
git -C bagel checkout --quiet "$BAGEL_COMMIT"

for length in 150 300 600 1200; do
    python3 bagel/bin/bagel-cut-benchmark --in-prefix "$in_prefix" \
        --out-prefix "transmark00-cut$length" --length "$length"
done

sha256sum --check - <<'SUMS'
bbeeda180d21a9dc3b5a23ee2d5d8e30d9e51a82ed885088db08540027b106c4  transmark00-cut150.fa
8d092f2cdab66b0dd0ae6949fd4a9a168f7ede92650a5fd9bfa7c42760d141de  transmark00-cut150.pos
a78fcb83164a4b59bbdf23ec7cb66f85b41d2f2c6cba6e21acf2cd8d6dae111d  transmark00-cut300.fa
0382f98b9138e9f219aa4c7ef3f5e55408e8785ab856a45deb02ca1ac972893f  transmark00-cut300.pos
88eb497bb78b7484b77a11094eb0feb827620e999ca16a8ff1755ffae6149f5e  transmark00-cut600.fa
f01fa58ab3224a55d80e91b6ec5e7b2aefc0ba992b24debc08c65cdfd959bd67  transmark00-cut600.pos
37ca0a3db6b918e3ede8bba580d1d70f449794abfdf9b897977bd1bfff92fcee  transmark00-cut1200.fa
009fcd24a59de72eb1bc3867b640732bf54e0a52e8d4cdffdc06c1b3843c92c5  transmark00-cut1200.pos
SUMS
echo "benchmarks written to $out/transmark00-cut*"

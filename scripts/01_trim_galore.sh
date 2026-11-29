#!/usr/bin/env bash
# Read QC (FastQC) and adapter/quality trimming (Trim Galore).
# Trim Galore settings are the ones used in the original HPC run:
#   --quality 20 --length 36   (single-end, adapter auto-detected: Illumina AGATCGGAAGAGC)
# The original ran all samples in parallel with --cores 14 on ARC4. Here they run one
# after another with $THREADS cores, which gives the same output.
set -euo pipefail
source "$(dirname "$0")/config.sh"
mkdir -p "$FASTQC_DIR" "$TRIM_DIR"

for run in $RUNS; do
    fq="${FASTQ_DIR}/${run}.fastq.gz"
    fastqc --threads "$THREADS" --outdir "$FASTQC_DIR" "$fq"
    trim_galore \
        --quality 20 \
        --length 36 \
        --cores "$THREADS" \
        --output_dir "$TRIM_DIR" \
        "$fq"
done

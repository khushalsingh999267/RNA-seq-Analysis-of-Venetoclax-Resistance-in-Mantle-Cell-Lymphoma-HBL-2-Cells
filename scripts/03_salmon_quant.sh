#!/usr/bin/env bash
# Quantify trimmed reads against the Salmon index (selective alignment).
# NOTE: the exact `salmon quant` command from the original run wasn't committed. This
# uses Salmon's documented defaults for single-end reads with automatic library-type
# detection. Output folder names match what analysis/deseq2_go_analysis.R expects.
set -euo pipefail
source "$(dirname "$0")/config.sh"
mkdir -p "$SALMON_DIR"

for run in $RUNS; do
    salmon quant \
        -i "${REF_DIR}/salmon_index" \
        -l A \
        -r "${TRIM_DIR}/${run}_trimmed.fq.gz" \
        --validateMappings \
        -p "$THREADS" \
        -o "${SALMON_DIR}/${run}_trimmed_quant"
done

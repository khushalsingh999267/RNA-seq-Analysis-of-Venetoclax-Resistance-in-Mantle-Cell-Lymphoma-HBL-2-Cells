#!/usr/bin/env bash
# Download the six single-end FASTQ files (BioProject PRJNA477352) from ENA.
# 4.4 GB in total (ENA fastq_bytes). A full run needs about 10 GB of free disk.
set -euo pipefail
source "$(dirname "$0")/config.sh"
mkdir -p "$FASTQ_DIR"

for run in $RUNS; do
    url=$(wget -qO- "https://www.ebi.ac.uk/ena/portal/api/filereport?accession=${run}&result=read_run&fields=fastq_ftp" \
          | tail -n 1 | cut -f2)
    echo "==> ${run}: ${url}"
    wget -c -q --show-progress -O "${FASTQ_DIR}/${run}.fastq.gz" "https://${url}"
done

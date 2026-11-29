#!/usr/bin/env bash
# Build a Salmon index on the GENCODE human transcriptome (release 44, as in the
# original run) and derive the matching transcript-to-gene table.
set -euo pipefail
source "$(dirname "$0")/config.sh"
mkdir -p "$REF_DIR"

fa="${REF_DIR}/gencode.v${GENCODE_RELEASE}.transcripts.fa.gz"
wget -c -q --show-progress -O "$fa" \
    "https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_${GENCODE_RELEASE}/gencode.v${GENCODE_RELEASE}.transcripts.fa.gz"

salmon index -t "$fa" -i "${REF_DIR}/salmon_index" --threads "$THREADS"

# tx2gene from the same FASTA, so transcript IDs always match the index.
# GENCODE headers: >ENST...|ENSG...|OTTHUMG...|OTTHUMT...|name-201|GENE|length|biotype|
{
    echo "TXNAME,GENEID"
    zcat "$fa" | grep '^>' | sed 's/^>//' | awk -F'|' '{print $1","$2}'
} > "${REF_DIR}/tx2gene.gencode.v${GENCODE_RELEASE}.csv"
echo "Wrote ${REF_DIR}/tx2gene.gencode.v${GENCODE_RELEASE}.csv"

# Shared settings for the shell steps. Override any of them on the command line, e.g.
#   THREADS=14 bash scripts/01_trim_galore.sh
# All paths are relative to the repository root.
SAMPLES_CSV="${SAMPLES_CSV:-data/samples.csv}"
FASTQ_DIR="${FASTQ_DIR:-data/fastq}"
FASTQC_DIR="${FASTQC_DIR:-results/fastqc}"
TRIM_DIR="${TRIM_DIR:-data/trimmed}"
REF_DIR="${REF_DIR:-data/reference}"
SALMON_DIR="${SALMON_DIR:-data/salmon}"
GENCODE_RELEASE="${GENCODE_RELEASE:-44}"
THREADS="${THREADS:-4}"

# run accessions from the sample sheet (first column, header skipped)
RUNS=$(tail -n +2 "$SAMPLES_CSV" | cut -d, -f1)

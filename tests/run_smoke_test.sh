#!/usr/bin/env bash
# Smoke test: shell syntax checks, then the R analysis on SYNTHETIC Salmon output.
# Needs the conda environment from environment.yml. Run from the repository root.
set -euo pipefail

for f in scripts/*.sh; do bash -n "$f"; done
echo "shell scripts: syntax OK"

tmp="${TMPDIR:-/tmp}/venetoclax_smoke"
rm -rf "$tmp"
Rscript tests/make_synthetic_quant.R "$tmp/input"
Rscript analysis/deseq2_go_analysis.R \
    "$tmp/input/samples.csv" "$tmp/input/salmon" "$tmp/input/tx2gene.csv" "$tmp/output"

for f in tables/deseq2_results_Derived_vs_Parent.csv tables/de_gene_counts.csv \
         figures/volcano_key_genes.png figures/pca_vst.png figures/ma_plot_shrunken.png \
         figures/key_genes_heatmap.png figures/key_genes_normalized_counts.png sessionInfo.txt; do
    test -s "$tmp/output/$f" || { echo "MISSING: $f"; exit 1; }
done
echo "smoke test passed (synthetic data; outputs in $tmp/output)"

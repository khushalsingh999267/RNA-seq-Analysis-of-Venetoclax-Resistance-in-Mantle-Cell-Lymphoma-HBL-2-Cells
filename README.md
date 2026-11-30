# RNA-seq analysis of venetoclax resistance in mantle cell lymphoma (HBL-2)

[![smoke-test](https://github.com/khushalsingh999267/RNA-seq-Analysis-of-Venetoclax-Resistance-in-Mantle-Cell-Lymphoma-HBL-2-Cells/actions/workflows/ci.yml/badge.svg)](https://github.com/khushalsingh999267/RNA-seq-Analysis-of-Venetoclax-Resistance-in-Mantle-Cell-Lymphoma-HBL-2-Cells/actions/workflows/ci.yml)

Bulk RNA-seq comparison of parental (venetoclax-sensitive) HBL-2 mantle cell lymphoma cells with a venetoclax
(ABT-199)-resistant derived line (I10). The analysis uses public data, three replicates per group, all DMSO-treated. It
runs Trim Galore → Salmon → tximport → DESeq2 (apeglm shrinkage) → GO over-representation analysis with
clusterProfiler. I first ran it on the University of Leeds ARC4 HPC and in RStudio as an MSc project (2025). This
repository holds the scripts and the figures from that run.

## Biological question

Venetoclax inhibits the anti-apoptotic protein BCL2, and lymphoma cells can acquire resistance to it. Which genes and
pathways change transcriptionally in resistant cells compared with the sensitive parental cells? In particular, what
happens to BCL2-family apoptosis regulators?

## Data

| Group (`condition`) | GEO sample title | SRA run | GSM | Reads |
|---|---|---|---|---|
| Parent (sensitive) | PAR_DMSO_1 | SRR7407832 | GSM3209398 | 24,480,980 |
| Parent (sensitive) | PAR_DMSO_2 | SRR7407833 | GSM3209399 | 17,549,890 |
| Parent (sensitive) | PAR_DMSO_3 | SRR7407834 | GSM3209400 | 27,834,113 |
| Derived (resistant, I10) | I10_DMSO_1 | SRR7407805 | GSM3209371 | 22,802,467 |
| Derived (resistant, I10) | I10_DMSO_2 | SRR7407806 | GSM3209372 | 19,670,700 |
| Derived (resistant, I10) | I10_DMSO_3 | SRR7407807 | GSM3209373 | 32,581,203 |

Source: BioProject [PRJNA477352](https://www.ebi.ac.uk/ena/browser/view/PRJNA477352) (SRA study SRP151047), *"Chromosomal
deletion and chromatin remodeling drive ABT-199 resistance in B-cell lymphomas [RNA-seq]"*. Single-end Illumina HiSeq 2500.
Sample titles, GSM IDs and read counts were checked against the ENA API. The read counts match the "Total reads processed"
lines in `docs/trim_galore_reports.txt` from the original run.

## Workflow

```mermaid
flowchart LR
    A[ENA FASTQ<br/>6 x single-end] --> B[FastQC]
    A --> C["Trim Galore<br/>-q 20, --length 36"]
    C --> D[Salmon quant<br/>GENCODE v44 index]
    D --> E["tximport<br/>(gene level)"]
    E --> F["DESeq2<br/>~condition, apeglm LFC"]
    F --> G[Volcano / MA / PCA /<br/>key-gene plots]
    F --> H["enrichGO (BP)<br/>padj < 0.05, abs LFC > 1"]
```

| Step | Script |
|---|---|
| 0. Download FASTQ from ENA | `scripts/00_download_fastq.sh` |
| 1. FastQC + Trim Galore | `scripts/01_trim_galore.sh` |
| 2. Salmon index (GENCODE v44) + tx2gene table | `scripts/02_salmon_index.sh` |
| 3. Salmon quantification | `scripts/03_salmon_quant.sh` |
| 4. DESeq2, plots, GO enrichment | `analysis/deseq2_go_analysis.R` |

## Repository structure

```
├── data/
│   └── samples.csv               # run → condition sample sheet (FASTQ, index, quant go here; git-ignored)
├── scripts/                      # shell steps 0–3 (+ config.sh with shared paths/threads)
├── analysis/
│   └── deseq2_go_analysis.R      # DESeq2 + GO enrichment + figures
├── results/
│   └── figures/                  # figures from the original 2025 run (see Results)
├── docs/
│   └── trim_galore_reports.txt   # Trim Galore/Cutadapt reports from the original run
├── tests/                        # synthetic-data smoke test for the R analysis
├── environment.yml               # conda environment (all tools)
└── LICENSE
```

## Tools and versions

The original run used ARC4 HPC modules and a local RStudio whose package versions weren't recorded. The table shows
the original versions where they're known, and the versions in `environment.yml` that this repository was re-tested with.

| Tool | Original run | `environment.yml` | Purpose |
|---|---|---|---|
| [FastQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/) | not recorded | 0.12.1 | Read QC |
| [Trim Galore](https://github.com/FelixKrueger/TrimGalore) | 0.6.6 | 0.6.10 | Adapter/quality trimming |
| [Salmon](https://combine-lab.github.io/salmon/) | "latest" binary on ARC4 | 1.10.3 | Transcript quantification |
| [GENCODE human transcriptome](https://www.gencodegenes.org/human/) | release 44 | release 44 | Salmon index + tx2gene |
| [R](https://www.r-project.org) | not recorded | 4.3 | Analysis |
| [tximport](https://bioconductor.org/packages/tximport/) | not recorded | 1.30 | Transcript → gene counts |
| [DESeq2](https://bioconductor.org/packages/DESeq2/) | not recorded | 1.42 | Differential expression |
| [apeglm](https://bioconductor.org/packages/apeglm/) | not recorded | 1.24 | LFC shrinkage |
| [clusterProfiler](https://bioconductor.org/packages/clusterProfiler/) / [enrichplot](https://bioconductor.org/packages/enrichplot/) | not recorded | 4.10 / 1.22 | GO enrichment + plots |
| [org.Hs.eg.db](https://bioconductor.org/packages/org.Hs.eg.db/) | not recorded | 3.18 | Ensembl → symbol, GO annotation |
| ggplot2, ggrepel, dplyr, pheatmap | not recorded | 3.5, 0.9, 1.1, 1.0.12 | Plotting / data handling |

## Installation

Linux or WSL2 (bioconda tools don't run on native Windows):

```bash
git clone https://github.com/khushalsingh999267/RNA-seq-Analysis-of-Venetoclax-Resistance-in-Mantle-Cell-Lymphoma-HBL-2-Cells.git
cd RNA-seq-Analysis-of-Venetoclax-Resistance-in-Mantle-Cell-Lymphoma-HBL-2-Cells
conda env create -f environment.yml
conda activate venetoclax-rnaseq
```

## Usage

Run from the repository root. `THREADS` defaults to 4. Paths are set in `scripts/config.sh` and can be overridden with
environment variables.

```bash
bash scripts/00_download_fastq.sh          # 4.4 GB from ENA
THREADS=8 bash scripts/01_trim_galore.sh   # FastQC + Trim Galore
THREADS=8 bash scripts/02_salmon_index.sh  # GENCODE v44 index (~30 min) + tx2gene CSV
THREADS=8 bash scripts/03_salmon_quant.sh  # data/salmon/<run>_trimmed_quant/quant.sf
Rscript analysis/deseq2_go_analysis.R      # results/figures, results/tables
```

Quick check without downloading anything (synthetic data, about a minute):

```bash
bash tests/run_smoke_test.sh
```

## Example input and expected output

Input: `data/samples.csv`

```
run,sample_title,gsm,condition
SRR7407832,PAR_DMSO_1,GSM3209398,Parent
SRR7407805,I10_DMSO_1,GSM3209371,Derived
...
```

and one Salmon `quant.sf` per run (`Name  Length  EffectiveLength  TPM  NumReads`).

Output of `analysis/deseq2_go_analysis.R`:

| File | Content |
|---|---|
| `results/tables/deseq2_results_Derived_vs_Parent.csv` | baseMean, shrunken log2FoldChange, lfcSE, pvalue, padj, Ensembl ID, symbol, up/down label |
| `results/tables/de_gene_counts.csv` | Number and LFC range of up-, down- and non-regulated genes |
| `results/tables/go_bp_enrichment.csv` | enrichGO (BP) result table |
| `results/figures/*.png` | Volcano, MA, PCA, key-gene bar chart and heatmap, GO dot/bar/cnet/emap plots |
| `results/sessionInfo.txt` | R and package versions used |

**Sign convention:** the contrast is **Derived vs Parent**. A positive log2 fold change means higher expression in the
resistant cells.

## Results

The figures in `results/figures/` come from the original 2025 analysis of the six real samples. The tables behind them
weren't saved, so the descriptions below are read off the figures.

| Figure | File |
|---|---|
| Volcano plot with key genes labelled | `results/figures/volcano_key_genes.png` |
| Normalised counts of key genes per sample | `results/figures/key_genes_normalized_counts.png` |
| Heatmap of key genes | `results/figures/key_genes_heatmap.png` |
| GO-BP dot plot / bar plot / gene–term network | `results/figures/go_bp_dotplot.png`, `go_bp_barplot.png`, `go_bp_cnetplot.png` |

What the figures show (resistant I10 compared with parental cells):

- **BCL2 is lower in resistant cells**: roughly 2,600–3,300 normalised counts in I10 vs 16,800–17,900 in parental
  cells. It falls in the "Downregulated" group of the volcano plot.
- **PMAIP1 (NOXA) is almost absent in resistant cells** (about 9,000–10,000 counts in parental cells, close to zero in I10).
  **TCF4** is also much lower in resistant cells.
- **MCL1 is roughly unchanged** (about 7,600–8,300 counts in both groups). **IRF5** is higher in the resistant cells.
- **GO Biological Process** terms enriched among the DE genes (padj < 0.05, |LFC| > 1, up and down combined) include
  leukocyte migration, cell chemotaxis, leukocyte chemotaxis, mononuclear cell migration, antigen-receptor-mediated
  signalling, exocytosis and the **B cell receptor signalling pathway**. The BCR term includes BCL2, CD19, CD38, BLK and
  immunoglobulin genes.

Interpretation: in this dataset, resistance comes with **lower BCL2**, the drug's target, plus loss of the pro-apoptotic
**NOXA**. MCL1 stays unchanged. This fits a model where resistant cells depend less on BCL2 and lose a BCL2-family
pro-apoptotic signal. The enrichment of chemotaxis/migration and BCR-signalling genes points to wider transcriptional
rewiring. These are hypotheses from three replicates of one cell line and need functional validation.

> An earlier version of this README said resistance was driven by "BCL2/MCL1 over-expression". The repository's own
> figures don't support that: BCL2 is lower and MCL1 is unchanged in the resistant cells. The text above replaces it.

## Limitations

- **The full pipeline wasn't re-run during this clean-up.** The FASTQ, index and quant files are large and not in the
  repository. The R analysis was tested only on synthetic `quant.sf` files (`tests/`), which checks that the code runs,
  not the results.
- The committed figures came from an interactive RStudio session. The R script as originally committed couldn't run
  start to finish: `library(enrichGO)` doesn't exist, it referenced undefined columns, and it used absolute local paths.
  The original script also requested the opposite contrast (Parent vs Derived), while the committed volcano plot has
  BCL2 on the negative side, i.e. Derived vs Parent. The script now sets Derived vs Parent explicitly so a re-run matches
  the figures.
- The bar chart and heatmap code wasn't in the original script. `analysis/deseq2_go_analysis.R` rebuilds them from DESeq2
  normalised counts, so a re-run may differ slightly in style (for example, log2(count + 1) in the heatmap).
- The exact `salmon quant` command wasn't committed. `scripts/03_salmon_quant.sh` uses Salmon's documented single-end
  defaults (`-l A --validateMappings`).
- The original R code read a GENCODE **v46** tx2gene file, while the Salmon index script used **v44**. The tx2gene table
  is now built from the same v44 FASTA as the index.
- Small design: n = 3 per group, one cell line, DMSO condition only. The venetoclax-treated samples in the same
  BioProject weren't analysed.
- GO enrichment pools up- and down-regulated genes and uses the default background (all annotated genes) rather than
  the set of expressed genes.

## License

[MIT](LICENSE)

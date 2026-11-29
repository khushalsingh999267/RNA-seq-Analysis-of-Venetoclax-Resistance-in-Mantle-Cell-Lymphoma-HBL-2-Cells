# Build a small SYNTHETIC Salmon-style dataset for smoke-testing
# analysis/deseq2_go_analysis.R. It isn't biological data and says nothing about
# venetoclax resistance; it only checks that the analysis code runs end to end.
#
# Usage: Rscript tests/make_synthetic_quant.R <outdir>
# Writes <outdir>/samples.csv, <outdir>/tx2gene.csv, <outdir>/salmon/<run>_trimmed_quant/quant.sf

suppressPackageStartupMessages({
  library(AnnotationDbi)
  library(org.Hs.eg.db)
})

args <- commandArgs(trailingOnly = TRUE)
outdir <- if (length(args) >= 1) args[1] else "tests/synthetic"
set.seed(42)

# 1,500 real Ensembl gene IDs (so symbol mapping and GO work); 200 come from
# "cell chemotaxis" (GO:0060326) so the enrichment step has something to find.
all_genes <- unique(na.omit(keys(org.Hs.eg.db, keytype = "ENSEMBL")))
go_genes  <- unique(na.omit(suppressMessages(AnnotationDbi::select(
  org.Hs.eg.db, keys = "GO:0060326", keytype = "GOALL", columns = "ENSEMBL"))$ENSEMBL))
key_syms  <- c("BCL2", "MCL1", "BCL2A1", "PMAIP1", "TCF4", "IRF5", "IKZF1", "FOXC1")
key_genes <- unique(na.omit(mapIds(org.Hs.eg.db, keys = key_syms, column = "ENSEMBL",
                                   keytype = "SYMBOL", multiVals = "first")))
de_genes  <- unique(c(head(sample(go_genes), 200), key_genes))
genes     <- unique(c(de_genes, head(sample(setdiff(all_genes, de_genes)), 1500 - length(de_genes))))

# two transcripts per gene, GENCODE-style names (ENST...|ENSG...|...)
tx <- data.frame(
  TXNAME = sprintf("ENSTSYN%011d.1", seq_len(2 * length(genes))),
  GENEID = paste0(rep(genes, each = 2), ".1")
)

samples <- data.frame(
  run = sprintf("SYN%02d", 1:6),
  sample_title = c(paste0("PAR_", 1:3), paste0("I10_", 1:3)),
  gsm = NA,
  condition = rep(c("Parent", "Derived"), each = 3)
)

base <- rgamma(length(genes), shape = 1.2, scale = 300) + 5
lfc  <- ifelse(genes %in% de_genes, sample(c(-1, 1), length(genes), TRUE) * runif(length(genes), 1.5, 3), 0)

dir.create(file.path(outdir, "salmon"), recursive = TRUE, showWarnings = FALSE)
for (i in seq_len(nrow(samples))) {
  mu <- base * if (samples$condition[i] == "Derived") 2^lfc else 1
  gene_counts <- rnbinom(length(genes), mu = mu, size = 10)
  split1 <- rbinom(length(genes), gene_counts, 0.6)
  reads  <- as.vector(rbind(split1, gene_counts - split1))
  len    <- rep(1500, length(reads))
  tpm    <- reads / len; tpm <- tpm / sum(tpm) * 1e6
  quant  <- data.frame(
    Name = paste0(tx$TXNAME, "|", tx$GENEID, "|-|-|SYN-201|SYN|1500|protein_coding|"),
    Length = len, EffectiveLength = len - 200, TPM = tpm, NumReads = reads
  )
  d <- file.path(outdir, "salmon", paste0(samples$run[i], "_trimmed_quant"))
  dir.create(d, showWarnings = FALSE)
  write.table(quant, file.path(d, "quant.sf"), sep = "\t", quote = FALSE, row.names = FALSE)
}
write.csv(samples, file.path(outdir, "samples.csv"), row.names = FALSE)
write.csv(tx, file.path(outdir, "tx2gene.csv"), row.names = FALSE)
cat("Synthetic data written to", outdir, "\n")

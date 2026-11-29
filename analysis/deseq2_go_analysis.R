# Differential expression (DESeq2) and GO enrichment (clusterProfiler) for
# venetoclax-resistant (I10, "Derived") vs parental ("Parent") HBL-2 cells.
#
# Usage (from the repository root):
#   Rscript analysis/deseq2_go_analysis.R [samples.csv] [salmon_dir] [tx2gene.csv] [outdir]
# Defaults:
#   data/samples.csv  data/salmon  data/reference/tx2gene.gencode.v44.csv  results
#
# Contrast: Derived vs Parent, so a positive log2FoldChange means the gene is
# HIGHER in the resistant cells.

suppressPackageStartupMessages({
  library(tximport)
  library(DESeq2)
  library(apeglm)
  library(pheatmap)
  library(ggplot2)
  library(ggrepel)
  library(dplyr)
  library(AnnotationDbi)
  library(org.Hs.eg.db)
  library(clusterProfiler)   # provides enrichGO (was `library(enrichGO)`, which isn't a package)
  library(enrichplot)
})

args <- commandArgs(trailingOnly = TRUE)
samples_csv <- if (length(args) >= 1) args[1] else "data/samples.csv"
salmon_dir  <- if (length(args) >= 2) args[2] else "data/salmon"
tx2gene_csv <- if (length(args) >= 3) args[3] else "data/reference/tx2gene.gencode.v44.csv"
outdir      <- if (length(args) >= 4) args[4] else "results"

fig_dir   <- file.path(outdir, "figures")
table_dir <- file.path(outdir, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(table_dir, recursive = TRUE, showWarnings = FALSE)

# Genes highlighted in the volcano plot, bar chart and heatmap
key_genes <- c("BCL2", "MCL1", "BCL2A1", "PMAIP1", "TCF4", "IRF5", "IKZF1", "FOXC1")

# ── Import Salmon quantifications ──────────────────────────────────────────
samples <- read.csv(samples_csv, stringsAsFactors = FALSE)
files <- file.path(salmon_dir, paste0(samples$run, "_trimmed_quant"), "quant.sf")
names(files) <- samples$run
missing <- files[!file.exists(files)]
if (length(missing) > 0) stop("Missing Salmon output: ", paste(missing, collapse = ", "))

tx2gene <- read.csv(tx2gene_csv, stringsAsFactors = FALSE)

# GENCODE transcript names carry |-separated fields; ignoreAfterBar keeps the ENST ID
txi <- tximport(files, type = "salmon", tx2gene = tx2gene, ignoreAfterBar = TRUE)

# Parent (sensitive) is the reference level
sample_conditions <- data.frame(
  row.names = samples$run,
  condition = factor(samples$condition, levels = c("Parent", "Derived"))
)

dds <- DESeqDataSetFromTximport(txi, colData = sample_conditions, design = ~condition)
dds <- dds[rowSums(counts(dds)) > 20, ]
dds <- DESeq(dds)

# apeglm log-fold-change shrinkage
res <- lfcShrink(dds, coef = "condition_Derived_vs_Parent", type = "apeglm")

# ── QC plots ───────────────────────────────────────────────────────────────
png(file.path(fig_dir, "ma_plot_shrunken.png"), width = 1600, height = 1000, res = 150)
plotMA(res, ylim = c(-5, 5), main = "MA plot (apeglm-shrunken LFC)")
dev.off()

vsd <- vst(dds, blind = FALSE)
ggsave(file.path(fig_dir, "pca_vst.png"),
       plotPCA(vsd, intgroup = "condition") + theme_minimal(),
       width = 7, height = 5)

# ── Results table ──────────────────────────────────────────────────────────
res_df <- as.data.frame(res)
res_df$gene <- rownames(res_df)
res_df <- res_df %>%
  mutate(
    GeneID = gsub("\\..*", "", gene),   # drop the Ensembl version suffix
    label = case_when(
      !is.na(padj) & padj < 0.05 & log2FoldChange > 1  ~ "Upregulated",
      !is.na(padj) & padj < 0.05 & log2FoldChange < -1 ~ "Downregulated",
      TRUE ~ "Not Significant"
    ),
    Significance = ifelse(label == "Not Significant", "Not Significant", "Significant")
  ) %>%
  arrange(padj)

res_df$gene_name <- mapIds(org.Hs.eg.db, keys = res_df$GeneID,
                           column = "SYMBOL", keytype = "ENSEMBL", multiVals = "first")

write.csv(res_df, file.path(table_dir, "deseq2_results_Derived_vs_Parent.csv"), row.names = FALSE)

# Number of up/down-regulated genes (was split(), which needs a grouping factor)
logfold_summary <- res_df %>%
  group_by(label) %>%
  summarise(
    mean_fold = mean(log2FoldChange),
    max_fold  = max(log2FoldChange),
    min_fold  = min(log2FoldChange),
    count     = n(),
    .groups = "drop"
  )
print(logfold_summary)
write.csv(logfold_summary, file.path(table_dir, "de_gene_counts.csv"), row.names = FALSE)

# ── Volcano plots ──────────────────────────────────────────────────────────
volcano_plot <- ggplot(res_df, aes(x = log2FoldChange, y = -log10(padj), color = label)) +
  geom_point(alpha = 0.8) +
  scale_color_manual(values = c("Upregulated" = "red", "Downregulated" = "blue",
                                "Not Significant" = "gray")) +
  geom_text_repel(data = res_df %>% filter(gene_name %in% key_genes),
                  aes(label = gene_name), size = 4, vjust = 1.5) +
  labs(title = "Volcano Plot Highlighting Key Genes",
       x = "Log2 Fold Change (Derived vs Parent)",
       y = "-Log10 Adjusted P-Value") +
  theme_minimal() +
  theme(legend.title = element_blank()) +
  geom_hline(yintercept = -log10(0.05), linetype = "dashed", color = "black")
ggsave(file.path(fig_dir, "volcano_key_genes.png"), volcano_plot, width = 10, height = 5)

volcano_top10 <- ggplot(res_df, aes(x = log2FoldChange, y = -log10(pvalue), color = Significance)) +
  geom_point(alpha = 0.2, size = 2) +
  geom_text_repel(data = res_df %>% filter(Significance == "Significant") %>% slice(1:10),
                  aes(label = gene_name), size = 3, vjust = 1.5) +
  labs(title = "Volcano plot (raw p-values), top 10 genes by padj",
       x = "Log2 Fold Change (Derived vs Parent)", y = "-Log10 P-Value") +
  theme_minimal()
ggsave(file.path(fig_dir, "volcano_top10_raw_pvalue.png"), volcano_top10, width = 10, height = 5)

# ── Enhanced MA plot ───────────────────────────────────────────────────────
ma_plot <- ggplot(res_df, aes(x = baseMean, y = log2FoldChange, color = Significance)) +
  geom_point(alpha = 0.4, size = 1.5) +
  scale_x_log10() +
  scale_color_manual(values = c("Not Significant" = "gray", "Significant" = "blue")) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "black") +
  geom_text_repel(data = res_df %>% filter(gene_name %in% key_genes),
                  aes(label = gene_name), size = 3) +
  labs(title = "MA Plot", x = "Mean of Normalized Counts (log scale)",
       y = "Log2 Fold Change (Derived vs Parent)", color = "Gene Expression") +
  theme_minimal() +
  theme(legend.position = "top")
ggsave(file.path(fig_dir, "ma_plot_key_genes.png"), ma_plot, width = 9, height = 6)

# ── Key-gene expression (bar chart + heatmap) ──────────────────────────────
# The code for these two figures wasn't in the original script; this rebuilds them
# from DESeq2 size-factor-normalised counts.
norm_counts <- counts(dds, normalized = TRUE)
key_rows <- res_df %>% filter(gene_name %in% key_genes) %>% distinct(gene_name, .keep_all = TRUE)
if (nrow(key_rows) > 0) {
  key_mat <- norm_counts[key_rows$gene, , drop = FALSE]
  rownames(key_mat) <- key_rows$gene_name

  key_long <- data.frame(
    gene   = rep(rownames(key_mat), times = ncol(key_mat)),
    sample = rep(colnames(key_mat), each = nrow(key_mat)),
    count  = as.vector(key_mat)
  )
  bar <- ggplot(key_long, aes(x = sample, y = count, fill = gene)) +
    geom_col(position = "dodge") +
    labs(title = "Normalized Expression of Key Genes", x = "Samples",
         y = "Normalized Counts", fill = "Gene Symbol") +
    theme_minimal()
  ggsave(file.path(fig_dir, "key_genes_normalized_counts.png"), bar, width = 10, height = 5)

  pheatmap(log2(key_mat + 1), main = "Heatmap of Key Genes",
           filename = file.path(fig_dir, "key_genes_heatmap.png"), width = 9, height = 4)
}

# ── GO enrichment (Biological Process) ─────────────────────────────────────
significant_genes <- res_df %>%
  filter(!is.na(padj), padj < 0.05, abs(log2FoldChange) > 1) %>%
  pull(GeneID)

go_results <- enrichGO(
  gene          = significant_genes,
  OrgDb         = org.Hs.eg.db,
  keyType       = "ENSEMBL",
  ont           = "BP",
  pAdjustMethod = "BH",
  pvalueCutoff  = 0.05,
  readable      = TRUE
)

if (!is.null(go_results) && nrow(as.data.frame(go_results)) > 0) {
  write.csv(as.data.frame(go_results), file.path(table_dir, "go_bp_enrichment.csv"), row.names = FALSE)
  ggsave(file.path(fig_dir, "go_bp_dotplot.png"),
         dotplot(go_results, showCategory = 10) + ggtitle("GO Enrichment Analysis: Biological Processes"),
         width = 9, height = 5)
  ggsave(file.path(fig_dir, "go_bp_barplot.png"),
         barplot(go_results, showCategory = 10) + ggtitle("Top Enriched GO Terms"),
         width = 9, height = 5)
  ggsave(file.path(fig_dir, "go_bp_cnetplot.png"),
         cnetplot(go_results, showCategory = 5) + ggtitle("GO Term Network"),
         width = 14, height = 9)
  if (nrow(as.data.frame(go_results)) >= 2) {
    ggsave(file.path(fig_dir, "go_bp_emapplot.png"),
           emapplot(pairwise_termsim(go_results)) + ggtitle("Enrichment Map of GO Terms"),
           width = 10, height = 8)
  }
} else {
  message("No GO-BP terms passed the cut-off; GO plots skipped.")
}

writeLines(capture.output(sessionInfo()), file.path(outdir, "sessionInfo.txt"))
cat("Done. Figures in", fig_dir, "and tables in", table_dir, "\n")

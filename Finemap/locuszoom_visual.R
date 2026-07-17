#!/usr/bin/env Rscript
library(tidyverse)
library(glue)
library(plotgardener)
library(grid)
library(jsonlite)
library(TxDb.Hsapiens.UCSC.hg38.knownGene)
library(org.Hs.eg.db)
library(AnnotationDbi)
library(GenomicFeatures)

base_dir <- path.expand("~/workspace/rw-migration-aou-rw-61026167")
locus_dir <- file.path(base_dir, "GWAS_output/T2D/locus_zoom")
finemap_dir <- file.path(base_dir, "GWAS_scripts/Finemap")
result_dir <- file.path(finemap_dir, "results")
input_dir <- file.path(result_dir, "sushie_inputs")
zoom_dir <- file.path(finemap_dir, "zoomlocus")

chr_num <- 16
chr <- paste0("chr", chr_num)
assembly_name <- "hg38"

gwas_files <- c(
  EUR = file.path(locus_dir, "gwas_chr16_eur_data.tsv"),
  AFR = file.path(locus_dir, "gwas_chr16_afr_data.tsv"),
  AMR = file.path(locus_dir, "gwas_chr16_amr_data.tsv")
)

sushie_gwas_files <- c(
  EUR = file.path(input_dir, "t2d_chr16_eur_sushie.gwas.tsv"),
  AFR = file.path(input_dir, "t2d_chr16_afr_sushie.gwas.tsv"),
  AMR = file.path(input_dir, "t2d_chr16_amr_sushie.gwas.tsv")
)

sushie_prefix <- file.path(result_dir, "t2d_chr16_zoom.sushie")
cs_file <- if (file.exists(paste0(sushie_prefix, ".cs.tsv"))) {
  paste0(sushie_prefix, ".cs.tsv")
} else if (file.exists(paste0(sushie_prefix, ".cs.tsv.gz"))) {
  paste0(sushie_prefix, ".cs.tsv.gz")
} else {
  stop("Cannot find SuShiE CS file: ", paste0(sushie_prefix, ".cs.tsv[.gz]"))
}

rsid_cache_file <- file.path(zoom_dir, "chr16_top_cs_rsid_map.tsv")
out_png <- file.path(result_dir, "t2d_chr16_sushie_locus_plot.png")

dir.create(result_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(zoom_dir, recursive = TRUE, showWarnings = FALSE)

quiet_pg <- function(expr) {
  invisible(capture.output(force(expr)))
}

read_locus_gwas <- function(file, ancestry) {
  x <- read_tsv(file, show_col_types = FALSE)
  
  pos_col <- if ("POS" %in% names(x)) "POS" else if ("pos" %in% names(x)) "pos" else stop("No POS/pos column in ", file)
  p_col <- if ("P" %in% names(x)) "P" else if ("pval" %in% names(x)) "pval" else stop("No P/pval column in ", file)
  
  x %>%
    transmute(
      ancestry = ancestry,
      chrom = paste0("chr", chr_num),
      pos = as.integer(.data[[pos_col]]),
      pval = as.numeric(.data[[p_col]]),
      logp = -log10(pmax(pval, .Machine$double.xmin))
    ) %>%
    filter(is.finite(pos), is.finite(logp)) %>%
    distinct(pos, .keep_all = TRUE) %>%
    arrange(pos)
}

read_sushie_gwas <- function(file, ancestry) {
  read_tsv(file, show_col_types = FALSE) %>%
    transmute(
      ancestry = ancestry,
      chrom = paste0("chr", as.integer(chrom)),
      snp = as.character(snp),
      pos = as.integer(pos),
      z = as.numeric(z),
      pval = 2 * pnorm(abs(z), lower.tail = FALSE),
      logp = -log10(pmax(pval, .Machine$double.xmin))
    ) %>%
    filter(chrom == chr, is.finite(pos), is.finite(logp)) %>%
    distinct(snp, .keep_all = TRUE) %>%
    arrange(pos)
}

gwas_bg_df <- imap_dfr(gwas_files, read_locus_gwas)
sushie_gwas_df <- imap_dfr(sushie_gwas_files, read_sushie_gwas)

cs_df <- read_tsv(cs_file, show_col_types = FALSE) %>%
  transmute(
    snp = as.character(snp),
    chrom = paste0("chr", as.integer(chrom)),
    pos = as.integer(pos),
    CSIndex = as.integer(CSIndex),
    pip = as.numeric(pip_all)
  ) %>%
  filter(
    chrom == chr,
    is.finite(pos),
    is.finite(CSIndex),
    is.finite(pip)
  ) %>%
  group_by(snp, chrom, pos) %>%
  summarise(
    CSIndex = min(CSIndex),
    pip = max(pip, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  mutate(cs_label = paste0("CS", CSIndex)) %>%
  arrange(pos)

if (nrow(cs_df) == 0) stop("No SuShiE credible-set variants found in: ", cs_file)

gwas_cs_df <- sushie_gwas_df %>%
  inner_join(cs_df %>% dplyr::select(snp, CSIndex, cs_label, pip), by = "snp")

pip_df <- cs_df %>%
  transmute(
    chrom = chrom,
    pos = pos,
    snp = snp,
    CSIndex = CSIndex,
    cs_label = cs_label,
    pip = pip
  )

top_cs_df <- pip_df %>%
  group_by(CSIndex, cs_label) %>%
  slice_max(order_by = pip, n = 1, with_ties = FALSE) %>%
  ungroup() %>%
  arrange(CSIndex)

query_rsid_one <- function(chr_num, pos) {
  url <- glue(
    "https://rest.ensembl.org/overlap/region/human/{chr_num}:{pos}-{pos}?feature=variation;content-type=application/json"
  )
  
  res <- tryCatch(jsonlite::fromJSON(url), error = function(e) NULL)
  
  if (is.null(res) || length(res) == 0 || !"id" %in% names(res)) return(NA_character_)
  
  ids <- unique(as.character(res$id))
  ids <- ids[grepl("^rs", ids)]
  
  if (length(ids) == 0) NA_character_ else ids[1]
}

if (file.exists(rsid_cache_file)) {
  rsid_cache <- read_tsv(rsid_cache_file, show_col_types = FALSE) %>%
    mutate(pos = as.integer(pos), rsid = as.character(rsid))
} else {
  rsid_cache <- tibble(pos = integer(), rsid = character())
}

need_pos <- setdiff(top_cs_df$pos, rsid_cache$pos)

if (length(need_pos) > 0) {
  new_map <- tibble(
    pos = need_pos,
    rsid = map_chr(need_pos, ~ query_rsid_one(chr_num, .x))
  )
  
  rsid_cache <- bind_rows(rsid_cache, new_map) %>%
    distinct(pos, .keep_all = TRUE)
  
  write_tsv(rsid_cache, rsid_cache_file)
}

top_cs_df <- top_cs_df %>%
  left_join(rsid_cache, by = "pos") %>%
  mutate(label = if_else(!is.na(rsid) & rsid != "", rsid, snp))

chr_start <- max(1L, min(gwas_bg_df$pos, na.rm = TRUE) - 50000L)
chr_end <- max(gwas_bg_df$pos, na.rm = TRUE) + 50000L

cs_levels <- sort(unique(cs_df$CSIndex))

cs_palette_base <- c(
  "#E41A1C", "#377EB8", "#4DAF4A", "#984EA3",
  "#FF7F00", "#A65628", "#F781BF", "#999999"
)

cs_cols <- setNames(
  rep(cs_palette_base, length.out = length(cs_levels)),
  paste0("CS", cs_levels)
)

grey_col <- scales::alpha("grey72", 0.9)
highlight_fill <- scales::alpha("grey45", 0.13)

page_width <- 9
page_height <- 6.6

x0 <- 0.78
plot_width <- 7.65

y_title <- 0.25

h_gwas <- 0.62
gap_gwas <- 0.18
y_gwas <- c(
  EUR = 0.75,
  AFR = 0.75 + h_gwas + gap_gwas,
  AMR = 0.75 + 2 * (h_gwas + gap_gwas)
)

y_pip <- 3.35
h_pip <- 0.78

y_gene <- 4.48
h_gene <- 0.78

y_genome <- 5.48
y_legend <- 6.05

pos_to_x <- function(pos) {
  x0 + (pos - chr_start) / (chr_end - chr_start) * plot_width
}

value_to_y <- function(value, range, y_top, height) {
  y_top + height - (value - range[1]) / (range[2] - range[1]) * height
}

highlight_width_in <- 0.035

png(out_png, width = page_width, height = page_height, units = "in", res = 350)
pageCreate(width = page_width, height = page_height, default.units = "inches")

plotText(
  label = "Chr16 T2D multi-ancestry SuShiE fine-mapping",
  x = page_width / 2,
  y = y_title,
  fontsize = 12,
  fontface = "bold",
  just = "center",
  default.units = "inches"
)

## Grey highlight bands for top-PIP SNP from each CS
for (i in seq_len(nrow(top_cs_df))) {
  x_mid <- pos_to_x(top_cs_df$pos[i])
  x_left <- x_mid - highlight_width_in / 2
  
  for (anc in names(y_gwas)) {
    quiet_pg(plotRect(
      x = x_left,
      y = y_gwas[[anc]],
      width = highlight_width_in,
      height = h_gwas,
      just = c("left", "top"),
      fill = highlight_fill,
      linecolor = NA,
      default.units = "inches"
    ))
  }
  
  quiet_pg(plotRect(
    x = x_left,
    y = y_pip,
    width = highlight_width_in,
    height = h_pip,
    just = c("left", "top"),
    fill = highlight_fill,
    linecolor = NA,
    default.units = "inches"
  ))
}

## GWAS tracks: grey background from ancestry-specific locus files;
## colored CS SNPs from exact SuShiE SNP IDs.
## Use one shared y-axis range and identical tick positions for all ancestries.
gwas_y_upper <- max(
  1,
  max(gwas_bg_df$logp, gwas_cs_df$logp, na.rm = TRUE) * 1.08
)
gwas_y_range <- c(-0.05 * gwas_y_upper, gwas_y_upper)
gwas_y_ticks <- pretty(c(0, gwas_y_upper), n = 3)
gwas_y_ticks <- gwas_y_ticks[
  gwas_y_ticks >= 0 & gwas_y_ticks <= gwas_y_upper
]

for (anc in names(y_gwas)) {
  this_bg <- gwas_bg_df %>% filter(ancestry == anc)
  this_cs_all <- gwas_cs_df %>% filter(ancestry == anc)
  
  y_now <- y_gwas[[anc]]
  
  p_base <- plotManhattan(
    data = this_bg %>%
      transmute(chrom = chrom, pos = pos, p = logp),
    chrom = chr,
    chromstart = chr_start,
    chromend = chr_end,
    trans = "",
    range = gwas_y_range,
    fill = grey_col,
    col = grey_col,
    pch = 20,
    cex = 0.26,
    x = x0,
    y = y_now,
    width = plot_width,
    height = h_gwas,
    default.units = "inches"
  )
  
  for (csi in cs_levels) {
    cs_lab <- paste0("CS", csi)
    
    this_cs <- this_cs_all %>%
      filter(CSIndex == csi)
    
    if (nrow(this_cs) > 0) {
      quiet_pg(plotManhattan(
        data = this_cs %>%
          transmute(chrom = chrom, pos = pos, p = logp),
        chrom = chr,
        chromstart = chr_start,
        chromend = chr_end,
        trans = "",
        range = gwas_y_range,
        fill = cs_cols[[cs_lab]],
        col = cs_cols[[cs_lab]],
        pch = 20,
        cex = 0.42,
        x = x0,
        y = y_now,
        width = plot_width,
        height = h_gwas,
        default.units = "inches"
      ))
    }
  }
  
  annoYaxis(
    plot = p_base,
    at = gwas_y_ticks,
    axisLine = TRUE,
    fontsize = 7
  )
}

plotText(
  label = "-log10(P)",
  x = 0.22,
  y = mean(range(y_gwas)) + h_gwas / 2,
  rot = 90,
  fontsize = 9,
  fontface = "bold",
  just = "center",
  default.units = "inches"
)

## PIP lollipop track
pip_range <- c(0, 1.02)

p_pip <- plotManhattan(
  data = pip_df %>%
    transmute(chrom = chrom, pos = pos, p = pip),
  chrom = chr,
  chromstart = chr_start,
  chromend = chr_end,
  trans = "",
  range = pip_range,
  fill = scales::alpha("#CB181D", 0.001),
  col = scales::alpha("#CB181D", 0.001),
  pch = 20,
  cex = 0.001,
  x = x0,
  y = y_pip,
  width = plot_width,
  height = h_pip,
  default.units = "inches"
)

annoYaxis(
  plot = p_pip,
  at = c(0, 0.5, 1),
  axisLine = TRUE,
  fontsize = 7
)

plotText(
  label = "PIP",
  x = 0.22,
  y = y_pip + h_pip / 2,
  rot = 90,
  fontsize = 9,
  fontface = "bold",
  just = "center",
  default.units = "inches"
)

pip_df_plot <- pip_df %>%
  mutate(
    x_in = pos_to_x(pos),
    y_in = value_to_y(pip, pip_range, y_pip, h_pip)
  )

for (i in seq_len(nrow(pip_df_plot))) {
  quiet_pg(plotSegments(
    x0 = pip_df_plot$x_in[i],
    x1 = pip_df_plot$x_in[i],
    y0 = y_pip + h_pip,
    y1 = pip_df_plot$y_in[i],
    lwd = 0.55,
    col = scales::alpha("#CB181D", 0.70),
    default.units = "inches"
  ))
}

## Draw PIP dots using plotgardener coordinates, not grid.points()
quiet_pg(plotManhattan(
  data = pip_df %>%
    transmute(chrom = chrom, pos = pos, p = pip),
  chrom = chr,
  chromstart = chr_start,
  chromend = chr_end,
  trans = "",
  range = pip_range,
  fill = "#CB181D",
  col = "#CB181D",
  pch = 20,
  cex = 0.48,
  x = x0,
  y = y_pip,
  width = plot_width,
  height = h_pip,
  default.units = "inches"
))

## Label the top-PIP SNP within each credible set, centered above the lollipop dot.
label_df <- top_cs_df %>%
  mutate(
    x_in = pos_to_x(pos),
    y_in = value_to_y(pip, pip_range, y_pip, h_pip),
    y_lab = pmax(y_pip + 0.05, y_in - 0.08)
  )

for (i in seq_len(nrow(label_df))) {
  quiet_pg(plotText(
    label = label_df$label[i],
    x = label_df$x_in[i],
    y = label_df$y_lab[i],
    fontsize = 6.3,
    fontface = "bold",
    fontcolor = cs_cols[[label_df$cs_label[i]]],
    just = "center",
    default.units = "inches"
  ))
}

## Gene model from plotgardener / TxDb
p_gene <- plotGenes(
  assembly = assembly_name,
  chrom = chr,
  chromstart = chr_start,
  chromend = chr_end,
  x = x0,
  y = y_gene,
  width = plot_width,
  height = h_gene,
  fontsize = 8.5,
  default.units = "inches"
)

plotGenomeLabel(
  chrom = chr,
  chromstart = chr_start,
  chromend = chr_end,
  assembly = assembly_name,
  x = x0,
  y = y_genome,
  length = plot_width,
  default.units = "inches",
  fontsize = 9,
  scale = "Mb"
)

plotText(
  label = "Credible set colors:",
  x = x0,
  y = y_legend,
  fontsize = 7,
  just = "left",
  default.units = "inches"
)

if (length(cs_levels) > 0) {
  for (i in seq_along(cs_levels)) {
    lab <- paste0("CS", cs_levels[i])
    plotText(
      label = lab,
      x = x0 + 1.00 + 0.45 * (i - 1),
      y = y_legend,
      fontsize = 7,
      fontcolor = cs_cols[[lab]],
      fontface = "bold",
      just = "left",
      default.units = "inches"
    )
  }
}

pageGuideHide()
dev.off()

cat("Saved plot to:\n", out_png, "\n")
cat("Saved/used rsID cache:\n", rsid_cache_file, "\n")
library(tidyverse)

base_dir <- path.expand("~/workspace/rw-migration-aou-rw-61026167")
finemap_dir <- file.path(base_dir, "GWAS_scripts", "Finemap")
zoom_dir <- file.path(finemap_dir, "zoomlocus")
out_dir <- file.path(finemap_dir, "results", "sushie_inputs")

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

chr <- 16
ancestries <- c("eur", "afr", "amr")

gwas_files <- c(
  eur = file.path(base_dir, "GWAS_output/T2D/eur-output/chr16/t2d_chr16.T2D.glm.logistic.hybrid"),
  afr = file.path(base_dir, "GWAS_output/T2D/afr-output/chr16/t2d_chr16.T2D.glm.logistic.hybrid"),
  amr = file.path(base_dir, "GWAS_output/T2D/amr-output/chr16/t2d_chr16.T2D.glm.logistic.hybrid")
)

vcf_files <- c(
  eur = file.path(zoom_dir, "t2d_chr16_zoom_eur.vcf.gz"),
  afr = file.path(zoom_dir, "t2d_chr16_zoom_afr.vcf.gz"),
  amr = file.path(zoom_dir, "t2d_chr16_zoom_amr.vcf.gz")
)

read_vcf_map <- function(vcf_file) {
  cmd <- paste(
    "zcat", shQuote(vcf_file),
    "| awk 'BEGIN{OFS=\"\\t\"} !/^#/ {print $1,$2,$3,$4,$5}'"
  )
  
  read_tsv(
    pipe(cmd),
    col_names = c("chrom", "pos", "snp", "REF", "ALT"),
    col_types = cols(.default = col_character())
  ) %>%
    mutate(
      chrom = as.character(chrom),
      pos = as.integer(pos),
      REF = toupper(REF),
      ALT = toupper(ALT)
    ) %>%
    filter(snp != ".", !is.na(snp), !is.na(pos)) %>%
    distinct(chrom, pos, REF, ALT, .keep_all = TRUE)
}

make_one_gwas <- function(anc) {
  message("Preparing ", anc)
  
  vmap <- read_vcf_map(vcf_files[[anc]])
  
  gwas <- read_tsv(
    gwas_files[[anc]],
    col_select = all_of(c("#CHROM", "POS", "REF", "ALT", "A1", "OMITTED", "TEST", "OBS_CT", "Z_STAT", "P")),
    show_col_types = FALSE
  ) %>%
    filter(TEST == "ADD") %>%
    transmute(
      chrom = as.character(.data[["#CHROM"]]),
      pos = as.integer(POS),
      REF = toupper(as.character(REF)),
      ALT = toupper(as.character(ALT)),
      A1 = toupper(as.character(A1)),
      A2 = toupper(as.character(OMITTED)),
      N = as.numeric(OBS_CT),
      Z = as.numeric(Z_STAT),
      P = as.numeric(P)
    ) %>%
    filter(
      chrom == as.character(chr),
      REF %in% c("A", "C", "G", "T"),
      ALT %in% c("A", "C", "G", "T"),
      A1 %in% c("A", "C", "G", "T"),
      is.finite(N),
      is.finite(Z),
      is.finite(P),
      P > 0,
      P <= 1
    ) %>%
    inner_join(vmap, by = c("chrom", "pos", "REF", "ALT")) %>%
    mutate(
      z_ref = case_when(
        A1 == REF ~ Z,
        A1 == ALT ~ -Z,
        TRUE ~ NA_real_
      )
    ) %>%
    filter(is.finite(z_ref)) %>%
    transmute(
      chrom = as.integer(chrom),
      snp,
      pos,
      a1 = REF,
      a0 = ALT,
      z = z_ref,
      N
    ) %>%
    distinct(snp, .keep_all = TRUE) %>%
    arrange(pos)
  
  out_gwas <- file.path(out_dir, paste0("t2d_chr16_", anc, "_sushie.gwas.tsv"))
  write_tsv(gwas %>% select(chrom, snp, pos, a1, a0, z), out_gwas)
  
  tibble(
    ancestry = anc,
    gwas_file = out_gwas,
    n_snp = nrow(gwas),
    sample_size = as.integer(round(median(gwas$N, na.rm = TRUE)))
  )
}

summary_df <- map_dfr(ancestries, make_one_gwas)

write_tsv(summary_df, file.path(out_dir, "sushie_input_summary.tsv"))

common_snps <- NULL
for (anc in ancestries) {
  x <- read_tsv(
    file.path(out_dir, paste0("t2d_chr16_", anc, "_sushie.gwas.tsv")),
    show_col_types = FALSE
  )$snp
  
  if (is.null(common_snps)) {
    common_snps <- x
  } else {
    common_snps <- intersect(common_snps, x)
  }
}

cat("SuShiE input summary:\n")
print(summary_df)
cat("Common SNPs across EUR/AFR/AMR GWAS files:", length(common_snps), "\n")
cat("Wrote inputs to:", out_dir, "\n")
library(tidyverse)
library(glue)

base_dir <- path.expand(
  "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D"
)

read_gwas <- function(input_dir) {
  files <- glue(
    "{input_dir}/chr{1:22}/t2d_chr{1:22}.T2D.glm.logistic.hybrid"
  )
  
  map_dfr(files, ~ read_tsv(
    .x,
    col_select = c(`#CHROM`, POS, ID, A1, P, TEST),
    show_col_types = FALSE
  )) %>%
    transmute(
      chr = as.integer(`#CHROM`),
      pos = as.numeric(POS),
      ID,
      A1,
      pval = as.numeric(P),
      TEST
    ) %>%
    filter(
      TEST == "ADD",
      chr %in% 1:22,
      !is.na(pos),
      !is.na(pval),
      pval > 0,
      pval <= 5e-8
    ) %>%
    filter(
      !(chr == 6 & pos >= 25e6 & pos <= 34e6)
    )
}

select_lead_snps <- function(gwas, distance = 20000) {
  gwas %>%
    arrange(pval) %>%
    group_by(chr) %>%
    group_modify(~ {
      selected_positions <- numeric()
      keep <- logical(nrow(.x))
      
      for (i in seq_len(nrow(.x))) {
        if (
          length(selected_positions) == 0 ||
          all(abs(.x$pos[i] - selected_positions) > distance)
        ) {
          keep[i] <- TRUE
          selected_positions <- c(
            selected_positions,
            .x$pos[i]
          )
        }
      }
      
      .x[keep, ]
    }) %>%
    ungroup() %>%
    arrange(chr, pos)
}

gwas_eur <- read_gwas(file.path(base_dir, "eur-output"))
gwas_afr <- read_gwas(file.path(base_dir, "afr-output"))
gwas_amr <- read_gwas(file.path(base_dir, "amr-output"))

lead_snps_eur <- select_lead_snps(gwas_eur)
lead_snps_afr <- select_lead_snps(gwas_afr)
lead_snps_amr <- select_lead_snps(gwas_amr)

lead_snp_counts <- tibble(
  ancestry = c("EUR", "AFR", "AMR"),
  n_significant_after_mhc_removal = c(
    nrow(gwas_eur),
    nrow(gwas_afr),
    nrow(gwas_amr)
  ),
  n_lead_snps_after_pruning = c(
    nrow(lead_snps_eur),
    nrow(lead_snps_afr),
    nrow(lead_snps_amr)
  )
)

print(lead_snp_counts)

output_dir <- file.path(base_dir, "significant_hits")
dir.create(output_dir,recursive = TRUE,showWarnings = FALSE)

write_tsv(
  lead_snps_eur, file.path(output_dir, "t2d_EUR_significant_hits.tsv")
)

write_tsv(
  lead_snps_afr, file.path(output_dir, "t2d_AFR_significant_hits.tsv")
)

write_tsv(
  lead_snps_amr, file.path(output_dir, "t2d_AMR_significant_hits.tsv")
)
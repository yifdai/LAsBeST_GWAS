library(tidyverse)
library(TwoSampleMR)

input_dir <- path.expand(
  "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/significant_hits"
)

ancestry <- "EUR"

exposure_file <- file.path(
  input_dir,
  glue("t2d_{ancestry}_mr_instruments.tsv")
)

exposure_data <- read_tsv(
  exposure_file,
  show_col_types = FALSE
) %>%
  mutate(
    phenotype = glue("T2D_{ancestry}")
  )

exposure_data <- TwoSampleMR::format_data(
  exposure_data,
  type = "exposure",
  snp_col = "rsid",
  beta_col = "beta",
  se_col = "se",
  effect_allele_col = "effect_allele",
  other_allele_col = "other_allele",
  eaf_col = "eaf",
  pval_col = "pval",
  phenotype_col = "phenotype"
)

outcome_ids <- c(
  "replace_with_opengwas_outcome_id"
)

outcome_data <- TwoSampleMR::extract_outcome_data(
  snps = exposure_data$SNP,
  outcomes = outcome_ids
)

harmonised_data <- TwoSampleMR::harmonise_data(
  exposure_dat = exposure_data,
  outcome_dat = outcome_data
)

mr_results <- TwoSampleMR::mr(
  harmonised_data
)

write_tsv(
  mr_results,
  file.path(
    input_dir,
    glue("t2d_{ancestry}_mr_results.tsv")
  )
)
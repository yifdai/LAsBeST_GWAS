library(tidyverse)
library(glue)

gwas_dir <- path.expand("~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/eur-output")
ldsc_dir <- path.expand("~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/ldsc")
out_dir <- file.path(ldsc_dir, "sumstats")
ldscore_dir <- file.path(ldsc_dir, "ref", "eur_w_ld_chr")
hm3_file <- file.path(ldsc_dir, "ref", "w_hm3.snplist")

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

gwas_files <- glue("{gwas_dir}/chr{1:22}/t2d_chr{1:22}.T2D.glm.logistic.hybrid")
ldscore_files <- glue("{ldscore_dir}/{1:22}.l2.ldscore.gz")
lift_dir <- file.path(ldsc_dir, "ref", "liftover")
dir.create(lift_dir, recursive = TRUE, showWarnings = FALSE)

chain_file <- file.path(lift_dir, "hg38ToHg19.over.chain.gz")
liftover_bin <- "/tmp/liftOver"
system2("chmod", c("+x", liftover_bin))

ld_map <- map_dfr(ldscore_files, function(f) {
  read_tsv(f, show_col_types = FALSE) %>%
    transmute(
      chr19 = as.integer(CHR),
      pos19 = as.numeric(BP),
      SNP = as.character(SNP)
    )
}) %>%
  distinct(chr19, pos19, .keep_all = TRUE)

cat("LD-score CHR/BP map rows:", nrow(ld_map), "\n")

ss_raw <- map_dfr(gwas_files, function(f) {
  read_tsv(
    f,
    col_select = all_of(c("#CHROM", "POS", "A1", "OMITTED", "TEST", "OBS_CT", "Z_STAT", "P")),
    show_col_types = FALSE
  ) %>%
    filter(TEST == "ADD") %>%
    transmute(
      chr38 = as.integer(.data[["#CHROM"]]),
      pos38 = as.numeric(POS),
      A1 = toupper(as.character(A1)),
      A2 = toupper(as.character(OMITTED)),
      N = as.numeric(OBS_CT),
      Z = as.numeric(Z_STAT),
      P = as.numeric(P)
    )
}) %>%
  filter(
    chr38 %in% 1:22,
    A1 %in% c("A", "C", "G", "T"),
    A2 %in% c("A", "C", "G", "T"),
    A1 != A2,
    is.finite(N), N > 0,
    is.finite(Z),
    is.finite(P), P > 0, P <= 1
  ) %>%
  mutate(row_id = row_number())

cat("Raw filtered GWAS ADD rows:", nrow(ss_raw), "\n")

## LiftOver hg38 -> hg19
bed_in <- file.path(out_dir, "t2d_eur_hg38_for_liftover.bed")
bed_out <- file.path(out_dir, "t2d_eur_hg19_lifted.bed")
bed_unmapped <- file.path(out_dir, "t2d_eur_hg38_unmapped.bed")

ss_raw %>%
  transmute(
    chrom = paste0("chr", chr38),
    start = as.integer(pos38) - 1L,
    end = as.integer(pos38),
    row_id = row_id
  ) %>%
  write_tsv(bed_in, col_names = FALSE)

status <- system2(
  liftover_bin,
  args = c(bed_in, chain_file, bed_out, bed_unmapped)
)

lifted <- read_tsv(
  bed_out,
  col_names = c("chrom19", "start19", "end19", "row_id"),
  show_col_types = FALSE
) %>%
  mutate(
    chr19 = as.integer(str_remove(chrom19, "^chr")),
    pos19 = as.numeric(start19) + 1,
    width = as.numeric(end19) - as.numeric(start19)
  ) %>%
  filter(chr19 %in% 1:22, width == 1) %>%
  add_count(row_id, name = "n_lift") %>%
  filter(n_lift == 1) %>%
  select(row_id, chr19, pos19)

cat("Uniquely lifted one-base variants:", nrow(lifted), "\n")

ss <- ss_raw %>%
  inner_join(lifted, by = "row_id") %>%
  inner_join(ld_map, by = c("chr19", "pos19")) %>%
  transmute(
    SNP,
    A1,
    A2,
    N,
    Z,
    P
  ) %>%
  distinct(SNP, .keep_all = TRUE)

hm3_first <- readLines(hm3_file, n = 1)

if (grepl("^SNP(\\s|$)", hm3_first)) {
  hm3 <- read_tsv(hm3_file, show_col_types = FALSE)$SNP
} else {
  hm3 <- read_tsv(hm3_file, col_names = FALSE, show_col_types = FALSE)[[1]]
}

out_file <- file.path(out_dir, "t2d_eur_for_ldsc.tsv")

write_tsv(ss, out_file)
system2("gzip", c("-f", out_file))
cat("Wrote:", paste0(out_file, ".gz"), "\n")
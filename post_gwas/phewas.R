library(tidyverse)
library(glue)
library(jsonlite)
library(ieugwasr)

base_dir <- path.expand(
  "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D"
)

input_dir <- file.path(base_dir, "significant_hits")
rsid_cache_file <- file.path(input_dir, "t2d_grch38_rsid_map.tsv")

hit_files <- c(
  EUR = file.path(input_dir, "t2d_EUR_significant_hits.tsv"),
  AFR = file.path(input_dir, "t2d_AFR_significant_hits.tsv"),
  AMR = file.path(input_dir, "t2d_AMR_significant_hits.tsv")
)

get_rsid <- function(chr, pos) {
  url <- glue(
    "https://rest.ensembl.org/overlap/region/human/",
    "{chr}:{pos}-{pos}?",
    "feature=variation;content-type=application/json"
  )
  
  result <- tryCatch(
    fromJSON(url),
    error = function(e) NULL
  )
  
  if (
    is.null(result) ||
    !is.data.frame(result) ||
    !"id" %in% names(result)
  ) {
    return(NA_character_)
  }
  
  rsids <- result$id %>%
    as.character() %>%
    keep(~ str_detect(.x, "^rs[0-9]+$")) %>%
    unique()
  
  if (length(rsids) == 1) rsids else NA_character_
}

hits <- imap_dfr(
  hit_files,
  ~ read_tsv(.x, show_col_types = FALSE) %>%
    mutate(
      ancestry = .y,
      chr = as.integer(chr),
      pos = as.integer(pos)
    )
)

positions <- hits %>%
  distinct(chr, pos)

if (file.exists(rsid_cache_file)) {
  rsid_map <- read_tsv(
    rsid_cache_file,
    show_col_types = FALSE
  )
} else {
  rsid_map <- tibble(
    chr = integer(),
    pos = integer(),
    rsid = character()
  )
}

new_positions <- positions %>%
  anti_join(
    rsid_map,
    by = c("chr", "pos")
  ) %>%
  mutate(
    rsid = map2_chr(chr, pos, get_rsid)
  )

rsid_map <- bind_rows(
  rsid_map,
  new_positions
) %>%
  distinct(chr, pos, .keep_all = TRUE)

write_tsv(
  rsid_map,
  rsid_cache_file
)

annotated_hits <- hits %>%
  left_join(
    rsid_map,
    by = c("chr", "pos")
  ) %>%
  filter(
    str_detect(rsid, "^rs[0-9]+$")
  )

hits_by_ancestry <- split(
  annotated_hits,
  annotated_hits$ancestry
)

iwalk(
  hits_by_ancestry,
  ~ write_tsv(
    .x %>% select(-ancestry),
    file.path(
      input_dir,
      glue("t2d_{.y}_significant_hits_with_rsid.tsv")
    )
  )
)

phewas_results <- imap(
  hits_by_ancestry,
  function(hits, ancestry) {
    ieugwasr::phewas(
      variants = unique(hits$rsid),
      pval = 1e-5
    ) %>%
      mutate(
        ancestry = ancestry,
        p_adjusted_bh = p.adjust(p, method = "BH"),
        .before = 1
      )
  }
)

iwalk(
  phewas_results,
  ~ write_tsv(
    .x,
    file.path(
      input_dir,
      glue("t2d_{.y}_phewas_results.tsv")
    )
  )
)
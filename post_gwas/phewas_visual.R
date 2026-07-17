library(tidyverse)
library(ieugwasr)

output_dir <- path.expand(
  "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/significant_hits/phewas"
)

dir.create(
  output_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

selected_snps <- c(
  "rs62048402"
)

phewas <- ieugwasr::phewas(
  variants = selected_snps,
  pval = 1e-5
) %>%
  filter(
    !str_detect(
      trait,
      regex("diabet", ignore_case = TRUE)
    ),
    !str_detect(trait, "^ENSG[0-9]+$"),
    !str_detect(id, "^eqtl"),
    !is.na(trait),
    !is.na(p)
  ) %>%
  mutate(
    trait_key = str_to_lower(
      str_squish(trait)
    ),
    phenotype_group = case_when(
      str_detect(
        trait_key,
        "body mass|body weight|\\bbmi\\b|obesity|adiposity|body fat|waist|hip circumference"
      ) ~ "Adiposity",
      
      str_detect(
        trait_key,
        "height|sitting height|standing height|body size"
      ) ~ "Body size",
      
      str_detect(
        trait_key,
        "cholesterol|triglyceride|lipoprotein|\\bhdl\\b|\\bldl\\b|lipid"
      ) ~ "Lipids",
      
      str_detect(
        trait_key,
        "blood pressure|hypertension"
      ) ~ "Blood pressure",
      
      str_detect(
        trait_key,
        "glucose|glycated|hba1c|insulin"
      ) ~ "Glycemic traits",
      
      str_detect(
        trait_key,
        "liver|alanine|aspartate|bilirubin|gamma glutamyl"
      ) ~ "Liver",
      
      str_detect(
        trait_key,
        "kidney|renal|creatinine|egfr|cystatin"
      ) ~ "Kidney",
      
      str_detect(
        trait_key,
        "haemoglobin|hemoglobin|platelet|leukocyte|erythrocyte|blood cell"
      ) ~ "Blood",
      
      str_detect(
        trait_key,
        "heart|coronary|cardiovascular|stroke|atrial"
      ) ~ "Cardiovascular",
      
      str_detect(
        trait_key,
        "lung|respiratory|asthma|fvc|fev"
      ) ~ "Respiratory",
      
      str_detect(
        trait_key,
        "depression|anxiety|cognitive|sleep|neurological"
      ) ~ "Neurological",
      
      str_detect(
        trait_key,
        "bone|mineral density|fracture"
      ) ~ "Bone",
      
      str_detect(
        trait_key,
        "metabolic rate|metabolism"
      ) ~ "Metabolism",
      
      TRUE ~ "Other"
    )
  ) %>%
  group_by(rsid, id, trait, trait_key, phenotype_group) %>%
  slice_min(
    order_by = p,
    n = 1,
    with_ties = FALSE
  ) %>%
  ungroup()

choose_phenotypes <- function(
    data,
    snp,
    number
) {
  available <- data %>%
    filter(rsid == snp) %>%
    arrange(p)
  
  selected <- available %>%
    distinct(
      phenotype_group,
      .keep_all = TRUE
    ) %>%
    slice_head(n = number)
  
  if (nrow(selected) < number) {
    additional <- available %>%
      filter(
        !trait_key %in% selected$trait_key
      ) %>%
      slice_head(
        n = number - nrow(selected)
      )
    
    selected <- bind_rows(
      selected,
      additional
    )
  }
  
  selected %>%
    mutate(selected_for = snp)
}

selected_phenotypes <- choose_phenotypes(
  phewas,
  snp = "rs62048402",
  number = 10
) %>%
  distinct(
    trait_key,
    .keep_all = TRUE
  ) %>%
  mutate(
    phenotype_order = row_number()
  )

plot_data <- expand_grid(
  rsid = selected_snps,
  id = selected_phenotypes$id
) %>%
  left_join(
    phewas %>%
      filter(
        id %in% selected_phenotypes$id
      ) %>%
      group_by(rsid, id) %>%
      summarise(
        p = min(p),
        .groups = "drop"
      ),
    by = c("rsid", "id")
  ) %>%
  left_join(
    selected_phenotypes %>%
      select(
        id,
        trait,
        phenotype_group,
        phenotype_order
      ),
    by = "id"
  ) %>%
  mutate(
    neglog10p = -log10(
      pmax(p, .Machine$double.xmin)
    ),
    rsid = factor(
      rsid,
      levels = selected_snps
    ),
    trait = factor(
      trait,
      levels = rev(selected_phenotypes$trait)
    )
  )

p <- ggplot(
  plot_data,
  aes(
    x = rsid,
    y = trait
  )
) +
  geom_point(
    aes(
      color = neglog10p
    ),
    size = 7,
    alpha = 0.8,
    na.rm = TRUE
  ) +
  scale_color_gradient(
    low = "#C9E3F0",
    high = "#E99B8C",
    name = expression(-log[10](P))
  ) +
  scale_y_discrete(
    labels = function(x) {
      str_wrap(x, width = 45)
    }
  ) +
  labs(
    x = "",
    y = ""
  ) +
  theme_classic() +
  theme(
    axis.text.x = element_text(
      size = 11,
      face = "bold"
    ),
    axis.text.y = element_text(
      size = 9
    ),
    axis.ticks = element_blank(),
    legend.position = "right"
  )

write_tsv(
  selected_phenotypes,
  file.path(
    output_dir,
    "selected_rs62048402_diverse_phenotypes.tsv"
  )
)

ggsave(
  file.path(
    output_dir,
    "rs62048402_diverse_phewas_circle_heatmap_transposed.png"
  ),
  p,
  width = 6,
  height = 7.5,
  dpi = 300
)

print(
  selected_phenotypes %>%
    select(
      selected_for,
      phenotype_group,
      trait,
      p
    )
)

print(p)
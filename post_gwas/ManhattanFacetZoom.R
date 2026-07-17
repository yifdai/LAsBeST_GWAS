library(tidyverse)
library(glue)
library(patchwork)


wkdir <- "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/eur-output"

chr_vec <- 16
files <- glue("{wkdir}/chr{chr_vec}/t2d_chr{chr_vec}.T2D.glm.logistic.hybrid")

gwas <- map2_dfr(files, chr_vec, function(f, chr_from_file) {
  read_tsv(
    f,
    col_select = c(`#CHROM`, POS, ID, A1, P, TEST),
    show_col_types = FALSE
  ) %>%
    rename(chr = `#CHROM`) %>%
    mutate(input_chr = chr_from_file)
}) %>%
  mutate(
    chr = as.integer(chr),
    pos = as.numeric(POS),
    pval = as.numeric(P)
  ) %>%
  filter(
    TEST == "ADD",
    chr %in% 1:22,
    !is.na(pos),
    !is.na(pval),
    pval > 0,
    pval <= 1
  ) %>%
  mutate(
    neglog10p = -log10(pval)
  ) %>%
  filter(is.finite(neglog10p))

chr_info <- tibble(chr = 1:22) %>%
  left_join(
    gwas %>%
      group_by(chr) %>%
      summarise(
        chr_len = max(pos, na.rm = TRUE),
        .groups = "drop"
      ),
    by = "chr"
  ) %>%
  filter(!is.na(chr_len)) %>%
  arrange(chr) %>%
  mutate(
    chr_len = as.numeric(chr_len),
    chr_offset = lag(cumsum(chr_len), default = 0),
    chr_start_cum = chr_offset,
    chr_end_cum = chr_offset + chr_len,
    chr_mid = chr_offset + chr_len / 2
  )

gwas_plot <- gwas %>%
  left_join(chr_info, by = "chr") %>%
  mutate(
    pos_cum = as.numeric(pos) + as.numeric(chr_offset),
    chr_group = factor(chr %% 2)
  ) %>%
  filter(
    is.finite(pos_cum),
    is.finite(neglog10p)
  )

gwas_plot %>%
  group_by(chr) %>%
  summarise(
    n = n(),
    min_pos_cum = min(pos_cum),
    max_pos_cum = max(pos_cum),
    .groups = "drop"
  ) %>%
  print(n = Inf)

p <- ggplot(gwas_plot, aes(x = pos_cum, y = neglog10p, color = chr_group)) +
  geom_point(size = 0.25, alpha = 0.8) +
  geom_hline(yintercept = -log10(5e-8), linetype = "dashed") +
  scale_x_continuous(
    breaks = chr_info$chr_mid,
    labels = chr_info$chr,
    expand = expansion(mult = c(0.005, 0.005))
  ) +
  labs(
    x = "",
    y = expression(-log[10](P))
  ) +
  annotate("text", x = 1, y = 40, label = "eur") + 
  theme_classic() +
  theme(
    legend.position = "none",
    axis.text.x = element_text(size = 9),
    axis.text.y = element_text(size = 10),
    axis.title = element_text(size = 12)
  ) + xlim(c(53700000,5400000))


wkdir2 <- "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/afr-output"

files <- glue("{wkdir2}/chr{chr_vec}/t2d_chr{chr_vec}.T2D.glm.logistic.hybrid")

gwas2 <- map2_dfr(files, chr_vec, function(f, chr_from_file) {
  read_tsv(
    f,
    col_select = c(`#CHROM`, POS, ID, A1, P, TEST),
    show_col_types = FALSE
  ) %>%
    rename(chr = `#CHROM`) %>%
    mutate(input_chr = chr_from_file)
}) %>%
  mutate(
    chr = as.integer(chr),
    pos = as.numeric(POS),
    pval = as.numeric(P)
  ) %>%
  filter(
    TEST == "ADD",
    chr %in% 1:22,
    !is.na(pos),
    !is.na(pval),
    pval > 0,
    pval <= 1
  ) %>%
  mutate(
    neglog10p = -log10(pval)
  ) %>%
  filter(is.finite(neglog10p))

chr_info2 <- tibble(chr = 1:22) %>%
  left_join(
    gwas2 %>%
      group_by(chr) %>%
      summarise(
        chr_len = max(pos, na.rm = TRUE),
        .groups = "drop"
      ),
    by = "chr"
  ) %>%
  filter(!is.na(chr_len)) %>%
  arrange(chr) %>%
  mutate(
    chr_len = as.numeric(chr_len),
    chr_offset = lag(cumsum(chr_len), default = 0),
    chr_start_cum = chr_offset,
    chr_end_cum = chr_offset + chr_len,
    chr_mid = chr_offset + chr_len / 2
  )

gwas_plot2 <- gwas2 %>%
  left_join(chr_info2, by = "chr") %>%
  mutate(
    pos_cum = as.numeric(pos) + as.numeric(chr_offset),
    chr_group = factor(chr %% 2)
  ) %>%
  filter(
    is.finite(pos_cum),
    is.finite(neglog10p)
  )

gwas_plot2 %>%
  group_by(chr) %>%
  summarise(
    n = n(),
    min_pos_cum = min(pos_cum),
    max_pos_cum = max(pos_cum),
    .groups = "drop"
  ) %>%
  print(n = Inf)

p2 <- ggplot(gwas_plot2, aes(x = pos_cum, y = neglog10p, color = chr_group)) +
  geom_point(size = 0.25, alpha = 0.8) +
  geom_hline(yintercept = -log10(5e-8), linetype = "dashed") +
  scale_x_continuous(
    breaks = chr_info$chr_mid,
    labels = chr_info$chr,
    expand = expansion(mult = c(0.005, 0.005))
  ) +
  labs(
    x = "",
    y = expression(-log[10](P))
  ) +
  annotate("text", x = 1, y = 20, label = "afr") +
  theme_classic() +
  theme(
    legend.position = "none",
    axis.text.x = element_text(size = 9),
    axis.text.y = element_text(size = 10),
    axis.title = element_text(size = 12)
  ) + xlim(c(53700000,5400000))


wkdir3 <- "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/amr-output"

files <- glue("{wkdir3}/chr{chr_vec}/t2d_chr{chr_vec}.T2D.glm.logistic.hybrid")

gwas3 <- map2_dfr(files, chr_vec, function(f, chr_from_file) {
  read_tsv(
    f,
    col_select = c(`#CHROM`, POS, ID, A1, P, TEST),
    show_col_types = FALSE
  ) %>%
    rename(chr = `#CHROM`) %>%
    mutate(input_chr = chr_from_file)
}) %>%
  mutate(
    chr = as.integer(chr),
    pos = as.numeric(POS),
    pval = as.numeric(P)
  ) %>%
  filter(
    TEST == "ADD",
    chr %in% 1:22,
    !is.na(pos),
    !is.na(pval),
    pval > 0,
    pval <= 1
  ) %>%
  mutate(
    neglog10p = -log10(pval)
  ) %>%
  filter(is.finite(neglog10p))

chr_info3 <- tibble(chr = 1:22) %>%
  left_join(
    gwas3 %>%
      group_by(chr) %>%
      summarise(
        chr_len = max(pos, na.rm = TRUE),
        .groups = "drop"
      ),
    by = "chr"
  ) %>%
  filter(!is.na(chr_len)) %>%
  arrange(chr) %>%
  mutate(
    chr_len = as.numeric(chr_len),
    chr_offset = lag(cumsum(chr_len), default = 0),
    chr_start_cum = chr_offset,
    chr_end_cum = chr_offset + chr_len,
    chr_mid = chr_offset + chr_len / 2
  )

gwas_plot3 <- gwas3 %>%
  left_join(chr_info3, by = "chr") %>%
  mutate(
    pos_cum = as.numeric(pos) + as.numeric(chr_offset),
    chr_group = factor(chr %% 2)
  ) %>%
  filter(
    is.finite(pos_cum),
    is.finite(neglog10p)
  )

gwas_plot3 %>%
  group_by(chr) %>%
  summarise(
    n = n(),
    min_pos_cum = min(pos_cum),
    max_pos_cum = max(pos_cum),
    .groups = "drop"
  ) %>%
  print(n = Inf)

p3 <- ggplot(gwas_plot3, aes(x = pos_cum, y = neglog10p, color = chr_group)) +
  geom_point(size = 0.25, alpha = 0.8) +
  geom_hline(yintercept = -log10(5e-8), linetype = "dashed") +
  scale_x_continuous(
    breaks = chr_info$chr_mid,
    labels = chr_info$chr,
    expand = expansion(mult = c(0.005, 0.005))
  ) +
  labs(
    x = "Chromosome",
    y = expression(-log[10](P))
  ) +
  annotate("text", x = 1, y = 15, label = "amr") +
  theme_classic() +
  theme(
    legend.position = "none",
    axis.text.x = element_text(size = 9),
    axis.text.y = element_text(size = 10),
    axis.title = element_text(size = 12)
  ) + xlim(c(53700000,5400000))

out_png <- "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/overall/t2d_manhattan_facet_zoom.png"
dir.create(dirname(out_png), recursive = TRUE, showWarnings = FALSE)

faceted <- p / p2 / p3

ggsave(out_png, faceted, width = 10, height = 6, dpi = 300)

library(tidyverse)
library(glue)

wkdiramr <- "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/amr-output"
wkdirafr <- "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/afr-output"
wkdireur <- "~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/eur-output"
out_png <- glue("~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/overall/t2d_combined_qqplot_lambda_gc.png")

dir.create(dirname(out_png), recursive = TRUE, showWarnings = FALSE)

chr_vec <- 1:22

amrfiles <- glue("{wkdiramr}/chr{chr_vec}/t2d_chr{chr_vec}.T2D.glm.logistic.hybrid")
afrfiles <- glue("{wkdirafr}/chr{chr_vec}/t2d_chr{chr_vec}.T2D.glm.logistic.hybrid")
eurfiles <- glue("{wkdireur}/chr{chr_vec}/t2d_chr{chr_vec}.T2D.glm.logistic.hybrid")

##AMR

amrgwas <- map_dfr(amrfiles, function(f) {
  read_tsv(f, col_select = c(`#CHROM`, POS, ID, A1, P, TEST),  show_col_types = FALSE) %>%
    rename(chr = `#CHROM`)}
  ) %>%
  mutate(
    chr = as.integer(chr),
    pos = as.integer(POS)
  )

amr_lambda_gc <- amrgwas %>%
  summarise(
    amr_lambda_gc = median(qchisq(1 - P, df = 1), na.rm = TRUE) / qchisq(0.5, df = 1)
  ) %>%
  pull(amr_lambda_gc)

amr_qq_df <- amrgwas %>%
  arrange(P) %>%
  mutate(
    rank = row_number(),
    n = n(),
    expected_p = (rank - 0.5) / n,
    expected = -log10(expected_p),
    observed = -log10(P),
    ancestry = "AMR"
  )

##AFR

afrgwas <- map_dfr(afrfiles, function(f) {
  read_tsv(f, col_select = c(`#CHROM`, POS, ID, A1, P, TEST),  show_col_types = FALSE) %>%
    rename(chr = `#CHROM`)}
) %>%
  mutate(
    chr = as.integer(chr),
    pos = as.integer(POS)
  )

afr_lambda_gc <- afrgwas %>%
  summarise(
    afr_lambda_gc = median(qchisq(1 - P, df = 1), na.rm = TRUE) / qchisq(0.5, df = 1)
  ) %>%
  pull(afr_lambda_gc)

afr_qq_df <- afrgwas %>%
  arrange(P) %>%
  mutate(
    rank = row_number(),
    n = n(),
    expected_p = (rank - 0.5) / n,
    expected = -log10(expected_p),
    observed = -log10(P),
    ancestry="AFR"
  )

##EUR

eurgwas <- map_dfr(eurfiles, function(f) {
  read_tsv(f, col_select = c(`#CHROM`, POS, ID, A1, P, TEST),  show_col_types = FALSE) %>%
    rename(chr = `#CHROM`)}
) %>%
  mutate(
    chr = as.integer(chr),
    pos = as.integer(POS)
  )

eur_lambda_gc <- eurgwas %>%
  summarise(
    eur_lambda_gc = median(qchisq(1 - P, df = 1), na.rm = TRUE) / qchisq(0.5, df = 1)
  ) %>%
  pull(eur_lambda_gc)

eur_qq_df <- eurgwas %>%
  arrange(P) %>%
  mutate(
    rank = row_number(),
    n = n(),
    expected_p = (rank - 0.5) / n,
    expected = -log10(expected_p),
    observed = -log10(P),
    ancestry="EUR"
  )

##combine dataframes into one qq_df

combined_qq_df <- rbind(eur_qq_df,afr_qq_df,amr_qq_df)

x_max <- ceiling(max(combined_qq_df$expected, na.rm = TRUE))
y_max <- 15

##plot

p <- ggplot(combined_qq_df, aes(x = expected, y = observed,color=ancestry)) +
  geom_point(size = 0.35, alpha = 0.55) +
  geom_abline(slope = 1, intercept = 0, color = "black", linewidth = 0.5) +
  coord_cartesian(
    xlim = c(0, x_max),
    ylim = c(0, y_max)
  ) +
  labs(
    title = "Q-Q Plot of GWAS P-values by Ancestry",
    subtitle = glue("AFR Lambda GC = {round(afr_lambda_gc, 3)}, AMR Lambda GC = {round(amr_lambda_gc, 3)}, EUR Lambda GC = {round(eur_lambda_gc, 3)}"),
    x = expression(Expected~~-log[10](P)),
    y = expression(Observed~~-log[10](P)),
    color = "Ancestry"
  ) +
  theme_classic() +
  theme(
    plot.title = element_text(size = 20, face = "bold"),
    plot.subtitle = element_text(size = 10),
    axis.text = element_text(size = 12),
    axis.title = element_text(size = 14),
    legend.position = "top",
    legend.title = element_text(size=12),
    legend.text = element_text(size=10)
  ) +  guides(color = guide_legend(override.aes = list(size = 8)))

ggsave(out_png, p, width = 6, height = 6, dpi = 400)

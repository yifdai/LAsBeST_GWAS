library(tidyverse)
library(glue)

base_dir <- path.expand("~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/ldsc")
sumstats_file <- file.path(base_dir, "sumstats", "t2d_eur.sumstats.gz")
ldscore_dir <- file.path(base_dir, "ref", "eur_w_ld_chr")
ldsc_log <- file.path(base_dir, "results", "t2d_eur_ldsc.log")
out_png <- file.path(base_dir, "results", "t2d_eur_ldscore_vs_chisq.png")

ldsc_intercept <- 1.0379
mean_chi2 <- 1.3128

ss <- read_tsv(sumstats_file, show_col_types = FALSE) %>%
  transmute(
    SNP = as.character(SNP),
    chisq = as.numeric(Z)^2
  ) %>%
  filter(is.finite(chisq))

ld_files <- glue("{ldscore_dir}/{1:22}.l2.ldscore.gz")

ld <- map_dfr(ld_files, function(f) {
  read_tsv(f, col_select = c(SNP, L2), show_col_types = FALSE) %>%
    transmute(
      SNP = as.character(SNP),
      L2 = as.numeric(L2)
    )
})

dat <- ss %>%
  inner_join(ld, by = "SNP") %>%
  filter(is.finite(L2), is.finite(chisq))

## derive plotting slope from LDSC intercept + LDSC mean chi-square
mean_ld <- mean(dat$L2, na.rm = TRUE)
ldsc_slope <- (mean_chi2 - ldsc_intercept) / mean_ld
n_bins <- 50

plot_df <- dat %>%
  mutate(bin = ntile(L2, n_bins)) %>%
  group_by(bin) %>%
  summarise(
    mean_ld = mean(L2, na.rm = TRUE),
    mean_chisq = mean(chisq, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  arrange(mean_ld)

## line drawn directly from intercept + slope
line_df <- tibble(
  x = c(0, max(plot_df$mean_ld, na.rm = TRUE) * 1.05),
  y = ldsc_intercept + ldsc_slope * x
)

## plot
p <- ggplot(plot_df, aes(x = mean_ld, y = mean_chisq)) +
  geom_line(
    data = line_df,
    aes(x = x, y = y),
    inherit.aes = FALSE,
    color = "black",
    linewidth = 0.8
  ) +
  geom_point(
    color = "#78A9CE",
    size = 2.0
  ) +
  scale_x_continuous() +
  scale_y_continuous() +
  labs(
    x = "Mean LD score",
    y = expression("Mean " * chi^2)
  ) +
  theme_classic()

ggsave(out_png, p, width = 5.2, height = 4.8, dpi = 400)

cat("Saved plot to:\n", out_png, "\n")
colnames(gwas_plot)

gwaschr16 <- gwas_plot %>% 
  filter(chr == "16") %>% 
  filter(pval < 0.05/1000000) 

gwaschr16$chrposA1 <- paste(gwaschr16$chr, gwaschr16$POS, gwaschr16$A1, sep = "-")

mean(gwaschr16$pos)

max <- max(gwaschr16$pos) + 250000 
min <- min(gwaschr16$pos) - 250000 

gwaschr16_eur <- gwas_plot %>% 
  filter(chr == "16") %>% 
  filter(pos %in% c(min:max))  

gwaschr16_afr <- gwas_plot2 %>% 
  filter(chr == "16") %>% 
  filter(pos %in% c(min:max))

gwaschr16_amr <- gwas_plot3 %>% 
  filter(chr == "16") %>% 
  filter(pos %in% c(min:max))

gwaschr16_eur$chrposA1 <- paste(gwaschr16_eur$chr, gwaschr16_eur$POS, gwaschr16_eur$A1, sep = "-")

gwaschr16_afr$chrposA1 <- paste(gwaschr16_afr$chr, gwaschr16_afr$POS, gwaschr16_afr$A1, sep = "-")

gwaschr16_amr$chrposA1 <- paste(gwaschr16_amr$chr, gwaschr16_amr$POS, gwaschr16_amr$A1, sep = "-")


common_ids <- Reduce(intersect, list(gwaschr16_eur$chrposA1, gwaschr16_afr$chrposA1, gwaschr16_amr$chrposA1))

gwas_chr16_eur_data <- gwaschr16_eur %>% filter(chrposA1 %in% common_ids)
gwas_chr16_afr_data <- gwaschr16_afr %>% filter(chrposA1 %in% common_ids)
gwas_chr16_amr_data <- gwaschr16_amr %>% filter(chrposA1 %in% common_ids)


# checking that the significant ones are included 
common_ids_check <- Reduce(intersect, list(common_ids, gwaschr16$chrposA1))

# write out to tsv 

filelocation <- file.path("~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/locus_zoom/gwas_chr16_eur_data.tsv")
write_tsv(gwas_chr16_eur_data, file = filelocation)

filelocation2 <- file.path("~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/locus_zoom/gwas_chr16_afr_data.tsv")
write_tsv(gwas_chr16_afr_data, file = filelocation2)

filelocation3 <- file.path("~/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/locus_zoom/gwas_chr16_amr_data.tsv")
write_tsv(gwas_chr16_amr_data, file = filelocation3)





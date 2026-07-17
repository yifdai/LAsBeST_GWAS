library(knitr)
library(tableone)

head(cc_clean)

tableonedata <- cc_clean %>% 
  filter(genetic_ancestry_pred %in% c("eur", "afr", "amr")) %>% 
  mutate(Ethnicity = genetic_ancestry_pred,
         Sex = case_when(T_DISP_sex_at_birth == "I prefer not to answer" ~ "None Indicated",
                         T_DISP_sex_at_birth == "PMI: Skip" ~ "None Indicated",
                         T_DISP_sex_at_birth == "Sex At Birth: Sex At Birth None Of These" ~ "None Indicated",
                         T_DISP_sex_at_birth == "Female" ~ "Female", 
                         T_DISP_sex_at_birth == "Male" ~ "Male", 
                         T_DISP_sex_at_birth == "Intersex" ~ "Intersex"), 
         T2D = case_when(
           T2D == 1 ~ "Case",
           T2D == 0 ~ "Control"
         )
  )

t1 <- CreateTableOne(vars = c("Age", "Ethnicity", "Sex"), data = tableonedata, strata = "T2D", factorVars = c("Ethnicity", "Sex"))

print(t1, test = F) %>% kable()

library(tidyverse)
library(bigrquery)

# The below queries represent dataset AllofUsControlledTierDatasetv9 in cohort Disease at 20260707_082418.

# If EXPORT_BUCKET is not set in your environment, uncomment and update the line below
# with your actual Cloud Storage bucket name from the Resources tab in your workspace.
Sys.setenv(EXPORT_BUCKET = "gs://lasbestattemptstoragebucket-wb-fast-lettuce-9302")

## CASES 

# Domain person
person_sql = r"(

    SELECT
        st.birth_datetime,
        st.ethnicity_concept_id,
        dt0.concept_name AS T_DISP_ethnicity,
        st.gender_concept_id,
        dt1.concept_name AS T_DISP_gender,
        st.person_id,
        st.race_concept_id,
        dt2.concept_name AS T_DISP_race,
        st.self_reported_category_concept_id,
        dt3.concept_name AS T_DISP_self_reported_category,
        st.sex_at_birth_concept_id,
        dt4.concept_name AS T_DISP_sex_at_birth 
    FROM
        `wb-silky-artichoke-2408.C2024Q3R9`.person AS st 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt0 
            ON dt0.concept_id = st.ethnicity_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt1 
            ON dt1.concept_id = st.gender_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt2 
            ON dt2.concept_id = st.race_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt3 
            ON dt3.concept_id = st.self_reported_category_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt4 
            ON dt4.concept_id = st.sex_at_birth_concept_id 
    WHERE
        st.person_id IN (SELECT
            id 
        FROM
            `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_ENT_person 
        WHERE
            (has_whole_genome_variant = true) 
            AND (id IN (SELECT
                person_id AS primary_id 
            FROM
                `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_ENT_conditionOccurrence 
            WHERE
                condition_concept_id IN (SELECT
                    descendant 
                FROM
                    `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_HAD_conditionConcept_default 
                WHERE
                    ancestor = 201826 
                UNION
                ALL SELECT
                    201826)))))"

# Formulate a Cloud Storage destination path for the data exported from BigQuery.
# NOTE: By default data exported multiple times on the same day will overwrite older copies.
#       But data exported on a different days will write to a new location so that historical
#       copies can be kept as the dataset definition is changed.
person_path <- file.path(
  Sys.getenv("EXPORT_BUCKET"),
  "bq_exports",
  "person",
  strftime(lubridate::now(), "%Y%m%d"),  # Comment out this line if you want the export to always overwrite.
  "person",
  "person_*.csv")
message(str_glue('The data will be written to {person_path}. Use this path when reading ',
                 'the data into your notebooks in the future.'))

# Perform the query and export the dataset to Cloud Storage as CSV files.
# NOTE: You only need to run `bq_table_save` once. After that, you can
#       just read data from the CSVs in Cloud Storage.
bq_table_save(
  bq_dataset_query("wb-silky-artichoke-2408.C2024Q3R9_index_022426", person_sql, billing = "wb-fast-lettuce-9302"),
  person_path,
  destination_format = "CSV")

# Read the data directly from Cloud Storage into memory.
# NOTE: Alternatively you can `gsutil -m cp {person_path}` to copy these files
#       to the Jupyter disk.
read_bq_export_from_workspace_bucket <- function(export_path) {
  col_types <- NULL
  bind_rows(
    map(system2('gsutil', args = c('ls', export_path), stdout = TRUE, stderr = TRUE),
        function(csv) {
          message(str_glue('Loading {csv}.'))
          chunk <- read_csv(pipe(str_glue('gsutil cat {csv}')), col_types = col_types, show_col_types = FALSE)
          if (is.null(col_types)) {
            col_types <- spec(chunk)
          }
          chunk
        }))
}

person_df <- read_bq_export_from_workspace_bucket(person_path)
dim(person_df)
head(person_df, 5)


# Domain conditionOccurrence
conditionOccurrence_sql = r"(

    SELECT
        st.condition_concept_id,
        st.condition_end_datetime,
        st.condition_source_concept_id,
        st.condition_source_value,
        st.condition_start_datetime,
        st.condition_status_concept_id,
        dt0.concept_name AS T_DISP_condition_status_concept_name,
        st.condition_status_source_value,
        st.condition_type_concept_id,
        dt1.concept_name AS T_DISP_condition_type_concept_name,
        st.person_id,
        dt2.concept_code AS T_DISP_source_concept_code,
        dt2.concept_name AS T_DISP_source_concept_name,
        dt2.vocabulary_id AS T_DISP_source_vocabulary,
        dt3.concept_code AS T_DISP_standard_concept_code,
        dt3.concept_name AS T_DISP_standard_concept_name,
        dt3.vocabulary_id AS T_DISP_standard_vocabulary,
        st.stop_reason,
        st.visit_occurrence_id 
    FROM
        `wb-silky-artichoke-2408.C2024Q3R9`.condition_occurrence AS st 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt0 
            ON dt0.concept_id = st.condition_status_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt1 
            ON dt1.concept_id = st.condition_type_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt2 
            ON dt2.concept_id = st.condition_source_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt3 
            ON dt3.concept_id = st.condition_concept_id 
    WHERE
        st.condition_occurrence_id IN (SELECT
            id 
        FROM
            `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_ESA_conditionOccurrence_person_id 
        WHERE
            (person_id IN (SELECT
                id 
            FROM
                `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_ENT_person 
            WHERE
                (has_whole_genome_variant = true) 
                AND (id IN (SELECT
                    person_id AS primary_id 
                FROM
                    `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_ENT_conditionOccurrence 
                WHERE
                    condition_concept_id IN (SELECT
                        descendant 
                    FROM
                        `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_HAD_conditionConcept_default 
                    WHERE
                        ancestor = 201826 
                    UNION
                    ALL SELECT
                        201826))))) 
                    AND (condition_concept_id IN (SELECT
                        descendant 
                    FROM
                        `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_HAD_conditionConcept_default 
                    WHERE
                        ancestor = 201826 
                    UNION
                    ALL SELECT
                        201826))))"

# Formulate a Cloud Storage destination path for the data exported from BigQuery.
# NOTE: By default data exported multiple times on the same day will overwrite older copies.
#       But data exported on a different days will write to a new location so that historical
#       copies can be kept as the dataset definition is changed.
conditionOccurrence_path <- file.path(
  Sys.getenv("EXPORT_BUCKET"),
  "bq_exports",
  "conditionOccurrence",
  strftime(lubridate::now(), "%Y%m%d"),  # Comment out this line if you want the export to always overwrite.
  "conditionOccurrence",
  "conditionOccurrence_*.csv")
message(str_glue('The data will be written to {conditionOccurrence_path}. Use this path when reading ',
                 'the data into your notebooks in the future.'))

# Perform the query and export the dataset to Cloud Storage as CSV files.
# NOTE: You only need to run `bq_table_save` once. After that, you can
#       just read data from the CSVs in Cloud Storage.
bq_table_save(
  bq_dataset_query("wb-silky-artichoke-2408.C2024Q3R9_index_022426", conditionOccurrence_sql, billing = "wb-fast-lettuce-9302"),
  conditionOccurrence_path,
  destination_format = "CSV")

# Read the data directly from Cloud Storage into memory.
# NOTE: Alternatively you can `gsutil -m cp {conditionOccurrence_path}` to copy these files
#       to the Jupyter disk.
read_bq_export_from_workspace_bucket <- function(export_path) {
  col_types <- NULL
  bind_rows(
    map(system2('gsutil', args = c('ls', export_path), stdout = TRUE, stderr = TRUE),
        function(csv) {
          message(str_glue('Loading {csv}.'))
          chunk <- read_csv(pipe(str_glue('gsutil cat {csv}')), col_types = col_types, show_col_types = FALSE)
          if (is.null(col_types)) {
            col_types <- spec(chunk)
          }
          chunk
        }))
}

conditionOccurrence_df <- read_bq_export_from_workspace_bucket(conditionOccurrence_path)
dim(conditionOccurrence_df)
head(conditionOccurrence_df, 5)

## CONTROLS 

# The below queries represent dataset AllofUsControlledTierDatasetv9 in cohort Control at 20260707_091715.

# If EXPORT_BUCKET is not set in your environment, uncomment and update the line below
# with your actual Cloud Storage bucket name from the Resources tab in your workspace.
# Sys.setenv(EXPORT_BUCKET = "gs://lasbestattemptstoragebucket-wb-fast-lettuce-9302")

# Domain person
person_sql = r"(

    SELECT
        st.birth_datetime,
        st.ethnicity_concept_id,
        dt0.concept_name AS T_DISP_ethnicity,
        st.gender_concept_id,
        dt1.concept_name AS T_DISP_gender,
        st.person_id,
        st.race_concept_id,
        dt2.concept_name AS T_DISP_race,
        st.self_reported_category_concept_id,
        dt3.concept_name AS T_DISP_self_reported_category,
        st.sex_at_birth_concept_id,
        dt4.concept_name AS T_DISP_sex_at_birth 
    FROM
        `wb-silky-artichoke-2408.C2024Q3R9`.person AS st 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt0 
            ON dt0.concept_id = st.ethnicity_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt1 
            ON dt1.concept_id = st.gender_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt2 
            ON dt2.concept_id = st.race_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt3 
            ON dt3.concept_id = st.self_reported_category_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt4 
            ON dt4.concept_id = st.sex_at_birth_concept_id 
    WHERE
        st.person_id IN (SELECT
            id 
        FROM
            `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_ENT_person 
        WHERE
            (NOT (id IN (SELECT
                person_id AS primary_id 
            FROM
                `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_ENT_conditionOccurrence 
            WHERE
                condition_concept_id IN (SELECT
                    descendant 
                FROM
                    `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_HAD_conditionConcept_default 
                WHERE
                    ancestor IN (201530, 201826, 376065, 443729, 443731, 443732, 443733, 443734, 4063043, 4099216, 4099651, 4129519, 4130162, 4140466, 4177050, 4193704, 4196141, 4200875, 4215719, 4221487, 4221495, 4222415, 4222876, 4223739, 4226121, 4228443, 4230254, 4304377, 4321756, 35626070, 36712670, 36712686, 36712687, 36714116, 36717156, 37016349, 37016354, 37016768, 37017432, 37018728, 37018912, 37309630, 37312202, 37312205, 40482801, 40485020, 43530656, 43530685, 43530689, 43530690, 43531010, 43531559, 43531562, 43531563, 43531564, 43531566, 43531577, 43531578, 43531588, 43531597, 43531608, 43531616, 43531651, 43531653, 45757277, 45757278, 45757280, 45757363, 45757435, 45757445, 45757446, 45757449, 45757450, 45757499, 45757508, 45766052, 45769875, 45769888, 45769905, 45769906, 45770830, 45770831, 45770880, 45770881, 45770883, 45770928, 45771064, 45773064, 46274058) 
                UNION
                ALL SELECT
                    201530 
                UNION
                ALL SELECT
                    201826 
                UNION
                ALL SELECT
                    376065 
                UNION
                ALL SELECT
                    443729 
                UNION
                ALL SELECT
                    443731 
                UNION
                ALL SELECT
                    443732 
                UNION
                ALL SELECT
                    443733 
                UNION
                ALL SELECT
                    443734 
                UNION
                ALL SELECT
                    4063043 
                UNION
                ALL SELECT
                    4099216 
                UNION
                ALL SELECT
                    4099651 
                UNION
                ALL SELECT
                    4129519 
                UNION
                ALL SELECT
                    4130162 
                UNION
                ALL SELECT
                    4140466 
                UNION
                ALL SELECT
                    4177050 
                UNION
                ALL SELECT
                    4193704 
                UNION
                ALL SELECT
                    4196141 
                UNION
                ALL SELECT
                    4200875 
                UNION
                ALL SELECT
                    4215719 
                UNION
                ALL SELECT
                    4221487 
                UNION
                ALL SELECT
                    4221495 
                UNION
                ALL SELECT
                    4222415 
                UNION
                ALL SELECT
                    4222876 
                UNION
                ALL SELECT
                    4223739 
                UNION
                ALL SELECT
                    4226121 
                UNION
                ALL SELECT
                    4228443 
                UNION
                ALL SELECT
                    4230254 
                UNION
                ALL SELECT
                    4304377 
                UNION
                ALL SELECT
                    4321756 
                UNION
                ALL SELECT
                    35626070 
                UNION
                ALL SELECT
                    36712670 
                UNION
                ALL SELECT
                    36712686 
                UNION
                ALL SELECT
                    36712687 
                UNION
                ALL SELECT
                    36714116 
                UNION
                ALL SELECT
                    36717156 
                UNION
                ALL SELECT
                    37016349 
                UNION
                ALL SELECT
                    37016354 
                UNION
                ALL SELECT
                    37016768 
                UNION
                ALL SELECT
                    37017432 
                UNION
                ALL SELECT
                    37018728 
                UNION
                ALL SELECT
                    37018912 
                UNION
                ALL SELECT
                    37309630 
                UNION
                ALL SELECT
                    37312202 
                UNION
                ALL SELECT
                    37312205 
                UNION
                ALL SELECT
                    40482801 
                UNION
                ALL SELECT
                    40485020 
                UNION
                ALL SELECT
                    43530656 
                UNION
                ALL SELECT
                    43530685 
                UNION
                ALL SELECT
                    43530689 
                UNION
                ALL SELECT
                    43530690 
                UNION
                ALL SELECT
                    43531010 
                UNION
                ALL SELECT
                    43531559 
                UNION
                ALL SELECT
                    43531562 
                UNION
                ALL SELECT
                    43531563 
                UNION
                ALL SELECT
                    43531564 
                UNION
                ALL SELECT
                    43531566 
                UNION
                ALL SELECT
                    43531577 
                UNION
                ALL SELECT
                    43531578 
                UNION
                ALL SELECT
                    43531588 
                UNION
                ALL SELECT
                    43531597 
                UNION
                ALL SELECT
                    43531608 
                UNION
                ALL SELECT
                    43531616 
                UNION
                ALL SELECT
                    43531651 
                UNION
                ALL SELECT
                    43531653 
                UNION
                ALL SELECT
                    45757277 
                UNION
                ALL SELECT
                    45757278 
                UNION
                ALL SELECT
                    45757280 
                UNION
                ALL SELECT
                    45757363 
                UNION
                ALL SELECT
                    45757435 
                UNION
                ALL SELECT
                    45757445 
                UNION
                ALL SELECT
                    45757446 
                UNION
                ALL SELECT
                    45757449 
                UNION
                ALL SELECT
                    45757450 
                UNION
                ALL SELECT
                    45757499 
                UNION
                ALL SELECT
                    45757508 
                UNION
                ALL SELECT
                    45766052 
                UNION
                ALL SELECT
                    45769875 
                UNION
                ALL SELECT
                    45769888 
                UNION
                ALL SELECT
                    45769905 
                UNION
                ALL SELECT
                    45769906 
                UNION
                ALL SELECT
                    45770830 
                UNION
                ALL SELECT
                    45770831 
                UNION
                ALL SELECT
                    45770880 
                UNION
                ALL SELECT
                    45770881 
                UNION
                ALL SELECT
                    45770883 
                UNION
                ALL SELECT
                    45770928 
                UNION
                ALL SELECT
                    45771064 
                UNION
                ALL SELECT
                    45773064 
                UNION
                ALL SELECT
                    46274058)))) 
                AND (has_whole_genome_variant = true)))"

# Formulate a Cloud Storage destination path for the data exported from BigQuery.
# NOTE: By default data exported multiple times on the same day will overwrite older copies.
#       But data exported on a different days will write to a new location so that historical
#       copies can be kept as the dataset definition is changed.
person_path <- file.path(
  Sys.getenv("EXPORT_BUCKET"),
  "bq_exports",
  "person",
  strftime(lubridate::now(), "%Y%m%d"),  # Comment out this line if you want the export to always overwrite.
  "person",
  "person_*.csv")
message(str_glue('The data will be written to {person_path}. Use this path when reading ',
                 'the data into your notebooks in the future.'))

# Perform the query and export the dataset to Cloud Storage as CSV files.
# NOTE: You only need to run `bq_table_save` once. After that, you can
#       just read data from the CSVs in Cloud Storage.
bq_table_save(
  bq_dataset_query("wb-silky-artichoke-2408.C2024Q3R9_index_022426", person_sql, billing = "wb-fast-lettuce-9302"),
  person_path,
  destination_format = "CSV")

# Read the data directly from Cloud Storage into memory.
# NOTE: Alternatively you can `gsutil -m cp {person_path}` to copy these files
#       to the Jupyter disk.
read_bq_export_from_workspace_bucket <- function(export_path) {
  col_types <- NULL
  bind_rows(
    map(system2('gsutil', args = c('ls', export_path), stdout = TRUE, stderr = TRUE),
        function(csv) {
          message(str_glue('Loading {csv}.'))
          chunk <- read_csv(pipe(str_glue('gsutil cat {csv}')), col_types = col_types, show_col_types = FALSE)
          if (is.null(col_types)) {
            col_types <- spec(chunk)
          }
          chunk
        }))
}

person_df_control <- read_bq_export_from_workspace_bucket(person_path)
dim(person_df_control)
head(person_df_control, 5)


# Domain conditionOccurrence
conditionOccurrence_sql = r"(

    SELECT
        st.condition_concept_id,
        st.condition_end_datetime,
        st.condition_source_concept_id,
        st.condition_source_value,
        st.condition_start_datetime,
        st.condition_status_concept_id,
        dt0.concept_name AS T_DISP_condition_status_concept_name,
        st.condition_status_source_value,
        st.condition_type_concept_id,
        dt1.concept_name AS T_DISP_condition_type_concept_name,
        st.person_id,
        dt2.concept_code AS T_DISP_source_concept_code,
        dt2.concept_name AS T_DISP_source_concept_name,
        dt2.vocabulary_id AS T_DISP_source_vocabulary,
        dt3.concept_code AS T_DISP_standard_concept_code,
        dt3.concept_name AS T_DISP_standard_concept_name,
        dt3.vocabulary_id AS T_DISP_standard_vocabulary,
        st.stop_reason,
        st.visit_occurrence_id 
    FROM
        `wb-silky-artichoke-2408.C2024Q3R9`.condition_occurrence AS st 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt0 
            ON dt0.concept_id = st.condition_status_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt1 
            ON dt1.concept_id = st.condition_type_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt2 
            ON dt2.concept_id = st.condition_source_concept_id 
    LEFT JOIN
        `wb-silky-artichoke-2408.C2024Q3R9`.concept AS dt3 
            ON dt3.concept_id = st.condition_concept_id 
    WHERE
        st.condition_occurrence_id IN (SELECT
            id 
        FROM
            `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_ESA_conditionOccurrence_person_id 
        WHERE
            (person_id IN (SELECT
                id 
            FROM
                `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_ENT_person 
            WHERE
                (NOT (id IN (SELECT
                    person_id AS primary_id 
                FROM
                    `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_ENT_conditionOccurrence 
                WHERE
                    condition_concept_id IN (SELECT
                        descendant 
                    FROM
                        `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_HAD_conditionConcept_default 
                    WHERE
                        ancestor IN (201530, 201826, 376065, 443729, 443731, 443732, 443733, 443734, 4063043, 4099216, 4099651, 4129519, 4130162, 4140466, 4177050, 4193704, 4196141, 4200875, 4215719, 4221487, 4221495, 4222415, 4222876, 4223739, 4226121, 4228443, 4230254, 4304377, 4321756, 35626070, 36712670, 36712686, 36712687, 36714116, 36717156, 37016349, 37016354, 37016768, 37017432, 37018728, 37018912, 37309630, 37312202, 37312205, 40482801, 40485020, 43530656, 43530685, 43530689, 43530690, 43531010, 43531559, 43531562, 43531563, 43531564, 43531566, 43531577, 43531578, 43531588, 43531597, 43531608, 43531616, 43531651, 43531653, 45757277, 45757278, 45757280, 45757363, 45757435, 45757445, 45757446, 45757449, 45757450, 45757499, 45757508, 45766052, 45769875, 45769888, 45769905, 45769906, 45770830, 45770831, 45770880, 45770881, 45770883, 45770928, 45771064, 45773064, 46274058) 
                    UNION
                    ALL SELECT
                        201530 
                    UNION
                    ALL SELECT
                        201826 
                    UNION
                    ALL SELECT
                        376065 
                    UNION
                    ALL SELECT
                        443729 
                    UNION
                    ALL SELECT
                        443731 
                    UNION
                    ALL SELECT
                        443732 
                    UNION
                    ALL SELECT
                        443733 
                    UNION
                    ALL SELECT
                        443734 
                    UNION
                    ALL SELECT
                        4063043 
                    UNION
                    ALL SELECT
                        4099216 
                    UNION
                    ALL SELECT
                        4099651 
                    UNION
                    ALL SELECT
                        4129519 
                    UNION
                    ALL SELECT
                        4130162 
                    UNION
                    ALL SELECT
                        4140466 
                    UNION
                    ALL SELECT
                        4177050 
                    UNION
                    ALL SELECT
                        4193704 
                    UNION
                    ALL SELECT
                        4196141 
                    UNION
                    ALL SELECT
                        4200875 
                    UNION
                    ALL SELECT
                        4215719 
                    UNION
                    ALL SELECT
                        4221487 
                    UNION
                    ALL SELECT
                        4221495 
                    UNION
                    ALL SELECT
                        4222415 
                    UNION
                    ALL SELECT
                        4222876 
                    UNION
                    ALL SELECT
                        4223739 
                    UNION
                    ALL SELECT
                        4226121 
                    UNION
                    ALL SELECT
                        4228443 
                    UNION
                    ALL SELECT
                        4230254 
                    UNION
                    ALL SELECT
                        4304377 
                    UNION
                    ALL SELECT
                        4321756 
                    UNION
                    ALL SELECT
                        35626070 
                    UNION
                    ALL SELECT
                        36712670 
                    UNION
                    ALL SELECT
                        36712686 
                    UNION
                    ALL SELECT
                        36712687 
                    UNION
                    ALL SELECT
                        36714116 
                    UNION
                    ALL SELECT
                        36717156 
                    UNION
                    ALL SELECT
                        37016349 
                    UNION
                    ALL SELECT
                        37016354 
                    UNION
                    ALL SELECT
                        37016768 
                    UNION
                    ALL SELECT
                        37017432 
                    UNION
                    ALL SELECT
                        37018728 
                    UNION
                    ALL SELECT
                        37018912 
                    UNION
                    ALL SELECT
                        37309630 
                    UNION
                    ALL SELECT
                        37312202 
                    UNION
                    ALL SELECT
                        37312205 
                    UNION
                    ALL SELECT
                        40482801 
                    UNION
                    ALL SELECT
                        40485020 
                    UNION
                    ALL SELECT
                        43530656 
                    UNION
                    ALL SELECT
                        43530685 
                    UNION
                    ALL SELECT
                        43530689 
                    UNION
                    ALL SELECT
                        43530690 
                    UNION
                    ALL SELECT
                        43531010 
                    UNION
                    ALL SELECT
                        43531559 
                    UNION
                    ALL SELECT
                        43531562 
                    UNION
                    ALL SELECT
                        43531563 
                    UNION
                    ALL SELECT
                        43531564 
                    UNION
                    ALL SELECT
                        43531566 
                    UNION
                    ALL SELECT
                        43531577 
                    UNION
                    ALL SELECT
                        43531578 
                    UNION
                    ALL SELECT
                        43531588 
                    UNION
                    ALL SELECT
                        43531597 
                    UNION
                    ALL SELECT
                        43531608 
                    UNION
                    ALL SELECT
                        43531616 
                    UNION
                    ALL SELECT
                        43531651 
                    UNION
                    ALL SELECT
                        43531653 
                    UNION
                    ALL SELECT
                        45757277 
                    UNION
                    ALL SELECT
                        45757278 
                    UNION
                    ALL SELECT
                        45757280 
                    UNION
                    ALL SELECT
                        45757363 
                    UNION
                    ALL SELECT
                        45757435 
                    UNION
                    ALL SELECT
                        45757445 
                    UNION
                    ALL SELECT
                        45757446 
                    UNION
                    ALL SELECT
                        45757449 
                    UNION
                    ALL SELECT
                        45757450 
                    UNION
                    ALL SELECT
                        45757499 
                    UNION
                    ALL SELECT
                        45757508 
                    UNION
                    ALL SELECT
                        45766052 
                    UNION
                    ALL SELECT
                        45769875 
                    UNION
                    ALL SELECT
                        45769888 
                    UNION
                    ALL SELECT
                        45769905 
                    UNION
                    ALL SELECT
                        45769906 
                    UNION
                    ALL SELECT
                        45770830 
                    UNION
                    ALL SELECT
                        45770831 
                    UNION
                    ALL SELECT
                        45770880 
                    UNION
                    ALL SELECT
                        45770881 
                    UNION
                    ALL SELECT
                        45770883 
                    UNION
                    ALL SELECT
                        45770928 
                    UNION
                    ALL SELECT
                        45771064 
                    UNION
                    ALL SELECT
                        45773064 
                    UNION
                    ALL SELECT
                        46274058)))) 
                    AND (has_whole_genome_variant = true))) 
                    AND (condition_concept_id IN (SELECT
                        descendant 
                    FROM
                        `wb-silky-artichoke-2408.C2024Q3R9_index_022426`.T_HAD_conditionConcept_default 
                    WHERE
                        ancestor IN (201530, 201826, 376065, 443729, 443731, 443732, 443733, 443734, 4063043, 4099216, 4099651, 4129519, 4130162, 4140466, 4177050, 4193704, 4196141, 4200875, 4215719, 4221487, 4221495, 4222415, 4222876, 4223739, 4226121, 4228443, 4230254, 4304377, 4321756, 35626070, 36712670, 36712686, 36712687, 36714116, 36717156, 37016349, 37016354, 37016768, 37017432, 37018728, 37018912, 37309630, 37312202, 37312205, 40482801, 40485020, 43530656, 43530685, 43530689, 43530690, 43531010, 43531559, 43531562, 43531563, 43531564, 43531566, 43531577, 43531578, 43531588, 43531597, 43531608, 43531616, 43531651, 43531653, 45757277, 45757278, 45757280, 45757363, 45757435, 45757445, 45757446, 45757449, 45757450, 45757499, 45757508, 45766052, 45769875, 45769888, 45769905, 45769906, 45770830, 45770831, 45770880, 45770881, 45770883, 45770928, 45771064, 45773064, 46274058) 
                    UNION
                    ALL SELECT
                        201530 
                    UNION
                    ALL SELECT
                        201826 
                    UNION
                    ALL SELECT
                        376065 
                    UNION
                    ALL SELECT
                        443729 
                    UNION
                    ALL SELECT
                        443731 
                    UNION
                    ALL SELECT
                        443732 
                    UNION
                    ALL SELECT
                        443733 
                    UNION
                    ALL SELECT
                        443734 
                    UNION
                    ALL SELECT
                        4063043 
                    UNION
                    ALL SELECT
                        4099216 
                    UNION
                    ALL SELECT
                        4099651 
                    UNION
                    ALL SELECT
                        4129519 
                    UNION
                    ALL SELECT
                        4130162 
                    UNION
                    ALL SELECT
                        4140466 
                    UNION
                    ALL SELECT
                        4177050 
                    UNION
                    ALL SELECT
                        4193704 
                    UNION
                    ALL SELECT
                        4196141 
                    UNION
                    ALL SELECT
                        4200875 
                    UNION
                    ALL SELECT
                        4215719 
                    UNION
                    ALL SELECT
                        4221487 
                    UNION
                    ALL SELECT
                        4221495 
                    UNION
                    ALL SELECT
                        4222415 
                    UNION
                    ALL SELECT
                        4222876 
                    UNION
                    ALL SELECT
                        4223739 
                    UNION
                    ALL SELECT
                        4226121 
                    UNION
                    ALL SELECT
                        4228443 
                    UNION
                    ALL SELECT
                        4230254 
                    UNION
                    ALL SELECT
                        4304377 
                    UNION
                    ALL SELECT
                        4321756 
                    UNION
                    ALL SELECT
                        35626070 
                    UNION
                    ALL SELECT
                        36712670 
                    UNION
                    ALL SELECT
                        36712686 
                    UNION
                    ALL SELECT
                        36712687 
                    UNION
                    ALL SELECT
                        36714116 
                    UNION
                    ALL SELECT
                        36717156 
                    UNION
                    ALL SELECT
                        37016349 
                    UNION
                    ALL SELECT
                        37016354 
                    UNION
                    ALL SELECT
                        37016768 
                    UNION
                    ALL SELECT
                        37017432 
                    UNION
                    ALL SELECT
                        37018728 
                    UNION
                    ALL SELECT
                        37018912 
                    UNION
                    ALL SELECT
                        37309630 
                    UNION
                    ALL SELECT
                        37312202 
                    UNION
                    ALL SELECT
                        37312205 
                    UNION
                    ALL SELECT
                        40482801 
                    UNION
                    ALL SELECT
                        40485020 
                    UNION
                    ALL SELECT
                        43530656 
                    UNION
                    ALL SELECT
                        43530685 
                    UNION
                    ALL SELECT
                        43530689 
                    UNION
                    ALL SELECT
                        43530690 
                    UNION
                    ALL SELECT
                        43531010 
                    UNION
                    ALL SELECT
                        43531559 
                    UNION
                    ALL SELECT
                        43531562 
                    UNION
                    ALL SELECT
                        43531563 
                    UNION
                    ALL SELECT
                        43531564 
                    UNION
                    ALL SELECT
                        43531566 
                    UNION
                    ALL SELECT
                        43531577 
                    UNION
                    ALL SELECT
                        43531578 
                    UNION
                    ALL SELECT
                        43531588 
                    UNION
                    ALL SELECT
                        43531597 
                    UNION
                    ALL SELECT
                        43531608 
                    UNION
                    ALL SELECT
                        43531616 
                    UNION
                    ALL SELECT
                        43531651 
                    UNION
                    ALL SELECT
                        43531653 
                    UNION
                    ALL SELECT
                        45757277 
                    UNION
                    ALL SELECT
                        45757278 
                    UNION
                    ALL SELECT
                        45757280 
                    UNION
                    ALL SELECT
                        45757363 
                    UNION
                    ALL SELECT
                        45757435 
                    UNION
                    ALL SELECT
                        45757445 
                    UNION
                    ALL SELECT
                        45757446 
                    UNION
                    ALL SELECT
                        45757449 
                    UNION
                    ALL SELECT
                        45757450 
                    UNION
                    ALL SELECT
                        45757499 
                    UNION
                    ALL SELECT
                        45757508 
                    UNION
                    ALL SELECT
                        45766052 
                    UNION
                    ALL SELECT
                        45769875 
                    UNION
                    ALL SELECT
                        45769888 
                    UNION
                    ALL SELECT
                        45769905 
                    UNION
                    ALL SELECT
                        45769906 
                    UNION
                    ALL SELECT
                        45770830 
                    UNION
                    ALL SELECT
                        45770831 
                    UNION
                    ALL SELECT
                        45770880 
                    UNION
                    ALL SELECT
                        45770881 
                    UNION
                    ALL SELECT
                        45770883 
                    UNION
                    ALL SELECT
                        45770928 
                    UNION
                    ALL SELECT
                        45771064 
                    UNION
                    ALL SELECT
                        45773064 
                    UNION
                    ALL SELECT
                        46274058))))"

# Formulate a Cloud Storage destination path for the data exported from BigQuery.
# NOTE: By default data exported multiple times on the same day will overwrite older copies.
#       But data exported on a different days will write to a new location so that historical
#       copies can be kept as the dataset definition is changed.
conditionOccurrence_path <- file.path(
  Sys.getenv("EXPORT_BUCKET"),
  "bq_exports",
  "conditionOccurrence",
  strftime(lubridate::now(), "%Y%m%d"),  # Comment out this line if you want the export to always overwrite.
  "conditionOccurrence",
  "conditionOccurrence_*.csv")
message(str_glue('The data will be written to {conditionOccurrence_path}. Use this path when reading ',
                 'the data into your notebooks in the future.'))

# Perform the query and export the dataset to Cloud Storage as CSV files.
# NOTE: You only need to run `bq_table_save` once. After that, you can
#       just read data from the CSVs in Cloud Storage.
bq_table_save(
  bq_dataset_query("wb-silky-artichoke-2408.C2024Q3R9_index_022426", conditionOccurrence_sql, billing = "wb-fast-lettuce-9302"),
  conditionOccurrence_path,
  destination_format = "CSV")

# Read the data directly from Cloud Storage into memory.
# NOTE: Alternatively you can `gsutil -m cp {conditionOccurrence_path}` to copy these files
#       to the Jupyter disk.
read_bq_export_from_workspace_bucket <- function(export_path) {
  col_types <- NULL
  bind_rows(
    map(system2('gsutil', args = c('ls', export_path), stdout = TRUE, stderr = TRUE),
        function(csv) {
          message(str_glue('Loading {csv}.'))
          chunk <- read_csv(pipe(str_glue('gsutil cat {csv}')), col_types = col_types, show_col_types = FALSE)
          if (is.null(col_types)) {
            col_types <- spec(chunk)
          }
          chunk
        }))
}

conditionOccurrence_df_control <- read_bq_export_from_workspace_bucket(conditionOccurrence_path)
dim(conditionOccurrence_df_control)
head(conditionOccurrence_df_control, 5)

# AGE CALCULATION FOR CASES 

library(lubridate) 

conditionOccurrence_df$visitdate <- ymd_hms(conditionOccurrence_df$condition_start_datetime)
person_df$DOB <- ymd_hms(person_df$birth_datetime)

agedata1 <- inner_join(conditionOccurrence_df, person_df, by = "person_id")
agedata2 <- agedata1[, c("person_id", "visitdate", "DOB")]
agedata2$age <- (interval(agedata2$DOB, agedata2$visitdate)) %/% years(1)
agedata3 <- agedata2 %>% group_by(person_id) %>% summarize(Age = median(age))

data <- inner_join(person_df, agedata3, by = "person_id") %>% mutate(person_id = as.character(person_id))

# AGE CALCULATION FOR CONTROLS 

conditionOccurrence_df_control$visitdate <- ymd_hms(conditionOccurrence_df_control$condition_start_datetime)
person_df_control$DOB <- ymd_hms(person_df_control$birth_datetime)

agedata1_control <- inner_join(conditionOccurrence_df_control, person_df_control, by = "person_id")
agedata2_control <- agedata1_control[, c("person_id", "visitdate", "DOB")]
agedata2_control$age <- (interval(agedata2_control$DOB, agedata2_control$visitdate)) %/% years(1)
agedata3_control <- agedata2_control %>% group_by(person_id) %>% summarize(Age = median(age))

data_control <- inner_join(person_df_control, agedata3_control, by = "person_id") %>% mutate(person_id = as.character(person_id))


# PCAS

ancestry_pred <- read_tsv(
  "~/workspace/rw-migration-aou-rw-61026167/GWAS_input/ancestry_preds.tsv",
  col_types = cols(
    research_id = col_character(),
    ancestry_pred = col_character(),
    probabilities = col_character(),
    pca_features = col_character(),
    ancestry_pred_other = col_character()
  )
)

# Split pca_features into PC1-PC16
pc_mat <- ancestry_pred$pca_features %>%
  str_remove_all("\\[|\\]") %>%
  str_split(",", simplify = TRUE)

pc_df <- as.data.frame(pc_mat, stringsAsFactors = FALSE) %>%
  mutate(across(everything(), ~ as.numeric(str_trim(.x))))

colnames(pc_df) <- paste0("PC", seq_len(ncol(pc_df)))
prob_mat <- ancestry_pred$probabilities %>%
  str_remove_all("\\[|\\]") %>%
  str_split(",", simplify = TRUE)

prob_df <- as.data.frame(prob_mat, stringsAsFactors = FALSE) %>%
  mutate(across(everything(), ~ as.numeric(str_trim(.x))))

colnames(prob_df) <- c(
  "prob_AFR",
  "prob_AMR",
  "prob_EAS",
  "prob_EUR",
  "prob_MID",
  "prob_SAS"
)
prob_mat <- ancestry_pred$probabilities %>%
  str_remove_all("\\[|\\]") %>%
  str_split(",", simplify = TRUE)

prob_df <- as.data.frame(prob_mat, stringsAsFactors = FALSE) %>%
  mutate(across(everything(), ~ as.numeric(str_trim(.x))))

colnames(prob_df) <- c(
  "prob_AFR",
  "prob_AMR",
  "prob_EAS",
  "prob_EUR",
  "prob_MID",
  "prob_SAS"
)

ancestry_pc_df <- bind_cols(
  ancestry_pred %>%
    transmute(
      person_id = as.character(research_id),
      genetic_ancestry_pred = ancestry_pred,
      genetic_ancestry_pred_other = ancestry_pred_other
    ),
  prob_df,
  pc_df
)

head(ancestry_pc_df,5)

# MERGE CASES 

finaldatacases <- inner_join(data, ancestry_pc_df, by = "person_id")
head(finaldatacases, 5)

# MERGE CONTROLS 

controldata <- inner_join(person_df_control, ancestry_pc_df, by = "person_id")
head(controldata, 5)

prop.table(table(as.factor(finaldatacases$genetic_ancestry_pred)))

controlafr <- controldata %>% 
  filter(genetic_ancestry_pred == "afr") 

controlamr <- controldata %>% 
  filter(genetic_ancestry_pred == "amr") 

controleas <- controldata %>% 
  filter(genetic_ancestry_pred == "eas") 

controleur <- controldata %>% 
  filter(genetic_ancestry_pred == "eur") 

controlmid <- controldata %>% 
  filter(genetic_ancestry_pred == "mid") 

controlsas <- controldata %>% 
  filter(genetic_ancestry_pred == "sas") 


RSpersonids <- tibble("person_id" = c(sample(controlafr$person_id, size = round(nrow(finaldatacases)*0.264378663), replace = F), 
                                      sample(controlamr$person_id, size = round(nrow(finaldatacases)*0.220588722), replace = F),
                                      sample(controleas$person_id, size = round(nrow(finaldatacases)*0.015198172), replace = F),
                                      sample(controleur$person_id, size = round(nrow(finaldatacases)*0.488891096), replace = F),
                                      sample(controlmid$person_id, size = round(nrow(finaldatacases)*0.003526373), replace = F),
                                      sample(controlsas$person_id, size = round(nrow(finaldatacases)*0.007416973), replace = F)))


RScontroldata <- inner_join(RSpersonids, controldata, by = "person_id")

prop.table(table(as.factor(RScontroldata$genetic_ancestry_pred)))



#!/bin/bash
set -euo pipefail
set -x

geno_prefix="/home/rstudio/workspace/CDRv8Genotype_mount/v8/wgs/short_read/snpindel/acaf_threshold/pgen/acaf_threshold.chr22"
pheno_file="/home/rstudio/workspace/rw-migration-aou-rw-61026167/GWAS_input/T2D/eur/t2d.pheno.eur.tsv"
keep_file="/home/rstudio/workspace/rw-migration-aou-rw-61026167/GWAS_input/T2D/eur/t2d.keep.tsv"
covar_file="/home/rstudio/workspace/rw-migration-aou-rw-61026167/GWAS_input/T2D/eur/t2d.covar.eur.tsv"
related_remove_file="/home/rstudio/workspace/rw-migration-aou-rw-61026167/GWAS_input/T2D/aou_related_samples_to_remove.iid"
out_dir="/home/rstudio/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/local_test/chr22"

covar_names="age,age2,sex_male,PC1,PC2,PC3,PC4,PC5,PC6,PC7,PC9,PC10,PC11,PC12,PC13,PC14,PC15,PC16"

# generate keep file to only keep samples that have phenotype for gwas
awk 'NR > 1 && $3 != "NA" && $3 != "nan" && $3 != "" {print $1, $2}' "${pheno_file}" > "${keep_file}"

mkdir -p "${out_dir}"

qc_prefix="${out_dir}/t2d_chr22_qc"
out_prefix="${out_dir}/t2d_chr22"
related_remove_file="/home/rstudio/workspace/rw-migration-aou-rw-61026167/GWAS_input/T2D/aou_related_samples_to_remove.iid"
plink2 \
  --pfile "${geno_prefix}" \
  --keep "${keep_file}" \
  --remove "${related_remove_file}" \
  --geno 0.02 \
  --maf 0.01 \
  --mac 20 \
  --max-alleles 2 \
  --no-input-missing-phenotype \
  --snps-only just-acgt \
  --pheno "${pheno_file}" \
  --pheno-name T2D \
  --1 \
  --covar "${covar_file}" \
  --covar-name "${covar_names}" \
  --glm firth-fallback hide-covar omit-ref \
  --covar-variance-standardize \
  --threads 16 \
  --memory 56000 \
  --out "${out_prefix}"
  

ls -lh "${out_dir}"
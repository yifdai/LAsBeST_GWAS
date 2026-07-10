#!/bin/bash
set -euo pipefail
set -x

threads="${threads:-16}"
memory_mb="${memory_mb:-56000}"

mkdir -p "${output_folder_gwas}"

work_dir="$(mktemp -d)"
geno_prefix="${work_dir}/chr${chr}"

ln -s "${input_pgen}" "${geno_prefix}.pgen"
ln -s "${input_pvar}" "${geno_prefix}.pvar"
ln -s "${input_psam}" "${geno_prefix}.psam"

keep_file="${output_folder_gwas}/t2d_chr${chr}.keep.tsv"
out_prefix="${output_folder_gwas}/t2d_chr${chr}"

awk 'NR > 1 && $3 != "NA" && $3 != "nan" && $3 != "" {print $1, $2}' "${pheno_file}" > "${keep_file}"
ls -lh "${input_pgen}" "${input_pvar}" "${input_psam}" "${pheno_file}" "${covar_file}" "${related_remove_file}" "${keep_file}"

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
  --threads "${threads}" \
  --memory "${memory_mb}" \
  --out "${out_prefix}"
  

ls -lh "${output_folder_gwas}"
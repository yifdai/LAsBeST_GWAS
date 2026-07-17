#!/bin/bash
set -euo pipefail
set -x

threads="${threads:-16}"
memory_mb="${memory_mb:-56000}"

workspace_bucket="gs://rw-migration-aou-rw-61026167"
project_bucket="${workspace_bucket%/}"
project_bucket_out="${project_bucket}/GWAS_output/T2D/eur-output"

mkdir -p "${project_bucket_out}"

work_dir="$(mktemp -d)"
geno_prefix="${work_dir}/chr${chr}"

ln -s "${input_pgen}" "${geno_prefix}.pgen"
ln -s "${input_pvar}" "${geno_prefix}.pvar"
ln -s "${input_psam}" "${geno_prefix}.psam"

keep_file="${output_folder_gwas}/t2d_chr${chr}.keep.tsv"
out_prefix="${output_folder_gwas}/t2d_chr${chr}"

awk 'NR > 1 && $3 != "NA" && $3 != "nan" && $3 != "" {print $1, $2}' "${pheno_file}" > "${keep_file}"

ls -lh "${input_pgen}" "${related_remove_file}" "${keep_file}"

plink2 \
  --pfile "${geno_prefix}" \
  --keep "${keep_file}" \
  --remove "${related_remove_file}" \
  --geno 0.02 \
  --maf 0.01 \
  --mac 20 \
  --max-alleles 2 \
  --chr 16
  --ld-snp 53769662
  --r2 
  --out ld_specific_results
  
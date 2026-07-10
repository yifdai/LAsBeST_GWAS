#!/bin/bash
set -euo pipefail
set -x

ldsc_repo="${HOME}/workspace/rw-migration-aou-rw-61026167/tools/ldsc"
base_dir="${HOME}/workspace/rw-migration-aou-rw-61026167/GWAS_output/T2D/ldsc"

raw_sumstats="${base_dir}/sumstats/t2d_eur_for_ldsc.tsv.gz"
munged_prefix="${base_dir}/sumstats/t2d_eur"
hm3_snplist="${base_dir}/ref/w_hm3.snplist"
eur_ld_chr="${base_dir}/ref/eur_w_ld_chr/"
results_dir="${base_dir}/results"

mkdir -p "${results_dir}"

cd "${ldsc_repo}"

python munge_sumstats.py \
  --sumstats "${raw_sumstats}" \
  --snp SNP \
  --a1 A1 \
  --a2 A2 \
  --N-col N \
  --signed-sumstats Z,0 \
  --p P \
  --merge-alleles "${hm3_snplist}" \
  --out "${munged_prefix}" \
  --chunksize 500000

python ldsc.py \
  --h2 "${munged_prefix}.sumstats.gz" \
  --ref-ld-chr "${eur_ld_chr}" \
  --w-ld-chr "${eur_ld_chr}" \
  --out "${results_dir}/t2d_eur_ldsc"

grep -E "Mean Chi|Lambda GC|Intercept|Ratio|Total Observed scale h2" \
  "${results_dir}/t2d_eur_ldsc.log" || true

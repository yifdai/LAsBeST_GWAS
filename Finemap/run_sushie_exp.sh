#!/bin/bash
set -euo pipefail
set -x

base_dir="${HOME}/workspace/rw-migration-aou-rw-61026167"
finemap_dir="${base_dir}/GWAS_scripts/Finemap"
input_dir="${finemap_dir}/results/sushie_inputs"
result_dir="${finemap_dir}/results"

mkdir -p "${result_dir}"

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate env-sushie

eur_gwas="${input_dir}/t2d_chr16_eur_sushie.gwas.tsv"
afr_gwas="${input_dir}/t2d_chr16_afr_sushie.gwas.tsv"
amr_gwas="${input_dir}/t2d_chr16_amr_sushie.gwas.tsv"

eur_vcf="${finemap_dir}/zoomlocus/t2d_chr16_zoom_eur.vcf.gz"
afr_vcf="${finemap_dir}/zoomlocus/t2d_chr16_zoom_afr.vcf.gz"
amr_vcf="${finemap_dir}/zoomlocus/t2d_chr16_zoom_amr.vcf.gz"

summary_file="${input_dir}/sushie_input_summary.tsv"

eur_n=$(awk -F'\t' '$1=="eur"{print $4}' "${summary_file}")
afr_n=$(awk -F'\t' '$1=="afr"{print $4}' "${summary_file}")
amr_n=$(awk -F'\t' '$1=="amr"{print $4}' "${summary_file}")

echo "Sample sizes:"
echo "EUR ${eur_n}"
echo "AFR ${afr_n}"
echo "AMR ${amr_n}"

sushie finemap \
  --summary \
  --gwas "${eur_gwas}" "${afr_gwas}" "${amr_gwas}" \
  --vcf "${eur_vcf}" "${afr_vcf}" "${amr_vcf}" \
  --sample-size "${eur_n}" "${afr_n}" "${amr_n}" \
  --gwas-header chrom snp pos a1 a0 z \
  --trait T2D_chr16_zoom \
  --L 2 \
  --gwas-sig 1 \
  --max-iter 500 \
  --min-tol 1e-4 \
  --threshold 0.95 \
  --alphas \
  --numpy \
  --verbose \
  --output "${result_dir}/t2d_chr16_zoom"

echo "SuShiE outputs:"
ls -lh "${result_dir}"/t2d_chr16_zoom*
#!/bin/bash
set -euo pipefail

chr=16

base_dir="${HOME}/workspace/rw-migration-aou-rw-61026167"
pgen_prefix="${HOME}/workspace/CDRv8Genotype_mount/v8/wgs/short_read/snpindel/acaf_threshold/pgen/acaf_threshold.chr${chr}"

locus_file="${base_dir}/GWAS_output/T2D/locus_zoom/gwas_chr16_eur_data.tsv"
out_dir="${base_dir}/GWAS_scripts/Finemap/zoomlocus"

related_remove_file="${base_dir}/GWAS_input/T2D/aou_related_samples_to_remove.iid"

mkdir -p "${out_dir}"

extract_bed="${out_dir}/chr${chr}_zoom_positions.bed"

awk -F'\t' -v OFS='\t' -v chr="${chr}" '
NR == 1 {
  for (i = 1; i <= NF; i++) col[$i] = i
  next
}
$col["POS"] != "" && $col["POS"] != "NA" {
  pos = int($col["POS"])
  if (pos > 0) print chr, pos, pos
}
' "${locus_file}" | sort -k1,1V -k2,2n -u > "${extract_bed}"

echo "Variant positions to extract:"
wc -l "${extract_bed}"

for anc in eur afr amr; do

  if [ "${anc}" = "eur" ]; then
    pheno_file="${base_dir}/GWAS_input/T2D/eur/t2d.pheno.eur.tsv"
    covar_file="${base_dir}/GWAS_input/T2D/eur/t2d.covar.eur.tsv"
  elif [ "${anc}" = "afr" ]; then
    pheno_file="${base_dir}/GWAS_input/T2D/afr/afr_t2d.pheno.tsv"
    covar_file="${base_dir}/GWAS_input/T2D/afr/afr_t2d.covar.tsv"
  elif [ "${anc}" = "amr" ]; then
    pheno_file="${base_dir}/GWAS_input/T2D/amr/amr_t2d.pheno.tsv"
    covar_file="${base_dir}/GWAS_input/T2D/amr/amr_t2d.covar.tsv"
  fi

  keep_file="${out_dir}/${anc}_t2d_unrelated_gwas_samples.keep.tsv"
  out_prefix="${out_dir}/t2d_chr${chr}_zoom_${anc}"

  awk -F'\t' -v OFS='\t' '
  FNR == NR {
    if (FNR > 1 && $3 != "" && $3 != "NA" && $3 != "nan") {
      ok[$1 FS $2] = 1
    }
    next
  }
  FNR > 1 {
    key = $1 FS $2
    complete = 1
    for (i = 3; i <= NF; i++) {
      if ($i == "" || $i == "NA" || $i == "nan") complete = 0
    }
    if (complete && key in ok) print $1, $2
  }
  ' "${pheno_file}" "${covar_file}" > "${keep_file}"

  echo "Exporting ${anc}"
  echo "Keep samples before related removal:"
  wc -l "${keep_file}"

  plink2 \
    --pfile "${pgen_prefix}" \
    --chr "${chr}" \
    --keep "${keep_file}" \
    --remove "${related_remove_file}" \
    --extract bed1 "${extract_bed}" \
    --max-alleles 2 \
    --snps-only just-acgt \
    --set-all-var-ids '@:#:$r:$a' \
    --export vcf bgz \
    --out "${out_prefix}"

  if command -v tabix >/dev/null 2>&1; then
    tabix -f -p vcf "${out_prefix}.vcf.gz"
  fi

  echo "Wrote ${out_prefix}.vcf.gz"

done
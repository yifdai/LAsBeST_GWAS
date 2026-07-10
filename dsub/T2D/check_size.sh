#!/bin/bash
set -euo pipefail

geno_dir="/home/rstudio/workspace/CDRv8Genotype_mount/v8/wgs/short_read/snpindel/acaf_threshold/pgen"
file_prefix="acaf_threshold"

start_chr="${START_CHR:-1}"
end_chr="${END_CHR:-22}"

printf "chr\tpgen_gib\tpvar_mib\tpvar_file\tpsam_mib\ttotal_gib\trecommended_disk_gb\n"

for chr in $(seq "${start_chr}" "${end_chr}"); do
  prefix="${geno_dir}/${file_prefix}.chr${chr}"

  pgen_file="${prefix}.pgen"
  psam_file="${prefix}.psam"

  if [[ -f "${prefix}.pvar" ]]; then
    pvar_file="${prefix}.pvar"
  elif [[ -f "${prefix}.pvar.zst" ]]; then
    pvar_file="${prefix}.pvar.zst"
  else
    echo "ERROR: missing ${file_prefix}.chr${chr}.pvar or ${file_prefix}.chr${chr}.pvar.zst under ${geno_dir}" >&2
    exit 1
  fi

  for f in "${pgen_file}" "${pvar_file}" "${psam_file}"; do
    if [[ ! -f "${f}" ]]; then
      echo "ERROR: missing file: ${f}" >&2
      exit 1
    fi
  done

  pgen_bytes=$(stat -c "%s" "${pgen_file}")
  pvar_bytes=$(stat -c "%s" "${pvar_file}")
  psam_bytes=$(stat -c "%s" "${psam_file}")

  total_bytes=$((pgen_bytes + pvar_bytes + psam_bytes))

  pgen_gib=$(awk -v b="${pgen_bytes}" 'BEGIN {printf "%.2f", b / 1024 / 1024 / 1024}')
  pvar_mib=$(awk -v b="${pvar_bytes}" 'BEGIN {printf "%.2f", b / 1024 / 1024}')
  psam_mib=$(awk -v b="${psam_bytes}" 'BEGIN {printf "%.2f", b / 1024 / 1024}')
  total_gib=$(awk -v b="${total_bytes}" 'BEGIN {printf "%.2f", b / 1024 / 1024 / 1024}')

  recommended_disk_gb=$(awk -v b="${total_bytes}" 'BEGIN {
    gb = b / 1000000000;
    disk = int(gb * 1.5 + 100 + 0.999);
    if (disk < 200) disk = 200;
    print disk
  }')

  printf "chr%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
    "${chr}" \
    "${pgen_gib}" \
    "${pvar_mib}" \
    "$(basename "${pvar_file}")" \
    "${psam_mib}" \
    "${total_gib}" \
    "${recommended_disk_gb}"
done
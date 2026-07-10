#!/bin/bash
set -euo pipefail
set -x

relatedness_flagged_file="/home/rstudio/workspace/CDRv8Genotype_mount/v8/wgs/short_read/snpindel/aux/relatedness/samples_relatedness_flagged_samples.tsv"

out_dir="/home/rstudio/workspace/rw-migration-aou-rw-61026167/GWAS_input/T2D"
remove_file="${out_dir}/aou_related_samples_to_remove.iid"

mkdir -p "${out_dir}"

ls -lh "${relatedness_flagged_file}"

awk -F '\t' '
  NR == 1 {
    col = 0
    for (i = 1; i <= NF; i++) {
      if ($i == "sample_id") {
        col = i
      }
    }
    if (col == 0) {
      print "ERROR: column sample_id.s was not found." > "/dev/stderr"
      print "Header was:" > "/dev/stderr"
      print $0 > "/dev/stderr"
      exit 2
    }
    print "#IID"
    next
  }
  NR > 1 && $col != "" {
    print $col
  }
' "${relatedness_flagged_file}" > "${remove_file}"

echo "Created:"
ls -lh "${remove_file}"

echo "Number of related samples to remove:"
tail -n +2 "${remove_file}" | wc -l

echo "First few rows:"
head "${remove_file}"
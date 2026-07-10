#!/bin/bash
set -euo pipefail
set -x

google_project="${GOOGLE_PROJECT}"
workspace_bucket="gs://rw-migration-aou-rw-61026167"
service_account="${GOOGLE_SERVICE_ACCOUNT_EMAIL}"
dsub_user_name="$(echo "${service_account}" | cut -d '@' -f 1)"

project_bucket="${workspace_bucket%/}"
project_bucket_out="${project_bucket}/GWAS_output/T2D/amr-output"

input_file_pheno="${project_bucket}/GWAS_input/T2D/amr/amr_t2d.pheno.tsv"
input_file_covar="${project_bucket}/GWAS_input/T2D/amr/amr_t2d.covar.tsv"

geno_dir="gs://vwb-aou-datasets-controlled/v8/wgs/short_read/snpindel/acaf_threshold/plink_bed"

local_script="${HOME}/workspace/rw-migration-aou-rw-61026167/GWAS_scripts/dsub/T2D/amr_scripts/run_gwas_plink2_amr.sh"
input_script="${project_bucket}/GWAS_scripts/dsub/T2D/amr_scripts/run_gwas_plink2_amr.sh"

aou_dockerhub_remote_repo="us-central1-docker.pkg.dev/all-of-us-rw-prod/aou-rw-gar-remote-repo-docker-prod"
image_uri="${aou_dockerhub_remote_repo}/yfd2/plink2-gwas:0.1.0"

aou_network="global/networks/network"
aou_subnetwork="regions/us-central1/subnetworks/subnetwork"

covar_names="age,sex_male,PC1,PC2,PC3,PC4,PC5"

threads="16"
memory_mb="56000"
boot_disk_size="20"

chr="22"
job_name="t2d-chr22-amr-test"

input_bed="${geno_dir}/chr${chr}.bed"
input_bim="${geno_dir}/chr${chr}.bim"
input_fam="${geno_dir}/chr${chr}.fam"

disk_size="371"
output_folder_gwas="${project_bucket_out}/chr${chr}"
logging_folder_gwas="${project_bucket_out}/log/test_chr${chr}"

gsutil -u "${google_project}" cp "${local_script}" "${input_script}"

dsub \
  --provider google-batch \
  --regions us-central1 \
  --user-project "${google_project}" \
  --project "${google_project}" \
  --image "${image_uri}" \
  --network "${aou_network}" \
  --subnetwork "${aou_subnetwork}" \
  --use-private-address \
  --service-account "${service_account}" \
  --user "${dsub_user_name}" \
  --disk-size "${disk_size}" \
  --boot-disk-size "${boot_disk_size}" \
  --min-cores "${threads}" \
  --min-ram 64 \
  --input input_bed="${input_bed}" \
  --input input_bim="${input_bim}" \
  --input input_fam="${input_fam}" \
  --input pheno_file="${input_file_pheno}" \
  --input covar_file="${input_file_covar}" \
  --env chr="${chr}" \
  --env covar_names="${covar_names}" \
  --env threads="${threads}" \
  --env memory_mb="${memory_mb}" \
  --output-recursive output_folder_gwas="${output_folder_gwas}" \
  --logging "${logging_folder_gwas}" \
  --name "${job_name}" \
  --script "${input_script}" \
  --wait
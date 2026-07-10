#!/bin/bash
set -euo pipefail
set -x

google_project="wb-fast-lettuce-9302"
workspace_bucket="gs://rw-migration-aou-rw-61026167"
service_account="pet-27696231255661575f9d4@wb-fast-lettuce-9302.iam.gserviceaccount.com"
dsub_user_name="$(echo "${service_account}" | cut -d '@' -f 1)"

project_bucket="${workspace_bucket%/}"
project_bucket_out="${project_bucket}/GWAS_output/T2D/afr-output"

input_file_pheno="${project_bucket}/GWAS_input/T2D/afr/afr_t2d.pheno.tsv"
input_file_covar="${project_bucket}/GWAS_input/T2D/afr/afr_t2d.covar.tsv"

local_related_remove_file="${HOME}/workspace/rw-migration-aou-rw-61026167/GWAS_input/T2D/aou_related_samples_to_remove.iid"
input_related_remove_file="${project_bucket}/GWAS_input/T2D/aou_related_samples_to_remove.iid"

geno_dir="gs://vwb-aou-datasets-controlled/v8/wgs/short_read/snpindel/acaf_threshold/pgen"
geno_prefix_base="acaf_threshold"

local_script="${HOME}/workspace/rw-migration-aou-rw-61026167/GWAS_scripts/dsub/T2D/afr_scripts/run_gwas_plink2_afr.sh"
input_script="${project_bucket}/GWAS_scripts/dsub/T2D/afr_scripts/run_gwas_plink2_afr.sh"

aou_dockerhub_remote_repo="us-central1-docker.pkg.dev/all-of-us-rw-prod/aou-rw-gar-remote-repo-docker-prod"
image_uri="${aou_dockerhub_remote_repo}/yfd2/plink2-gwas:0.1.0"

aou_network="global/networks/network"
aou_subnetwork="regions/us-central1/subnetworks/subnetwork"

covar_names="age,age2,sex_male,PC1,PC2,PC3,PC4,PC5,PC6,PC7,PC8,PC9,PC10,PC11,PC12,PC13,PC14,PC15,PC16"

threads="16"
memory_mb="56000"
boot_disk_size="20"

declare -A disk_size_by_chr=(
  [1]=241
  [2]=246
  [3]=221
  [4]=224
  [5]=210
  [6]=213
  [7]=205
  [8]=200
  [9]=200
  [10]=200
  [11]=200
  [12]=200
  [13]=200
  [14]=200
  [15]=200
  [16]=200
  [17]=200
  [18]=200
  [19]=200
  [20]=200
  [21]=200
  [22]=200
)

gsutil -u "${google_project}" cp "${local_script}" "${input_script}"
gsutil -u "${google_project}" cp "${local_related_remove_file}" "${input_related_remove_file}"

for chr in $(seq 1 22); do
  job_name="t2d-chr-afr${chr}"

  disk_size="${disk_size_by_chr[${chr}]}"

  input_pgen="${geno_dir}/${geno_prefix_base}.chr${chr}.pgen"
  input_pvar="${geno_dir}/${geno_prefix_base}.chr${chr}.pvar"
  input_psam="${geno_dir}/${geno_prefix_base}.chr${chr}.psam"

  output_folder_gwas="${project_bucket_out}/chr${chr}"
  logging_folder_gwas="${project_bucket_out}/log/chr${chr}"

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
    --input input_pgen="${input_pgen}" \
    --input input_pvar="${input_pvar}" \
    --input input_psam="${input_psam}" \
    --input pheno_file="${input_file_pheno}" \
    --input covar_file="${input_file_covar}" \
    --input related_remove_file="${input_related_remove_file}" \
    --env chr="${chr}" \
    --env covar_names="${covar_names}" \
    --env threads="${threads}" \
    --env memory_mb="${memory_mb}" \
    --output-recursive output_folder_gwas="${output_folder_gwas}" \
    --logging "${logging_folder_gwas}" \
    --name "${job_name}" \
    --script "${input_script}"
done

echo "Check status with:"
echo "dstat --provider google-batch --project ${google_project} --location us-central1 --users ${dsub_user_name} --status '*'"
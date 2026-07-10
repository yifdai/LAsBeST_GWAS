#!/bin/bash
set -euo pipefail
set -o xtrace

# note that even only for chr22, the bed file is 167.77 GiB,
# thus it requires quite large mem (414830 individuals and 1736964 variants)
JOB_NAME="height-chr22"

GOOGLE_PROJECT="${GOOGLE_PROJECT:?GOOGLE_PROJECT is not set}"
WORKSPACE_BUCKET="gs://rw-migration-aou-rw-61026167"
SERVICE_ACCOUNT="${GOOGLE_SERVICE_ACCOUNT_EMAIL:?GOOGLE_SERVICE_ACCOUNT_EMAIL is not set}"
DSUB_USER_NAME="$(echo "${SERVICE_ACCOUNT}" | cut -d '@' -f 1)"

PROJECT_BUCKET="${WORKSPACE_BUCKET%/}"
PROJECT_BUCKET_OUT="${PROJECT_BUCKET}/GWAS_output"

INPUT_FILE_PHENO="${PROJECT_BUCKET}/GWAS_input/height.pheno.tsv"
INPUT_FILE_COVAR="${PROJECT_BUCKET}/GWAS_input/height.covar.tsv"

INPUT_BED="gs://vwb-aou-datasets-controlled/v8/wgs/short_read/snpindel/acaf_threshold/plink_bed/chr22.bed"
INPUT_BIM="gs://vwb-aou-datasets-controlled/v8/wgs/short_read/snpindel/acaf_threshold/plink_bed/chr22.bim"
INPUT_FAM="gs://vwb-aou-datasets-controlled/v8/wgs/short_read/snpindel/acaf_threshold/plink_bed/chr22.fam"

OUTPUT_FOLDER_GWAS="${PROJECT_BUCKET_OUT}/chr22"
LOGGING_FOLDER_GWAS="${PROJECT_BUCKET_OUT}/log/chr22"

LOCAL_SCRIPT="${HOME}/workspace/rw-migration-aou-rw-61026167/GWAS_scripts/run_plink_chr22.sh"
INPUT_SCRIPT="${PROJECT_BUCKET}/GWAS_scripts/run_plink_chr22.sh"

AOU_DOCKERHUB_REMOTE_REPO="us-central1-docker.pkg.dev/all-of-us-rw-prod/aou-rw-gar-remote-repo-docker-prod"
IMAGE_URI="${AOU_DOCKERHUB_REMOTE_REPO}/yfd2/plink2-gwas:0.1.0"

AOU_NETWORK="global/networks/network"
AOU_SUBNETWORK="regions/us-central1/subnetworks/subnetwork"
COVAR_NAME="age,sex_male,PC1,PC2,PC3,PC4,PC5,PC6,PC7,PC8,PC9,PC10,PC11,PC12,PC13,PC14,PC15,PC16"

gsutil -u "${GOOGLE_PROJECT}" cp "${LOCAL_SCRIPT}" "${INPUT_SCRIPT}"

dsub \
  --provider google-batch \
  --regions us-central1 \
  --user-project "${GOOGLE_PROJECT}" \
  --project "${GOOGLE_PROJECT}" \
  --image "${IMAGE_URI}" \
  --network "${AOU_NETWORK}" \
  --subnetwork "${AOU_SUBNETWORK}" \
  --use-private-address \
  --service-account "${SERVICE_ACCOUNT}" \
  --user "${DSUB_USER_NAME}" \
  --disk-size 512 \
  --boot-disk-size 20 \
  --min-cores 16 \
  --min-ram 64 \
  --input INPUT_BED="${INPUT_BED}" \
  --input INPUT_BIM="${INPUT_BIM}" \
  --input INPUT_FAM="${INPUT_FAM}" \
  --input INPUT_FILE_PHENO="${INPUT_FILE_PHENO}" \
  --input INPUT_FILE_COVAR="${INPUT_FILE_COVAR}" \
  --env PLINK2_EXE="plink2" \
  --env GOOGLE_PROJECT="${GOOGLE_PROJECT}" \
  --env COVAR_NAME="${COVAR_NAME}" \
  --output-recursive OUTPUT_FOLDER_GWAS="${OUTPUT_FOLDER_GWAS}" \
  --logging "${LOGGING_FOLDER_GWAS}" \
  --name "${JOB_NAME}" \
  --script "${INPUT_SCRIPT}" \
  --wait
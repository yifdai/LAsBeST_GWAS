#!/usr/bin/env bash
set -euo pipefail

PROJECT="wb-fast-lettuce-9302"
REGION="us-central1"
JOB_ID="height-chr--pet-27696231255661575f9d4--260707-062234-82"
BATCH_JOB="${JOB_ID}-0-0"
LOG_DIR="gs://rw-migration-aou-rw-61026167/GWAS_output/log/chr22"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "=== Job ==="
echo "JOB_ID=${JOB_ID}"
echo "BATCH_JOB=${BATCH_JOB}"
echo

echo "=== dstat ==="
dstat \
  --provider google-batch \
  --project "${PROJECT}" \
  --location "${REGION}" \
  --jobs "${JOB_ID}" \
  --users "pet-27696231255661575f9d4" \
  --status "*" || true

echo
echo "=== Google Batch status events ==="
gcloud batch jobs describe "${BATCH_JOB}" \
  --project "${PROJECT}" \
  --location "${REGION}" \
  --format="yaml(status.state,status.statusEvents)" || true

echo
echo "=== Downloading dsub logs ==="

for suffix in stderr stdout log; do
  if [[ "${suffix}" == "log" ]]; then
    SRC="${LOG_DIR}/${JOB_ID}.log"
  else
    SRC="${LOG_DIR}/${JOB_ID}-${suffix}.log"
  fi

  OUT="${TMP_DIR}/${suffix}.txt"
  echo "Downloading ${SRC}"
  if ! gcloud storage cat "${SRC}" > "${OUT}" 2>/dev/null; then
    echo "WARNING: could not read ${SRC}"
    touch "${OUT}"
  fi
done

NOISE_REGEX='Regional Access Boundary|VPC_SERVICE_CONTROLS|iamcredentials.googleapis.com|retryable_error=False|Content-Type:text/plain|/mnt/data/.logging/|Sleeping 10s before the next attempt|Requester pays bucket access requires authentication'

INFO_REGEX='Error:|ERROR|Fatal|failed|FAILURE|exit|non-zero|Killed|terminated|No space|No samples|No variants|remaining|not found|cannot|Invalid|mismatch|phenotype|pheno|covar|FID|IID|sample|variant|removed|loaded|written|Writing|Start time|End time|--geno|--hwe|--mind|--maf|--mac|--glm|PLINK|memory|out of memory|disk|No output|Result|Warning|WARNING'

echo
echo "=== Informative log lines only ==="
for f in "${TMP_DIR}/stderr.txt" "${TMP_DIR}/stdout.txt" "${TMP_DIR}/log.txt"; do
  echo
  echo "----- $(basename "${f}") -----"
  grep -nEi "${INFO_REGEX}" "${f}" \
    | grep -Eiv "${NOISE_REGEX}" \
    | tail -n 200 || true
done

echo
echo "=== Context around first real error in each log ==="
for f in "${TMP_DIR}/stderr.txt" "${TMP_DIR}/stdout.txt" "${TMP_DIR}/log.txt"; do
  echo
  echo "----- $(basename "${f}") -----"

  line="$(
    grep -nEi 'Error:|Fatal|failed|FAILURE|non-zero|Killed|terminated|No space|out of memory|No samples|No variants|Invalid|not found|cannot|mismatch' "${f}" \
      | grep -Eiv "${NOISE_REGEX}" \
      | head -n 1 \
      | cut -d: -f1 || true
  )"

  if [[ -z "${line}" ]]; then
    echo "No clear non-noise error line found."
  else
    start=$(( line > 25 ? line - 25 : 1 ))
    end=$(( line + 40 ))
    sed -n "${start},${end}p" "${f}" | grep -Eiv "${NOISE_REGEX}" || true
  fi
done

echo
echo "=== Output files currently present ==="
gcloud storage ls -lh "gs://rw-migration-aou-rw-61026167/GWAS_output/chr22/" 2>/dev/null | tail -n 50 || true

echo
echo "=== Existing logs for this job ==="
gcloud storage ls -lh "${LOG_DIR}/${JOB_ID}"'*' 2>/dev/null || true

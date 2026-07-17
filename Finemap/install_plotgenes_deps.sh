#!/bin/bash
set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate r44-plotgardener

mamba clean -a -y || true
conda clean -a -y || true
rm -rf ~/.conda/pkgs/cache/* ~/.cache/mamba/* 2>/dev/null || true

CONDA_SOLVER=classic conda install -y -c conda-forge -c bioconda \
  r-jsonlite \
  bioconductor-txdb.hsapiens.ucsc.hg38.knowngene \
  bioconductor-org.hs.eg.db \
  bioconductor-annotationdbi \
  bioconductor-genomicfeatures \
  bioconductor-genomicranges \
  bioconductor-iranges

Rscript -e '
library(plotgardener)
library(jsonlite)
library(TxDb.Hsapiens.UCSC.hg38.knownGene)
library(org.Hs.eg.db)
library(AnnotationDbi)
library(GenomicFeatures)
cat("plotGenes dependencies loaded successfully.\n")
'

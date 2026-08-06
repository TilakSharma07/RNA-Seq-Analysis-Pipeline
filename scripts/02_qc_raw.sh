#!/usr/bin/env bash
# FastQC on the raw reads -> results/qc/raw/
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../config/config.sh"

mkdir -p "$QC_DIR/raw"
fastqc --threads "$THREADS" --outdir "$QC_DIR/raw" \
       "$RAW_DIR/${SRA_ID}_1.fastq.gz" "$RAW_DIR/${SRA_ID}_2.fastq.gz"

echo "  Reports: $QC_DIR/raw/"

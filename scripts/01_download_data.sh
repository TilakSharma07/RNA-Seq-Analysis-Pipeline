#!/usr/bin/env bash
# Fetch the paired-end FASTQ for $SRA_ID from the NCBI SRA.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../config/config.sh"

R1="$RAW_DIR/${SRA_ID}_1.fastq.gz"
R2="$RAW_DIR/${SRA_ID}_2.fastq.gz"

if [[ -s "$R1" && -s "$R2" ]]; then
    echo "  FASTQ already present, skipping download."
    exit 0
fi

echo "  Downloading $SRA_ID (paired-end) ..."
fasterq-dump "$SRA_ID" \
    --split-files \
    --threads "$THREADS" \
    --outdir "$RAW_DIR" \
    --temp "$RAW_DIR/.tmp" \
    --progress

# fasterq-dump writes plain .fastq; compress to save ~4x disk.
echo "  Compressing ..."
gzip -f "$RAW_DIR/${SRA_ID}_1.fastq" "$RAW_DIR/${SRA_ID}_2.fastq"
rm -rf "$RAW_DIR/.tmp"

ls -lh "$RAW_DIR"/${SRA_ID}_*.fastq.gz

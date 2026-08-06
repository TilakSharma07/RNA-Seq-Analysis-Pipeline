#!/usr/bin/env bash
# Adapter + quality trimming with fastp. Emits both HTML and JSON reports;
# the JSON is what 06_summarise.py parses for the run metrics table.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../config/config.sh"

mkdir -p "$QC_DIR/trimmed"

fastp \
    -i "$RAW_DIR/${SRA_ID}_1.fastq.gz" \
    -I "$RAW_DIR/${SRA_ID}_2.fastq.gz" \
    -o "$TRIM_DIR/${SRA_ID}_1.trim.fastq.gz" \
    -O "$TRIM_DIR/${SRA_ID}_2.trim.fastq.gz" \
    --detect_adapter_for_pe \
    -q "$MIN_QUAL" \
    -u "$MAX_UNQUAL_PCT" \
    -l "$MIN_LEN" \
    --thread "$THREADS" \
    --html "$QC_DIR/trimmed/${SRA_ID}_fastp.html" \
    --json "$QC_DIR/trimmed/${SRA_ID}_fastp.json" \
    2> "$LOG_DIR/fastp.log"

tail -20 "$LOG_DIR/fastp.log"

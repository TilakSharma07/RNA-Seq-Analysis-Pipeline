#!/usr/bin/env bash
# Build the HISAT2 index (once) and align.
#
# Disk note: hisat2 | samtools view | samtools sort are PIPED, so the
# uncompressed SAM (which would be ~40 GB for a full human run) is never
# written to disk. Only the final coordinate-sorted BAM lands on the
# filesystem. This is the single biggest disk saving in the pipeline.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../config/config.sh"

# --- reference ---
if [[ ! -s "$GENOME_FA" ]]; then
    echo "  Fetching genome FASTA ($MODE) ..."
    curl -L --fail --progress-bar "$GENOME_URL" -o "${GENOME_FA}.gz"
    gunzip -f "${GENOME_FA}.gz"
fi

# --- index ---
if [[ ! -s "${IDX_PREFIX}.1.ht2" ]]; then
    echo "  Building HISAT2 index (slow: ~10 min chr22, ~2 h full genome) ..."
    hisat2-build -p "$THREADS" "$GENOME_FA" "$IDX_PREFIX"
fi

# --- align ---
BAM="$BAM_DIR/${SRA_ID}.sorted.bam"
echo "  Aligning ..."
hisat2 \
    -p "$THREADS" \
    -x "$IDX_PREFIX" \
    -1 "$TRIM_DIR/${SRA_ID}_1.trim.fastq.gz" \
    -2 "$TRIM_DIR/${SRA_ID}_2.trim.fastq.gz" \
    --summary-file "$LOG_DIR/hisat2_summary.txt" \
    --new-summary \
  | samtools view -@ 2 -bS - \
  | samtools sort -@ "$THREADS" -m "$SORT_MEM" -o "$BAM" -

samtools index -@ "$THREADS" "$BAM"
samtools flagstat -@ "$THREADS" "$BAM" > "$LOG_DIR/flagstat.txt"

echo
cat "$LOG_DIR/hisat2_summary.txt"

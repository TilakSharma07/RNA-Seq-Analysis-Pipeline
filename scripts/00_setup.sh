#!/usr/bin/env bash
# Create the directory tree and verify every required tool is on PATH.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../config/config.sh"

mkdir -p "$RAW_DIR" "$TRIM_DIR" "$REF_DIR" "$IDX_DIR" "$BAM_DIR" \
         "$QC_DIR" "$COUNT_DIR" "$LOG_DIR"

missing=0
for tool in fasterq-dump fastqc fastp hisat2 hisat2-build samtools featureCounts; do
    if command -v "$tool" >/dev/null 2>&1; then
        printf '  [ok]      %-16s %s\n' "$tool" "$(command -v "$tool")"
    else
        printf '  [MISSING] %-16s\n' "$tool"; missing=1
    fi
done

if (( missing )); then
    echo
    echo "Install everything with:  conda env create -f envs/environment.yml"
    echo "Then:                     conda activate rnaseq"
    exit 1
fi

# --- disk guard ---
free_gb=$(df -BG --output=avail "$PROJECT_DIR" | tail -1 | tr -dc '0-9')
echo
echo "  mode=$MODE  free=${free_gb}G  required=${MIN_FREE_GB}G"
if (( free_gb < MIN_FREE_GB )); then
    echo "  ERROR: not enough free disk. Use MODE=test, or free up space." >&2
    exit 1
fi
echo "  Setup OK."

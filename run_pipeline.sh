#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Driver: raw SRA accession -> gene count matrix.
#
#   ./run_pipeline.sh                 # chr22 test run (default, ~12 GB disk)
#   MODE=full ./run_pipeline.sh       # whole GRCh38 (~45 GB disk)
#   SRA_ID=SRR1039509 ./run_pipeline.sh
#   THREADS=8 ./run_pipeline.sh
# ---------------------------------------------------------------------------
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/config/config.sh"

start=$(date +%s)
step () {
    echo
    echo "==> [$1/6] $2"
    shift 2
    "$@"
}

step 1 "Environment + disk check"   bash "$HERE/scripts/00_setup.sh"
step 2 "Download $SRA_ID"           bash "$HERE/scripts/01_download_data.sh"
step 3 "QC on raw reads"            bash "$HERE/scripts/02_qc_raw.sh"
step 4 "Trim (fastp)"               bash "$HERE/scripts/03_trim.sh"
step 5 "Align to GRCh38 (HISAT2)"   bash "$HERE/scripts/04_align.sh"
step 6 "Quantify (featureCounts)"   bash "$HERE/scripts/05_count.sh"

echo
echo "==> Metrics"
python3 "$HERE/scripts/06_summarise.py"

printf '\nDone in %d min. Count matrix: %s\n' \
    $(( ($(date +%s) - start) / 60 )) "$COUNT_DIR/count_matrix.tsv"

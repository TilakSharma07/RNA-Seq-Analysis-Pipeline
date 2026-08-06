#!/usr/bin/env bash
# Gene-level quantification with featureCounts (Subread).
#   -p --countReadPairs : count fragments, not reads (data is paired-end)
#   -t exon -g gene_id  : summarise exons up to the gene level
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../config/config.sh"

if [[ ! -s "$GTF" ]]; then
    echo "  Fetching GTF annotation (Ensembl release $ENSEMBL_RELEASE) ..."
    curl -L --fail --progress-bar "$GTF_URL" -o "${GTF}.gz"
    gunzip -f "${GTF}.gz"
fi

BAM="$BAM_DIR/${SRA_ID}.sorted.bam"

featureCounts \
    -T "$THREADS" \
    -p --countReadPairs \
    -t exon \
    -g gene_id \
    -a "$GTF" \
    -o "$COUNT_DIR/counts_raw.txt" \
    "$BAM" \
    2> "$LOG_DIR/featureCounts.log"

# Strip featureCounts' metadata columns -> a clean two-column matrix.
awk 'NR>2 {print $1"\t"$NF}' "$COUNT_DIR/counts_raw.txt" \
    > "$COUNT_DIR/count_matrix.tsv"
sed -i '1i gene_id\t'"$SRA_ID" "$COUNT_DIR/count_matrix.tsv"

echo
cat "$COUNT_DIR/counts_raw.txt.summary"
echo
echo "  Clean matrix: $COUNT_DIR/count_matrix.tsv"
head -5 "$COUNT_DIR/count_matrix.tsv"

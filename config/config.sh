#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# config.sh — single place to change every path / parameter in the pipeline.
# Sourced by every script in scripts/. Edit this file, not the scripts.
# ---------------------------------------------------------------------------

# --- Sample -----------------------------------------------------------------
# SRR1039508 = untreated airway smooth muscle cell line (Himes et al. 2014,
# GEO: GSE52778). Paired-end, ~2 x 63 bp.
SRA_ID="${SRA_ID:-SRR1039508}"

# --- Run mode ---------------------------------------------------------------
# full  -> whole GRCh38 primary assembly   (~8 GB index, ~45 GB peak disk)
# test  -> chromosome 22 only              (~1 GB index, ~12 GB peak disk)
# Use MODE=test for laptops / 64 GB machines before committing to a full run.
MODE="${MODE:-test}"

# --- Directory layout -------------------------------------------------------
PROJECT_DIR="${PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
DATA_DIR="${DATA_DIR:-$PROJECT_DIR/data}"
RAW_DIR="$DATA_DIR/raw"
TRIM_DIR="$DATA_DIR/trimmed"
REF_DIR="${REF_DIR:-$DATA_DIR/reference}"
IDX_DIR="$REF_DIR/hisat2_index"
BAM_DIR="$DATA_DIR/aligned"
QC_DIR="$PROJECT_DIR/results/qc"
COUNT_DIR="$PROJECT_DIR/results/counts"
LOG_DIR="$PROJECT_DIR/results/logs"

# --- Reference --------------------------------------------------------------
ENSEMBL_RELEASE="110"
if [[ "$MODE" == "test" ]]; then
    GENOME_URL="https://ftp.ensembl.org/pub/release-${ENSEMBL_RELEASE}/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.chromosome.22.fa.gz"
    GENOME_FA="$REF_DIR/GRCh38.chr22.fa"
    IDX_PREFIX="$IDX_DIR/GRCh38_chr22"
else
    GENOME_URL="https://ftp.ensembl.org/pub/release-${ENSEMBL_RELEASE}/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz"
    GENOME_FA="$REF_DIR/GRCh38.primary_assembly.fa"
    IDX_PREFIX="$IDX_DIR/GRCh38"
fi
GTF_URL="https://ftp.ensembl.org/pub/release-${ENSEMBL_RELEASE}/gtf/homo_sapiens/Homo_sapiens.GRCh38.${ENSEMBL_RELEASE}.gtf.gz"
GTF="$REF_DIR/Homo_sapiens.GRCh38.${ENSEMBL_RELEASE}.gtf"

# --- Resources --------------------------------------------------------------
THREADS="${THREADS:-4}"
# Cap memory used by `samtools sort` PER THREAD. 768M x 4 threads = ~3 GB.
SORT_MEM="${SORT_MEM:-768M}"

# --- fastp thresholds -------------------------------------------------------
MIN_QUAL=20        # -q : a base is "qualified" at Phred >= 20
MAX_UNQUAL_PCT=40  # -u : discard read if >40% of bases are unqualified
MIN_LEN=36         # -l : discard reads shorter than this after trimming

# --- Disk guard -------------------------------------------------------------
# Refuse to start if free space is below this (GB). Prevents a half-finished
# run that fills the disk and corrupts the BAM.
if [[ "$MODE" == "test" ]]; then MIN_FREE_GB=15; else MIN_FREE_GB=50; fi

export SRA_ID MODE PROJECT_DIR DATA_DIR RAW_DIR TRIM_DIR REF_DIR IDX_DIR \
       BAM_DIR QC_DIR COUNT_DIR LOG_DIR GENOME_URL GENOME_FA IDX_PREFIX \
       GTF_URL GTF THREADS SORT_MEM MIN_QUAL MAX_UNQUAL_PCT MIN_LEN MIN_FREE_GB

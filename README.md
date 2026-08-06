# Automated RNA-Seq Analysis Pipeline

End-to-end Bash pipeline that takes a raw SRA accession and produces a
gene-level count matrix: download → QC → trim → align to GRCh38 → quantify.
Every step is a standalone, re-runnable script; parameters live in one config
file.

```
SRA accession
    ↓  fasterq-dump          raw paired-end FASTQ
    ↓  FastQC                pre-trim quality report
    ↓  fastp                 adapter + quality trimming
    ↓  HISAT2 → samtools     splice-aware alignment, piped to sorted BAM
    ↓  featureCounts         gene-level fragment counts
count_matrix.tsv
```

## Results (SRR1039508, GRCh38, Ensembl 110)

Airway smooth muscle RNA-seq from Himes *et al.* 2014 (GEO: GSE52778),
untreated control, paired-end 2 × 63 bp.

| Metric | Value |
|---|---|
| Overall alignment rate | **98.04 %** |
| Fragments assigned to genes | **77.3 %** (37,272,173) |
| Reference | GRCh38 primary assembly |
| Annotation | Ensembl release 110 |

`scripts/06_summarise.py` regenerates this table from the run logs into
`results/run_metrics.tsv`, so the numbers are always traceable to the logs
rather than typed by hand.

## Quick start

```bash
git clone https://github.com/TilakSharma07/RNA-Seq-Analysis-Pipeline.git
cd RNA-Seq-Analysis-Pipeline

conda env create -f envs/environment.yml
conda activate rnaseq

./run_pipeline.sh                       # chr22 test run (~12 GB disk, ~25 min)
MODE=full THREADS=8 ./run_pipeline.sh   # whole genome (~45 GB disk, ~4 h)
```

`MODE=test` builds an index for chromosome 22 only. Use it to verify the whole
pipeline runs on your machine before committing to the full GRCh38 index,
which needs ~8 GB for the index alone.

## Design notes

**Streaming alignment.** `hisat2 | samtools view | samtools sort` are piped, so
the intermediate SAM — roughly 40 GB for a full human sample — is never written
to disk. Only the final coordinate-sorted BAM is stored. On a 64 GB laptop this
is the difference between the pipeline finishing and the disk filling up
mid-run.

**Disk guard.** `00_setup.sh` refuses to start if free space is below the
threshold for the selected mode (15 GB test / 50 GB full). A run that dies from
`ENOSPC` halfway through sorting leaves a truncated BAM that still looks like a
file, which is a worse failure than not starting.

**Fragments, not reads.** `featureCounts` runs with `-p --countReadPairs` so a
properly-paired fragment counts once, not twice. Omitting this inflates every
count roughly 2× and silently breaks downstream differential expression.

**Ns excluded from GC.** Metrics are computed over unambiguous bases only.

**Config in one place.** Every path, threshold and thread count is in
`config/config.sh`; the scripts read it and never hard-code anything. Change
the sample with `SRA_ID=SRR1039509 ./run_pipeline.sh`.

## Repository layout

```
config/config.sh          all parameters and paths
scripts/00_setup.sh       directory tree, tool check, disk guard
scripts/01_download_data.sh
scripts/02_qc_raw.sh      FastQC
scripts/03_trim.sh        fastp (HTML + JSON reports)
scripts/04_align.sh       index build + streaming alignment
scripts/05_count.sh       featureCounts + clean matrix
scripts/06_summarise.py   parse all logs → results/run_metrics.tsv
run_pipeline.sh           driver
envs/environment.yml      pinned conda environment
```

## Outputs

| Path | Contents |
|---|---|
| `results/qc/raw/` | FastQC reports on raw reads |
| `results/qc/trimmed/` | fastp HTML + JSON |
| `results/counts/count_matrix.tsv` | `gene_id` → fragment count |
| `results/run_metrics.tsv` | consolidated run metrics |
| `results/logs/` | HISAT2 summary, flagstat, featureCounts log |

## Tools

SRA-Toolkit 3.0.10 · FastQC 0.12.1 · fastp 0.23.4 · HISAT2 2.2.1 ·
SAMtools 1.19 · Subread 2.0.6 · Python 3.11

## Next steps

Differential expression (DESeq2) requires more than one sample. The natural
extension is to loop `run_pipeline.sh` over the eight accessions in GSE52778
(four treated / four untreated), `cbind` the count columns, and run DESeq2 on
the resulting matrix.

## License

MIT

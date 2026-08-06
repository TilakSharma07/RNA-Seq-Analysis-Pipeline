#!/usr/bin/env python3
"""Collect every log the pipeline produced into one metrics table.

Reads:
  results/qc/trimmed/<SRA>_fastp.json     -> read counts, Q20/Q30, duplication
  results/logs/hisat2_summary.txt         -> alignment rate
  results/counts/counts_raw.txt.summary   -> assignment rate

Writes:
  results/run_metrics.tsv                 -> the numbers quoted in the README
"""
from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent
SRA = os.environ.get("SRA_ID", "SRR1039508")


def read_fastp(path: Path) -> dict[str, str]:
    if not path.exists():
        return {}
    d = json.loads(path.read_text())
    before, after = d["summary"]["before_filtering"], d["summary"]["after_filtering"]
    return {
        "raw_reads": f'{before["total_reads"]:,}',
        "reads_after_trim": f'{after["total_reads"]:,}',
        "reads_kept_pct": f'{100 * after["total_reads"] / before["total_reads"]:.2f}',
        "q20_after_trim_pct": f'{100 * after["q20_rate"]:.2f}',
        "q30_after_trim_pct": f'{100 * after["q30_rate"]:.2f}',
        "duplication_pct": f'{100 * d.get("duplication", {}).get("rate", 0):.2f}',
    }


def read_hisat2(path: Path) -> dict[str, str]:
    if not path.exists():
        return {}
    txt = path.read_text()
    m = re.search(r"Overall alignment rate:\s*([\d.]+)%", txt)
    return {"overall_alignment_pct": m.group(1)} if m else {}


def read_featurecounts(path: Path) -> dict[str, str]:
    if not path.exists():
        return {}
    counts = {}
    for line in path.read_text().splitlines()[1:]:
        parts = line.split("\t")
        if len(parts) >= 2 and parts[1].strip().isdigit():
            counts[parts[0]] = int(parts[1])
    total = sum(counts.values())
    assigned = counts.get("Assigned", 0)
    if not total:
        return {}
    return {
        "fragments_assigned": f"{assigned:,}",
        "assigned_pct": f"{100 * assigned / total:.2f}",
        "unassigned_no_feature": f'{counts.get("Unassigned_NoFeatures", 0):,}',
        "unassigned_ambiguity": f'{counts.get("Unassigned_Ambiguity", 0):,}',
    }


def count_expressed_genes(path: Path, threshold: int = 10) -> dict[str, str]:
    if not path.exists():
        return {}
    n = 0
    with path.open() as fh:
        next(fh, None)
        for line in fh:
            parts = line.rstrip("\n").split("\t")
            if len(parts) == 2 and parts[1].isdigit() and int(parts[1]) >= threshold:
                n += 1
    return {f"genes_with_ge{threshold}_fragments": f"{n:,}"}


def main() -> int:
    metrics: dict[str, str] = {"sample": SRA}
    metrics |= read_fastp(PROJECT / "results/qc/trimmed" / f"{SRA}_fastp.json")
    metrics |= read_hisat2(PROJECT / "results/logs/hisat2_summary.txt")
    metrics |= read_featurecounts(PROJECT / "results/counts/counts_raw.txt.summary")
    metrics |= count_expressed_genes(PROJECT / "results/counts/count_matrix.tsv")

    out = PROJECT / "results/run_metrics.tsv"
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("w") as fh:
        fh.write("metric\tvalue\n")
        for k, v in metrics.items():
            fh.write(f"{k}\t{v}\n")
            print(f"{k:<32} {v}")

    if len(metrics) <= 1:
        print("\nNo logs found - run the pipeline first.", file=sys.stderr)
        return 1
    print(f"\nWritten: {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

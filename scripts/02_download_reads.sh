#!/usr/bin/env bash
# Week 1, step 2: download paired Illumina reads listed in a metadata file.
# Test with 2 runs first:  bash scripts/02_download_reads.sh metadata/PRJEB29739_runs.tsv 2
# Then all of them:        bash scripts/02_download_reads.sh metadata/PRJEB29739_runs.tsv
set -euo pipefail

TSV="${1:?Give the metadata TSV from step 1}"
LIMIT="${2:-100000}"
mkdir -p data/raw

# columns: 1 run, 2 sample, 3 species, 4 layout, 5 platform, 6 reads, 7 fastq_ftp
tail -n +2 "$TSV" | awk -F'\t' '$4=="PAIRED" && $5=="ILLUMINA" {print $1"\t"$7}' | head -n "$LIMIT" |
while IFS=$'\t' read -r run urls; do
  if [[ -s "data/raw/${run}_1.fastq.gz" && -s "data/raw/${run}_2.fastq.gz" ]]; then
    echo "skip ${run} (already downloaded)"; continue
  fi
  IFS=';' read -r -a files <<< "$urls"
  for f in "${files[@]}"; do
    wget -q -c -P data/raw "ftp://${f}" || { echo "FAILED ${run}: ${f}" >> data/download_failures.txt; }
  done
  echo "done ${run}"
done

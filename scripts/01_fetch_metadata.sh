#!/usr/bin/env bash
# Week 1, step 1: ask ENA what is in a project before downloading anything.
# Usage: bash scripts/01_fetch_metadata.sh PRJEB29739
set -euo pipefail

PROJECT="${1:?Give a project accession, e.g. PRJEB29739}"
mkdir -p metadata

curl -s "https://www.ebi.ac.uk/ena/portal/api/filereport?accession=${PROJECT}&result=read_run&fields=run_accession,sample_accession,scientific_name,library_layout,instrument_platform,read_count,fastq_ftp&format=tsv" \
  > "metadata/${PROJECT}_runs.tsv"

echo "Rows (including header):"
wc -l "metadata/${PROJECT}_runs.tsv"
echo "First rows:"
head -n 5 "metadata/${PROJECT}_runs.tsv"
echo
echo "Platforms and layouts:"
cut -f4,5 "metadata/${PROJECT}_runs.tsv" | tail -n +2 | sort | uniq -c

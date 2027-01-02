#!/usr/bin/env bash
# Week 1, step 2 (version 3): download paired Illumina reads and verify every file by MD5.
#
# Input: a TSV with a header that has the columns run_accession, fastq_ftp and fastq_md5
#        (made from the ENA portal API; see the README).
# Usage: bash scripts/02_download_reads.sh metadata/PRJEB29739_nigeria68_md5.tsv [max_runs]
# Options (environment variables):
#   JOBS=3            how many runs to download at the same time
#   SCHEME=https://   use SCHEME=ftp:// only if https is blocked on your network
#   PAUSE=30          seconds to wait after a failed attempt (times the attempt number)
#   TRIES=10          how many times wget retries inside one attempt
#
# A file moves into data/raw/ only after its MD5 matches the one ENA lists.
# Unfinished files stay in data/raw/.partial/ and are resumed on the next start,
# so it is safe to stop with Ctrl+C and run the command again.
# Only the _1 and _2 read files are downloaded (not any unpaired-reads file).
#
# Messages:
#   "download interrupted"  the connection failed; the file itself is not at fault.
#                           The script waits, then resumes.
#   "checksum mismatch"     a complete file arrived but differs from ENA's copy;
#                           it is deleted and fetched again.
# wget's own messages go to logs/wget.log.
set -uo pipefail

TSV="${1:?Give the TSV with run_accession, fastq_ftp and fastq_md5 columns}"
LIMIT="${2:-100000}"
JOBS="${JOBS:-3}"
SCHEME="${SCHEME:-https://}"
PAUSE="${PAUSE:-30}"
TRIES="${TRIES:-10}"
OUT=data/raw
ATTEMPTS=5

mkdir -p "$OUT/.partial" logs
: > data/download_failures.txt

get_file() {  # get_file <url without scheme> <expected md5>
  local url="$1" want="$2" name got attempt rc
  name=$(basename "$url")
  if [[ -z "$want" ]]; then
    echo "  no checksum listed for $name"; return 1
  fi
  if [[ -s "$OUT/$name" ]]; then
    got=$(md5sum "$OUT/$name" | cut -d' ' -f1)
    if [[ "$got" == "$want" ]]; then
      echo "  ok (already had) $name"; return 0
    fi
    echo "  existing $name has the wrong checksum; removing it"
    rm -f "$OUT/$name"
  fi
  for attempt in $(seq 1 "$ATTEMPTS"); do
    wget -nv -a logs/wget.log -c --tries="$TRIES" --timeout=60 --waitretry=20 \
         --retry-connrefused --retry-on-host-error \
         -P "$OUT/.partial" "${SCHEME}${url}"
    rc=$?
    got=$(md5sum "$OUT/.partial/$name" 2>/dev/null | cut -d' ' -f1)
    if [[ -n "$got" && "$got" == "$want" ]]; then
      mv "$OUT/.partial/$name" "$OUT/$name"
      return 0
    fi
    if (( rc != 0 )); then
      echo "  download interrupted for $name (wget exit code $rc, attempt $attempt of $ATTEMPTS); will resume after a pause"
    else
      echo "  checksum mismatch for $name (attempt $attempt of $ATTEMPTS); deleting it and fetching again"
      rm -f "$OUT/.partial/$name"
    fi
    if (( attempt < ATTEMPTS )); then sleep $((attempt * PAUSE)); fi
  done
  return 1
}

process_run() {  # process_run <run> <url;url;...> <md5;md5;...>
  local run="$1" ok=1 found=0 i
  local -a urls md5s
  IFS=';' read -r -a urls <<< "$2"
  IFS=';' read -r -a md5s <<< "$3"
  for i in "${!urls[@]}"; do
    case "${urls[$i]}" in
      *_1.fastq.gz|*_2.fastq.gz)
        found=$((found + 1))
        get_file "${urls[$i]}" "${md5s[$i]:-}" || ok=0
        ;;
    esac
  done
  if (( ok )) && (( found == 2 )); then
    echo "done $run"
  else
    echo "FAILED $run"
    echo "$run" >> data/download_failures.txt
  fi
}

echo "Downloading up to $LIMIT runs, $JOBS at a time, using ${SCHEME}"
while IFS=$'\t' read -r run urls md5s; do
  process_run "$run" "$urls" "$md5s" &
  while (( $(jobs -rp | wc -l) >= JOBS )); do wait -n; done
done < <(
  awk -F'\t' '
    NR == 1 {
      for (i = 1; i <= NF; i++) {
        if ($i == "run_accession") r = i
        if ($i == "fastq_ftp") f = i
        if ($i == "fastq_md5") m = i
      }
      if (!r || !f || !m) {
        print "The TSV needs run_accession, fastq_ftp and fastq_md5 columns" > "/dev/stderr"
        exit 1
      }
      next
    }
    { print $r "\t" $f "\t" $m }' "$TSV" | head -n "$LIMIT"
)
wait

echo "Finished. Read files in $OUT: $(ls "$OUT"/*.fastq.gz 2>/dev/null | wc -l)"
if [[ -s data/download_failures.txt ]]; then
  echo "Some runs failed. See data/download_failures.txt and run the same command again."
fi

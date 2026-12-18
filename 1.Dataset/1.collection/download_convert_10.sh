#!/bin/bash
set -uo pipefail

BASE="/data/xiaoqi/SRA/1.162HP_Korea"
SRA_TOOL="/home/public/Software/sratoolkit.3.0.5-ubuntu64/bin"
MAX_JOBS=10
THREADS_PER_SAMPLE=4
SCRIPT="$(readlink -f "$0")"

cd "$BASE" || exit 1
mkdir -p sra fastq tmp logs


process_one() {
    local SRR="$1"
    local SRA_FILE="sra/${SRR}/${SRR}.sra"
    local SAMPLE_TMP="tmp/${SRR}"
    local SAMPLE_OUT="tmp/${SRR}_fastq"

    {
        echo "[$(date)] Starting $SRR"

        if [[ -s "fastq/${SRR}_1.fastq" && -s "fastq/${SRR}_2.fastq" ]]; then
            echo "[$(date)] $SRR already completed; skipping."
            return 0
        fi

        mkdir -p sra tmp

        "$SRA_TOOL/prefetch" "$SRR" \
            --output-directory sra --max-size 100G || return 1

        [[ -s "$SRA_FILE" ]] || {
            echo "ERROR: SRA file missing: $SRA_FILE"
            return 1
        }

        "$SRA_TOOL/vdb-validate" "$SRA_FILE" || return 1

        mkdir -p "$SAMPLE_TMP"
        rm -rf "$SAMPLE_OUT"
        mkdir -p "$SAMPLE_OUT"

        "$SRA_TOOL/fasterq-dump" "$SRA_FILE" \
            --split-files -e "$THREADS_PER_SAMPLE" -p \
            -O "$SAMPLE_OUT" -t "$SAMPLE_TMP" || return 1

        [[ -s "$SAMPLE_OUT/${SRR}_1.fastq" ]] || return 1
        [[ -s "$SAMPLE_OUT/${SRR}_2.fastq" ]] || return 1

        mv "$SAMPLE_OUT/${SRR}_1.fastq" fastq/ || return 1
        mv "$SAMPLE_OUT/${SRR}_2.fastq" fastq/ || return 1

        rm -rf "$SAMPLE_TMP" "$SAMPLE_OUT"
        echo "[$(date)] Completed $SRR"
    } > "logs/${SRR}.log" 2>&1
}

if [[ "${1:-}" == "--worker" ]]; then
    process_one "$2"
    exit $?
fi

export BASE SRA_TOOL THREADS_PER_SAMPLE
export -f process_one

echo "[$(date)] Starting dynamic pool: $MAX_JOBS concurrent samples."

awk 'NF {print $1}' SRR_Acc_List.txt |
    xargs -r -n 1 -P "$MAX_JOBS" bash "$SCRIPT" --worker

STATUS=$?

if [[ "$STATUS" -eq 0 ]]; then
    echo "[$(date)] All samples completed successfully."
else
    echo "[$(date)] Some samples failed. Check logs/."
    exit 1
fi

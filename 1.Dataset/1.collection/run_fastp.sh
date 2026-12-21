#!/bin/bash

BASE="/data/xiaoqi/SRA/1.162HP_Korea"
cd "$BASE" || exit 1

mkdir -p clean_fastq qc/fastp

process_one() {
    SRR="$1"

    fastp \
      -i "fastq/${SRR}_1.fastq" \
      -I "fastq/${SRR}_2.fastq" \
      -o "clean_fastq/${SRR}_1.fastq.gz" \
      -O "clean_fastq/${SRR}_2.fastq.gz" \
      -h "qc/fastp/${SRR}.html" \
      -j "qc/fastp/${SRR}.json" \
      -w 4 \
      --detect_adapter_for_pe
}

export -f process_one
export BASE

awk 'NF {print $1}' SRR_Acc_List.txt |
    xargs -r -n 1 -P 10 bash -c 'process_one "$@"' _

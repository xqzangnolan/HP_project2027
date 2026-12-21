#!/bin/bash

BASE="/data/xiaoqi/SRA/1.162HP_Korea"
cd "$BASE" || exit 1
source /home/xiaoqi/anaconda3/etc/profile.d/conda.sh
conda activate spades38

mkdir -p assembly logs/spades

process_one() {
    SRR="$1"

    echo "Starting ${SRR}"

    spades.py \
        --isolate \
        -1 "clean_fastq/${SRR}_1.fastq.gz" \
        -2 "clean_fastq/${SRR}_2.fastq.gz" \
        -t 4 \
        -m 16 \
        -o "assembly/${SRR}" \
        > "logs/spades/${SRR}.log" 2>&1

    if [ -f "assembly/${SRR}/contigs.fasta" ] && \
       grep -q "SPAdes pipeline finished" "logs/spades/${SRR}.log"; then
        echo "SUCCESS: ${SRR}"
    else
        echo "FAILED: ${SRR}"
    fi
}

export -f process_one

awk 'NF {print $1}' SRR_Acc_List.txt |
    xargs -r -n 1 -P 20 bash -c 'process_one "$@"' _

echo "All samples processed."
~

#!/bin/bash
# Batch Prokka annotation for 162 Korean genomes, 20 per batch, 16 parallel jobs.
# Usage: bash run_prokka_162_korea.sh
set -uo pipefail

IN=/data/xiaoqi/SRA/1.162HP_Korea/fna_162
OUT=/data/xiaoqi/SRA/1.162HP_Korea/1.ANNO
PROKKA=/home/public/PublicSoftware/prokka
PROTEINS=/home/xiaoqi/tfs_project/3.panaroo/RefDataset_26695_ForAnnotation/HP26695_for_annot_w_phage_T4SS_201015.faa
BATCH_SIZE=20
JOBS=16
CPUS=4

export IN OUT PROKKA PROTEINS CPUS

mkdir -p "$OUT"

# Build list, skipping genomes already annotated (non-empty gff exists).
LIST="$OUT/all_fna.list"
: > "$LIST"
for f in "$IN"/*.fna; do
    [ -e "$f" ] || continue
    name=$(basename "$f" .fna)
    if [ -s "$OUT/$name/$name.gff" ]; then
        continue
    fi
    echo "$f" >> "$LIST"
done

total=$(wc -l < "$LIST")
echo "待注释: $total 个基因组; 每批 $BATCH_SIZE 个; 并发 $JOBS; 每任务 $CPUS 核"

if [ "$total" -eq 0 ]; then
    echo "没有需要注释的基因组。"
    exit 0
fi

rm -f "$OUT"/batch_*.list "$OUT"/batch_*.log
split -l "$BATCH_SIZE" -d --additional-suffix=.list "$LIST" "$OUT/batch_"

for b in "$OUT"/batch_*.list; do
    echo "===== $(basename "$b") ($(wc -l < "$b") 个) $(date '+%F %T') ====="
    parallel -j "$JOBS" --joblog "${b%.list}.log" '
        f={}
        name=$(basename "$f" .fna)
        "$PROKKA" \
          --outdir "$OUT/$name" \
          --force --rawproduct \
          --prefix "$name" --locustag "$name" \
          --genus Helicobacter --species pylori --strain "$name" \
          --kingdom Bacteria --usegenus \
          --proteins "$PROTEINS" \
          --cpus "$CPUS" --evalue 1e-12 \
          "$f"
    ' < "$b"
    echo "===== $(basename "$b") 完成 $(date '+%F %T') ====="
done

done_n=$(ls "$OUT"/*/*.gff 2>/dev/null | wc -l)
echo "全部批次结束。已生成 GFF: $done_n 个"
echo "失败记录:"
awk 'FNR>1 && $7!=0 {print FILENAME, $NF, $7}' "$OUT"/batch_*.log 2>/dev/null || true

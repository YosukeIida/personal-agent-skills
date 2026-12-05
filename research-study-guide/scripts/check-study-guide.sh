#!/usr/bin/env bash
set -u
d="${1:?usage: check-study-guide.sh <study_guideのパス>}"
fail=0
ng() { printf 'NG %s\n' "$*" >&2; fail=1; }

for p in README.md 01_background 02_foundations 03_core 04_into_research; do
  [ -e "${d}/${p}" ] || ng "${d}/${p}が無い"
done
compgen -G "${d}/0*_knowledge_map" >/dev/null || ng "${d}/0N_knowledge_mapが無い"
head -n 10 "${d}/README.md" 2>/dev/null | grep -qE '^[[:space:]#>*-]*(研究)?ステージ(\*\*)?[[:space:]]*[:：][[:space:]*]*(成熟段階|PoC)' \
  || ng "${d}/README.mdの冒頭10行に，ステージ（成熟段階かPoC段階）の宣言が無い"
while IFS= read -r f; do
  tail -n 20 "$f" | grep -q '次に読むファイル' || ng "${f}の末尾20行に「次に読むファイル：」が無い"
done < <(find "$d" -mindepth 2 -name '*.md')
exit "$fail"

#!/usr/bin/env bash
set -u
d="${1:-${EXPERIENCE_DIR:?EXPERIENCE_DIRが未設定}}"
fail=0
ng() { printf 'NG %s\n' "$*" >&2; fail=1; }

names=()
while IFS= read -r f; do
  n="$(basename "$f")"
  names+=("$n")
  [[ "$n" =~ ^[a-z0-9]+(-[a-z0-9]+)*\.md$ ]] || ng "${f}: ファイル名がkebab-caseでない"
  # tagsを採らない: 検索はgrep，スコープは置き場所，関係はGROUPS.mdが持つ
  awk 'NR==1 && $0!="---" {exit} NR>1 && $0=="---" {exit} /^tags:/ {found=1} END {exit !found}' "$f" \
    && ng "${f}: frontmatterにtags:がある"
  # Dataviewのkey:: valueを採らない: Obsidianの外で意味を持たない
  grep -nE '(^|\[)[A-Za-z][A-Za-z0-9_-]*:: ' "$f" >&2 && ng "${f}: Dataviewの記法がある"
  # 見出し・ブロックへのリンクを採らない: Obsidian・Foam・grepで解決をそろえられるのはファイル単位だけ
  grep -nE '\[\[[^]]*#' "$f" >&2 && ng "${f}: 見出しへのリンク[[note#section]]がある"
done < <(find "$d" -mindepth 2 -name '*.md' -not -path '*/.git/*')

dups="$(printf '%s\n' "${names[@]+"${names[@]}"}" | sort | uniq -d)"
[ -z "$dups" ] || ng "experience/の中で名前が重複している: ${dups}"
exit "$fail"

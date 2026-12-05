#!/usr/bin/env bash
set -u
cd "$(dirname "$0")"
fail=0
ng() { printf 'NG %s\n' "$*" >&2; fail=1; }

git grep -n '/Users/' -- ':!check.sh' && ng '個人の絶対パス /Users/ がある．~ で書く'
git grep -nE '、|。' -- '*.md' ':!README.md' && ng '「、」「。」がある．「，」「．」で書く'

skills="$(git ls-files '*/SKILL.md' | cut -d/ -f1 | sort)"
for s in $skills; do
  [ "$(sed -n 's/^name: *//p' "$s/SKILL.md" | head -n 1)" = "$s" ] || ng "$s/SKILL.md の name がディレクトリ名と違う"
done
[ "$(grep -oE '^\| \[[a-z0-9-]+\]' README.md | tr -d '|[] ' | sort)" = "$skills" ] \
  || ng 'README.md の skill の表が，SKILL.md のあるディレクトリと合わない'
[ "$(git ls-files | grep / | cut -d/ -f1 | sort -u)" = "$skills" ] \
  || ng '直下に SKILL.md の無いディレクトリがある．直下のディレクトリはすべて skill として ~/.claude/skills に張られる'

while read -r kind flag; do
  command -v "$kind" >/dev/null || { ng "kind-flags.json: $kind が PATH に無く，$flag を確かめられない"; continue; }
  "$kind" --help 2>&1 | grep -qE -- "(^|[[:space:],])$flag([[:space:],=]|$)" \
    || ng "kind-flags.json: $kind --help に $flag が無い"
done < <(jq -r '.kinds | to_entries[] | .key as $k | .value | to_entries[]
  | select(.key | test("^(new_session|trust|source)$|_env$") | not)
  | .value[] | select(startswith("-")) | "\($k) \(.)"' herdr-agent-team/config/kind-flags.json | sort -u)

[ "$fail" = 0 ] && echo 'check.sh: ok'
exit "$fail"

#!/usr/bin/env bash
set -u
cd "$(dirname "$0")"
fail=0
ng() { printf 'NG %s\n' "$*" >&2; fail=1; }

git grep -n '/Users/' -- ':!check.sh' && ng '個人の絶対パス/Users/がある．~で書く'
git grep -nE '、|。' -- '*.md' '*.html' '*.json' ':!README.md' && ng '「、」「。」がある．「，」「．」で書く'

skills="$(git ls-files '*/SKILL.md' | cut -d/ -f1 | sort)"
for s in $skills; do
  [ "$(sed -n 's/^name: *//p' "$s/SKILL.md" | head -n 1)" = "$s" ] || ng "${s}/SKILL.mdのnameがディレクトリ名と違う"
done
[ "$(grep -oE '^\| \[[a-z0-9-]+\]' README.md | tr -d '|[] ' | sort)" = "$skills" ] \
  || ng 'README.mdのskillの表が，SKILL.mdのあるディレクトリと合わない'
[ "$(git ls-files | grep / | cut -d/ -f1 | sort -u)" = "$skills" ] \
  || ng '直下にSKILL.mdの無いディレクトリがある．直下のディレクトリはすべてskillとして~/.claude/skillsに張られる'

flags=$(jq -er '.kinds | to_entries[] | .key as $k | .value | to_entries[]
  | select(.key | test("^(new_session|trust|source)$|_env$") | not)
  | .value[] | select(startswith("-")) | "\($k) \(.)"' herdr-agent-team/config/kind-flags.json) || {
  ng 'kind-flags.json: CLIフラグを読めない'
  exit "$fail"
}
while read -r kind flag; do
  command -v "$kind" >/dev/null || { ng "kind-flags.json: ${kind}がPATHに無く，${flag}を確かめられない"; continue; }
  "$kind" --help 2>&1 | grep -qE -- "(^|[[:space:],])$flag([[:space:],=]|$)" \
    || ng "kind-flags.json: ${kind} --helpに${flag}が無い"
done < <(sort -u <<<"$flags")

t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
mkdir -p "$t/notes"
cp math-study-note/references/html-template.html "$t/notes/20260101_t_study_note.html"
touch "$t/notes/YYYYMMDD_xxx.md" "$t/DESIGN.md"
uv run -q --script math-study-note/scripts/check_note.py "$t/notes/20260101_t_study_note.html" \
  || ng 'math-study-note: html-template.htmlがcheck_note.pyを通らない'

g="$t/study_guide"
mkdir -p "$g/01_background" "$g/02_foundations" "$g/03_core" "$g/04_into_research" "$g/05_knowledge_map"
printf '# 教材\n\nステージ: PoC段階\n' > "$g/README.md"
printf '# 前提\n\n次に読むファイル：../02_foundations/\n' > "$g/01_background/01_intro.md"
bash research-study-guide/scripts/check-study-guide.sh "$g" || ng 'research-study-guide: 正しい構成をcheck-study-guide.shが通さない'

mkdir -p "$t/experience/global"
printf -- '---\ntype: decision\n---\n**判断**: x\n関連: [[other-record]]\n' > "$t/experience/global/some-record.md"
bash wrap-up/scripts/check-experience.sh "$t/experience" || ng 'wrap-up: 正しいレコードをcheck-experience.shが通さない'

[ "$fail" = 0 ] && echo 'check.sh: ok'
exit "$fail"

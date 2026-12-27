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

t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
mkdir -p "$t/notes"
cp math-study-note/references/html-template.html "$t/notes/20260101_t_study_note.html"
touch "$t/notes/YYYYMMDD_xxx.md" "$t/DESIGN.md"
uv run -q --script math-study-note/scripts/check_note.py "$t/notes/20260101_t_study_note.html" \
  || ng 'math-study-note: html-template.htmlがcheck_note.pyを通らない'

mkdir -p "$t/experience/global"
printf -- '---\ntype: decision\n---\n**判断**: x\n関連: [[other-record]]\n' > "$t/experience/global/some-record.md"
bash wrap-up/scripts/check-experience.sh "$t/experience" || ng 'wrap-up: 正しいレコードをcheck-experience.shが通さない'

git -C "$t" init -q pstack-repo && git -C "$t/pstack-repo" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m base
printf 'brief\n' > "$t/brief.md"
w="$(cd "$t/pstack-repo" && HERDR_TEAM_WORKSPACES="$t/ws" bash "$OLDPWD/pstack-hc/scripts/spawn.sh" --dry-run --name w1 --kind codex --model gpt-6.2-sol --effort medium --fast --write --worktree HEAD --brief "$t/brief.md")"
for x in "--cwd $t/ws/pstack-repo/w1" 'CODEX_HOME=' '-s workspace-write' '-a never' '-m gpt-6.2-sol' 'model_reasoning_effort' 'service_tier=' '.git/worktrees/w1' '.git/refs/heads/pstack/w1 ' '.git/logs/refs/heads/pstack/w1 '; do
  grep -qF -- "$x" <<<"$w" || ng "pstack-hc: codexの実装workerのコマンドに${x}が無い"
done
o="$(cd "$t/pstack-repo" && HERDR_TEAM_WORKSPACES="$t/ws" bash "$OLDPWD/pstack-hc/scripts/spawn.sh" --dry-run --name o1 --kind opencode --model opencode-go/m --effort max --write --worktree HEAD --brief "$t/brief.md")"
for x in "--cwd $t/ws/pstack-repo/o1" 'opencode run --standalone' '-m opencode-go/m#max' 'git\ push' 'external_directory' 'sandbox-exec' 'deny\ file-write' 'edit\":\"allow'; do
  grep -qF -- "$x" <<<"${o//\\#/#}" || ng "pstack-hc: opencodeの実装workerのコマンドに${x}が無い"
done
r="$(cd "$t/pstack-repo" && bash "$OLDPWD/pstack-hc/scripts/spawn.sh" --dry-run --name r1 --kind claude --model opus --effort high --effort-reason user --brief "$t/brief.md")"
for x in '--permission-mode auto' '--model opus' '--effort high'; do
  grep -qF -- "$x" <<<"$r" || ng "pstack-hc: claudeのworkerのコマンドに${x}が無い"
done
grep -qF 'pstack-hc-write=1' <<<"$w" && ! grep -qF 'pstack-hc-write=1' <<<"$r" || ng 'pstack-hc: label pstack-hc-writeが実装workerだけに付いていない'

for k in claude codex; do
  ! (cd "$t/pstack-repo" && HERDR_TEAM_WORKSPACES="$t/ws" bash "$OLDPWD/pstack-hc/scripts/spawn.sh" --name "h-$k" --kind "$k" --effort high --worktree HEAD --brief "$t/brief.md" >/dev/null 2>&1) && [ ! -e "$t/ws/pstack-repo/h-$k" ] || ng "pstack-hc: ${k}を理由なしのhighで起動できる"
  grep -qF medium <<<"$(cd "$t/pstack-repo" && bash "$OLDPWD/pstack-hc/scripts/spawn.sh" --dry-run --name "m-$k" --kind "$k" --brief "$t/brief.md")" || ng "pstack-hc: ${k}のeffortの既定がmediumでない"
done

[ "$fail" = 0 ] && echo 'check.sh: ok'
exit "$fail"

#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage: spawn.sh --name <name> --kind claude|codex --brief <file>
                [--model <m>] [--effort <e>] [--account <a>] [--write]
                [--worktree <rev> | --cwd <dir>] [--poteto] [--dry-run]
EOF
  exit 2
}

name="" kind="" brief="" model="" effort="" account=personal write=0 rev="" cwd="" poteto=0 dry=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name) name="$2"; shift 2 ;;
    --kind) kind="$2"; shift 2 ;;
    --brief) brief="$2"; shift 2 ;;
    --model) model="$2"; shift 2 ;;
    --effort) effort="$2"; shift 2 ;;
    --account) account="$2"; shift 2 ;;
    --write) write=1; shift ;;
    --worktree) rev="$2"; shift 2 ;;
    --cwd) cwd="$2"; shift 2 ;;
    --poteto) poteto=1; shift ;;
    --dry-run) dry=1; shift ;;
    *) usage ;;
  esac
done
[ -n "$name" ] && [ -f "$brief" ] || usage
case "$kind" in claude|codex) ;; *) usage ;; esac

workspaces="${HERDR_TEAM_WORKSPACES:-$HOME/herdr/workspaces}"
repo="$(git rev-parse --show-toplevel)"
branch=""
if [ -n "$rev" ]; then
  cwd="$workspaces/$(basename "$repo")/$name"
  branch="pstack/$name/work"
  [ "$dry" = 1 ] || git -C "$repo" worktree add -q -b "$branch" "$cwd" "$rev"
fi
cwd="${cwd:-$repo}"

pstack="$(jq -r '.plugins["pstack@cursor-plugins"][0].installPath // empty' "$HOME/.claude/plugins/installed_plugins.json" 2>/dev/null || true)"
task="$(
  if [ "$poteto" = 1 ]; then
    printf '最初に %s/skills/poteto-mode/SKILL.md を，Principlesの索引も含めて全部読む．\n\n' "$pstack"
  fi
  cat "$brief"
  cat <<EOF

---
作業場所: $cwd${branch:+（branch ${branch}）}
- agentを起動しない（subagent・hc run・codex execを使わない）．判断に迷ったら，最後の返答に質問として書いて止まる
- commitは，この指示書が許可したときだけ，作業場所のbranchに行う．push・merge・PRの作成はしない
- 最後の返答に，結果の要約，変更したファイル，commitしたならそのSHA，実行した検証とその結果を書く
EOF
)"

if [ "$kind" = codex ]; then
  sandbox=read-only; [ "$write" = 1 ] && sandbox=workspace-write
  cmd=(env "CODEX_HOME=$HOME/.codex-$account" codex -s "$sandbox" -a never)
  [ -z "$model" ] || cmd+=(-m "$model")
  [ -z "$effort" ] || cmd+=(-c "model_reasoning_effort=\"$effort\"")
  if [ "$write" = 1 ] && [ -n "$branch" ]; then
    common="$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir)"
    gitdir="$common/worktrees/$name"
    [ "$dry" = 1 ] || gitdir="$(git -C "$cwd" rev-parse --absolute-git-dir)"
    cmd+=(--add-dir "$gitdir" --add-dir "$common/objects" --add-dir "$common/refs/heads/pstack/$name" --add-dir "$common/logs/refs/heads/pstack/$name")
  fi
  trust='Trust this folder?'; keys=(enter)
else
  cmd=(claude --permission-mode auto)
  [ -z "$model" ] || cmd+=(--model "$model")
  [ -z "$effort" ] || cmd+=(--effort "$effort")
  trust='Yes, I trust this folder'; keys=(down enter)
fi
cmd+=("$task")

if [ "$dry" = 1 ]; then
  printf '%q ' hc run --bg --json --name "$name" --cwd "$cwd" --label pstack-hc=1 -- "${cmd[@]:0:${#cmd[@]}-1}"
  printf '<task>\n'
  exit 0
fi

addr="$(hc run --bg --json --name "$name" --cwd "$cwd" --label pstack-hc=1 -- "${cmd[@]}" | jq -r .address)"

for _ in $(seq 1 60); do
  sleep 1
  case "$(hc get "$addr" --json | jq -r '.status.state // empty')" in working|idle|done) break ;; esac
  hc read "$addr" --lines 30 | grep -qF "$trust" || continue
  if [[ "$cwd/" == "$workspaces/"* ]] && git -C "$repo" worktree list --porcelain | grep -qxF "worktree $cwd"; then
    for k in "${keys[@]}"; do hc keys "$addr" "$k" >/dev/null; sleep 0.3; done
  else
    printf 'blocked: %s に信頼の確認が出ている．hc read %s で読み，userに答えてもらう\n' "$cwd" "$addr" >&2
    break
  fi
done

jq -n --arg t "$addr" --arg c "$cwd" --arg b "$branch" '{terminal: $t, cwd: $c, branch: $b}'

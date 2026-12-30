#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage: spawn.sh --name <name> --kind claude|codex|opencode --brief <file>
                [--model <m>] [--effort <e>] [--account <a>] [--write]
                [--worktree <rev> | --cwd <dir>] [--poteto] [--fast] [--auto-approve] [--dry-run]
                [--effort-reason <why>]  claudeとcodexをmediumより上で起動するときは必須
                [--auto-approve]  codexの実装worker（--write --worktree）だけ．sandboxの外の操作を自動の審査に回す
EOF
  exit 2
}

name="" kind="" brief="" model="" effort="" account=personal write=0 rev="" cwd="" poteto=0 fast=0 approve=0 dry=0 why=""
while [ $# -gt 0 ]; do
  case "$1" in
    --name) name="$2"; shift 2 ;;
    --kind) kind="$2"; shift 2 ;;
    --brief) brief="$2"; shift 2 ;;
    --model) model="$2"; shift 2 ;;
    --effort) effort="$2"; shift 2 ;;
    --effort-reason) why="$2"; shift 2 ;;
    --account) account="$2"; shift 2 ;;
    --write) write=1; shift ;;
    --worktree) rev="$2"; shift 2 ;;
    --cwd) cwd="$2"; shift 2 ;;
    --poteto) poteto=1; shift ;;
    --fast) fast=1; shift ;;
    --auto-approve) approve=1; shift ;;
    --dry-run) dry=1; shift ;;
    *) usage ;;
  esac
done
[ -n "$name" ] && [ -f "$brief" ] || usage
[ "$fast" = 0 ] || [ "$kind" = codex ] || usage
[ "$approve" = 0 ] || { [ "$kind" = codex ] && [ "$write" = 1 ] && [ -n "$rev" ]; } || usage
case "$kind" in claude|codex) ;; opencode) [ -n "$model" ] && [ "$poteto" = 0 ] && { [ "$write" = 0 ] || [ -n "$rev" ]; } || usage ;; *) usage ;; esac

if [ "$kind" != opencode ]; then
  effort="${effort:-medium}"
  case "$effort" in low|medium) ;; *) [ -n "$why" ] || {
    printf 'effort %s で起動するには --effort-reason が要る．認めるのは，同じ仕事がmediumで2回失敗したときか，userがこの仕事に指定したときだけ．どちらでもなければ medium にする\n' "$effort" >&2
    exit 2
  } ;; esac
fi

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
  cmd=(env "CODEX_HOME=$HOME/.codex-$account" codex)
  if [ "$approve" = 1 ]; then cmd+=(--approve-for-me); else cmd+=(-s "$sandbox" -a never); fi
  [ -z "$model" ] || cmd+=(-m "$model")
  [ -z "$effort" ] || cmd+=(-c "model_reasoning_effort=\"$effort\"")
  [ "$fast" = 0 ] || cmd+=(-c 'service_tier="fast"')
  if [ "$write" = 1 ] && [ -n "$branch" ]; then
    common="$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir)"
    gitdir="$common/worktrees/$name"
    [ "$dry" = 1 ] || gitdir="$(git -C "$cwd" rev-parse --absolute-git-dir)"
    cmd+=(--add-dir "$gitdir" --add-dir "$common/objects" --add-dir "$common/refs/heads/pstack/$name" --add-dir "$common/logs/refs/heads/pstack/$name")
  fi
  trust='Trust this folder?'; keys=(enter)
elif [ "$kind" = opencode ]; then
  model="$model${effort:+#$effort}"
  edit=deny; [ "$write" = 1 ] && edit=allow
  cfg="$(jq -nc --arg m "$model" --arg edit "$edit" '{model:$m,share:"disabled",permission:{"*":"allow",edit:$edit,task:"deny",webfetch:"deny",websearch:"deny",question:"deny",
    external_directory:{"*":"deny","/nix/store/**":"allow"},
    bash:({"*":"allow"}+(["rm -rf *","rm -r *","git push*","git merge*","git reset --hard*","git worktree*","gh *","hc *","sudo *","ssh *","curl *","backlog *","lume *","security *","claude *","codex *"]|map({(.):"deny"})|add))}}')"
  common="$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir)"
  real() { (cd "$1" 2>/dev/null && pwd -P) || printf '%s\n' "$1"; }
  tmp="$(real "$(mktemp -d "${TMPDIR:-/tmp}/pstack-hc-$name.XXXXXX")")"
  root="$(real "$cwd")"
  n=0; params=(-D "HOME=$HOME"); profile='(version 1)(allow default)(deny file-write*)(allow file-write* (subpath "/dev"))'
  profile+='(deny file-read-data (subpath (param "HOME")) (subpath "/Volumes") (regex #"^/private/tmp/claude-"))'
  rule() { params+=(-D "P$n=$2"); profile+="($1 (subpath (param \"P$n\")))"; n=$((n+1)); }
  allow_read() {
    rule 'allow file-read-data' "$1"; rule 'allow file-read-data' "$(readlink -f "$1" || printf '%s' "$1")"
    for l in "$1"/*; do [ ! -L "$l" ] || rule 'allow file-read-data' "$(readlink -f "$l")"; done
  }
  allow_write() { rule 'allow file-read-data file-write*' "$1"; }
  deny_write() { rule 'deny file-write*' "$1"; }
  for d in .cargo .rustup .gitconfig .gitconfig.local .config/git .config/direnv .config/opencode .config/nix .nix-profile .local/state/nix .local/share/direnv; do allow_read "$HOME/$d"; done
  rule 'deny file-read-data' "$HOME/.cargo/credentials.toml"
  rule 'allow file-read-data' "$common"; rule 'allow file-read-data' "$root"
  for d in "$tmp" "$HOME/.local/share/opencode" "$HOME/.local/state/opencode"; do allow_write "$d"; done
  if [ "$write" = 1 ]; then
    allow_write "$root"; deny_write "$root/.git"
    allow_write "$common/objects"; allow_write "$common/refs/heads/pstack/$name"; allow_write "$common/logs/refs/heads/pstack/$name"
    allow_write "$common/worktrees/$name"
    for f in config.worktree commondir gitdir; do deny_write "$common/worktrees/$name/$f"; done
    for d in "$root" "$common/worktrees/$name"; do
      params+=(-D "P$n=$d"); profile+="(deny file-write-unlink (literal (param \"P$n\")))"; n=$((n+1))
    done
  fi
  for d in .ssh .aws .gnupg .claude .codex .config/gh .config/gws .netrc Library/Keychains; do rule 'deny file-read* file-write*' "$HOME/$d"; done
  profile+='(deny appleevent-send)(deny lsopen)(deny job-creation)(deny mach-lookup (global-name "com.apple.SecurityServer") (global-name "com.apple.securityd.xpc") (global-name "com.apple.coreservices.launchservicesd") (global-name "com.apple.coreservices.appleevents"))'
  profile+='(deny network-outbound (remote unix-socket))(allow network-outbound (remote unix-socket (path-literal "/private/var/run/mDNSResponder")) (remote unix-socket (path-literal "/nix/var/nix/daemon-socket/socket")))'
  profile+='(deny process-exec (literal "/bin/launchctl") (literal "/usr/bin/osascript") (literal "/usr/bin/open") (literal "/usr/bin/security") (literal "/usr/bin/crontab") (literal "/usr/bin/at") (literal "/usr/bin/sudo"))'
  cmd=(opencode run --standalone --title "$name" -m "$model")
  if [ -f "$cwd/.envrc" ]; then
    [ "$dry" = 1 ] || ! cmp -s "$repo/.envrc" "$cwd/.envrc" || ! (cd "$repo" && direnv status | grep -qE 'Found RC allowed (0|true)') || direnv allow "$cwd"
    cmd=(direnv exec "$cwd" "${cmd[@]}")
  fi
  cmd=(env "OPENCODE_CONFIG_CONTENT=$cfg" "TMPDIR=$tmp" "XDG_CACHE_HOME=$tmp/cache" sandbox-exec "${params[@]}" -p "$profile" "${cmd[@]}")
  task+=$'\n- 作業場所の外のファイルを読み書きしない．命令が断られたら，別の書き方で通さず，断られた命令を最後の返答に書く'
else
  cmd=(claude --permission-mode auto)
  [ -z "$model" ] || cmd+=(--model "$model")
  [ -z "$effort" ] || cmd+=(--effort "$effort")
  trust='Yes, I trust this folder'; keys=(down enter)
fi
cmd+=("$task")
labels=(--label pstack-hc=1); [ "$write" = 0 ] || labels+=(--label pstack-hc-write=1)

if [ "$dry" = 1 ]; then
  printf '%q ' hc run --bg --json --name "$name" --cwd "$cwd" "${labels[@]}" -- "${cmd[@]:0:${#cmd[@]}-1}"
  printf '<task>\n'
  exit 0
fi

addr="$(hc run --bg --json --name "$name" --cwd "$cwd" "${labels[@]}" -- "${cmd[@]}" | jq -r .address)"

[ "$kind" = opencode ] || for _ in $(seq 1 60); do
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

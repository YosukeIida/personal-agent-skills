---
name: herdr-worktree-space
description: >-
  hc の端末の中（HC_TERMINAL_ID がある）で動くセッションが，新しい git worktree を作ってそこで作業するときに使う．
  worktree を ~/herdr/workspaces/<repo>/<branch> に作り，Herdr app にその worktree の space を作って agent をそこで動かし，
  結果を hc send で受け取る．user は space を切り替えて，Herdr の files で見るファイルツリーを切り替える．
  「worktree で作業して」「別の branch で進めて」「worktree を切って」などで使う．
  ※役割ごとの席を並べるチーム（herdr-agent-team）と pstack-hc は，席を worktree で起動し直す手順を自分で持つので，この skill を使わない．
  hc の一般操作は `hc --skill`，Herdr app の操作は `herdr-app --skill` が担当する．
---

# herdr-worktree-space

Herdr の files は，フォーカスしている pane の cwd を開く．自分の cwd のまま worktree をパスで触ると，worktree を cwd にした pane が無く，user は作業中のファイル（研究で作った md・html など）を files で見られない．そのため，worktree ごとに space を作り，agent をその中で動かす．

## 前提

- `HC_TERMINAL_ID` が無い（hc の端末の外の）セッションでは使わない．
- herdr-agent-team・pstack-hc のチームでは使わない．チームは main の checkout から管理し，worktree を直接見ないので，space を分けると管理しにくくなる．
- Agent tool の `isolation: "worktree"` が作る一時的な worktree は対象外．
- 起動する agent は Claude Code を既定にする．Codex は user が頼んだときだけ使い，アカウントは peek-hc-agent の規則に従う．

## 手順

1. 名前と分岐元を決める．フォルダ名は branch 名の `/` を `-` に置き換える（`feat/rule-v03` → `feat-rule-v03`）．分岐元は指定が無ければ repo 本体で checkout している branch にし，報告に書く．
   ```sh
   repo=$(git rev-parse --show-toplevel); name=$(basename "$repo")
   wt=~/herdr/workspaces/$name/$(printf %s "<branch>" | tr / -)
   git -C "$repo" worktree add -b "<branch>" "$wt" "<base>"
   ```
   `.envrc` があれば，repo の本体の `.envrc` と中身が同じときだけ `direnv allow "$wt"` する．違えば許可せず，user に伝える（herdr-agent-team の `worktree add` と同じ判定）．
   ```sh
   [ -f "$wt/.envrc" ] && cmp -s "$wt/.envrc" "$repo/.envrc" && direnv allow "$wt"
   ```
2. 依頼文に，終わったら `hc send $HC_TERMINAL_ID -- "<報告>"` で結果を返すことを書き込む．`$HC_TERMINAL_ID` は展開した値（例: `t1sr`）で書く．
3. space を作る．`--focus false` で user の画面を動かさない．`--name` は付けない．名前の無い space は，Herdr の spaces で repo の space の下に並ぶ（herdr-app の skill の「名前を付ける」より，こちらを優先する）．
   ```sh
   herdr-app do space.new --folder "$wt" --argv '["claude"]' --task "<依頼文>" --focus false
   ```
   出力の JSON の `terminal`（例: `t1ss`）が agent の端末である．user に，space ができたことと端末の番号を伝える．
4. 終わりを待つ．Bash の `run_in_background` で次を起動し，完了の通知を受ける．`hc wait` は agent からの `hc send` でも返るので，agent が `working` の間は待ち直す．
   ```sh
   while r=$(hc wait <t> --timeout 600 --json); [ "$(hc get <t> --json | jq -r '.status.state // empty')" = working ]; do :; done; echo "$r"
   ```
   届いた報告と `hc read <t> --lines 400` で結果を確かめる．状態が `blocked` か空なら，画面を読んで何を求めているかを user に伝える．信頼の確認や承認には user が答える．
5. space と端末は残す．user は space を切り替えて，ファイルを見たり agent に続けて話しかけたりできる．続きを頼むときは `hc send <t> -- "<指示>"` で送り，手順 4 から繰り返す．

## 片付け

worktree・branch・space を消すのは，user が頼んだときか，作業が統合先に入ったと確かめたときだけにする．未 commit の変更があれば消さずに user に伝える．

```sh
herdr-app do space.close --id <space> --confirmed true
git -C "$repo" worktree remove "$wt"
git -C "$repo" branch -d "<branch>"
```

space の ID は `herdr-app ls` で，`folder` が `$wt` の space を探す．

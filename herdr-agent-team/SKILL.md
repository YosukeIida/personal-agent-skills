---
name: herdr-agent-team
description: >-
  herdr-core（hc）と Herdr app で，役割ごとの agent の席（design / orchestrator / implementation / review）を
  design のタブに分割して並べ，orchestrator が hc send / hc wait で implementation / review に仕事を渡して結果を受け取る．
  席ごとに kind（claude / codex / opencode）・model・effort・アカウント（personal / labteam）を設定で選ぶ．
  「herdr でエージェントチームを起動して」「チームを立てて」「orchestrator を立てて」
  「席の状態を見せて」「チームを畳んで」などで使う．
  ※hc・Herdr app の一般操作は `hc --skill`・`herdr-app --skill` が担当する．
---

# herdr-agent-team

## 使い方（design 側）

design のタブには design のペインだけがある状態で `up` する．
ペインを置くたびに focus が design のタブへ移る（`references/boundaries.md`）．
並びを作り直すときは，席のペインを `herdr-app do terminal.park --terminal <t>` で外してから `up` する．

```bash
S=~/.claude/skills/herdr-agent-team/scripts/herdr-team.sh
bash $S --help                                 # コマンドの一覧（restart・worktree・waitもここにある）

bash $S init --team <T> --repo <repo>          # 既定の席（config/defaults.json）で設定を作る
bash $S init --team <T> --repo <repo> --set implementation.model=gpt-6.2-sol --set implementation.effort=medium \
  --set implementation-2.kind=opencode --set implementation-2.model=opencode-go/glm-5.3-flash
bash $S up --team <T>                          # 席を起動してペインに並べる（冪等．ペインの無い席だけを正しい位置に足す）
bash $S tell --team <T> --role orchestrator --envelope ~/.config/herdr-agent-team/<T>/envelopes/<file>.md
bash $S status --team <T>
bash $S down --team <T>                        # このチームの端末だけを終える
```

## 知らないと踏むこと

1. **designを別の端末で起こし直したら，その端末で`up`を実行する．** 報告先がその端末に移り，動いている席はそのまま残る．
2. **worker は報告せずに止まることがある**（GLM，2026-11-04）．turn の終わりは core が orchestrator に知らせるので，
   orchestrator が画面を読んで促す．
3. **repo に `backlog/` があると，orchestrator が単位ごとの task を本体の checkout で更新する**（`references/backlog.md`）．task の状態が tasks タブに出る．backlog の変更は，統合先へ commit するときに一緒に入れる．

## 試すとき

skill自体を試すときは，`HERDR_TEAM_CONFIG_DIR`と`HERDR_TEAM_WORKSPACES`をscratchpadに向けて`init`から`down`までを流し，`~/.config`と`~/herdr/workspaces`に残さない．

## この skill が持たないもの

何を委譲するか・どう判断するか・intent-cli のワークフロー（`references/boundaries.md`）．

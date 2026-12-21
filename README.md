# personal-agent-skills

Yosuke の汎用 Claude Code / Codex skills 集。

もともと [dotfiles](https://github.com/YosukeIida/dotfiles) の `agents/skills/` に
置いていた汎用 skill 群をこのリポジトリに分離した。個人ワークフロー専用・非公開の skill は
別の private overlay リポジトリに残しているため、ここにあるのは他者にも役立つ・公開できる
skill のみ。

## レイアウト

リポジトリ直下に `<skill-name>/SKILL.md` を置く root-level レイアウト。

```
personal-agent-skills/
├── design-deliberation/
│   └── SKILL.md
├── ...
└── README.md
```

## インストール方法

他者がこのリポジトリの skill を利用する場合は `gh skill` コマンドで個別にインストールできる。

```bash
gh skill install YosukeIida/personal-agent-skills <skill-name> --agent claude-code --scope user
```

例:

```bash
gh skill install YosukeIida/personal-agent-skills wrap-up --agent claude-code --scope user
```

## skill 一覧

| skill | 概要 |
|---|---|
| [design-deliberation](design-deliberation/SKILL.md) | 妥当な答えが複数あり得る難しい決定のための Claude の進め方（設計選択・トレードオフの検討） |
| [devshell-setup](devshell-setup/SKILL.md) | repo の開発環境（Python は uv、node・bun や言語の外の道具は Nix devshell）を用意・確認・保守する |
| [grant-figure-assets](grant-figure-assets/SKILL.md) | Create reusable monochrome figure assets for Japanese academic grant proposals such as JSPS DC1 |
| [herdr-agent-team](herdr-agent-team/SKILL.md) | herdr-core（hc）と Herdr app で役割ごとの agent の席を並べ、orchestrator が仕事を渡して結果を受け取る |
| [herdr-worktree-space](herdr-worktree-space/SKILL.md) | hc 端末内で新しい git worktree を作成し、Herdr app にその worktree の space を作って agent を動かす |
| [install-skill](install-skill/SKILL.md) | Install a Claude Code `.skill` file into dotfiles-private or personal-agent-skills |
| [math-study-note](math-study-note/SKILL.md) | 研究の数理（測定設計・定理・手法の破れ）を、数式を追って理解できる学習用ノート（md か KaTeX 図解 HTML のどちらか1本）に再構成する（[出力例・比較](math-study-note/README.md)） |
| [peek-hc-agent](peek-hc-agent/SKILL.md) | Codex（または別の Claude Code）を herdr-core の端末として起動し、Herdr app の peek で作業を見られる形で委譲する |
| [pstack-hc](pstack-hc/SKILL.md) | 公式の pstack を書き換えずに使い、subagent だけを herdr-core の端末の Codex・Claude Code として起動する |
| [spec-kit](spec-kit/SKILL.md) | GitHubのSpec Kitを，入っていないprojectには自作のpreset・extensionと一緒に入れ，入っているprojectでは`speckit-*`に渡す．ERDなどの出どころも調べる |
| [wrap-up](wrap-up/SKILL.md) | セッション終了時に、user が下した判断を理由・前提つきで抽出し、レビューを経て experience へ昇格させる |

各 skill の詳細なトリガー条件・使い方は各ディレクトリの `SKILL.md` を参照。

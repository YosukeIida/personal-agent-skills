# このスキルが持つもの / 持たないもの

## 持つもの

hcとherdr-appの機械的な操作（`scripts/herdr-team.sh`）．

## 持たないもの

| 領域 | 正本 |
|---|---|
| 何を委譲するか，どう分けるか，完了の判断 | design（人間）と orchestrator の判断 |
| packet / issue / PR / label / closeout | intent-cli を使う domain なら `intent-cli guide ...` |
| hc・Herdr app の一般操作 | `hc --skill`・`herdr-app --skill` |

## design のタブに並べる理由と幅

user が読み書きするのは design だけなので，design を一番広く（45%）取る．orchestrator は普段見ないが，
サイドバーの木の親になり，止まったときに画面を読むため，細く（20%）残す．レーン 1 の implementation と review は
右の列に上下で置く（35%）．レーン 2 以降は design の画面を変えないように，1 レーン 1 タブに上下で置く．1 タブは 4 ペインまでになる（owner の指定，2026-11-22）．

席のペインを置く`herdr-app do terminal.keep`の基準は focus 中のペインで，基準を指す引数が無い．そのため置くたびに focus が design のタブへ移り，user が別の space を見ていても画面が動く．
focus を動かさない `hc label` の取り込みはタブの木の最後の端末の右にしか足せず，上下に重ねられないので採らない（2026-11-22 に一度採り，owner の指定で戻した）．
`pane.split --pane` は focus を動かさないが，新しい端末を作るので `hc run --parent` で起こした席を取り込めない．上流の herdrdev/herdr-app #883 が入れば，focus を動かさずに上下に置ける．

## 席のセッション

席は単位（design から来た 1 件の仕事）ごとに新しいセッションで始め，単位の中（実装 → レビューの指摘 → 修正）は同じセッションで続ける．
修正の往復では直前の文脈が効き，単位をまたぐと前の単位の文脈が雑音になり，トークンを使い，圧縮で古い指示と新しい指示が混ざるためである．
仕事の正しさは指示書が持ち，同じセッションを続けるのは読み直しを省く最適化に過ぎない．

## worktree と起動し直し

worktree は Orca と同じく専用の場所 `~/herdr/workspaces/<repo>/<unit>` に置き，席は単位ごとにその worktree で起動し直す．
作業ディレクトリが worktree になるので，Codex の sandbox がそこへ書け，`git`・相対パス・devshell（起動時の `.envrc` を agent-switch の shim が読む）がそのまま効く．
席を repo の隣の worktree で動かしていた ararat では，Codex が新しい worktree に書けず止まった（2026-11-06）．

- 初めてのフォルダでは claude も Codex も信頼の確認を出す．親のディレクトリを信頼しても，下の git の作業ツリーでは改めて出る．
  Codex は起動時の `-c projects."<path>".trust_level` でも消えない（2026-11-06 に確かめた）．skillが作ったworktreeの外で出た確認には答えず，designが判断する

kind ごとの操作（2026-11-06，claude 2.1.316・codex 0.166.0・opencode 2.2.5 で，切り替え後に前の指示を答えられないことを確かめた）:

- opencode: OpenCode は開いたセッションのタブを作業ディレクトリごとに `~/.local/state/opencode/latest/tui/tabs.json` に残し，起動のたびに開き直す．
  `/new`（`ctrl+x n`）はタブを足すので使わない．Orca 版のチームで仕事ごとに `/new` を送り，ararat のタブが 32 個に増えた

## kind の選び方（2026-11-05）

- **claude**・**codex**（0.166.0）・**opencode**（2.2.5）は，どれも OSC 7501 で状態（idle・working・done）を報告した．
  報告しない agent は `hc wait` で終わりを判定できないので，席にしない．
- opencode の model は `OPENCODE_CONFIG_CONTENT` で渡す．`#max` などの variant（effort）が効くかは確かめていない
  （`opencode debug config` で env 側の variant が落ちて見えた）．

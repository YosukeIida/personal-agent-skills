# backlog で task の状態を持つ

repo に `backlog/` があるときに，herdr-agent-team の orchestrator と pstack-hc の親（poteto-mode を動かすセッション）が従う．
Herdr app の tasks タブは，この task（申告）と，hc の端末の状態・統合先への取り込み（実態）を並べて表示する．

## 誰がどこに書くか

- 書くのは orchestrator（pstack-hc では親）だけ．実装・review の席や子には backlog を触らせない．
- repo の本体の checkout（統合先の branch．ararat は `develop`）で書く．worktree の中では書かない（worktree ごとに task が写り，ID が重なる）．
- backlog の MCP が使えるなら MCP，使えない席（Codex など）は CLI を使う．
- backlog の変更は自分では commit しない．commit は，統合先へ commit する人（design，または user が許可した人）がまとめて入れる．tasks タブは作業ツリーのファイルを読むので，commit 前でも表示される．

## task の切り方

- 1 つの仕事（herdr-agent-team の単位，pstack の計画の 1 つの変更）に task を 1 つ作り，label `unit:<unit>` を付ける．`<unit>` は worktree の単位の名前と同じにする．
- 調べてから直すような仕事は，進めながら子の task に分けてよい（`-p <親の id>`）．分け方は仕事に合わせて決める．
- まだ誰にも渡していない仕事は `To Do` で作る．

## 書き方（tasks タブで要点が掴めるように）

tasks タブは，行にタイトルを，押したときの下半分に description・notes の最後の 1 行・受け入れ条件・final summary を出す．全文と報告は「根拠のファイル」から開く．詳しい経緯は報告（`reports/`）に書き，task には要点だけを書く．

- **タイトル**: どこの・何が（症状か作るもの）を短く書く．例「Sidebar: 折りたたみ後の選択が消える」「F: 取り込み画面の遷移の mock を作る」．「対応」「修正」だけのタイトルにしない
- **description**（作るときに書く．以後は前提が変わったときだけ直す）: 次の 3 行．実装の詳細は書かない
  - `問題: <何が起きている／何が無い>`
  - `なぜ: <放っておくと何が困るか>`
  - `終わり: <どうなれば完了か．受け入れ条件の要約>`
- **受け入れ条件**（`--ac`）: 確かめられる結果を 1 行ずつ．満たしたら `--check-ac`
- **notes**（`--append-notes`）: 1 回に 1 行．tasks タブは最後の 1 行だけを出すので，「いまどこで，次に何をするか」を書く．Blocked では最後の 1 行を「誰に・何を聞いているか（選択肢があれば並べる）」にする
- **final summary**（Done にするとき）: 何が変わったかを 1〜2 行と，統合した commit

```bash
cd <repo の本体> && backlog task create "<どこの・何が>" -l unit:<unit> -s "In Progress" --ref <指示書のパス> --plain \
  -d $'問題: …\nなぜ: …\n終わり: …' --ac "<確かめられる結果>"
backlog task edit <id> -s Review --append-notes "review-2 に渡した．次は判定を待つ"
backlog task edit <id> -s Blocked --append-notes "owner に聞いている: SQ-2 は 0 pt に丸めるか，4 pt を残すか"
backlog task edit <id> -s Done --final-summary "<変わったこと>（<commit>）"
```

## 状態

repo の `backlog/config.yml` の `statuses` にあるものだけを使う．`Review`・`Blocked` が無い repo では `In Progress` のままにして，notes に書く．

| 状態 | いつ |
|---|---|
| `To Do` | 仕事はあるが，まだ席・子に渡していない |
| `In Progress` | 実装・調査・修正の席（子）に渡した |
| `Review` | review の席（子）に渡した |
| `Blocked` | design・user の判断を待って止めた．notes に何を待っているかを書く |
| `Done` | review が取り込んでよいと判断し，かつ統合先の branch に取り込まれた．取り込まれただけ・commit しただけでは `Done` にしない |

子の task をすべて `Done` にしたら，親の task も `Done` にする．

## 判断ログを残す

pstack の判断ログ（`.scratch/decisions.tsv`）は gitignore で，worktree を消すと一緒に消える．worktree の中に判断ログがあれば，worktree を消す前に残す場所へ写し，task から指す．

- herdr-agent-team: `~/.config/herdr-agent-team/<team>/reports/<unit>-decisions.tsv`
- pstack-hc: 親の判断ログは repo の本体の `.scratch/` にあり，worktree と一緒には消えない．子の worktree に判断ログがあれば，親の判断ログに行を足してから worktree を消す

```bash
cp <worktree>/.scratch/decisions.tsv <残す場所> && backlog task edit <id> --ref <残す場所>
```

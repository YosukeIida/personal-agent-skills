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

```bash
cd <repo の本体> && backlog task create "<仕事の要約>" -l unit:<unit> -s "In Progress" --ref <指示書のパス> --plain
backlog task edit <id> -s Review
backlog task edit <id> -s Blocked --append-notes "<何を待っているか>"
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

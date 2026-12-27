---
name: pstack-hc
description: >-
  公式のpstack（pstack@cursor-plugins）を書き換えずに使い，subagentだけをherdr-core（hc）の端末のCodex・Claude Code・opencodeとして起動する読み替えの層．
  Herdr appの端末でpstackのskillを起動したセッションで，Agent toolがhook（pstack-hc-gate）に拒否され，このファイルを読むよう指示されたときに使う．userが`/pstack-hc`で呼ぶ必要はない．
  pstackで動かしている親と子の分担や進み方に問題が無いかをuserに聞かれたとき，その仕組みを直すときにも使う．
  ※pstackのplaybookと判断はpstackが持つ．hcの一般操作は`hc --skill`，pstackを使わない単発の委譲はpeek-hc-agentが担当する．
---

# pstack-hc

pstackの手順（Claude Code版の対応表`<pstack>/docs/harness/claude-code.md`を含む）はそのまま従う．
置き換えるのは，`Agent` toolで子を起動する場面だけである．子はhcの端末で動くので，Herdr appで親の行の下からpeekで見て，途中で答えられる．

## 起動

Herdr appの端末で`claude --autocompact 800k`を起動し，`/pstack:poteto-mode <依頼>`を打つ．
`--autocompact`はその起動だけに効く．親の中で`/autocompact 800k`を打つと，そのmodelの既定値として保存され，子やほかのセッションにも効くので使わない（userの指定，2026-12-25．親だけ800kにし，子は既定値のままにする）．
gateは，pstackのskill（`/pstack:setup-pstack`を除く）を起動した記録をtranscriptに見つけると，そのセッションのAgentの呼び出しを拒否してこのファイルを指す．pstackを使わないセッションと，Herdr appの外のセッションでは何も変わらない．

`/pstack-hc`を打つ必要はない．親は，最初の子を起動する前に下の「進め方」を読む．gateはAgentの呼び出しを止めてこのファイルを指すだけで，子を起動する手順（役の表，spawn.shへの渡し方，待ち方，片付け）はこのファイルとscripts/spawn.shが持つ．gateはこのファイルがあることを条件に動くので，このskillを消すとgateも働かなくなり，子は通常のAgent toolで起動する．

## 進め方

役割ごとの席を常駐させない．親が1つで，子は仕事ごとに起動して，結果を取り込んだら閉じる．repoのAGENTS.mdに別の定めがあれば，そちらに従う．

- **親**: `/pstack:poteto-mode`を起動したセッション．userの相手，仕事の切り方，子の起動，差分の確認，統合，試験，backlogのtaskを持つ．userの指示は親が直接受ける．
- **相談用のセッション（design）**: userが仕様の相談や調査を長く続けるときは，親の子ではない独立したセッションを同じタブの隣に置く．親には会話を中継せず，backlogのtaskを作って「TASK-Nを足した」と1行だけ伝える．使わないときは閉じてよい．
  - 進め方の構造の問題もdesignが受け持つ．userに分担や進み方を聞かれたら，`references/improve-structure.md`に従って，今の動きから問題を見つけ，このskillに仕組みとして直しを入れる．親は自分でこのskillを直さず，気づいた問題をuserに伝える．
- **仕事の切り方**: 親がpstackの手順で決める（featureのthroughput checkpoint，大きい仕事はmulti-phase-plan）．1つの子に渡すのは，それだけで検証できる1つの変更にする．コードが結びついた仕事（1つの機能，1つの移行）は1つの子に通して持たせ，分けて並べない．
- **modelの振り分け**: 難易度ではなく，何をどう直すかが決まっているかで分ける．
  - 次をすべて満たす実装は，DeepSeek（opencode）に渡す: 原因と直す場所が`file:line`で分かっている．仕様の判断が残っていない．直す前に失敗する試験があるか，書ける．製品コードの変更が3ファイル，100行程度まで．
  - 次のどれかに当たるものは，Codexに渡す: 原因が不明か，設計の判断が要る．データの削除，同期の規約，鍵や暗号，保存データの移行に触れる．並行処理やタイミング，複数の機能の相互作用が関わる．
  - 難しい仕事を分けるときは，Codexが原因・方針・失敗する試験・中心となる変更まで作り，決まった残りだけをDeepSeekに渡す．層ごとに分けて並行で書かせない．分ける手間が実装より大きければ，Codexが最後まで持つ．
  - DeepSeekへの指示書には，原因と場所，直しの案，失敗する試験，変えない範囲を書く．repoの概要だけを渡さない．
  - DeepSeekに直しを頼むのは1回までにし，通らなければCodexの新しい子に替える．差分は親が必ず読み，頼んでいない変更が多ければ戻す．
- **同時に動かす子**: pstackは数を決めていない．並べるのは，書くファイルが重ならない仕事だけにする．書く子は同時に3つまで．buildや実機・VMのように1つずつしか流せない資源を使う仕事は並べない．
  - 使用量の枠を残すために，仕事を遅らせない．着手できるtaskがあり，書く子の枠が空いていれば，buildや長い試験を待つ間も次を出す．
  - 親が止まるとき，書く子の枠が空いていて，まだ判断していない着手可能なtask（依存が済んだ`To Do`で，優先度がHighかMedium）があれば，hook（pstack-hc-idle）が一覧を出して止める．1件ずつ，子に出すか，`references/backlog.md`の「保留」に従って保留する．並列にできるかはpstackのthroughput checkpointの基準で親が決め，並列にできないものを無理に出さない．Lowは，userか親が選んだときだけ始める．
  - hookが見るのは，子やbackgroundの処理の知らせ，`hc send`の知らせで始まった回だけである．userの発言で始まった回では止めない．
  - userが中断を指示したとき（pause-safelyを含む）と，頼まれた仕事だけを進めるときは，`hc label $HC_TERMINAL_ID pstack-dispatch=off`でhookを止める．再開したら`hc label $HC_TERMINAL_ID pstack-dispatch=`で外す．
  - 計算機の負荷を，出さない理由にしない．負荷の上限は「書く子は3つまで」が兼ねる．重い試験が重なるときは，子を減らさず，指示書で試験の並列数を絞る（`--jobs`など）．同時に動かすと結果が変わる検査（時間の計測など）があれば，それが動いている間だけlabel `hold:<語>`で待たせる．負荷が原因と疑う失敗は，その検査だけを流し直して確かめ，ほかの仕事は止めない．
  - 節約は，仕事を止めずに無駄を減らして行う．大きい仕事は検証できる単位に分け，同じ版で全試験を繰り返さず，長いログを読ませない．
  - 枠の上限が近づいたら，仕事を続けたまま，切り替え先をuserに一度だけ確認する．
- **検証とレビュー**: 子の差分は親が自分で読む．そのうえで，変更の大きさで分ける（pstackのautopilot-fullの規則）．
  - 新しい挙動・設計の変更・大きい差分: 書いた子と別の系統で，試験の再実行，実物での確認，差分の監査を1回ずつ．設計に異論が残るときだけinterrogate（3席）
  - rebase・衝突の解消・小さい修正: 検証の子を1つ
  - 文言だけの変更: なし
- **失敗と指摘の扱い**: 試験の失敗の原因調査と，失敗・レビュー指摘の修正は，書いた子に戻す（その子を閉じていれば，指示書と報告を渡して新しい子に出す）．親は自分で調べて直さない．親が直してよいのは，文言か，原因が分かっている1〜2行の修正だけにする．親が製品のコードを直したときは，その差分を別の子が統合の前に確認する．
- **試験の実行**: 単位の試験・build・VMの操作は検証の子が流し，合否と失敗の要点だけを返す．親は結果を読んで判定する．待つ間に親が別の調査を始めない．止まった子の扱いと，次のtaskを出すことを先にする．
- **統合を止める条件**: そのheadで失敗する実行があるか，userが踏むbugがあるときだけ止める．base に元からある問題と，ほかの気づきは，taskに積んで先へ進む．指示書に書いた合格条件に，検査やレビューの回を後から足さない（worker.md）．
- **試験**: 単位ごとには，触った範囲の試験とその単位の新しい試験を流す．repo全体の試験や時間のかかる検査は，repoのAGENTS.mdが決めるまとまりで流す．まとまりで失敗したら，単位の順に二分探索して原因の単位を特定する．
- **親の文脈**: 長い出力や記録の読み取りは子に渡し，要約だけを受け取る．文脈が膨らんだら，pause-safelyで引き継ぎを書き，新しいセッションでsession-pickupから続ける．
- **userへの報告**: まとまりの試験の後，承認が必要なとき，行き詰まったときに，ketchupの形で報告する．

## Agentの呼び出しを置き換える

`S=~/.claude/skills/pstack-hc/scripts/spawn.sh`

1. 拒否されたAgent呼び出しのpromptを，そのまま指示書のファイルに書く（`f=$(mktemp -t pstack-hc)`）．
2. 下の「役の表」でkind・model・effort・書くかを決め，repoの中で`bash $S`を実行する．
   - `subagent_type`が`pstack:poteto-agent`なら`--poteto`（子が最初にpoteto-modeのSKILL.mdを読む）
   - 書く子は`--write --worktree <rev>`．`~/herdr/workspaces/<repo>/<name>`にbranch`pstack/<name>/work`で作る．Cursorの`environment: "cloud"`（Claude Code版の`isolation: "worktree"`）もこれにする
   - 読むだけの子は`--cwd <dir>`（省くとrepoの本体）．書く子の差分を見るときは，そのworktreeのパスを渡す
   ```sh
   bash $S --name fix-search --kind codex --model gpt-6.3-astra --effort medium --write --worktree HEAD --poteto --brief "$f"
   ```
   出力のJSONの`terminal`が子の端末，`cwd`が作業場所である．`blocked:`が出たら，その画面をuserに伝える．
3. 子を並べるときは，2を続けて実行する．
4. 待つ．Bashの`run_in_background`で次を起動し，完了の通知を受ける．ポーリングはしない．
   ```sh
   while r=$(hc wait --children any --timeout 600 --json); [ "$(jq -r .reason <<<"$r")" = timeout ]; do :; done; echo "$r"
   hc ls --json | jq -r --arg me "$HC_TERMINAL_ID" '.terminals[] | select(.parent==$me) | "\(.address) \(.name) \(.status)"'
   ```
   子が1つ止まるたびに返る（`--children all`は全部の子が止まるまで返らず，先に空いた枠に気付けない）．出力は，止まった子と，いまの子の一覧である．5で止まった子を扱い，枠が空いていれば次のtaskを2で出してから，動いている子が残る限りこのコマンドを起動し直す．
5. 子ごとに`hc get <t> --json`の`.status.state`で分ける．
   - `done`・`idle`: `hc read <t> --lines 400`で最後の返答を読む．報告をうのみにせず，pstackの手順どおり差分と検証を自分で確かめる
   - `blocked`: 承認か質問で止まっている．`hc read <t>`で読み，何を求めているかをuserに伝える．答えるのはuserである（peekから）
   - 空: 起動直後の確認の画面で止まっている．画面を読み，userに伝える
6. commitさせるかは指示書で決める．userがcommitを許可した範囲なら，指示書に「branch`pstack/<name>/work`にcommitしてよい」と書き，子にcommitさせてSHAを報告させる．許可が無ければ，子は変更を残して止まり，親が`git -C <worktree> diff`で確かめてから扱う．検証役には，確かめたcommitのSHAを渡す．
7. repoに`backlog/`があれば，親が仕事ごとにtaskを持つ（`references/backlog.md`．labelの`unit:<unit>`は`--name`と同じにする）．子にはbacklogを触らせない．
8. 同じ子に続きを頼むときは`hc send <t> -- "<指示>"`で送り，4から繰り返す．新しい仕事は，pstackの規則どおり新しい子に渡す．
9. 片付ける．子のworktreeに判断ログがあれば，消す前に親の判断ログへ移す（`references/backlog.md`）．結果を取り込んだ子（`idle`・`done`）は`hc kill <t>`で閉じる．worktreeは，統合先のbranchに取り込んだ同じ手番で`git worktree remove <path>`と`git branch -D pstack/<name>/work`で消す．

## 役の表

| 仕事（pstackの役） | kind | model・effort | 書くか |
|---|---|---|---|
| 実装・修正（feature, bug-fix, refactoring, perf-issue, hillclimb, swarm workers, arena candidate） | codex | `gpt-6.3-astra` medium．xhighは，mediumで2回失敗したときか，userが指定したときだけ | 書く |
| 直し方が決まった実装（「modelの振り分け」の条件をすべて満たすもの） | opencode | `opencode-go/deepseek-v4.1-flash` max | 書く |
| 調査（readonly, Explore．答えが`file:line`で確かめられるもの） | opencode | `opencode-go/deepseek-v4.1-flash` max | 読む．答えに`file:line`を付けさせ，判断に使う箇所は親が開いて確かめる |
| 調査（原因が込み入る，設計の判断につながる） | codex | `gpt-6.3-astra` medium | 読む |
| 検証（verification．Codexのsandboxで流せるテスト・build） | codex | `gpt-6.3-astra` medium | `--write --worktree <検証するSHA>`．指示書に「ソースは変えない」と書く |
| 検証（Codexのsandboxで流せないもの．SwiftのbuildとSwiftの試験，localhostのサーバを使う試験，VM・実機の操作） | claude | `opus` medium | `--cwd <書いた子のworktree>`（buildの成果物を使い回す．書いた子が止まってから出す）．指示書に「ソースは変えない」と書く |
| レビュー・判断と文章（judgment and prose, interrogate reviewers） | claude | `opus` medium | 読む |
| パネル（arena runners, architect, interrogate） | 席ごとにclaudeとcodexを交互 | `opus` medium と `gpt-6.3-astra` medium | 役による |

- 書いた子と別の系統にレビューさせる．CodexかDeepSeekが書いたらClaude，Claudeが書いたらCodexにする
- modelとeffortは，Agent呼び出しの値ではなくこの表の値を使う．Codexは`gpt-6.3-astra` medium，Claudeは`opus` medium，opencodeは`opencode-go/deepseek-v4.1-flash` maxにする（userの指定，2026-12-25）．`gpt-6.2-sol`は，Codexの枠で送れる件数がastraとほぼ同じなので使わない
- userがCodexをfastで使うと指定したときは，`spawn.sh`に`--fast`を付ける（2倍速で，枠も多く使う）．指定が無ければ付けない
- Codexのアカウントはpersonal．userが指定したときだけ`--account labteam`

## 知らないと踏むこと

- Codexのsandboxは，worktreeのgit管理領域（`.git/worktrees/<name>`）への書き込みを止めるので，そのままではcommitできない．spawn.shは，書く子に`--add-dir`で`.git/worktrees/<name>`・`.git/objects`・`.git/refs/heads/pstack/<name>`・`.git/logs/refs/heads/pstack/<name>`だけを足す．gitはrefの隣に`.lock`を作るので，ref 1つではなくディレクトリを足す必要がある．branchを子ごとのディレクトリ（`pstack/<name>/work`）に置くのは，ほかの子のbranchを書けないようにするためである．`.git/hooks`・`.git/config`・`logs/HEAD`・ほかの子や`master`のrefには書けないまま残る（codex-cli 0.175.0，2026-12-12に確認）
- read-onlyのCodexは，ファイルを書くコマンド（テスト・build・`compileall`のキャッシュ）を実行できない（`Operation not permitted`，2026-12-12に確認）．検証役を読む子にしない
- Codexの子はsandboxからhcのsocketに届かない．子に`hc send`で報告させず，親が`hc wait`・`hc read`で受け取る
- opencodeの子は`opencode run`で1回だけ動き，返答を出すと端末が終了する．`working`や`done`を報告しないので，`hc wait`は終了（`exit`）で返る．続きは`hc send`で頼めず，新しい子に出す．起動した後に，`sqlite3 -readonly ~/.local/share/opencode/opencode.db "select model from session_v2 where directory='<cwd>' order by rowid desc limit 1"`で，`opencode-go`と`max`になっているかを確かめる
- opencodeの権限の設定は，shellの命令による作業場所の外の読み取りを止めない（`ls ~/.ssh`が通った．opencode 2.5.1，2026-12-25に確認）．spawn.shは`sandbox-exec`で包み，書き込みは作業場所・そのbranch・一時ディレクトリ・opencodeの記録だけ，homeの読み取りは道具の設定・作業場所・repoの`.git`だけを許す．hcなどのsocketにも届かない．書く子は`--worktree`を必須にし，直しの子も新しいworktreeに，直すcommitを指定して出す．通信先は絞っていないので，読めるものは外に出うる．公開できないrepoでは使う前にuserに確認する
- 信頼の確認に答えるのは，`~/herdr/workspaces`の下でrepoに登録されたworktreeだけである．repoの本体などで出た確認は，spawn.shが`blocked:`を出して残すので，userが答える．Claude Code 2.1.341の確認の画面は状態を`blocked`と報告し，hcの知らせ（`is blocked (permission)`）が届くが，spawn.shが答えた後なら作業は進んでいる．`hc get`で今の状態を見てから動く
- pstackのskillを一度起動したセッションでは，pstackと無関係なAgentの呼び出し（Exploreなど）も拒否される．これも役の表に従ってspawn.shで起動する．web-fetchのようにネットワークが必要な呼び出しは，Codexの子がネットワークに届くかを確かめていない
- 子のClaude Codeも，pstackのskillを起動すればgateに拒否される．spawn.shの`--poteto`は，skillを起動せずSKILL.mdを読ませる．子が別のagentを起こさないことは，指示書の末尾で縛っている
- 書く子のworktreeは，spawn.shの`--worktree`に作らせる．pstackの手順どおり親が先に自前のworktreeを作っていたら，消してから渡す
- 片付けの後は`hc ls --json`で子の端末が消えたかを確かめる．通しの試験では，親が片付けたと報告した子の端末が残っていた
- 試すときは`HERDR_TEAM_WORKSPACES`をscratchpadに向け，`~/herdr/workspaces`に残さない

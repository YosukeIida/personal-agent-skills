---
name: pstack-hc
description: >-
  公式のpstack（pstack@cursor-plugins）を書き換えずに使い，subagentだけをherdr-core（hc）の端末のCodex・Claude Code・opencodeとして起動する読み替えの層．
  Herdr appの端末でpstackのskillを起動したセッションで，Agent toolがhook（pstack-hc-gate）に拒否され，このファイルを読むよう指示されたときに使う．userが`/pstack-hc`で呼ぶ必要はない．
  pstackで動かしているorchestratorとworkerの分担や進み方に問題が無いかをuserに聞かれたとき，その仕組みを直すときにも使う．
  ※pstackのplaybookと判断はpstackが持つ．hcの一般操作は`hc --skill`，pstackを使わない単発の委譲はpeek-hc-agentが担当する．
---

# pstack-hc

pstackの手順（Claude Code版の対応表`<pstack>/docs/harness/claude-code.md`を含む）はそのまま従う．
置き換えるのは，`Agent` toolでworkerを起動する場面だけである．workerはhcの端末で動くので，Herdr appでorchestratorの行の下からpeekで見て，途中で答えられる．

## 起動

Herdr appの端末で`claude --autocompact 800k`を起動し，`/pstack:poteto-mode <依頼>`を打つ．
`--autocompact`はその起動だけに効く．orchestratorの中で`/autocompact 800k`を打つと，そのmodelの既定値として保存され，workerやほかのセッションにも効くので使わない（userの指定，2026-12-25．orchestratorだけ800kにし，workerは既定値のままにする）．
gateは，pstackのskill（`/pstack:setup-pstack`を除く）を起動した記録をtranscriptに見つけると，そのセッションのAgentの呼び出しを拒否してこのファイルを指す．pstackを使わないセッションと，Herdr appの外のセッションでは何も変わらない．

`/pstack-hc`を打つ必要はない．orchestratorは，最初のworkerを起動する前に下の「進め方」を読む．gateはAgentの呼び出しを止めてこのファイルを指すだけで，workerを起動する手順（役の表，spawn.shへの渡し方，待ち方，片付け）はこのファイルとscripts/spawn.shが持つ．gateはこのファイルがあることを条件に動くので，このskillを消すとgateも働かなくなり，workerは通常のAgent toolで起動する．

## 進め方

役割ごとの席を常駐させない．orchestratorが1つで，workerは仕事ごとに起動して，結果を取り込んだら閉じる．repoのAGENTS.mdに別の定めがあれば，そちらに従う．

- **orchestrator**: `/pstack:poteto-mode`を起動したセッション．userの相手，仕事の切り方，workerの起動，差分の確認，統合，試験，backlogのtaskを持つ．userの指示はorchestratorが直接受ける．
- **相談用のセッション（design）**: userが仕様の相談や調査を長く続けるときは，orchestratorが起動するworkerではない，独立したセッションを同じタブの隣に置く．orchestratorには会話を中継せず，backlogのtaskを作って「TASK-Nを足した」と1行だけ伝える．使わないときは閉じてよい．
  - 進め方の構造の問題もdesignが受け持つ．userに分担や進み方を聞かれたら，`references/improve-structure.md`に従って，今の動きから問題を見つけ，このskillに仕組みとして直しを入れる．orchestratorは自分でこのskillを直さず，気づいた問題をuserに伝える．
- **仕事の切り方**: orchestratorがpstackの手順で決める（featureのthroughput checkpoint，大きい仕事はmulti-phase-plan）．1つのworkerに渡すのは，それだけで検証できる1つの変更にする．コードが結びついた仕事（1つの機能，1つの移行）は1つのworkerに通して持たせ，分けて並べない．
- **modelの振り分け**: 難易度ではなく，何をどう直すかが決まっているかで分ける．
  - 次をすべて満たす実装は，DeepSeek（opencode）に渡す: 原因と直す場所が`file:line`で分かっている．仕様の判断が残っていない．直す前に失敗する試験があるか，書ける．製品コードの変更が3ファイル，100行程度まで．
  - 次のどれかに当たるものは，Codexに渡す: 原因が不明か，設計の判断が要る．データの削除，同期の規約，鍵や暗号，保存データの移行に触れる．並行処理やタイミング，複数の機能の相互作用が関わる．
  - 難しい仕事を分けるときは，Codexが原因・方針・失敗する試験・中心となる変更まで作り，決まった残りだけをDeepSeekに渡す．層ごとに分けて並行で書かせない．分ける手間が実装より大きければ，Codexが最後まで持つ．
  - DeepSeekへの指示書には，原因と場所，直しの案，失敗する試験，変えない範囲を書く．repoの概要だけを渡さない．
  - DeepSeekに直しを頼むのは1回までにし，通らなければCodexの新しいworkerに替える．差分はorchestratorが必ず読み，頼んでいない変更が多ければ戻す．
- **同時に動かすworker**: pstackは数を決めていない．並べるのは，書くファイルが重ならない仕事だけにする．実装worker（`--write`で起動するもの）は同時に5つまで（レビューと調査のworkerは数えない）．buildや実機・VMのように1つずつしか流せない資源を使う仕事は並べない．
  - 使用量の枠を残すために，仕事を遅らせない．着手できるtaskがあり，実装workerのスロットが空いていれば，buildや長い試験を待つ間も次を出す．
  - orchestratorが止まるとき，実装workerのスロットが空いていて，まだ判断していない着手可能なtask（依存が済んだ`To Do`で，優先度がHighかMedium）があれば，hook（pstack-hc-idle）が一覧を出して止める．1件ずつ，workerに割り当てるか，`references/backlog.md`の「保留」に従って保留する．並列にできるかはpstackのthroughput checkpointの基準でorchestratorが決め，並列にできないものを無理に出さない．Lowは，userかorchestratorが選んだときだけ始める．
  - hookが見るのは，workerやbackgroundの処理の知らせ，`hc send`の知らせで始まった回だけである．userの発言で始まった回では止めない．
  - userが中断を指示したとき（pause-safelyを含む）と，頼まれた仕事だけを進めるときは，`hc label $HC_TERMINAL_ID pstack-dispatch=off`でhookを止める．再開したら`hc label $HC_TERMINAL_ID pstack-dispatch=`で外す．
  - 計算機の負荷を，出さない理由にしない．負荷の上限は「実装workerは5つまで」が兼ねる．重い試験が重なるときは，workerを減らさず，指示書で試験の並列数を絞る（`--jobs`など）．同時に動かすと結果が変わる検査（時間の計測など）があれば，それが動いている間だけlabel `hold:<語>`で待たせる．負荷が原因と疑う失敗は，その検査だけを流し直して確かめ，ほかの仕事は止めない．
  - 節約は，仕事を止めずに無駄を減らして行う．大きい仕事は検証できる単位に分け，同じ版で全試験を繰り返さず，長いログを読ませない．
  - 枠の上限が近づいたら，仕事を続けたまま，切り替え先をuserに一度だけ確認する．
- **検証とレビュー**: workerの差分はorchestratorが自分で読む．そのうえで，変更の大きさで分ける（pstackのautopilot-fullの規則）．
  - 新しい挙動・設計の変更・大きい差分: 実装したworkerと別の系統で，試験の再実行，実物での確認，差分の監査を1回ずつ．設計に異論が残るときだけinterrogate（3席）
  - rebase・衝突の解消・小さい修正: 検証workerを1つ
  - 文言だけの変更: なし
- **失敗と指摘の扱い**: 試験の失敗の原因調査と，失敗・レビュー指摘の修正は，実装したworkerに戻す（そのworkerを閉じていれば，指示書と報告を渡して新しいworkerに割り当てる）．orchestratorは自分で調べて直さない．orchestratorが直してよいのは，文言か，原因が分かっている1〜2行の修正だけにする．orchestratorが製品のコードを直したときは，その差分を別のworkerが統合の前に確認する．
- **試験の実行**: 単位の試験・build・VMの操作は検証workerが流し（画面を作る仕事では，実装workerが触った範囲を先に流し，検証workerはまとまりごとに1回，全体の試験と変更前後の比較をする），合否と失敗の要点だけを返す．orchestratorは結果を読んで判定する．待つ間にorchestratorが別の調査を始めない．止まったworkerの扱いと，次のtaskを出すことを先にする．
- **統合を止める条件**: そのheadで失敗する実行があるか，userが踏むbugがあるときだけ止める．base に元からある問題と，ほかの気づきは，taskに積んで先へ進む．指示書に書いた合格条件に，検査やレビューの回を後から足さない（worker.md）．
- **試験**: 単位ごとには，触った範囲の試験とその単位の新しい試験を流す．repo全体の試験や時間のかかる検査は，repoのAGENTS.mdが決めるまとまりで流す．まとまりで失敗したら，単位の順に二分探索して原因の単位を特定する．
- **orchestratorの文脈**: 長い出力や記録の読み取りはworkerに渡し，要約だけを受け取る．文脈が膨らんだら，pause-safelyで引き継ぎを書き，新しいセッションでsession-pickupから続ける．
- **userへの報告**: まとまりの試験の後，承認が必要なとき，行き詰まったときに，ketchupの形で報告する．

## Agentの呼び出しを置き換える

`S=~/.claude/skills/pstack-hc/scripts/spawn.sh`

1. 拒否されたAgent呼び出しのpromptを，そのまま指示書のファイルに書く（`f=$(mktemp -t pstack-hc)`）．
2. 下の「役の表」でkind・model・effort・書くかを決め，repoの中で`bash $S`を実行する．
   - `subagent_type`が`pstack:poteto-agent`なら`--poteto`（workerが最初にpoteto-modeのSKILL.mdを読む）
   - 実装workerは`--write --worktree <rev>`．`~/herdr/workspaces/<repo>/<name>`にbranch`pstack/<name>/work`で作る．Cursorの`environment: "cloud"`（Claude Code版の`isolation: "worktree"`）もこれにする
   - 読み取り専用のworkerは`--cwd <dir>`（省くとrepoの本体）．実装workerの差分を見るときは，そのworktreeのパスを渡す
   ```sh
   bash $S --name fix-search --kind codex --model gpt-6.3-astra --effort medium --write --worktree HEAD --poteto --brief "$f"
   ```
   出力のJSONの`terminal`がworkerの端末，`cwd`が作業場所である．`blocked:`が出たら，その画面をuserに伝える．
3. workerを並べるときは，2を続けて実行する．
4. 待つ．Bashの`run_in_background`で次を起動し，完了の通知を受ける．ポーリングはしない．
   ```sh
   while r=$(hc wait --children any --timeout 600 --json); [ "$(jq -r .reason <<<"$r")" = timeout ]; do :; done; echo "$r"
   hc ls --json | jq -r --arg me "$HC_TERMINAL_ID" '.terminals[] | select(.parent==$me) | "\(.address) \(.name) \(.status)"'
   ```
   workerが1つ止まるたびに返る（`--children all`は全部のworkerが止まるまで返らず，先に空いたスロットに気付けない）．出力は，止まったworkerと，いまのworkerの一覧である．5で止まったworkerを扱い，スロットが空いていれば次のtaskを2で出してから，動いているworkerが残る限りこのコマンドを起動し直す．
5. workerごとに`hc get <t> --json`の`.status.state`で分ける．
   - `done`・`idle`: `hc read <t> --lines 400`で最後の返答を読む．報告をうのみにせず，pstackの手順どおり差分と検証を自分で確かめる
   - `blocked`: 承認か質問で止まっている．`hc read <t>`で読み，何を求めているかをuserに伝える．答えるのはuserである（peekから）
   - 空: 起動直後の確認の画面で止まっている．画面を読み，userに伝える
6. commitさせるかは指示書で決める．userがcommitを許可した範囲なら，指示書に「branch`pstack/<name>/work`にcommitしてよい」と書き，workerにcommitさせてSHAを報告させる．許可が無ければ，workerは変更を残して止まり，orchestratorが`git -C <worktree> diff`で確かめてから扱う．検証役には，確かめたcommitのSHAを渡す．
7. repoに`backlog/`があれば，orchestratorが仕事ごとにtaskを持つ（`references/backlog.md`．labelの`unit:<unit>`は`--name`と同じにする）．workerにはbacklogを触らせない．
8. 同じworkerに続きを頼むときは`hc send <t> -- "<指示>"`で送り，4から繰り返す．新しい仕事は，pstackの規則どおり新しいworkerに渡す．
9. 片付ける．workerのworktreeに判断ログがあれば，消す前にorchestratorの判断ログへ移す（`references/backlog.md`）．結果を取り込んだworker（`idle`・`done`）は`hc kill <t>`で閉じる．worktreeは，統合先のbranchに取り込んだ同じ手番で`git worktree remove <path>`と`git branch -D pstack/<name>/work`で消し，originにも同じbranchがあれば`git push origin --delete <branch>`で消す（PRを使わない統合では，GitHubの自動削除が働かない）．続けて，担当のworkerがいない残りを探す．`git worktree list`でworkerに対応しないworktree（branchが`pstack/<name>/work`でないものを含む）と，`ps -Ao pid=,ppid=,etime=,command= | grep "$HOME/herdr/workspaces/<repo>/" | awk '$2==1'`で起動元の終わったプロセス，worktreeが使っていないbranch（手元とorigin．統合先・`main`・リリース用は除く）を一覧にし，消すか残すかとその理由をuserに伝える．未commitの変更があるもの，自分が作ったと確かめられないものは，userの承認を得てから消す．branchは，先端が統合先の祖先であるか，`git cherry <統合先> <branch>`に`+`が無ければ統合済みとみなす．どちらでもなければ，中身を確かめるまで消さない．

## 役の表

| 仕事（pstackの役） | kind | model・effort | 書くか |
|---|---|---|---|
| 実装・修正（feature, bug-fix, refactoring, perf-issue, hillclimb, swarm workers, arena candidate） | codex | `gpt-6.3-astra` medium | 書く |
| 画面を作る実装・修正（見た目をSimulatorで確認するもの．Simulatorまで動かせる実装workerは今はCodexだけ） | codex | `gpt-6.3-astra` medium | `--write --worktree <rev> --auto-approve`．指示書に，変えた画面を自分のSimulatorで表示して画像を見て直すこと，触った範囲のUIテストを流すこと，作ったSimulatorを消すことを書く |
| 直し方が決まった実装（「modelの振り分け」の条件をすべて満たすもの） | opencode | `opencode-go/deepseek-v4.1-flash` max | 書く |
| 調査（readonly, Explore．答えが`file:line`で確かめられるもの） | opencode | `opencode-go/deepseek-v4.1-flash` max | 読む．答えに`file:line`を付けさせ，判断に使う箇所はorchestratorが開いて確かめる |
| 調査（原因が込み入る，設計の判断につながる） | codex | `gpt-6.3-astra` medium | 読む |
| 検証（verification．Codexのsandboxで流せるテスト・build） | codex | `gpt-6.3-astra` medium | `--write --worktree <検証するSHA>`．指示書に「ソースは変えない」と書く |
| 検証（Codexのsandboxで流せないもの．SwiftのbuildとSwiftの試験，localhostのサーバを使う試験，VM・実機の操作） | claude | `opus` medium | `--cwd <実装したworkerのworktree>`（buildの成果物を使い回す．実装したworkerが止まってから出す）．指示書に「ソースは変えない」と書く |
| レビュー・判断と文章（judgment and prose, interrogate reviewers） | claude | `opus` medium | 読む |
| パネル（arena runners, architect, interrogate） | 席ごとにclaudeとcodexを交互 | `opus` medium と `gpt-6.3-astra` medium | 役による |

- 実装とレビュー・検証は，必ず別のprovider（modelの提供元）にする．実装はGPT（Codex）かDeepSeek，orchestratorとレビュー・検証はClaudeかGeminiを基本にする（userの方針，2026-12-31）．固定するのはproviderを分けることで，実装をCodexに限るものではない．spawn.shはGeminiの起動にまだ対応していないので，今のレビュー・検証はClaudeが受け持つ．Claudeが書いたものはCodexにレビューさせる
- modelとeffortは，Agent呼び出しの値ではなくこの表の値を使う．Codexは`gpt-6.3-astra` medium，Claudeは`opus` medium，opencodeは`opencode-go/deepseek-v4.1-flash` maxにする（userの指定，2026-12-25）．`gpt-6.2-sol`は，Codexの枠で送れる件数がastraとほぼ同じなので使わない
- ClaudeとCodexをmediumより上（high・xhigh・max）にするのは，同じ仕事がmediumで2回失敗したときか，userがその仕事に指定したときだけにする．`spawn.sh`に`--effort-reason "<理由>"`を付けないと起動しない．userの指定は，言われた仕事の外に広げない．引き継ぎや要約には「medium か high」のように幅で書かず，この規則の場所と，userが指定した仕事だけを書く
- userがCodexをfastで使うと指定したときは，`spawn.sh`に`--fast`を付ける（2倍速で，枠も多く使う）．指定が無ければ付けない
- Codexのアカウントはpersonal．userが指定したときだけ`--account labteam`

## 知らないと踏むこと

- Codexのsandboxは，worktreeのgit管理領域（`.git/worktrees/<name>`）への書き込みを止めるので，そのままではcommitできない．spawn.shは，実装workerに`--add-dir`で`.git/worktrees/<name>`・`.git/objects`・`.git/refs/heads/pstack/<name>`・`.git/logs/refs/heads/pstack/<name>`だけを足す．gitはrefの隣に`.lock`を作るので，ref 1つではなくディレクトリを足す必要がある．branchをworkerごとのディレクトリ（`pstack/<name>/work`）に置くのは，ほかのworkerのbranchを書けないようにするためである．`.git/hooks`・`.git/config`・`logs/HEAD`・ほかのworkerや`master`のrefには書けないまま残る（codex-cli 0.175.0，2026-12-12に確認）
- read-onlyのCodexは，ファイルを書くコマンド（テスト・build・`compileall`のキャッシュ）を実行できない（`Operation not permitted`，2026-12-12に確認）．検証役を読み取り専用のworkerにしない
- `--auto-approve`は，Codexを`-a never`の代わりに`--approve-for-me`で起動する．sandboxは`workspace-write`のままで，その外に出る操作だけを自動の審査が判定し，人の確認では止まらない．iOSアプリの`swift test`・XcodeGen・build・UIテスト・撮影・Simulatorの作成と削除は，10件の申請がすべて承認されて約4分で通った（codex-cli 0.180.0，2026-12-31に確認）．拒否されたときの動きと，VMや実機の操作は確かめていない．審査は判断を誤りうるので，画面を作る仕事だけで使い，別の系統による検証は省かない
- Codexのworkerはsandboxからhcのsocketに届かない．workerに`hc send`で報告させず，orchestratorが`hc wait`・`hc read`で受け取る
- opencodeのworkerは`opencode run`で1回だけ動き，返答を出すと端末が終了する．`working`や`done`を報告しないので，`hc wait`は終了（`exit`）で返る．続きは`hc send`で頼めず，新しいworkerに割り当てる．起動した後に，`sqlite3 -readonly ~/.local/share/opencode/opencode.db "select model from session_v2 where directory='<cwd>' order by rowid desc limit 1"`で，`opencode-go`と`max`になっているかを確かめる
- opencodeの権限の設定は，shellの命令による作業場所の外の読み取りを止めない（`ls ~/.ssh`が通った．opencode 2.5.1，2026-12-25に確認）．spawn.shは`sandbox-exec`で包み，書き込みは作業場所・そのbranch・一時ディレクトリ・opencodeの記録だけ，homeの読み取りは道具の設定・作業場所・repoの`.git`だけを許す．hcなどのsocketにも届かない．実装workerは`--worktree`を必須にし，直しのworkerも新しいworktreeに，直すcommitを指定して出す．通信先は絞っていないので，読めるものは外に出うる．公開できないrepoでは使う前にuserに確認する
- 信頼の確認に答えるのは，`~/herdr/workspaces`の下でrepoに登録されたworktreeだけである．repoの本体などで出た確認は，spawn.shが`blocked:`を出して残すので，userが答える．Claude Code 2.1.341の確認の画面は状態を`blocked`と報告し，hcの知らせ（`is blocked (permission)`）が届くが，spawn.shが答えた後なら作業は進んでいる．`hc get`で今の状態を見てから動く
- pstackのskillを一度起動したセッションでは，pstackと無関係なAgentの呼び出し（Exploreなど）も拒否される．これも役の表に従ってspawn.shで起動する．web-fetchのようにネットワークが必要な呼び出しは，Codexのworkerがネットワークに届くかを確かめていない
- workerのClaude Codeも，pstackのskillを起動すればgateに拒否される．spawn.shの`--poteto`は，skillを起動せずSKILL.mdを読ませる．workerが別のagentを起こさないことは，指示書の末尾で縛っている
- 実装workerのworktreeは，spawn.shの`--worktree`に作らせる．pstackの手順どおりorchestratorが先に自前のworktreeを作っていたら，消してから渡す
- 片付けの後は`hc ls --json`でworkerの端末が消えたかを確かめる．通しの試験では，orchestratorが片付けたと報告したworkerの端末が残っていた
- 試すときは`HERDR_TEAM_WORKSPACES`をscratchpadに向け，`~/herdr/workspaces`に残さない

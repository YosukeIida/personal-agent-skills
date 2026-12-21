# CONVENTIONS — experience/ のレコード規約

## 構造

- `global/` — 全作業に共通する判断レシピ
- `<dir名>/` — 作業 dir 単位．dir名は`experience/manifest.tsv`の短名に従う
- `drafts/` — 自動抽出の下書き．**場所＝状態**（ここにあるものが未承認）．承認＝定位置への移動
- `archive/` — supersede された旧レコードの退避先
- `GROUPS.md` — dir 結合の宣言（対称）．分類はここだけが持つ

## レコードの書式

```markdown
---
type: decision        # decision / lens / user / feedback / project / reference
last-verified: 2026-08-28
supersedes:           # 置き換えた旧レコード名（あれば）
when-words: 'HANDOVER, 引き継ぎ書'     # userの発言に出る語
when-paths: '*/HANDOVER*.md'          # 書き込んだファイルのパスのglob
when-commands: 'git push, mcp__slack' # コマンドかツールの名前の先頭
---
**判断**: <一文で>
**Why**: <なぜそう決めるのか>
**前提**（これが変わったら疑う）: <drift trigger>
**確度**: S / A / B
関連: [[別レコード名]]
```

- **確度**: S＝実測・データ裏付き / A＝複数回の経験・複数ソース一致 / B＝1回の判断
- drafts/ のレコードのみ `proposed: global | <dir名>` を frontmatter に追加する
- **when-***: そのレコードが効く場面．hook（YosukeIida/dotfiles の `claude/hooks/knowledge-recall.py`）が，一致したレコードの判断・Why・前提・確度を，1回に1件，同じセッションで1回だけ差し込む．値は `'` で囲み，`,` で区切る
  - `when-words`: 発言に1語でも出たら差し込む．英数字の語は大文字小文字を区別せず語の境目で，それ以外は部分一致で照合する．単独で場面を絞れない汎用の語は使わない
  - `when-paths`: Edit・Write・apply_patchで書き込んだファイルのパスに一致したら，その操作の後に差し込む（読み取りとシェルでの書き込みは対象外）．`*` は `/` もまたぐ
  - `when-commands`: シェルのコマンドの区切りごとの先頭か，ツールの名前の先頭に一致したら，その操作の後に差し込む
- 差し込まれたレコードの前提が外れていたら，agent は返答に「前提が外れた: <名前>」と書く．wrap-up がこの行を拾う

## 規律

- ファイル名の一意とkebab-case，内容タグ・Dataview記法・見出しへのリンクを書かないことは，wrap-upの`scripts/check-experience.sh`が検査する
- supersede: 旧レコードは本文から消さず `archive/` へ移動し，新レコードに `supersedes:` を書く．
  履歴の完全性は git が持つ
- 昇格判定の目安: 横断2回以上・反例を知らない・一文で言語化できる
- machine 軸は設けない．機体固有の話は本文に書く（例:「Mac Studio では〜」）

## 索引（機械生成・このリポジトリには無い）

`~/.claude/experience-index.md` は SessionStart hook（dotfiles/claude/hooks/experience-inject.sh）
が毎セッション生成するキャッシュ．手で編集しない．1行形式:

```
- [feedback/A] permission-rules-as-wildcards（global） — 場面: permissions.allow, 許可ルール / パス: */.claude/settings*.json
- [feedback/B] stop-when-original-goal-becomes-infeasible（global） — 依頼された作業の途中で，当初の目的が達成できないと判断したら，その時点で作業を止め…
```

場面（when-*）の付いたレコードは名前と場面だけを載せ，本文はhookが場面に合わせて差し込む．場面の無いレコードは判断の全文を載せる．
行数の上限は置かない．古くなったレコードは supersede と archive で入れ替える．

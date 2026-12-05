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
---
**判断**: <一文で>
**Why**: <なぜそう決めるのか>
**前提**（これが変わったら疑う）: <drift trigger>
**確度**: S / A / B
関連: [[別レコード名]]
```

- **確度**: S＝実測・データ裏付き / A＝複数回の経験・複数ソース一致 / B＝1回の判断
- drafts/ のレコードのみ `proposed: global | <dir名>` を frontmatter に追加する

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
- [decision/S] permission-rules-as-wildcards — allow はコマンド単位ワイルドカードで書く
```

行数の上限はhook（experience-inject.shの`LIMIT`）が持つ．超えたら警告が出るので棚卸し（archive 送り・supersede）する．

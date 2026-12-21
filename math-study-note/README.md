# math-study-note: 出力形式と before / after 比較

研究の数理（測定設計・定理・手法の破れ）を，散在したメモから「**何を測りたいか → なぜ素朴には測れないか → だからこの測り方になる**」の一本の筋に再構成するskill（手順本体は[SKILL.md](SKILL.md)）．

## 生成される成果物の形式

- **図解HTML（KaTeX＋HTML/CSS図）** または **Markdown** のどちらか1本のみを作成する（二重管理による陳腐化を防ぐため両方は作らない）．
- HTMLは[references/html-template.html](references/html-template.html)を土台にし，印刷・PDF配布を前提とした明るい方眼紙レイアウトと**5色の意味分け**（indigo=骨格，teal=等号で厳密，plum=近似版，amber=初出・残差，shu=破れ・未検証）を用いる．
- 図内の数式にもKaTeXを効かせるため，概念図（層の地図・分離不能バー・分布対比・集合の入れ子）はSVGではなくHTML/CSSで組む．
- 出力後は[scripts/check_note.py](scripts/check_note.py)で必須節・図番号・添字付き期待値・相対リンク・SVG内数式の有無を検証する．

## skill なし vs skill ありの比較

同じ公開トピック（分類器のクロスエントロピー損失 $H(p,q)=H(p)+D_{KL}(p\|q)$ の分解と不確実性・モデル誤差の分離限界）で比較した例．

| 観点 | skill なし（[without-skill.md](examples/without-skill.md)） | skill あり（[20261222_cross_entropy_study_note.html](examples/notes/20261222_cross_entropy_study_note.html)） |
|---|---|---|
| **記号の層** | データセット平均と個別標本の損失を同じ $H(p,q)$ のまま混在させる | 冒頭の **§01 層の地図** で3層を分離し，層間を降りる操作と混同注意を明記する |
| **導出の厳密さ** | 結果の分解式だけを提示し，仮定や単位を省く | **§03 恒等変形** で全行の変形注記・単位（nats/sample）・成立仮定の個数を明示する |
| **障害の可視化** | 「ノイズがあると下限が上がる」と定性的に触れるのみ | **§04 障害** と **§06 対比** で「和は測れるが境界が割れない」「$H=0$ と $H>0$ の差」を図解する |
| **破れと主張範囲** | 汎用的なまとめで終わり，近似の欠陥や未検証箇所が埋もれる | **§07 破れ対比** と **§10 言えること／言えないこと** で欠陥・未検証バッジ・誇張しない表現を固定する |
| **出自と差分** | 既存文書との対応が無い | **§11 参照マップ** で既存資料との所在と本ノートで新たに明文化した点を列挙する |

### Before: skill なし（通常の Markdown 出力）

![skillなしの通常Markdown出力](examples/without-skill.png)

### After: `math-study-note` あり（図解 HTML 出力・前半: 層の地図と恒等変形）

![math-study-noteの図解HTML出力・前半](examples/with-skill-map-and-derivation.png)

### After: `math-study-note` あり（図解 HTML 出力・後半: 障害・分布対比・破れ・主張範囲）

![math-study-noteの図解HTML出力・後半](examples/with-skill-obstacle-and-scope.png)

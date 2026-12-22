---
name: spec-kit
description: >-
  GitHubのSpec Kit（仕様駆動開発の道具．CLIは`specify`）を，どのprojectからでも使うための入口．
  projectに`.specify/`が無ければ，Spec Kitと自作のpreset（design-diagrams）・extension（screen-flow）を入れる．
  有れば，projectの`speckit-*`のskillに渡す．
  ERD・設計図・仕様書がSpec Kitで作られたものかも調べる．
  userがprojectでSpec Kitを使う・入れることを頼むとき，ERD・設計図・仕様書をSpec Kitで作るよう頼むとき，
  既存のERD・仕様書がSpec Kitで作られたものかを尋ねるときに使う．
  ※各工程（specify・plan・tasksなど）の手順は，projectに入った`speckit-*`のskillが担当する．
---
# spec-kit

Spec Kitはprojectごとに入れる道具で，userのレベルには入らない．`specify init`が，projectの`.claude/skills/speckit-*`に工程ごとのskillを書き出す．
このskillが受け持つのは，入っているかの確認，入れること，成果物の出どころを調べることだけである．工程の手順はprojectの`speckit-*`が正本で，ここには書かない．

## 入っているかを確かめる

1. repoの根（`git rev-parse --show-toplevel`）に`.specify/`があるかを見る．
2. 無ければ，`git worktree list`の各worktreeを見る．試しに入れたworktree（例: `~/herdr/workspaces/<repo>/speckit-trial`）にだけ`.specify/`があることがある．
3. あれば「使う」へ，どこにも無ければ「入れる」へ進む．

## 使う

- projectの`speckit-*`のskillを呼ぶ．一覧に無いとき（このセッションの途中で入れたときなど）は，`.claude/skills/speckit-<名前>/SKILL.md`を読んでそのとおりに進めるか，userに`/reload-skills`を頼む．
- ERDを頼まれたら`/speckit-plan`を使う．`.specify/presets/design-diagrams`があれば，planが`specs/NNN-<名前>/data-model.md`にERD（`erDiagram`）を描く．spec.mdが無ければ先に`/speckit-specify`を使う．
- presetを入れたprojectのスクリプトは，PyYAMLの入ったpythonを`SPECKIT_PYTHON_EXECUTABLE`から使う．`"$SPECKIT_PYTHON_EXECUTABLE" -c 'import yaml'`が失敗したら，dotfilesの`nix/home/packages.nix`の`home.sessionVariables`を確かめる．

## 入れる

チームや他人のrepo（例: group-manager-2）では，入れる前にuserに聞く．入れる先はrepoの本体ではなく`~/herdr/workspaces/<repo>/<name>`のworktreeにし，commitしない．`.specify/`と`.claude/skills/speckit-*`をcommitするかはチームが決める．
自分のrepoでは聞かずに入れてよい．commitはuserの許可を取ってから行う．

最新の版を入れる．

```sh
P=$(gh release view -R YosukeIida/spec-kit-preset-design-diagrams --json tagName -q .tagName)
X=$(gh release view -R YosukeIida/spec-kit-screen-flow --json tagName -q .tagName)
uvx --from specify-cli@latest specify init --here --force --integration claude --non-interactive
uvx --from specify-cli@latest specify preset add --from "https://github.com/YosukeIida/spec-kit-preset-design-diagrams/archive/refs/tags/$P.zip"
echo y | uvx --from specify-cli@latest specify extension add --from "https://github.com/YosukeIida/spec-kit-screen-flow/archive/refs/tags/$X.zip"
```

- `specify`はuvxで動かす．nixpkgsのspec-kit（0.0.90）は古く，今のprojectを作れない．`@latest`は，uvのキャッシュに残った古い版を使わないために付ける．
- `--force`: 空でないディレクトリで`--non-interactive`のinitを実行すると，`--force`が無ければ止まる．作るのは`.specify/`と`.claude/skills/speckit-*`だけである（1.5.0，空のrepoで確認）．
- `echo y`: URLから入れるextensionは信頼の確認を出し，入力が無ければ中止する．自作のextensionなので`y`を渡す．
- 試したのは`--integration claude`だけである．Codexで使うときの`--integration codex`は試していない．extensionとpresetは，有効なintegrationにだけ入る．
- 入れた後は，このセッションのskillの一覧に出ない．「使う」の1つ目のとおりに進める．

## 出どころを調べる

Spec Kitは文書に自分の印を残さない．そのため，置き場所と道具の有無から推定し，推定であることを答えに書く．

- Spec Kitの成果物は，`.specify/`のあるworktreeの`specs/NNN-<名前>/`の下に置かれる（spec.md・plan.md・research.md・data-model.md・contracts/・quickstart.md・tasks.md・checklists/・mock/）．
- `specs/NNN-<名前>/data-model.md`の`erDiagram`は，`.specify/presets/design-diagrams`があれば，`/speckit-plan`がpresetの指示で描いたものである．
- `specs/`の外にある図（例: group-manager-2の`docs/architecture/erd-*.mmd`）は，Spec Kitの成果物ではない．
- 追跡されたファイルは`git log --follow --format='%h %ad %s' -- <file>`で，入ったcommitとbranchを確かめる．untrackedのファイルは履歴から確かめられないので，そう書く．

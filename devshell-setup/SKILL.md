---
name: devshell-setup
description: >
  repo の開発環境（Python は uv、node・bun や言語の外の道具は Nix devshell）を新しい repo に
  用意・確認・保守するスキル。「devshell 追加して」「.envrc 作って」「direnv 設定して」
  「devshell が効いていない」「この repo で node を使えるようにして」「nixpkgs にパッケージがあるか確認して」
  「nix GC して」などの場面で使う。テンプレートは dotfiles/templates/node。
allowed-tools: Bash(cp:*), Bash(mkdir:*), Bash(direnv:*), Bash(which:*), Bash(echo:*)
---

# repo の開発環境のセットアップと確認

## どれを使うか

- **Python だけの repo**: devshell を置かない。`pyproject.toml`・`uv.lock`・`.python-version` を置き、`uv sync` で `.venv` を作る。python は uv が版ごとそろえるので、nix の python は使わない
- **node・bun や言語の外の道具（emscripten、cmake など）が要る repo**: Nix devshell を置く
- **repo に devshell を書けない repo**（他人の repo、共有の repo）で node だけが要る: git に載らない `.envrc` で dotfiles の共通の devshell を読む

  ```bash
  echo 'use flake ~/workspace/github.com/YosukeIida/dotfiles#node' > .envrc
  echo '.envrc' >> .git/info/exclude
  direnv allow
  ```

Claude Code では、node・npm・npx・python は runtime のガード（dotfiles の `tools/agent-switch/runtime-guards/`）を通る。devshell があればその本物に渡り、無ければ node は断られ、python は uv の python で動く。

## repo に devshell を追加する（node）

```bash
cd ~/workspace/github.com/<org>/<repo>
mkdir -p nix
cp ~/workspace/github.com/YosukeIida/dotfiles/templates/node/nix/flake.nix nix/
cp ~/workspace/github.com/YosukeIida/dotfiles/templates/node/nix/flake.lock nix/
echo 'use flake ./nix' > .envrc
direnv allow
```

言語の外の道具が要るときは、`nix/flake.nix` の `packages` に足す。`nix flake init -t` は使わない（`~/.config/nix-darwin` が存在しないため手動コピーで対応）。

flake を `nix/` サブディレクトリに置くのは、`use flake path:.`（リポジトリ全体）だと git tree が dirty のとき毎回全ファイルを nix store にコピーして起動が遅くなるためである。

## devshell が有効かを確認する

```bash
direnv status   # "Found RC" かつ "Loaded" になっていれば有効
which node      # /nix/store/... → OK
```

有効でない場合は `direnv allow` を実行してから作業を開始する。Claude Code は起動した場所の `.envrc` を起動時に読む（agent-switch の claude シム）ので、devshell の repo では、その repo で Claude Code を起動する。

## Nix の保守（GC・nixpkgs 確認）

Nix GC（世代の掃除）と nixpkgs にパッケージが存在するかの確認方法は
[references/nix-maintenance.md](references/nix-maintenance.md) を参照。

## CI / pre-commit の雛形

新規リポジトリに CI やコミット前チェックを入れる場合は dotfiles のテンプレートを使う:

- GitHub Actions（lint + test 最小構成）:
  `dotfiles/templates/github-workflows/ci-python-uv.yml` → `<repo>/.github/workflows/ci.yml`
- lefthook（ruff チェック + conventional commits 検査）:
  `dotfiles/templates/lefthook.yml` → `<repo>/lefthook.yml` にコピーして `lefthook install`

# Nix の保守

## Nix GC（ガベージコレクション）

```bash
nix-collect-garbage -d   # 古い世代も含めて全削除
```

`-d` を付けると darwin-rebuild のロールバックはできなくなる（問題なければ OK）．

## nixpkgs にパッケージが存在するか確認する方法

`nix search nixpkgs`と`nix eval nixpkgs#…`はどちらもregistryの`nixpkgs`（systemのflakeのピン）を引き，repoのflake.lockは見ない．repoのピンで確かめるときは`--inputs-from`でそのflakeを指す．

```bash
# Web（確実・手軽）
# https://search.nixos.org/packages → チャンネルを "unstable" にして検索

# CLI（repoのflake.lockのピンに対して確認）
nix eval --inputs-from ./nix nixpkgs#<attribute>.pname   # 例: nix eval --inputs-from ./nix nixpkgs#python3Packages.twscrape.pname
```
